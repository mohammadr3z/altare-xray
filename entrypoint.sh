
#!/bin/sh
set -eu

DATA_DIR="/data"
CONFIG="$DATA_DIR/config.json"
CREDENTIALS="$DATA_DIR/credentials.txt"

mkdir -p "$DATA_DIR"

if [ ! -f "$CONFIG" ]; then
    echo "Generating Xray credentials..."

    UUID=$(/usr/local/bin/xray uuid)

    KEYS=$(/usr/local/bin/xray x25519)

    PRIVATE_KEY=$(printf '%s\n' "$KEYS" | awk -F': ' '/PrivateKey:/ {print $2; exit}')
    PUBLIC_KEY=$(printf '%s\n' "$KEYS" | awk -F': ' '/Password:/ {print $2; exit}')

    SHORT_ID=$(openssl rand -hex 8)

    PORT="${SERVER_PORT:-8443}"

    if [ -z "$PRIVATE_KEY" ] || [ -z "$PUBLIC_KEY" ]; then
        echo "ERROR: Could not generate REALITY keys."
        exit 1
    fi

    cat > "$CONFIG" <<EOF
{
  "log": {
    "loglevel": "warning"
  },
  "inbounds": [
    {
      "listen": "0.0.0.0",
      "port": $PORT,
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "$UUID",
            "flow": "xtls-rprx-vision"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "raw",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "target": "www.microsoft.com:443",
          "xver": 0,
          "serverNames": [
            "www.microsoft.com"
          ],
          "privateKey": "$PRIVATE_KEY",
          "shortIds": [
            "$SHORT_ID"
          ]
        }
      }
    }
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "tag": "direct"
    }
  ]
}
EOF

    cat > "$CREDENTIALS" <<EOF
UUID=$UUID
PRIVATE_KEY=$PRIVATE_KEY
PUBLIC_KEY=$PUBLIC_KEY
SHORT_ID=$SHORT_ID
PORT=$PORT
SNI=www.microsoft.com
EOF

    chmod 600 "$CONFIG" "$CREDENTIALS"

    echo "Credentials generated and saved."
else
    echo "Existing configuration found. Reusing credentials."
fi

if [ -f "$CREDENTIALS" ]; then
    echo "========== XRAY CLIENT SETTINGS =========="
    cat "$CREDENTIALS"
    echo "=========================================="
fi

echo "Starting Xray..."

exec /usr/local/bin/xray run -c "$CONFIG"
