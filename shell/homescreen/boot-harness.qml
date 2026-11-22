// Tries the boot sequence without Plasma: qml boot-harness.qml -- <dir for screenshots>
import QtQuick
import QtQuick.Window
import "org.kde.bigscreen.homescreen/contents/ui/boot"
Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#2a2a2a"
    readonly property string shots: { const a = Qt.application.arguments, i = a.indexOf("--"); return i >= 0 && a[i + 1] ? a[i + 1] : "shots"; }
    BootSequence { id: boot; soundEnabled: false; onFinished: console.warn("FINISHED") }
    Component.onCompleted: boot.start()
    property var times: [300, 1200, 2200, 3200, 4600]
    property int n: 0
    Timer { interval: 100; running: true; repeat: true; property int t: 0
        onTriggered: { t += 100; if (w.n < w.times.length && t >= w.times[w.n]) { const k = w.n++; w.contentItem.grabToImage(r => r.saveToFile(w.shots + "/" + k + "-" + w.times[k] + ".png")); } if (t > 5200) Qt.quit(); } }
}
