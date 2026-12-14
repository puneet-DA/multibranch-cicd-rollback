import os
from flask import Flask, jsonify

app = Flask(__name__)

VERSION = os.getenv("APP_VERSION", "1.0")
# Set to "false" during the demo to simulate a broken release
IS_HEALTHY = True

@app.route("/")
def home():
    if not IS_HEALTHY:
        return "Internal Server Error - Broken Release!", 500
    return f"<h1>App Running Smoothly!</h1><p>Build Version: {VERSION}</p>", 200

@app.route("/health")
def health():
    if not IS_HEALTHY:
        return jsonify(status="unhealthy", version=VERSION), 500
    return jsonify(status="healthy", version=VERSION), 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
