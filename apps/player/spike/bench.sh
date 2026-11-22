#!/bin/sh
# The P3 spike on the real screen: plays a file 15 s three ways and prints
# mpv's counters (dropped frames, late frames, the decoder in use) and the
# CPU each took. Run it in the TV's session (or any desktop session):
#
#   apps/player/spike/bench.sh <video file>      (needs apps/player built:
#                                                 cmake -B apps/player/build apps/player && make -C apps/player/build)
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
PLAYER="$HERE/../build/playpex-player"
FILE="$1"
STATS="$(mktemp --suffix=.lua)"
cat > "$STATS" <<'LUA'
mp.add_timeout(14, function()
  local t = {}
  for _, k in ipairs({"frame-drop-count", "decoder-frame-drop-count", "vo-delayed-frame-count", "hwdec-current", "display-fps"}) do
    t[#t + 1] = k .. "=" .. tostring(mp.get_property(k))
  end
  io.stderr:write("SPIKE " .. table.concat(t, " ") .. "\n")
end)
LUA
for gpu in default nvidia; do
  W=""; [ "$gpu" = nvidia ] && W=prime-run
  echo "== $gpu: mpv's own window"
  /usr/bin/time -f "cpu %U s user, %S s system" $W mpv --no-config --fs --vo=gpu-next --hwdec=auto-safe --length=15 --really-quiet --script="$STATS" "$FILE" 2>&1 | grep -E "SPIKE|cpu"
  echo "== $gpu: playpex-player, video only"
  QT_FORCE_STDERR_LOGGING=1 /usr/bin/time -f "cpu %U s user, %S s system" $W "$PLAYER" --spike 15 "$FILE" 2>&1 | grep -E "SPIKE|cpu"
  echo "== $gpu: playpex-player with the player UI on top"
  QT_FORCE_STDERR_LOGGING=1 /usr/bin/time -f "cpu %U s user, %S s system" $W "$PLAYER" --spike 15 --ui "file://$HERE/overlay.html" "$FILE" 2>&1 | grep -E "SPIKE|cpu"
done
rm -f "$STATS"
