// Tries Files without Plasma: browsing the home folder, a folder opened, the
// options, the places, then choosing a picture (pickFile with filters).
//
//   /usr/lib/qt6/bin/qml shell/homescreen/files-harness.qml -- <dir for screenshots>
import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/files"
import "org.kde.bigscreen.homescreen/contents/ui/theme"
Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "black"
    readonly property string shots: {
        const a = Qt.application.arguments, i = a.indexOf("--");
        return i >= 0 && a[i + 1] ? a[i + 1] : "shots";
    }
    Component.onCompleted: PlaypexTheme.screenWidth = 1920
    FileExplorer { id: files; anchors.fill: parent; soundsEnabled: false; onDone: console.warn("DONE") }
    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { files.grabToImage(r => { r.saveToFile(w.shots + "/" + name + ".png"); next(); }); }
    property var steps: [
        () => files.browse(),
        () => shot("1-home", go),
        () => { key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Return); },
        () => shot("2-folder", go),
        () => key(Qt.Key_Menu),
        () => shot("3-options", go),
        () => { key(Qt.Key_Escape); key(Qt.Key_Escape); key(Qt.Key_Left); key(Qt.Key_Down); key(Qt.Key_Down); },
        () => shot("4-places", go),
        () => { key(Qt.Key_Escape); key(Qt.Key_Escape); },
        () => files.pickFile({ title: "Choose a picture", filters: ["*.png", "*.jpg", "*.jpeg", "*.webp"], folder: Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/art/playpex-game-rdr2").toString() }, p => console.warn("PICKED", p)),
        () => key(Qt.Key_Down),
        () => shot("5-pick-picture", go),
        () => key(Qt.Key_Return),
        () => Qt.quit()
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 900; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
