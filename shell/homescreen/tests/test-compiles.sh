#!/bin/bash
# Every QML file of the home compiles (a parse error stops the whole console).
# Plasma's own modules aren't installed outside the TV session: those errors
# are let through, anything else fails.
HERE="$(cd "$(dirname "$0")" && pwd)"
UI="$HERE/../org.kde.bigscreen.homescreen/contents/ui"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
files="$(cd "$UI" && find . -name '*.qml' | sed 's|^\./||' | sort)"
{
    echo 'import QtQuick'
    echo 'Item { Component.onCompleted: {'
    for f in $files; do
        echo "    { const c = Qt.createComponent(\"file://$UI/$f\"); if (c.status === Component.Error) console.warn(\"QMLERR $f: \" + c.errorString().replace(/\\n/g, \" \")); }"
    done
    echo '    Qt.quit(); } }'
} > "$T/check.qml"
QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen timeout 120 /usr/lib/qt6/bin/qml "$T/check.qml" > "$T/out" 2>&1
bad="$(grep "QMLERR" "$T/out" | grep -v 'is not installed')"
if [ -n "$bad" ]; then echo "FAIL:"; echo "$bad"; exit 1; fi
echo "ok ($(echo "$files" | wc -l) files)"
