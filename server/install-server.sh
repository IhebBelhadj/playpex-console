#!/bin/bash
# Installs Playpex Media Server as a system service (headless, from boot),
# running as the user who calls sudo, with their existing data.
#
#   sudo ./install-server.sh [path to Playpex-Media-Server-*.AppImage]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
[ "$(id -u)" = 0 ] || { echo "Run it with sudo: sudo $0 $*"; exit 1; }
OWNER="${SUDO_USER:?run it with sudo from your own account}"
OWNER_HOME="$(getent passwd "$OWNER" | cut -d: -f6)"
APPIMAGE="${1:-$(ls -t "$OWNER_HOME"/Applications/Playpex-Media-Server-*.AppImage 2>/dev/null | head -1)}"
[ -f "$APPIMAGE" ] || { echo "No Playpex Media Server AppImage found (pass its path)"; exit 1; }

if ss -ltn 'sport = :28470' | grep -q LISTEN && ! systemctl is-active -q playpex-media-server; then
    echo "Something already listens on port 28470 (the tray app, or npm run server): quit it first."
    exit 1
fi

echo "==> Unpacking $(basename "$APPIMAGE") into /opt/playpex-media-server"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
(cd "$TMP" && APPIMAGELAUNCHER_DISABLE=1 "$APPIMAGE" --appimage-extract >/dev/null)
systemctl stop playpex-media-server 2>/dev/null || true
rm -rf /opt/playpex-media-server
mv "$TMP/squashfs-root" /opt/playpex-media-server
chmod -R a+rX /opt/playpex-media-server
# Electron's sandbox helper is unused when it runs as Node; drop its setuid need
chmod 755 /opt/playpex-media-server/chrome-sandbox

echo "==> Service, as $OWNER"
sed "s/@USER@/$OWNER/" "$HERE/playpex-media-server.service" > /etc/systemd/system/playpex-media-server.service
systemctl daemon-reload
systemctl enable --now playpex-media-server

for i in $(seq 1 30); do
    if curl -sf --max-time 2 http://127.0.0.1:28470/api/v1/server >/dev/null; then
        echo "==> Running: http://localhost:28470/ (dashboard). Logs: journalctl -u playpex-media-server"
        exit 0
    fi
    sleep 1
done
echo "Not answering yet: journalctl -u playpex-media-server -n 50"
exit 1
