#!/bin/bash
# The TV user's notifications are the console's (the home's ui/notify/ draws
# them): claim-notifications.sh <the TV user's home>
#
# Other desktops on this machine bring their own notification daemons
# (swaync, dunst, mako), each with a D-Bus file for the same name. D-Bus
# starts the first one it reads as soon as anything notifies, and that one
# takes the name before the home's plasmashell can (plasmashell's log:
# "Failed to register Notification service on DBus"). For this user only:
#   - the name is Plasma's: a user D-Bus file (read before /usr/share's)
#     that waits for plasmashell to take it
#   - those daemons' user services are masked
set -e
H="${1:?usage: claim-notifications.sh HOME}"
install -d "$H/.local/share/dbus-1/services" "$H/.config/systemd/user"
printf '%s\n' '[D-BUS Service]' 'Name=org.freedesktop.Notifications' \
    'Exec=/usr/bin/plasma_waitforname org.freedesktop.Notifications' \
    > "$H/.local/share/dbus-1/services/org.freedesktop.Notifications.service"
for unit in swaync dunst mako; do
    ln -sfn /dev/null "$H/.config/systemd/user/$unit.service"
done
