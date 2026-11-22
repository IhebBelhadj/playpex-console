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
        onReady: if (startMedia && !requestJson) open(startMedia, startAt)
    }

    // what the web UI sees (QWebChannel id "player"; MpvVideo in
    // apps/tv/src/app/player-page/mpv.ts)
    QtObject {
        id: bridge
        WebChannel.id: "player"
        // Playpex TV's UI scale and screen frame (host-player.ts applies them)
        property string display: displayJson
        property real position: mpv.position
        property real duration: mpv.duration
        property bool paused: mpv.paused
        property bool buffering: mpv.buffering
        property bool ended: mpv.ended
        property real cacheAhead: mpv.cacheAhead
        property int videoWidth: mpv.videoWidth
        property int videoHeight: mpv.videoHeight
        property int droppedFrames: mpv.droppedFrames
        property string hwdec: mpv.hwdec
        property string request: requestJson
        property string profileId: startProfileId
        // loaded, ended, error, restart (a seek done)
        signal event(string name, string detail)
        function load(url, start) { mpv.open(url, start); }
        function play() { mpv.setPaused(false); }
        function pause() { mpv.setPaused(true); }
        function togglePause() { mpv.togglePause(); }
        function seek(seconds) { mpv.seekTo(seconds); }
        function setSpeed(rate) { mpv.setSpeed(rate); }
        function setVolume(volume, muted) { mpv.setVolume(volume, muted); }
        function setSubtitle(url) { mpv.setSubtitle(url); }
        function setSubtitleDelay(seconds) { mpv.setSubtitleDelay(seconds); }
        function setSubtitleScale(scale) { mpv.setSubtitleScale(scale); }
        function selectAudio(id) { mpv.selectAudio(id); }
        function addAudio(url) { mpv.addAudio(url); }
        function close() { Qt.quit(); }
    }
    Connections {
        target: mpv
        function onFileLoaded() { bridge.event("loaded", ""); }
        function onFileEnded(reason) { bridge.event(reason === "error" ? "error" : reason === "eof" ? "ended" : "stopped", reason); }
        function onRestarted() { bridge.event("restart", ""); }
    }
    WebChannel { id: channel; registeredObjects: [bridge] }

    WebEngineView {
        id: ui
        anchors.fill: parent
        visible: uiUrl !== ""
        backgroundColor: "transparent"
        webChannel: channel
        focus: true
        // as wide in CSS pixels as Playpex TV's window: the same sizes, whatever
        // each window's pixel density (Playpex TV may run under XWayland at 1×,
        // this window at the screen's scale)
        zoomFactor: {
            let d = {};
            try { d = JSON.parse(displayJson || "{}"); } catch (e) { }
            return d.width > 0 ? Math.max(0.25, Math.min(5, win.width / d.width)) : 1;
        }
        // QWebChannel's client, in the page before its own scripts
        Component.onCompleted: {
            const script = WebEngine.script();
            script.name = "qwebchannel";
            script.sourceUrl = "qrc:///qtwebchannel/qwebchannel.js";
            script.injectionPoint = WebEngineScript.DocumentCreation;
            script.worldId = WebEngineScript.MainWorld;
            ui.userScripts.insert(script);
            if (uiUrl) ui.url = uiUrl;
            ui.forceActiveFocus();
        }
        onJavaScriptConsoleMessage: (level, message, line, source) => console.log("[ui] " + message)
    }

    // checks without a controller: PLAYPEX_PLAYER_TEST_BACK=<seconds> presses
    // Escape in the page (the controller's B: the page then closes this
    // window); PLAYPEX_PLAYER_TEST_KEY=<key> another key (ArrowUp shows the controls)
    Timer {
        running: testBack > 0
        interval: testBack * 1000
        onTriggered: {
            const key = testKey || "Escape";
            ui.runJavaScript("document.activeElement.dispatchEvent(new KeyboardEvent('keydown', { key: '" + key + "', code: '" + key
                + "', keyCode: " + ({ Escape: 27, ArrowUp: 38, ArrowDown: 40, Enter: 13 }[key] || 0) + ", bubbles: true }))");
        }
    }

    // the spike: mpv's counters and this process's CPU after N seconds
    Timer {
        running: spikeSeconds > 0
        interval: spikeSeconds * 1000
        onTriggered: {
            console.log("SPIKE " + JSON.stringify(mpv.stats()));
            if (shotFile) {
                mpv.saveWindow(shotFile);
            }
            Qt.quit();
        }
    }
}
