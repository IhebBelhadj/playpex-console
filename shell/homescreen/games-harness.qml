// Tries Add a game without Plasma, in a home of its own ($HOME: run it with
// HOME=<a scratch folder> holding Games/<Game>/<game>.exe): the program chosen,
// the name and the Steam match found, the matches, the compatibility layers,
// then Add to Games (playpex-games from shell/games/), and its Edit form.
//
//   HOME=<scratch> /usr/lib/qt6/bin/qml shell/homescreen/games-harness.qml -- <dir for screenshots> <program>
import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/games"
import "org.kde.bigscreen.homescreen/contents/ui/files"
import "org.kde.bigscreen.homescreen/contents/ui/theme"
Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "black"
    readonly property var args: { const a = Qt.application.arguments, i = a.indexOf("--"); return a.slice(i + 1); }
    readonly property string shots: args[0] || "shots"
    Component.onCompleted: PlaypexTheme.screenWidth = 1920
    AddGame {
        id: add
        anchors.fill: parent
        soundsEnabled: false
        files: files
        helperProgram: Qt.resolvedUrl("../games/playpex-games").toString().replace("file://", "")
        onSaved: (id) => console.warn("SAVED", id)
        onDone: console.warn("DONE")
    }
    FileExplorer { id: files; anchors.fill: parent; soundsEnabled: false }
    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { w.contentItem.grabToImage(r => { r.saveToFile(w.shots + "/" + name + ".png"); next(); }); }
    property var steps: [
        () => add.start(),
        () => shot("0-pick-program", go),
        () => { files.finish(w.args[1]); t.interval = 5000; },
        () => shot("1-form", go),
        () => { t.interval = 2500; for (let i = 0; i < 6; ++i) key(Qt.Key_Down); key(Qt.Key_Return); },
        () => shot("1b-cover-gallery", go),
        () => { t.interval = 1200; key(Qt.Key_Right); key(Qt.Key_Right); key(Qt.Key_Return); console.warn("COVER", add.art.poster); },
        () => shot("1c-cover-chosen", go),
        () => { for (let i = 0; i < 6; ++i) key(Qt.Key_Up); key(Qt.Key_Down); key(Qt.Key_Return); },
        () => shot("2-matches", go),
        () => { key(Qt.Key_Escape); key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Return); },
        () => shot("3-run-with", go),
        () => { key(Qt.Key_Escape); console.warn("after Escape: index", add.index, "focus", w.activeFocusItem); for (let i = 0; i < 6; ++i) key(Qt.Key_Down); console.warn("after Downs: index", add.index, "atButtons", add.atButtons, "focus", w.activeFocusItem); },
        () => shot("4-add-button", go),
        () => { key(Qt.Key_Return); t.interval = 6000; },
        () => shot("5-after", go),
        () => { t.interval = 3000; add.edit("hollow-knight"); },
        () => { console.warn("EDIT", add.name, add.compat, add.appid, add.slug); },
        () => shot("6-edit", go),
        // Edit's buttons (six rows down, no pictures there): "Change how it looks"
        () => { t.interval = 3000; for (let i = 0; i < 6; i++) key(Qt.Key_Down); key(Qt.Key_Right); key(Qt.Key_Return); },
        () => { console.warn("EDIT TO LOOK", add.mode, add.name); },
        () => shot("6b-edit-to-look", go),
        () => { t.interval = 5000; add.close(); add.look({ id: "playpex-game-rocket-league.desktop", name: "Rocket League", poster: "", backdrop: "", logo: "" }); },
        () => shot("7-look", go),
        () => { t.interval = 1500; key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Return); },
        () => shot("8-backgrounds", go),
        () => Qt.quit()
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 1500; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
