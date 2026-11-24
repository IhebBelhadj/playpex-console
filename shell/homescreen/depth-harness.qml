import QtQuick
import QtQuick.Window
import "org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
import "org.kde.bigscreen.homescreen/contents/ui/theme"
// Tries the backdrop in depth without Plasma:
//   XDG_CACHE_HOME=<cache with depth maps> qml depth-harness.qml -- <dir> [flat]
// Shows God of War, then (as if focus moved right) Red Dead, and saves
// frames: <dir>/f-<n>.png every 250 ms for the arrival, then one at the end
// of the 20 s push-in. Logs the time between frames (frameSwapped) up to then.
Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#141414"
    readonly property string pkg: Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/")
    readonly property var args: Qt.application.arguments.slice(Qt.application.arguments.indexOf("--") + 1)
    readonly property string dir: args[0] || "shots"
    readonly property bool flat: args[1] === "flat"

    Ps.PlaypexBackdrop {
        id: art
        width: w.width
        height: Math.round(w.width * 620 / 1920)
        depth: !w.flat
        source: w.pkg + "art/playpex-game-god-of-war/backdrop.jpg"
    }
    Text {
        x: 120; y: 700
        color: "white"; font.pixelSize: 40
        text: w.flat ? "flat" : "in depth"
    }

    property int n: 0
    function shot() {
        const name = w.dir + "/f-" + String(w.n++).padStart(2, "0") + ".png";
        w.contentItem.grabToImage(r => r.saveToFile(name));
    }
    // frame times
    property var times: []
    property double last: 0
    property bool timing: false
    Connections {
        target: w
        function onFrameSwapped() {
            if (!w.timing) return;
            const t = Date.now();
            if (w.last) w.times.push(t - w.last);
            w.last = t;
        }
    }
    property var steps: [
        () => {},                                     // loading
        () => { w.shot(); w.timing = true; },         // God of War at rest
        () => { art.travel = 1; art.source = w.pkg + "art/playpex-game-rdr2/backdrop.jpg"; }
    ]
    property int step: 0
    Timer {
        interval: 1500; running: true; repeat: true
        onTriggered: {
            if (w.step < w.steps.length) { w.steps[w.step++](); return; }
            stop();
            frames.start();
        }
    }
    Timer {
        id: frames
        property int k: 0
        interval: 250; repeat: true
        onTriggered: {
            w.shot();
            if (++k >= 16) {
                stop();
                const ts = w.times.slice().sort((a, b) => a - b);
                const avg = ts.reduce((a, b) => a + b, 0) / Math.max(1, ts.length);
                console.warn("FRAMES", ts.length, "avg", avg.toFixed(2), "p95", ts[Math.floor(ts.length * 0.95)], "max", ts[ts.length - 1]);
                end.start();
            }
        }
    }
    // the end of the push-in (20 s): frozen there, for a before/after
    Timer { id: end; interval: 21000; onTriggered: { w.shot(); Qt.callLater(Qt.quit); } }
}
