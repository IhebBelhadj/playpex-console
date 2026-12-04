#!/bin/sh
# Brings Playpex TV's look (apps/tv, in this repo) into the shell's home: the
# theme generated from its design tokens, its avatars, icons and mark. Run it
# after apps/tv's tokens or assets change, then commit.
#
#   tools/sync-playpex.sh
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
PLAYPEX="$ROOT"
PKG="$ROOT/shell/homescreen/org.kde.bigscreen.homescreen/contents"
TV="$PLAYPEX/apps/tv/src"

python3 "$HERE/gen-theme.py" "$TV/styles/_tokens.scss"
install -d "$PKG/avatars" "$PKG/brand" "$PKG/icons"
install -m644 "$TV"/assets/avatars/avatar-*.svg "$PKG/avatars/"
install -m644 "$TV/assets/icons/logo.svg" "$PKG/brand/mark.svg"
# the icons Playpex's screens use that the console draws too (profiles, PIN pad)
for icon in lock plus edit keyboardDelete spacebar tick back download pause play folder film; do
    [ -f "$TV/assets/icons/$icon.svg" ] && install -m644 "$TV/assets/icons/$icon.svg" "$PKG/icons/"
done
# the IMDb logo Playpex TV draws its IMDb ratings with (px-score): Watch's too
install -m644 "$TV/assets/icons/imdbsvg.svg" "$PKG/icons/imdb.svg"
echo "copied $(ls "$PKG/avatars" | wc -l) avatars, $(ls "$PKG/icons" | wc -l) icons and the mark"
