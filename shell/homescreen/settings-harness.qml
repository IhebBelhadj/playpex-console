// Tries Settings without Plasma, against tools/fake-server.py:
//
//   tools/fake-server.py &
//   /usr/lib/qt6/bin/qml shell/homescreen/settings-harness.qml -- <dir for screenshots>
//
// Walks through: the plugins, one switched on, a plugin's options (a choice
// changed), Downloads, System.

import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/settings"
import "org.kde.bigscreen.homescreen/contents/ui/playpex"
import "org.kde.bigscreen.homescreen/contents/ui/theme"
import "org.kde.bigscreen.homescreen/contents/ui/ps" as Ps

Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#141414"
    readonly property string shots: {
        const a = Qt.application.arguments, i = a.indexOf("--");
        return i >= 0 && a[i + 1] ? a[i + 1] : "shots";
    }
    Component.onCompleted: {
        PlaypexTheme.screenWidth = 1920;
        PlaypexClient.baseUrl = "http://127.0.0.1:28479";
        PlaypexClient.eventsEnabled = false;
        PlaypexClient.connect();
    }
    SettingsScreen {
        id: screen
        anchors.fill: parent
        soundsEnabled: false
        onDone: console.warn("CLOSED")
        onProfilesRequested: console.warn("PROFILES")
        onSystemSettingsRequested: console.warn("SYSTEM SETTINGS")
    }
    Ps.HintBar {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        hints: screen.hints
    }
    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { w.contentItem.grabToImage(r => { r.saveToFile(w.shots + "/" + name + ".png"); next(); }); }
    property var steps: [
        () => screen.open(),
        () => { t.interval = 1200; },
        () => shot("1-plugins", go),
        () => { t.interval = 800; key(Qt.Key_Right); key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Return); },
        () => shot("2-turned-on", go),
        () => { key(Qt.Key_Up); key(Qt.Key_Up); key(Qt.Key_Menu); },
        () => shot("3-options", go),
        () => { key(Qt.Key_Right); },
        () => shot("4-choice-changed", go),
        () => key(Qt.Key_Escape),
        () => { key(Qt.Key_Escape); },
        () => { key(Qt.Key_Down); },
        () => shot("5-downloads", go),
        () => { key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Down); },
        () => shot("6-system", go),
        () => Qt.quit()
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 600; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
