// Tries the on-screen keyboard (keyboard/PsKeyboard.qml) without Plasma:
//
//   /usr/lib/qt6/bin/qml homescreen/keyboard-harness.qml -- <dir for screenshots>
//
// Its kinds (a name, a sentence with suggestions, an address, a password),
// a held letter's accents, the symbols page, caps lock.

import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/keyboard" as Kb

Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "black"
    readonly property string shots: {
        const a = Qt.application.arguments, i = a.indexOf("--");
        return i >= 0 && a[i + 1] ? a[i + 1] : "shots";
    }

    // something behind, as a real screen would have
    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/art/playpex-tv/backdrop.jpg")
        fillMode: Image.PreserveAspectCrop
    }

    // a stand-in app (a browser's search page) for the docked shot
    Rectangle {
        id: app
        visible: false
        anchors.fill: parent
        color: "#202124"
        // a page under the keyboard: a picture and lines of text, to judge the glass
        Image {
            anchors.fill: parent
            source: Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/art/playpex-tv/backdrop.jpg")
            fillMode: Image.PreserveAspectCrop
        }
        Column {
            x: parent.width * 0.25; y: parent.height * 0.62; spacing: 18
            Repeater { model: 6; Rectangle { width: 900 - index * 90; height: 22; radius: 4; color: "#e8eaed"; opacity: 0.85 } }
        }
        Rectangle {
            x: parent.width * 0.25; y: parent.height * 0.12
            width: parent.width * 0.5; height: 64; radius: 32
            color: "#303134"
            Text { anchors.verticalCenter: parent.verticalCenter; x: 32; text: kb.value || "Search"; color: "#e8eaed"; font.pixelSize: 26 }
        }
    }

    Kb.Suggestions { id: sugg; persist: false; history: ({ "thursday": 2 }) }

    Kb.PsKeyboard {
        id: kb
        anchors.fill: parent
        visible: false
        suggestions: sugg
        gamepadExtras: true
        onDone: (value) => console.warn("DONE", value)
        onCancelled: console.warn("CANCELLED")
    }

    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function typeKeys(ids) { ids.forEach(id => { kb.focusKey(id); key(Qt.Key_Return); }); }
    function shot(name, next) {
        const ok = w.contentItem.grabToImage(r => { if (!r.saveToFile(w.shots + "/" + name + ".png")) console.warn("not saved", w.shots, name); next(); });
        if (!ok) { console.warn("grab refused", name); next(); }
    }
    function open(props) {
        kb.visible = false;
        for (const p in props) kb[p] = props[p];
        kb.visible = true;
        kb.forceActiveFocus();
    }
    property int step: 0
    property var steps: [
        () => open({ title: "Profile name", kind: "name", value: "", password: false, doneLabel: "Save" }),
        () => typeKeys(["a", "n", "n", "a"]),
        () => kb.focusKey("g"),
        () => shot("1-name", go),
        () => open({ title: "Search", kind: "search", value: "", doneLabel: "Search", placeholder: "Films, shows, people" }),
        () => shot("2-empty-placeholder", go),
        () => typeKeys(["t", "h"]),
        () => shot("3-suggestions", go),
        () => kb.focusSuggestions(),
        () => shot("4-suggestion-focused", go),
        () => key(Qt.Key_Down),
        () => kb.focusKey("e"),
        () => ev.keyPress(Qt.Key_Return, Qt.NoModifier, -1),
        () => {},
        () => shot("5-accents", go),
        () => key(Qt.Key_Escape),
        () => open({ title: "Magnet or address", kind: "address", value: "", doneLabel: "Add" }),
        () => typeKeys(["m", "e"]),
        () => kb.togglePage(),
        () => shot("6-address-symbols", go),
        () => open({ title: "Wi-Fi password", kind: "password", value: "", doneLabel: "Connect" }),
        () => { key(Qt.Key_Back); key(Qt.Key_Back); },
        () => typeKeys(["p", "a", "s", "s"]),
        () => kb.focusKey("show"),
        () => shot("7-password-caps", go),
        () => { app.visible = true; open({ title: "", kind: "search", docked: true, password: false, value: "", doneLabel: "Done" }); },
        () => typeKeys(["p", "l", "a", "y"]),
        () => shot("8-docked", go),
        () => Qt.quit()
    ]
    function go() { t.restart(); }
    Timer { id: t; interval: 500; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
