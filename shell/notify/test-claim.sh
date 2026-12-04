#!/bin/bash
# shell/notify/claim-notifications.sh, on a scratch home: the TV user's
# notifications go to the console's home, never to another daemon
HERE="$(cd "$(dirname "$0")" && pwd)"
H="$(mktemp -d)"; trap 'rm -rf "$H"' EXIT
"$HERE/claim-notifications.sh" "$H" || { echo "FAIL: it didn't run"; exit 1; }
f="$H/.local/share/dbus-1/services/org.freedesktop.Notifications.service"
grep -qx "Name=org.freedesktop.Notifications" "$f" 2>/dev/null || { echo "FAIL: no user D-Bus service for the name"; exit 1; }
grep -qx "Exec=/usr/bin/plasma_waitforname org.freedesktop.Notifications" "$f" || { echo "FAIL: the name doesn't wait for Plasma"; exit 1; }
for unit in swaync dunst mako; do
    [ "$(readlink "$H/.config/systemd/user/$unit.service")" = /dev/null ] || { echo "FAIL: $unit isn't masked"; exit 1; }
done
"$HERE/claim-notifications.sh" "$H" || { echo "FAIL: a second run failed"; exit 1; }
echo ok
