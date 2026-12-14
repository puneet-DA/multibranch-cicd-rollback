#!/bin/bash
set -e

IMAGE_NAME=$1
NEW_TAG=$2
STATE_DIR="$HOME/app"
LOG_FILE="/var/log/myapp/deploy.log"
CURRENT_FILE="$STATE_DIR/current_tag.txt"
PREV_FILE="$STATE_DIR/previous_tag.txt"

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

mkdir -p "$STATE_DIR"

# Save currently running tag as previous tag before updating
if [ -f "$CURRENT_FILE" ]; then
    OLD_TAG=$(cat "$CURRENT_FILE")
    if [ "$OLD_TAG" != "$NEW_TAG" ]; then
        echo "$OLD_TAG" > "$PREV_FILE"
    fi
else
    OLD_TAG=""
fi

log "Starting deployment of ${IMAGE_NAME}:${NEW_TAG} (Previous: ${OLD_TAG:-none})"

docker pull "${IMAGE_NAME}:${NEW_TAG}"
docker stop webapp 2>/dev/null || true
docker rm webapp 2>/dev/null || true

docker run -d --name webapp --restart unless-stopped \
  -p 80:5000 -e APP_VERSION="$NEW_TAG" "${IMAGE_NAME}:${NEW_TAG}"

# Run healthcheck without exiting immediately on failure so we can rollback
set +e
bash "$STATE_DIR/healthcheck.sh" >> "$LOG_FILE" 2>&1
HC_EXIT=$?
set -e

if [ $HC_EXIT -eq 0 ]; then
    echo "$NEW_TAG" > "$CURRENT_FILE"
    log "DEPLOY SUCCESS: ${IMAGE_NAME}:${NEW_TAG} is live and healthy."
    exit 0
else
    log "DEPLOY FAILED: Healthcheck failed for tag ${NEW_TAG}. Initiating automatic rollback..."
    docker stop webapp 2>/dev/null || true
    docker rm webapp 2>/dev/null || true

    if [ -f "$PREV_FILE" ] && [ -n "$(cat "$PREV_FILE")" ]; then
        ROLLBACK_TAG=$(cat "$PREV_FILE")
        log "ROLLING BACK to previous healthy tag: ${IMAGE_NAME}:${ROLLBACK_TAG}"
        docker run -d --name webapp --restart unless-stopped \
          -p 80:5000 -e APP_VERSION="$ROLLBACK_TAG" "${IMAGE_NAME}:${ROLLBACK_TAG}"
        echo "$ROLLBACK_TAG" > "$CURRENT_FILE"
        log "ROLLBACK COMPLETE: Restored ${IMAGE_NAME}:${ROLLBACK_TAG}."
    else
        log "CRITICAL: No previous healthy tag found to roll back to!"
    fi
    # Exit 1 so Jenkins marks the build as FAILED and sends failure email
    exit 1
fi
