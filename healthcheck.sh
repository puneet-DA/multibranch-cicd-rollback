#!/bin/bash
URL="http://localhost/health"
MAX_RETRIES=5
SLEEP_SECONDS=3

for i in $(seq 1 $MAX_RETRIES); do
    STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$URL")
    if [ "$STATUS" -eq 200 ]; then
        echo "[SUCCESS] Healthcheck passed on attempt $i (HTTP $STATUS)"
        exit 0
    fi
    echo "[WAIT] Attempt $i/$MAX_RETRIES returned HTTP $STATUS. Retrying in ${SLEEP_SECONDS}s..."
    sleep $SLEEP_SECONDS
done

echo "[ERROR] Healthcheck failed after $MAX_RETRIES attempts!"
exit 1
