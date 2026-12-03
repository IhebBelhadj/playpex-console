#!/bin/sh
# Compiles the console's shaders (the home's contents/shaders/, the built-in
# themes' grounds in contents/themes/*/, the boot sequence's splash/shaders/)
# to the .qsb files
# Qt Quick loads. Run it after editing a shader, then commit both.
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
QSB="${QSB:-/usr/lib/qt6/bin/qsb}"
for f in "$ROOT"/shell/homescreen/org.kde.bigscreen.homescreen/contents/shaders/*.frag \
         "$ROOT"/shell/homescreen/org.kde.bigscreen.homescreen/contents/themes/*/ground.frag \
         "$ROOT"/shell/look-and-feel/tv.playpex.bigscreen/contents/splash/shaders/*.frag; do
    [ -e "$f" ] || continue
    "$QSB" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$f.qsb" "$f"
    echo "built $(basename "$f").qsb"
done
