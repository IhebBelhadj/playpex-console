// Tries Watch without Plasma, against the Playpex server on this machine
// (reads only: rows, titles, seasons, search; nothing is changed), as the
// profile signed in on the console:
//
//   /usr/lib/qt6/bin/qml shell/homescreen/watch-harness.qml -- <dir for screenshots> [server URL]
//
// Walks through: the Watch tab (the spotlight), its next page, the rows, the
// Movies and Shows sections, a title's page from the spotlight, Search ("dune").

import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
import "org.kde.bigscreen.homescreen/contents/ui/watch" as Watch
import "org.kde.bigscreen.homescreen/contents/ui/playpex"
import "org.kde.bigscreen.homescreen/contents/ui/theme"

Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#141414"
    readonly property string pkg: Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/")
    readonly property var args: {
        const a = Qt.application.arguments, i = a.indexOf("--");
        return i >= 0 ? a.slice(i + 1) : [];
    }
    readonly property string shots: args[0] || "shots"

    Component.onCompleted: {
        PlaypexTheme.screenWidth = 1920;
        PlaypexClient.baseUrl = args[1] || "http://127.0.0.1:28470";
        PlaypexClient.eventsEnabled = false;
        PlaypexClient.connect();
    }

    function art(d) { return { card: w.pkg + "art/" + d + "/card.jpg", poster: w.pkg + "art/" + d + "/poster.jpg", backdrop: w.pkg + "art/" + d + "/backdrop.jpg", logo: w.pkg + "art/" + d + "/logo.png" }; }
    readonly property var watchApps: [
        Object.assign({ id: "playpex-tv.desktop", name: "Media Manager", icon: "playpex-tv", comment: "Films and shows from your Playpex server", category: "apps", running: false, favourite: true }, art("playpex-tv"))
    ]

    Rectangle { anchors.fill: parent; color: "#141414" }
    Ps.PsHome {
        id: home
        anchors.fill: parent
        soundsEnabled: false
        category: "watch"
        profileName: PlaypexClient.profile ? PlaypexClient.profile.name : ""
        profileAvatar: PlaypexClient.profile ? PlaypexClient.profile.avatar : ""
        rows: ({ games: [], watch: [], apps: w.watchApps })
        library: w.watchApps
        onTitleRequested: (t) => sheet.open(t)
        onWatchSearchRequested: search.open()
        onLaunchRequested: (id) => console.warn("LAUNCH", id)
    }
    Watch.WatchSearch {
        id: search
        anchors.fill: parent
        soundsEnabled: false
        onTitleRequested: (t) => sheet.open(t)
        onDone: home.forceActiveFocus()
    }
    Watch.TitleSheet {
        id: sheet
        anchors.fill: parent
        soundsEnabled: false
        onPlaypexRequested: (link) => console.warn("PLAYPEX", link)
        onDone: search.active ? search.forceActiveFocus() : home.forceActiveFocus()
    }

    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { w.contentItem.grabToImage(r => { r.saveToFile(w.shots + "/" + name + ".png"); next(); }); }
    property var steps: [
        () => { home.forceActiveFocus(); home.focusMain(); t.interval = 5000; },
        () => shot("1-watch", go),
        () => { t.interval = 1200; key(Qt.Key_Right); },
        () => shot("2-spotlight-next", go),
        () => key(Qt.Key_Down),
        () => shot("3-rows", go),
        () => { key(Qt.Key_Down); key(Qt.Key_Right); },
        () => shot("4-rows-next", go),
        () => { key(Qt.Key_Escape); },
        () => { key(Qt.Key_Up); },
        () => { t.interval = 2500; key(Qt.Key_Right); },
        () => shot("5-movies", go),
        () => { key(Qt.Key_Right); },
        () => shot("6-shows", go),
        () => { key(Qt.Key_Left); key(Qt.Key_Left); },
        () => { t.interval = 1200; key(Qt.Key_Down); },
        () => { key(Qt.Key_Return); t.interval = 4000; },
        () => shot("7-title", go),
        () => { t.interval = 1200; key(Qt.Key_Escape); },
        () => { search.open(); search.query = "dune"; t.interval = 4000; },
        () => shot("8-search", go),
        () => { console.warn("rows:", PlaypexClient.watchRows.map(r => r.title + " (" + (r.items || []).length + ")").join(" | ")); Qt.quit(); }
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 1500; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }

    Ps.HintBar {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        z: 50
        hints: sheet.active ? sheet.hints : search.active ? search.hints : home.hints
    }
}
