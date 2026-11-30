#!/bin/bash
# playpex-themes and tools/make-theme.sh on stand-in folders (console themes
# plan, Tasks 2 and 14)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
CLI="$HERE/../playpex-themes"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*"; exit 1; }

mk() {  # mk <dir> <json>
    mkdir -p "$1"; printf '%s' "$2" > "$1/theme.json"
}
mk "$T/builtin/classic" '{"version":1,"id":"classic","name":"Classic"}'
mk "$T/builtin/eclipse" '{"version":1,"id":"eclipse","name":"Eclipse (built in)","ground":{"shader":"ground.frag.qsb"}}'
touch "$T/builtin/eclipse/ground.frag.qsb"
mk "$T/user/eclipse" '{"version":1,"id":"eclipse","name":"Eclipse (mine)","ground":{"shader":"ground.frag.qsb"}}'
touch "$T/user/eclipse/ground.frag.qsb"
mk "$T/user/mine" '{"version":1,"id":"mine","name":"Mine"}'
mk "$T/user/broken" '{"version":1,"id":'
mk "$T/user/noshader" '{"version":1,"id":"noshader","name":"No shader","ground":{"shader":"ground.frag.qsb"}}'
mk "$T/user/pic" '{"version":1,"id":"pic","name":"Picture","ground":{"kind":"image","image":"bg.jpg"}}'
touch "$T/user/pic/bg.jpg"
mkdir -p "$T/user/pic/icons"; touch "$T/user/pic/icons/games.svg" "$T/user/pic/icons/sys-globe.svg" "$T/user/pic/icons/notes.txt" "$T/user/pic/icons/Bad Name.svg"
mk "$T/user/novideo" '{"version":1,"id":"novideo","name":"No video","ground":{"kind":"video","video":"loop.webm"}}'
mk "$T/user/nomusic" '{"version":1,"id":"nomusic","name":"No music","music":"music/loop.ogg"}'
mkdir -p "$T/system"

out="$(PLAYPEX_THEMES_SYSTEM="$T/system" PLAYPEX_THEMES_USER="$T/user" "$CLI" list "$T/builtin")"
python3 - "$out" "$T" <<'PY' || fail "list"
import json, sys
r = json.loads(sys.argv[1]); T = sys.argv[2]
ids = [t["manifest"]["id"] for t in r["themes"]]
assert ids == ["classic", "eclipse", "mine", "pic"], ids
ecl = [t for t in r["themes"] if t["manifest"]["id"] == "eclipse"][0]
assert ecl["dir"] == "file://" + T + "/user/eclipse/", ecl["dir"]
assert ecl["origin"] == "user", ecl
pic = [t for t in r["themes"] if t["manifest"]["id"] == "pic"][0]
assert pic["manifest"]["icons"] == ["games", "sys-globe"], pic["manifest"]["icons"]
assert ecl["manifest"]["icons"] == [], ecl["manifest"]["icons"]
bad = sorted(i["dir"].rstrip("/").rsplit("/", 1)[1] for i in r["invalid"])
assert bad == ["broken", "nomusic", "noshader", "novideo"], bad
assert all(i["reason"] for i in r["invalid"])
PY
if "$CLI" check "$T/user/broken" >/dev/null 2>&1; then fail "check passed a broken theme"; fi
"$CLI" check "$T/user/mine" >/dev/null || fail "check refused a good theme"

cp -r "$ROOT/shell/themes/template" "$T/template"
res="$("$ROOT/tools/make-theme.sh" "$T/template")"
[ "$res" = "ok template" ] || fail "make-theme said '$res'"
[ -s "$T/template/ground.frag.qsb" ] || fail "no ground.frag.qsb"
echo ok
