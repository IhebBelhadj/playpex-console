// Tries "Choose a profile" without Plasma, against tools/fake-server.py:
//
//   tools/fake-server.py &
//   QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qml homescreen/profiles-harness.qml -- <dir for screenshots> [eclipse|classic]
//
// Walks through: the profiles, a wrong then a right PIN, Add Profile with
// the keyboard and the icons, going on with a profile.

import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/profiles"
import "org.kde.bigscreen.homescreen/contents/ui/playpex"
import "org.kde.bigscreen.homescreen/contents/ui/theme"
import "harness-theme.js" as HarnessTheme

Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "black"
    readonly property string shots: {
        const a = Qt.application.arguments, i = a.indexOf("--");
        return i >= 0 && a[i + 1] ? a[i + 1] : "shots";
    }

    readonly property string themeId: { const a = Qt.application.arguments, i = a.indexOf("--"); return i >= 0 && a[i + 2] ? a[i + 2] : "eclipse"; }
    Component.onCompleted: {
        HarnessTheme.load(Themes, Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/"), w.themeId);
        PlaypexClient.baseUrl = "http://127.0.0.1:28479";
        PlaypexClient.eventsEnabled = false;
        PlaypexClient.connect();
    }

    ProfilePicker {
        id: picker
        anchors.fill: parent
        soundsEnabled: false
        onDone: (profile) => console.warn("DONE", profile ? profile.name : null)
    }

    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { picker.grabToImage(r => { r.saveToFile(w.shots + "/" + name + ".png"); next(); }); }
    property var steps: [
        () => picker.open(),
        () => { t.interval = 1200; },
        () => shot("1-picker", go),
        () => { t.interval = 600; key(Qt.Key_Right); },
        () => key(Qt.Key_Return),
        () => shot("2-pin", go),
        () => { key(Qt.Key_0); key(Qt.Key_0); key(Qt.Key_0); key(Qt.Key_0); },
        () => shot("3-pin-wrong", go),
        () => { key(Qt.Key_Escape); key(Qt.Key_Right); key(Qt.Key_Right); },
        () => shot("4-add-focused", go),
        () => key(Qt.Key_Return),
        () => shot("5-editor", go),
        () => key(Qt.Key_Return),
        // the keyboard (QWERTY, from q): S, a, m (a name: the first letter in capitals)
        () => { key(Qt.Key_Down); key(Qt.Key_Right); key(Qt.Key_Return); key(Qt.Key_Left); key(Qt.Key_Return);
                key(Qt.Key_Down); for (let i = 0; i < 6; i++) key(Qt.Key_Right); key(Qt.Key_Return); },
        () => shot("6-keyboard", go),
        // up to the row of a, then right to Done (after ')
        () => { key(Qt.Key_Up); for (let i = 0; i < 4; i++) key(Qt.Key_Right); key(Qt.Key_Return); },
        () => { key(Qt.Key_Left); key(Qt.Key_Return); },
        () => shot("7-avatars", go),
        () => { key(Qt.Key_Right); key(Qt.Key_Right); key(Qt.Key_Return); },
        () => shot("8-editor-filled", go),
        () => { key(Qt.Key_Escape); },
        () => { key(Qt.Key_Left); key(Qt.Key_Left); key(Qt.Key_Return); },
        () => { t.interval = 900; },
        () => shot("9-pin-again", go),
        () => { key(Qt.Key_1); key(Qt.Key_2); key(Qt.Key_3); key(Qt.Key_4); },
        () => shot("10-leaving", go),
        () => { console.warn("console profile:", PlaypexClient.profile && PlaypexClient.profile.name); Qt.quit(); }
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 600; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
