// Tries Settings without Plasma, against tools/fake-server.py:
//
//   tools/fake-server.py &
//   /usr/lib/qt6/bin/qml shell/homescreen/settings-harness.qml -- <dir for screenshots>
//
// Walks down the rail: Network (this machine's real Wi-Fi, read only),
// Library, Playpex player's tabs, Downloads (a number changed), Playpex
// server (General, Network), Display and sound (a stand-in for the sound),
// Bluetooth (this machine's, read only), the password keys.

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
    // stands in for HomeScreen's quickSys
    QtObject {
        id: fakeSystem
        property bool hasOutput: true
        property var sink: ({ volume: 40632, muted: false })
        property var outputs: [{ id: "hdmi", name: "TV speakers (HDMI)", current: true }, { id: "bt", name: "Headphones", current: false }]
        property real brightness: 0.7
        function setVolume(v) { sink = { volume: Math.round(v * 65536), muted: false }; }
        function setOutput(id) { outputs = outputs.map(o => ({ id: o.id, name: o.name, current: o.id === id })); }
        function setBrightness(v) { brightness = v; }
    }
    SettingsScreen {
        id: screen
        anchors.fill: parent
        soundsEnabled: false
        onDone: console.warn("CLOSED")
        onProfilesRequested: console.warn("PROFILES")
        onSystemSettingsRequested: (kcm) => console.warn("SYSTEM SETTINGS", kcm)
        system: fakeSystem
    }
    Ps.HintBar {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        hints: screen.hints
    }
    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { w.contentItem.grabToImage(r => { r.saveToFile(w.shots + "/" + name + ".png"); next(); }); }
    // one Back per step: the screen takes one Back in 300 ms
    function esc() { key(Qt.Key_Escape); }
    function keys(k, n) { for (let i = 0; i < n; i++) key(k); }
    property var steps: [
        () => { PlaypexClient.profile = PlaypexClient.profiles[0] || null; screen.open(); },
        () => { t.interval = 2500; },
        () => shot("1-rail-network", go),
        () => { t.interval = 900; keys(Qt.Key_Down, 3); },
        () => shot("2-library", go),
        () => key(Qt.Key_Right),
        () => shot("3-library-rows", go),
        () => esc(),
        () => { key(Qt.Key_Down); key(Qt.Key_Right); key(Qt.Key_Up); key(Qt.Key_Right); },
        () => shot("4-player-languages-tab", go),
        () => esc(),
        () => { keys(Qt.Key_Down, 2); key(Qt.Key_Right); key(Qt.Key_Down); key(Qt.Key_Right); },
        () => shot("5-downloads", go),
        () => { keys(Qt.Key_Up, 3); keys(Qt.Key_Right, 2); },
        () => shot("6-downloads-sharing-back", go),
        () => esc(),
        () => { key(Qt.Key_Down); key(Qt.Key_Right); },
        () => shot("7-server-general", go),
        () => { key(Qt.Key_Up); key(Qt.Key_Right); key(Qt.Key_Down); },
        () => shot("8-server-network", go),
        () => esc(),
        () => { keys(Qt.Key_Up, 5); key(Qt.Key_Right); key(Qt.Key_Right); },
        () => shot("9-sound", go),
        () => esc(),
        () => { key(Qt.Key_Up); t.interval = 1500; },
        () => shot("10-bluetooth", go),
        () => { t.interval = 900; keys(Qt.Key_Down, 8); },
        () => shot("11-rail-bottom", go),
        () => { screen.askText({ title: "Password for Home 5G", password: true }, v => console.warn("PASSWORD", v.length)); },
        () => { key(Qt.Key_Return); key(Qt.Key_Right); key(Qt.Key_Return); },
        () => shot("12-password", go),
        () => Qt.quit()
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 600; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
