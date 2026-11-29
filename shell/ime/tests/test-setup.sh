#!/bin/bash
# setup-tv-keyboard on a stand-in home, twice: KWin's input method and
# Chrome's flags are set, nothing doubled, existing Chrome flags kept
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
H="$(mktemp -d)"
trap 'rm -rf "$H"' EXIT
mkdir -p "$H/.config"
printf "%s" "--force-dark-mode" > "$H/.config/chrome-flags.conf"   # no final newline

"$HERE/../setup-tv-keyboard" "$H"
"$HERE/../setup-tv-keyboard" "$H"

fail() { echo "FAIL: $*"; exit 1; }
im="$(kreadconfig6 --file "$H/.config/kwinrc" --group Wayland --key InputMethod)"
[ "$im" = /usr/share/applications/playpex-keyboard.desktop ] || fail "InputMethod is '$im'"
mode="$(kreadconfig6 --file "$H/.config/kwinrc" --group Wayland --key VirtualKeyboardMode)"
[ "$mode" = 2 ] || fail "VirtualKeyboardMode is '$mode'"
enabled="$(kreadconfig6 --file "$H/.config/kwinrc" --group Wayland --key VirtualKeyboardEnabled)"
[ "$enabled" = true ] || fail "VirtualKeyboardEnabled is '$enabled'"
overlay="$(kreadconfig6 --file "$H/.config/kwinrc" --group Windows --key OverlayVirtualKeyboardOnWindows)"
[ "$overlay" = true ] || fail "OverlayVirtualKeyboardOnWindows is '$overlay'"
blur="$(kreadconfig6 --file "$H/.config/kwinrc" --group Plugins --key blurEnabled)"
[ "$blur" = true ] || fail "blurEnabled is '$blur'"
for flag in --force-dark-mode --enable-wayland-ime --wayland-text-input-version=3; do
    n="$(grep -cx -- "$flag" "$H/.config/chrome-flags.conf" || true)"
    [ "$n" = 1 ] || fail "$flag is in chrome-flags.conf $n times"
done
echo ok
