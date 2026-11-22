#!/bin/bash
# Builds what the console installs from this repo: the dashboard (served by
# the server, apps/server/public) and Playpex TV's AppImage, put where
# shell/install.sh takes it (~/.local/opt/playpex-tv/Playpex-TV.AppImage).
# Run as yourself (not root), after npm install.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
echo "==> Dashboard"
npm run build -w apps/dashboard
echo "==> Playpex TV"
(cd apps/tv && rm -rf release && npx ng build --base-href ./ && npx electron-builder --linux AppImage)
mkdir -p ~/.local/opt/playpex-tv
cp apps/tv/release/Playpex-TV-*.AppImage ~/.local/opt/playpex-tv/Playpex-TV.AppImage
chmod +x ~/.local/opt/playpex-tv/Playpex-TV.AppImage
echo "==> Built. Then: sudo shell/server/install-server.sh, and sudo shell/install.sh (TV user logged out)"
