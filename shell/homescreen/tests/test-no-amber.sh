#!/bin/bash
# The console's amber comes from the theme (ConsoleTheme.accent) everywhere
# outside ui/theme/ (console themes plan, Task 11)
cd "$(dirname "$0")/../org.kde.bigscreen.homescreen/contents" || exit 1
left="$(grep -rn "PlaypexTheme.amber" ui | grep -v "^ui/theme/")"
if [ -n "$left" ]; then echo "FAIL: PlaypexTheme.amber outside ui/theme/:"; echo "$left"; exit 1; fi
echo ok
