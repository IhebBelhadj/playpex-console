#!/bin/bash
# make-theme.sh [--pack] <theme dir>: checks a theme as the console will, and
# compiles its ground.frag to ground.frag.qsb (docs/themes.md). Prints
# "ok <id>". With --pack, also packs it into <id>.playpex-theme (one file to
# copy to the console and open in Files).
set -euo pipefail
PACK=0
if [ "${1:-}" = "--pack" ]; then PACK=1; shift; fi
DIR="${1:?usage: make-theme.sh [--pack] <theme dir>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
CLI="$HERE/../shell/themes/playpex-themes"
QSB=/usr/lib/qt6/bin/qsb
if [ -f "$DIR/ground.frag" ]; then
    "$QSB" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$DIR/ground.frag.qsb" "$DIR/ground.frag" >/dev/null
fi
id="$("$CLI" check "$DIR")"
if [ "$PACK" = 1 ]; then
    "$CLI" pack "$DIR" "$id.playpex-theme" >/dev/null
    echo "ok $id ($id.playpex-theme)"
else
    echo "ok $id"
fi
