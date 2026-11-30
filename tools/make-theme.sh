#!/bin/bash
# make-theme.sh <theme dir>: checks a theme as the console will, and compiles
# its ground.frag to ground.frag.qsb (docs/themes.md). Prints "ok <id>".
set -euo pipefail
DIR="${1:?usage: make-theme.sh <theme dir>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
CLI="$HERE/../shell/themes/playpex-themes"
QSB=/usr/lib/qt6/bin/qsb
if [ -f "$DIR/ground.frag" ]; then
    "$QSB" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$DIR/ground.frag.qsb" "$DIR/ground.frag" >/dev/null
fi
id="$("$CLI" check "$DIR")"
echo "ok $id"
