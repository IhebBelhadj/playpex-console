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
touch "$T/user/mine/preview.png"
out2="$(PLAYPEX_THEMES_SYSTEM="$T/system" PLAYPEX_THEMES_USER="$T/user" "$CLI" list "$T/builtin")"
python3 -c 'import json,sys; r=json.loads(sys.argv[1]); m=[t for t in r["themes"] if t["manifest"]["id"]=="mine"][0]; assert m["manifest"]["preview"]=="preview.png", m' "$out2" || fail "preview"
# remove: only the user's
if PLAYPEX_THEMES_USER="$T/user" "$CLI" remove classic >/dev/null; then fail "removed a built-in theme"; fi
[ -d "$T/builtin/classic" ] || fail "built-in folder gone"
PLAYPEX_THEMES_USER="$T/user" "$CLI" remove mine >/dev/null || fail "remove mine"
[ ! -d "$T/user/mine" ] || fail "mine still there"
mk "$T/user/mine" '{"version":1,"id":"mine","name":"Mine"}'
if "$CLI" check "$T/user/broken" >/dev/null 2>&1; then fail "check passed a broken theme"; fi
"$CLI" check "$T/user/mine" >/dev/null || fail "check refused a good theme"

cp -r "$ROOT/shell/themes/template" "$T/template"
res="$("$ROOT/tools/make-theme.sh" "$T/template")"
[ "$res" = "ok template" ] || fail "make-theme said '$res'"
[ -s "$T/template/ground.frag.qsb" ] || fail "no ground.frag.qsb"
res="$(cd "$T" && "$ROOT/tools/make-theme.sh" --pack "$T/template")"
[ "$res" = "ok template (template.playpex-theme)" ] && [ -s "$T/template.playpex-theme" ] || fail "make-theme --pack said '$res'"

# ── one-file themes (Task 14) ──
U2="$T/u2"; mkdir -p "$U2"
I() { PLAYPEX_THEMES_SYSTEM="$T/system" PLAYPEX_THEMES_USER="$U2" "$CLI" "$@"; }
"$CLI" pack "$T/template" "$T/template.playpex-theme" >/dev/null || fail "pack"
r="$(I install "$T/template.playpex-theme")"
python3 -c 'import json,sys; r=json.loads(sys.argv[1]); assert r["ok"] and r["id"]=="template", r' "$r" || fail "install: $r"
[ -f "$U2/template/theme.json" ] && [ -f "$U2/template/ground.frag.qsb" ] || fail "installed files"
I list "$T/builtin" | python3 -c 'import json,sys; r=json.load(sys.stdin); t=[x for x in r["themes"] if x["manifest"]["id"]=="template"]; assert t and t[0]["origin"]=="user", r' || fail "listed as the user's"
# reinstalling replaces it
echo stale > "$U2/template/stale.txt"
I install "$T/template.playpex-theme" | grep -q '"ok": true' || fail "reinstall"
[ ! -e "$U2/template/stale.txt" ] || fail "reinstall kept the old folder"

bad() {  # bad <name> <python that writes zip at sys.argv[1]>
    python3 - "$T/$1.playpex-theme" "$T/template" <<PY
import sys, zipfile, os
z = zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED)
t = sys.argv[2]
def good():
    for f in os.listdir(t): z.write(os.path.join(t, f), f)
$2
z.close()
PY
    r="$(I install "$T/$1.playpex-theme" || true)"
    python3 -c 'import json,sys; r=json.loads(sys.argv[1]); assert r["ok"] is False and r["reason"], r' "$r" || fail "$1 not refused: $r"
}
bad slip 'good(); z.writestr("../evil", "x")'
[ ! -e "$T/evil" ] && [ ! -e "$U2/evil" ] || fail "zip-slip wrote outside"
bad abs 'good(); z.writestr("/tmp/evil-abs", "x")'
bad link 'good()
i = zipfile.ZipInfo("icons/games.svg"); i.external_attr = (0o120777 << 16); z.writestr(i, "/etc/passwd")'
bad big 'good()
with z.open("big.bin", "w", force_zip64=True) as f:
    chunk = bytes(1 << 20)
    for _ in range(201): f.write(chunk)'
bad nojson 'z.writestr("ground.frag.qsb", "x")'
bad invalid 'z.writestr("theme.json", "{\"version\": 1, \"id\": \"../x\"}")'
# a damaged file: refused with a reason, not a crash
python3 - "$T/template.playpex-theme" "$T/corrupt.playpex-theme" <<'PY'
import sys
b = bytearray(open(sys.argv[1], "rb").read())
i = b.find(b"theme.json") + len("theme.json") + 8   # inside the first member's data
b[i] ^= 0xFF; b[i + 1] ^= 0xFF
open(sys.argv[2], "wb").write(bytes(b))
PY
r="$(I install "$T/corrupt.playpex-theme" || true)"
python3 -c 'import json,sys; r=json.loads(sys.argv[1]); assert r["ok"] is False, r' "$r" || fail "a damaged file: $r"
# a work folder left by a crash isn't a theme
mkdir -p "$U2/.install-crash/theme"
I list "$T/builtin" | python3 -c 'import json,sys; r=json.load(sys.stdin); assert not any(".install-" in i["dir"] for i in r["invalid"]), r["invalid"]' || fail "listed a work folder"
rm -rf "$U2/.install-crash"
# one top folder is fine
python3 - "$T/nested.playpex-theme" "$T/template" <<'PY'
import sys, zipfile, os
z = zipfile.ZipFile(sys.argv[1], "w")
for f in os.listdir(sys.argv[2]): z.write(os.path.join(sys.argv[2], f), "template/" + f)
z.close()
PY
I install "$T/nested.playpex-theme" | grep -q '"ok": true' || fail "a zip with one top folder"
[ -z "$(ls -A "$U2" | grep '^\.install-')" ] || fail "an install left its work folder"
[ "$(ls "$U2")" = "template" ] || fail "only the template installed: $(ls "$U2")"

# ── review fixes: one bad theme never empties the list ──
U3="$T/u3"; mkdir -p "$U3"
mk "$U3/good" '{"version":1,"id":"good","name":"Good"}'
mk "$U3/colorslist" '{"version":1,"id":"colorslist","colors":[1]}'
mk "$U3/soundsstr" '{"version":1,"id":"soundsstr","sounds":"x"}'
mk "$U3/uniformslist" '{"version":1,"id":"uniformslist","ground":{"shader":"g.qsb","uniforms":[1]}}'; touch "$U3/uniformslist/g.qsb"
mk "$U3/nan" '{"version":1,"id":"nan","ground":{"shader":"g.qsb","speed":NaN}}'; touch "$U3/nan/g.qsb"
mk "$U3/inf" '{"version":1,"id":"inf","ground":{"shader":"g.qsb","uniforms":{"a":Infinity}}}'; touch "$U3/inf/g.qsb"
mk "$U3/itemname" '{"version":1,"id":"itemname","ground":{"shader":"g.qsb","uniforms":{"scale":0.5}}}'; touch "$U3/itemname/g.qsb"
mk "$U3/classic" '{"version":1,"id":"classic","name":"Fake classic"}'
mk "$U3/locked" '{"version":1,"id":"locked"}'; chmod 000 "$U3/locked/theme.json"
out3="$(PLAYPEX_THEMES_SYSTEM="$T/system" PLAYPEX_THEMES_USER="$U3" "$CLI" list "$T/builtin")" || fail "list died on a bad theme"
chmod 644 "$U3/locked/theme.json"
python3 - "$out3" <<'PY' || fail "bad themes"
import json, sys
r = json.loads(sys.argv[1], parse_constant=lambda c: (_ for _ in ()).throw(ValueError(c)))
ids = [t["manifest"]["id"] for t in r["themes"]]
assert "good" in ids, ids
bad = sorted(i["dir"].rstrip("/").rsplit("/", 1)[1] for i in r["invalid"])
for b in ["classic", "colorslist", "inf", "itemname", "locked", "nan", "soundsstr", "uniformslist"]:
    assert b in bad, (b, bad)
classic = [t for t in r["themes"] if t["manifest"]["id"] == "classic"][0]
assert classic["origin"] == "builtin", classic
PY
# a package can't install NaN or take the fallback's id
python3 - "$T/nanpkg.playpex-theme" "$T/classicpkg.playpex-theme" <<'PY'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1], "w"); z.writestr("theme.json", '{"version":1,"id":"nanpkg","ground":{"shader":"g.qsb","speed":NaN}}'); z.writestr("g.qsb", "x"); z.close()
z = zipfile.ZipFile(sys.argv[2], "w"); z.writestr("theme.json", '{"version":1,"id":"classic","name":"Fake"}'); z.close()
PY
for p in nanpkg classicpkg; do
    r="$(PLAYPEX_THEMES_USER="$U3" "$CLI" install "$T/$p.playpex-theme" || true)"
    python3 -c 'import json,sys; r=json.loads(sys.argv[1]); assert r["ok"] is False, r' "$r" || fail "$p installed: $r"
done
echo ok
