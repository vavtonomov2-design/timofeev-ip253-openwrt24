
#!/bin/sh

set -eu

REPO="/etc/ip253-tunnel"
SERVICE="/etc/init.d/ip253-tunnel-netherlands"
API="https://api.github.com/repos/vavtonomov2-design/timofeev-ip253-openwrt24/contents"
TMP="/tmp/ip253-install-$$"

echo "=== IP253 Tunnel installer ==="

if [ "$(id -u)" != "0" ]; then
    echo "ERROR: Run as root"
    exit 1
fi

if [ -z "${GH_TOKEN:-}" ]; then
    echo "ERROR: GitHub token is missing"
    exit 1
fi

mkdir -p "$TMP/files"

download() {
    wget -q \
        --header="Authorization: Bearer $GH_TOKEN" \
        --header="Accept: application/vnd.github.raw" \
        -O "$2" \
        "$API/$1?ref=main" || {
            echo "ERROR: Download failed: $1"
            exit 1
        }

    if [ ! -s "$2" ]; then
        echo "ERROR: Empty file: $1"
        exit 1
    fi
}

echo "Downloading files..."

download "files/ip253_tunnel" "$TMP/files/ip253_tunnel"
download "files/config_netherlands.ini" "$TMP/files/config_netherlands.ini"
download "files/psk.key" "$TMP/files/psk.key"

chmod 755 "$TMP/files/ip253_tunnel"
chmod 600 "$TMP/files/config_netherlands.ini"
chmod 600 "$TMP/files/psk.key"

echo "Stopping existing service..."

if [ -x "$SERVICE" ]; then
    "$SERVICE" stop || true
fi

sleep 1

if command -v pidof >/dev/null 2>&1 && pidof ip253_tunnel >/dev/null 2>&1; then
    echo "ERROR: ip253_tunnel is still running."
    echo "Stop the other running instance before updating."
    exit 1
fi

echo "Installing files..."

mkdir -p "$REPO"

cp "$TMP/files/ip253_tunnel" "$REPO/ip253_tunnel"
cp "$TMP/files/config_netherlands.ini" "$REPO/config_netherlands.ini"
cp "$TMP/files/psk.key" "$REPO/psk.key"

chmod 755 "$REPO/ip253_tunnel"
chmod 600 "$REPO/config_netherlands.ini"
chmod 600 "$REPO/psk.key"

echo "Creating procd service..."

cat > "$SERVICE" <<'EOF'
#!/bin/sh /etc/rc.common

USE_PROCD=1
START=99
STOP=10

APP="/etc/ip253-tunnel/ip253_tunnel"
CONFIG="/etc/ip253-tunnel/config_netherlands.ini"

start_service() {
    procd_open_instance
    procd_set_param command "$APP" -config "$CONFIG"
    procd_set_param respawn
    procd_set_param stdout 1
    procd_set_param stderr 1
    procd_close_instance
}
EOF

chmod 755 "$SERVICE"

echo "Enabling service..."

"$SERVICE" enable
"$SERVICE" start

sleep 2

echo "=== Installation finished ==="
"$SERVICE" status

rm -rf "$TMP"
