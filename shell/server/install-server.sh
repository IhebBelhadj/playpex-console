#!/bin/bash
# Installs Playpex Media Server as a system service (headless, from boot), run
# from this repo's source (apps/server) as the user who calls sudo, with their
# existing data. Build first, as yourself: npm install && npm run console:build
#
#   sudo shell/server/install-server.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
[ "$(id -u)" = 0 ] || { echo "Run it with sudo: sudo $0"; exit 1; }
OWNER="${SUDO_USER:?run it with sudo from your own account}"

NODE="$(command -v node || true)"
[ -n "$NODE" ] || { echo "Node.js 22 or later is needed (pacman -S nodejs)"; exit 1; }
MAJOR="$("$NODE" -p 'process.versions.node.split(".")[0]')"
[ "$MAJOR" -ge 22 ] || { echo "Node.js 22 or later is needed (this is $("$NODE" --version))"; exit 1; }
command -v ffmpeg >/dev/null || echo "Warning: no ffmpeg on the system (pacman -S ffmpeg): no transcoding or thumbnails"
[ -d "$REPO/node_modules/express" ] || { echo "Run npm install in $REPO first (as $OWNER)"; exit 1; }
[ -f "$REPO/apps/server/public/index.html" ] || { echo "The dashboard isn't built: npm run console:build (as $OWNER)"; exit 1; }

if ss -ltn 'sport = :28470' | grep -q LISTEN && ! systemctl is-active -q playpex-media-server; then
    echo "Something already listens on port 28470 (the tray app, or npm run server): quit it first."
    exit 1
fi

echo "==> Service, as $OWNER, from $REPO"
systemctl stop playpex-media-server 2>/dev/null || true
sed -e "s|@USER@|$OWNER|g" -e "s|@REPO@|$REPO|g" -e "s|@NODE@|$NODE|g" \
    "$HERE/playpex-media-server.service" > /etc/systemd/system/playpex-media-server.service
systemctl daemon-reload
systemctl enable --now playpex-media-server

# the release package the old service ran, not needed any more
if [ -d /opt/playpex-media-server ]; then
    echo "==> Removing /opt/playpex-media-server (the AppImage-based server)"
    rm -rf /opt/playpex-media-server
fi

for i in $(seq 1 30); do
    if curl -sf --max-time 2 http://127.0.0.1:28470/api/v1/server >/dev/null; then
        echo "==> Running: http://localhost:28470/ (dashboard). Logs: journalctl -u playpex-media-server"
        exit 0
    fi
    sleep 1
done
echo "Not answering yet: journalctl -u playpex-media-server -n 50"
exit 1
