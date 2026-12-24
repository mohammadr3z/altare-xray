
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

    # Supports old and new Xray output formats
    PRIVATE_KEY=$(printf '%s\n' "$KEYS" | awk -F': *' '
        tolower($1) == "privatekey" || tolower($1) == "private key" {
            print $2
            exit
        }
    ')

    PUBLIC_KEY=$(printf '%s\n' "$KEYS" | awk -F': *' '
        tolower($1) ~ /^password/ || tolower($1) == "public key" {
            print $2
            exit
        }
    ')

    SHORT_ID=$(openssl rand -hex 8)
    PORT="${SERVER_PORT:-8443}"

    if [ -z "$PRIVATE_KEY" ] || [ -z "$PUBLIC_KEY" ]; then
        echo "ERROR: Could not parse Xray X25519 output."
        echo "Xray key output format:"
        printf '%s\n' "$KEYS" | sed -E 's/^([^:]+):.*/\1: [hidden]/'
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

    echo "Credentials generated successfully."
else
    echo "Existing configuration found. Reusing it."
fi

if [ -f "$CREDENTIALS" ]; then
    echo "========== XRAY CLIENT SETTINGS =========="
    grep -E '^(UUID|PUBLIC_KEY|SHORT_ID|PORT|SNI)=' "$CREDENTIALS"
    echo "=========================================="
fi

echo "Checking Xray configuration..."

/usr/local/bin/xray run -test -c "$CONFIG"

echo "Configuration is valid."
echo "Starting Xray..."

exec /usr/local/bin/xray run -c "$CONFIG"
