
#!/bin/sh

set -e

REPO_DIR="/etc/ip253-tunnel"
SOURCE_DIR="$(dirname "$0")/files"

echo "=== IP253 Tunnel installation ==="

# Check root
if [ "$(id -u)" != "0" ]; then
    echo "ERROR: Run as root"
    exit 1
fi

# Check files
for file in ip253_tunnel config_netherlands.ini psk.key; do
    if [ ! -f "$SOURCE_DIR/$file" ]; then
        echo "ERROR: Missing file: $file"
        exit 1
    fi
done

# Create installation directory
mkdir -p "$REPO_DIR"

# Stop existing service before replacing binary
if [ -x /etc/init.d/ip253-tunnel-netherlands ]; then
    echo "Stopping existing service..."
    /etc/init.d/ip253-tunnel-netherlands stop
fi

# Install files
cp "$SOURCE_DIR/ip253_tunnel" "$REPO_DIR/ip253_tunnel"
cp "$SOURCE_DIR/config_netherlands.ini" "$REPO_DIR/config_netherlands.ini"
cp "$SOURCE_DIR/psk.key" "$REPO_DIR/psk.key"

chmod 755 "$REPO_DIR/ip253_tunnel"
chmod 600 "$REPO_DIR/config_netherlands.ini"
chmod 600 "$REPO_DIR/psk.key"

# Create procd service
cat > /etc/init.d/ip253-tunnel-netherlands <<'EOF'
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
    procd_close_instance
}
EOF

chmod 755 /etc/init.d/ip253-tunnel-netherlands

# Enable and start service
/etc/init.d/ip253-tunnel-netherlands enable
/etc/init.d/ip253-tunnel-netherlands restart

echo "=== Installation completed ==="
/etc/init.d/ip253-tunnel-netherlands status
