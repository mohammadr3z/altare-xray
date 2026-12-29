#!/bin/sh
set -eu

XRAY_BIN="/usr/local/bin/xray"
CONFIG="/tmp/xray-config.json"

PORT="${PORT:-8080}"
UUID="${XRAY_UUID:-}"
WS_PATH="${WS_PATH:-/xray}"
LOG_LEVEL="${XRAY_LOG_LEVEL:-warning}"

if [ -z "$UUID" ]; then
    echo "ERROR: XRAY_UUID is required. Set it as a Scaleway environment variable."
    exit 1
fi

if ! printf '%s' "$UUID" | grep -Eq '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'; then
    echo "ERROR: XRAY_UUID must be a valid UUID."
    exit 1
fi

case "$PORT" in
    ''|*[!0-9]*)
        echo "ERROR: PORT must be numeric."
        exit 1
        ;;
esac

if ! printf '%s' "$WS_PATH" | grep -Eq '^/[A-Za-z0-9._~/-]*$'; then
    echo "ERROR: WS_PATH must start with / and contain only URL-safe path characters."
    exit 1
fi

case "$LOG_LEVEL" in
    debug|info|warning|error|none) ;;
    *)
        echo "ERROR: XRAY_LOG_LEVEL must be debug, info, warning, error, or none."
        exit 1
        ;;
esac

cat > "$CONFIG" <<EOF
{
  "log": {
    "loglevel": "$LOG_LEVEL"
  },
  "inbounds": [
    {
      "listen": "0.0.0.0",
      "port": $PORT,
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "$UUID"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "ws",
        "security": "none",
        "wsSettings": {
          "path": "$WS_PATH"
        }
      }
    }
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "tag": "direct"
    },
    {
      "protocol": "blackhole",
      "tag": "blocked"
    }
  ]
}
EOF

chmod 600 "$CONFIG"

echo "Validating Xray configuration..."
"$XRAY_BIN" run -test -c "$CONFIG"

echo "Starting VLESS WebSocket inbound on 0.0.0.0:$PORT"
echo "WebSocket path: $WS_PATH"
echo "TLS is expected to be terminated by the Scaleway HTTPS endpoint."

exec "$XRAY_BIN" run -c "$CONFIG"
