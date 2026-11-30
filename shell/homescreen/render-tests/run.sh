#!/bin/bash
# The world's pixels: shaders draw only on a real window (XWayland here).
# No display: nothing to run.
HERE="$(cd "$(dirname "$0")" && pwd)"
if [ -z "$DISPLAY" ] && [ -z "$WAYLAND_DISPLAY" ]; then echo "no display"; exit 0; fi
QT_QPA_PLATFORM=xcb exec /usr/lib/qt6/bin/qmltestrunner \
    -input "$HERE" -import "$HERE/../org.kde.bigscreen.homescreen/contents/ui" "$@"
