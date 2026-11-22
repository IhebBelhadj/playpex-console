#!/bin/sh
# Brings Playpex's look into the console from a Playpex checkout (default:
# ../Playpex): the theme generated from its design tokens, its avatars and
# its mark. Run it after Playpex's tokens or assets change, then commit.
#
#   tools/sync-playpex.sh [path to Playpex]
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
PLAYPEX="${1:-$(dirname "$ROOT")/Playpex}"
PKG="$ROOT/homescreen/org.kde.bigscreen.homescreen/contents"
TV="$PLAYPEX/apps/tv/src"

python3 "$HERE/gen-theme.py" "$TV/styles/_tokens.scss"
install -d "$PKG/avatars" "$PKG/brand" "$PKG/icons"
install -m644 "$TV"/assets/avatars/avatar-*.svg "$PKG/avatars/"
install -m644 "$TV/assets/icons/logo.svg" "$PKG/brand/mark.svg"
# the icons Playpex's screens use that the console draws too (profiles, PIN pad)
for icon in lock plus edit keyboardDelete spacebar check back; do
    [ -f "$TV/assets/icons/$icon.svg" ] && install -m644 "$TV/assets/icons/$icon.svg" "$PKG/icons/"
done
echo "copied $(ls "$PKG/avatars" | wc -l) avatars, $(ls "$PKG/icons" | wc -l) icons and the mark"
