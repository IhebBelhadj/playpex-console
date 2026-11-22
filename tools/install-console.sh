#!/bin/bash
# Playpex Console in one command, on this machine: builds as you (the
# dashboard, Media Manager, its web build, playpex-player), then installs the
# server as a service and the console for the TV user (sudo asks once).
# Log the TV user out of Bigscreen first.
#
#   tools/install-console.sh [tv user]      (npm run console:install)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
if [ "$(id -u)" = 0 ]; then
    echo "Run it as yourself: it builds as you and asks for sudo to install."
    exit 1
fi
echo "==> Packages (npm install)"
npm install
"$ROOT/tools/build-console.sh"
echo "==> Installing (sudo)"
sudo "$ROOT/shell/server/install-server.sh"
sudo "$ROOT/shell/install.sh" "$@"
echo "==> Done: log in as the TV user."
