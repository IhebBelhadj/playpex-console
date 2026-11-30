// Tries the start without Plasma: qml boot-harness.qml -- <dir for screenshots> [t, t, …]
// (QML_XHR_ALLOW_FILE_READ=1 for the theme). It holds each moment `t`
// (seconds into the start) and saves it as <t>.png; with no times, a set
// through the strike, the birth and the swallow.
import QtQuick
import QtQuick.Window
import "org.kde.bigscreen.homescreen/contents/ui/boot"
import "org.kde.bigscreen.homescreen/contents/ui/theme"
import "harness-theme.js" as HarnessTheme
Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#2a2a2a"
    readonly property var args: { const a = Qt.application.arguments, i = a.indexOf("--"); return i >= 0 ? a.slice(i + 1) : []; }
    readonly property string shots: args[0] || "shots"
    readonly property var times: args.length > 1 ? args.slice(1).map(Number) : [0.4, 0.66, 0.8, 1.15, 1.42, 1.55, 1.68, 1.8, 1.95]
    BootSequence { id: boot; soundEnabled: false }
    Component.onCompleted: HarnessTheme.load(Themes, Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/"), "eclipse")
    property int n: 0
    Timer {
        interval: 250; running: true; repeat: true
        onTriggered: {
            if (w.n >= w.times.length) { Qt.quit(); return; }
            const t = w.times[w.n];
            if (boot.t !== t) { boot.t = t; return; }       // one tick to draw it
            w.n++;
            w.contentItem.grabToImage(r => r.saveToFile(w.shots + "/" + t.toFixed(2) + ".png"));
        }
    }
}
