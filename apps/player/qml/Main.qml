// One window: the video (MpvItem) and, above it, Playpex's player UI in a
// transparent web view, talking to mpv through the QWebChannel object
// `player` (MpvEngine in the Angular player).

import QtQuick
import QtQuick.Window
import QtWebEngine
import QtWebChannel
import Playpex.Player.Video

Window {
    id: win
    width: 1920
    height: 1080
    visible: true
    visibility: windowed ? Window.Windowed : Window.FullScreen
    color: "#141414"
    title: "Playpex"

    MpvItem {
        id: mpv
        anchors.fill: parent
        onReady: if (startMedia) open(startMedia, startAt)
    }

    // what the web UI sees (QWebChannel id "player")
    QtObject {
        id: bridge
        WebChannel.id: "player"
        property real position: mpv.position
        property real duration: mpv.duration
        property bool paused: mpv.paused
        property string hwdec: mpv.hwdec
        function togglePause() { mpv.togglePause(); }
        function seek(seconds) { mpv.seekTo(seconds); }
        function close() { Qt.quit(); }
    }
    WebChannel { id: channel; registeredObjects: [bridge] }

    WebEngineView {
        id: ui
        anchors.fill: parent
        visible: uiUrl !== ""
        backgroundColor: "transparent"
        url: uiUrl
        webChannel: channel
        focus: true
    }

    // the spike: mpv's counters and this process's CPU after N seconds
    Timer {
        running: spikeSeconds > 0
        interval: spikeSeconds * 1000
        onTriggered: {
            console.log("SPIKE " + JSON.stringify(mpv.stats()));
            if (shotFile) {
                win.contentItem.grabToImage(r => { r.saveToFile(shotFile); Qt.quit(); });
            } else {
                Qt.quit();
            }
        }
    }
}
