// Tries Watch without Plasma, against the Playpex server on this machine
// (reads only: rows, titles, seasons, search; nothing is changed), as the
// profile signed in on the console:
//
//   /usr/lib/qt6/bin/qml shell/homescreen/watch-harness.qml -- <dir for screenshots> [server URL]
//
// Walks through: the Watch tab (Media Manager first), Continue watching, the next row, a show's page
// (its seasons, its episodes), Search ("dune"), a film's page.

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
        () => { t.interval = 1500; },
        () => shot("2-continue", go),
        () => key(Qt.Key_Down),
        () => shot("3-next-row", go),
        () => { key(Qt.Key_Up); },
        () => { key(Qt.Key_Return); t.interval = 4000; },
        () => shot("4-show", go),
        () => { t.interval = 900; key(Qt.Key_Right); key(Qt.Key_Return); },
        () => shot("4b-more-menu", go),
        () => { key(Qt.Key_Escape); key(Qt.Key_Left); },
        () => { t.interval = 1500; key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Right); },
        () => { t.interval = 2500; },
        () => shot("5-episodes", go),
        () => { t.interval = 1200; key(Qt.Key_Return); },
        () => { key(Qt.Key_Escape); },
        () => { key(Qt.Key_Escape); },
        () => { search.open(); search.query = "dune"; t.interval = 4000; },
        () => shot("6-search", go),
        () => { t.interval = 1200; for (let i = 0; i < 7; ++i) key(Qt.Key_Down); key(Qt.Key_Right); },
        () => shot("7-results", go),
        () => { key(Qt.Key_Return); t.interval = 4000; },
        () => shot("8-movie", go),
        () => { t.interval = 800; key(Qt.Key_Return); },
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
