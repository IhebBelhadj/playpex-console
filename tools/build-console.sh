#!/bin/bash
# Builds what the console installs from this repo: the dashboard (served by
# the server, apps/server/public), Media Manager's web build (the server's
# /tv/, which the player shows), Playpex TV's AppImage, put where
# shell/install.sh takes it (~/.local/opt/playpex-tv/Playpex-TV.AppImage), and
# playpex-player (apps/player/build; libmpv, mpvqt, Qt WebEngine) and
# Playpex.Gamepad (shell/gamepad/build; SDL3: the on-screen keyboard's Y, L3, R3),
# playpex-keyboard (shell/ime/build: the keyboard as KWin's input method).
# Run as yourself (not root), after npm install.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
echo "==> Dashboard"
npm run build -w apps/dashboard
echo "==> Media Manager's web build (the player's page, the server's /tv/)"
npm run build:tv-web
echo "==> playpex-player"
cmake -S apps/player -B apps/player/build -DCMAKE_BUILD_TYPE=Release >/dev/null
make -C apps/player/build -j"$(nproc)"
echo "==> Playpex.Gamepad (the keyboard's Y, L3, R3)"
cmake -S shell/gamepad -B shell/gamepad/build -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build shell/gamepad/build -j"$(nproc)"
QT_QPA_PLATFORM=offscreen ctest --test-dir shell/gamepad/build --output-on-failure
echo "==> playpex-keyboard (the console's keyboard in every app)"
cmake -S shell/ime -B shell/ime/build -DCMAKE_BUILD_TYPE=Release -DQT_NO_PRIVATE_MODULE_WARNING=ON >/dev/null
cmake --build shell/ime/build -j"$(nproc)"
QT_QPA_PLATFORM=offscreen ctest --test-dir shell/ime/build --output-on-failure
echo "==> Playpex TV"
(cd apps/tv && rm -rf release && npx ng build --base-href ./ && npx electron-builder --linux AppImage)
mkdir -p ~/.local/opt/playpex-tv
cp apps/tv/release/Playpex-TV-*.AppImage ~/.local/opt/playpex-tv/Playpex-TV.AppImage
chmod +x ~/.local/opt/playpex-tv/Playpex-TV.AppImage
echo "==> Built. Then: sudo shell/server/install-server.sh, and sudo shell/install.sh (TV user logged out)"
