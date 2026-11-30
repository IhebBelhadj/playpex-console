// Tries the whole start without Plasma, against tools/fake-server.py: the
// boot, "Choose a profile" taking its black hole, two moves, a profile chosen
// (the black hole swallows it and leans to the right edge), the home's world
// coming in under it. Frames every 100 ms into <dir>:
//
//   tools/fake-server.py &
//   QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qml homescreen/start-harness.qml -- <dir>
import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/boot"
import "org.kde.bigscreen.homescreen/contents/ui/profiles"
import "org.kde.bigscreen.homescreen/contents/ui/playpex"
import "org.kde.bigscreen.homescreen/contents/ui/theme"
import "org.kde.bigscreen.homescreen/contents/ui/world" as World
import "harness-theme.js" as HarnessTheme

Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "black"
    readonly property string shots: { const a = Qt.application.arguments, i = a.indexOf("--"); return i >= 0 && a[i + 1] ? a[i + 1] : "shots"; }

    // the home's world, at rest, shown once a profile is chosen
    World.World { id: home; anchors.fill: parent; opacity: 0; Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } } }
    ProfilePicker { id: picker; anchors.fill: parent; soundsEnabled: false; onDone: home.opacity = 1 }
    BootSequence { id: boot; soundEnabled: false; onFinished: picker.open(boot.handoff) }

    Component.onCompleted: {
        HarnessTheme.load(Themes, Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/"), "eclipse");
        PlaypexClient.baseUrl = "http://127.0.0.1:28479";
        PlaypexClient.eventsEnabled = false;
        PlaypexClient.connect();
        boot.start();
    }

    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    property int ms: 0
    property int frame: 0
    Timer {
        interval: 100; running: true; repeat: true
        onTriggered: {
            w.ms += 100;
            if (w.ms === 2800) picker.index = 0;
            if (w.ms === 3200) w.key(Qt.Key_Right);
            if (w.ms === 4000) w.key(Qt.Key_Right);
            if (w.ms === 4900) w.key(Qt.Key_Return);
            const k = w.frame++;
            w.contentItem.grabToImage(r => r.saveToFile(w.shots + "/f" + String(k).padStart(3, "0") + ".png"), Qt.size(640, 360));
            if (w.ms > 9500) Qt.quit();
        }
    }
}
