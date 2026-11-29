#!/bin/bash
# The shell's QML tests (qmltestrunner, headless): tests/tst_*.qml
HERE="$(cd "$(dirname "$0")" && pwd)"
QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}" exec /usr/lib/qt6/bin/qmltestrunner \
    -input "$HERE" -import "$HERE/../org.kde.bigscreen.homescreen/contents/ui" "$@"
