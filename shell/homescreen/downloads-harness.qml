// Tries Downloads without Plasma, against tools/fake-server.py:
//
//   tools/fake-server.py &
//   /usr/lib/qt6/bin/qml shell/homescreen/downloads-harness.qml -- <dir for screenshots>
//
// Walks through: the list, a download's options, its details (General,
// Files with one skipped, Peers, Trackers), a filter, a magnet added,
// Remove with its files.

import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/downloads"
import "org.kde.bigscreen.homescreen/contents/ui/playpex"
import "org.kde.bigscreen.homescreen/contents/ui/theme"

Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "black"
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

    Connections {
        target: PlaypexClient
        function onDownloadAdded(d) { console.warn("ADDED", PlaypexClient.downloadTitle(d)); }
        function onDownloadFinished(d) { console.warn("FINISHED", PlaypexClient.downloadTitle(d)); }
    }

    DownloadsScreen {
        id: screen
        anchors.fill: parent
        soundsEnabled: false
        onDone: console.warn("CLOSED")
    }

    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { screen.grabToImage(r => { r.saveToFile(w.shots + "/" + name + ".png"); next(); }); }
    property var steps: [
        () => screen.open(),
        () => { t.interval = 1200; },
        () => shot("1-list", go),
        () => { t.interval = 800; key(Qt.Key_Menu); },
        () => shot("2-options", go),
        () => { key(Qt.Key_Escape); key(Qt.Key_Return); },
        () => shot("3-details", go),
        () => key(Qt.Key_Tab),
        () => shot("4-files", go),
        () => { key(Qt.Key_Down); key(Qt.Key_Down); key(Qt.Key_Return); },
        () => shot("5-file-toggled", go),
        () => key(Qt.Key_Tab),
        () => shot("6-peers", go),
        () => key(Qt.Key_Tab),
        () => shot("7-trackers", go),
        () => { key(Qt.Key_Escape); key(Qt.Key_Left); key(Qt.Key_Down); },
        () => shot("8-filter-downloading", go),
        () => { PlaypexClient.addDownload("magnet:?xt=urn:btih:" + "e".repeat(40) + "&dn=Big+Buck+Bunny+1080p").then(d => PlaypexClient.merge(d)); key(Qt.Key_Up); },
        () => { t.interval = 1500; },
        () => shot("9-added", go),
        () => { t.interval = 800; key(Qt.Key_Right); key(Qt.Key_Menu); },
        () => { for (let i = 0; i < 12; ++i) key(Qt.Key_Down); key(Qt.Key_Return); },
        () => { t.interval = 1500; },
        () => shot("10-removed", go),
        () => { console.warn("downloads:", PlaypexClient.downloads.map(d => d.state + " " + PlaypexClient.downloadTitle(d)).join(" | ")); key(Qt.Key_Escape); key(Qt.Key_Escape); },
        () => Qt.quit()
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 600; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
