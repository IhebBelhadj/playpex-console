// Records the console's world from the real QML, for looking at (console world
// plan, the approval gates):
//
//   QT_QPA_PLATFORM=xcb QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qml \
//       shell/homescreen/tools/record-world.qml -- <frames dir> <world|home|steps|launch> <seconds>
//   ffmpeg -framerate <fps it prints> -i <frames dir>/%04d.png -pix_fmt yuv420p out.mp4
//
// world: the world alone; home: the home on Apps, still; steps: the home
// stepping along Apps and across the tabs (the UI and the world together);
// launch: Chrome (no art) opening from inside the black hole.
import QtQuick
import QtQuick.Window
import "../org.kde.bigscreen.homescreen/contents/ui/world" as World
import "../org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
import "../org.kde.bigscreen.homescreen/contents/ui/theme"
import "../harness-theme.js" as HarnessTheme

Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#141414"
    readonly property var args: { const a = Qt.application.arguments, i = a.indexOf("--"); return a.slice(i + 1); }
    readonly property string out: args[0] || "frames"
    readonly property string mode: args[1] || "world"
    readonly property real seconds: Number(args[2] || 8)
    readonly property string pkg: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/")

    Component.onCompleted: HarnessTheme.load(Themes, w.pkg, "eclipse")

    World.World { anchors.fill: parent; visible: w.mode === "world" }
    Loader {
        anchors.fill: parent
        active: w.mode !== "world"
        sourceComponent: Ps.PsHome {
            id: home
            soundsEnabled: false
            rows: ({ games: [{ id: "x", name: "Red Dead Redemption 2", category: "games",
                               poster: w.pkg + "art/playpex-game-rdr2/poster.jpg", backdrop: w.pkg + "art/playpex-game-rdr2/backdrop.jpg", logo: w.pkg + "art/playpex-game-rdr2/logo.png" }],
                      watch: [],
                      apps: [{ id: "chrome", name: "Chrome", icon: "google-chrome", category: "apps" },
                             { id: "konsole", name: "Konsole", icon: "konsole", category: "apps" },
                             { id: "files", name: "Files", icon: "folder", category: "apps" },
                             { id: "library", name: "Library", icon: "folder", category: "apps" }] })
            Component.onCompleted: setCategory(2)
            // launch: Chrome opens after a moment
            Timer { interval: 300; running: w.mode === "launch" && w.started; onTriggered: home.launch(home.current, null) }
            // steps: one move a second (right along Apps, then the tabs)
            Timer {
                interval: 1000; repeat: true; running: w.mode === "steps" && w.started
                property int n: 0
                onTriggered: {
                    n++;
                    if (n <= 3) home.currentIndex = n;
                    else if (n === 4) home.setCategory(1);
                    else if (n === 5) home.setCategory(0);
                    else if (n === 6) home.setCategory(2);
                    else home.currentIndex = (n % 4);
                }
            }
        }
    }

    // 30 frames a second of the world's own time: the clock is moved a frame
    // at a time (grabbing is slower than real time); the UI's own animations
    // (the steps) run in real time, so they look quicker in the video
    property bool started: false
    property int frame: 0
    Timer { interval: 1500; running: true; onTriggered: { World.WorldClock.manual = true; w.started = true; w.grab(); } }
    function grab() {
        if (w.frame >= w.seconds * 30) {
            console.warn("FPS 30 FRAMES", w.frame);
            Qt.quit();
            return;
        }
        World.WorldClock.time = 12 + w.frame / 30;
        w.contentItem.grabToImage(r => {
            r.saveToFile(w.out + "/" + String(w.frame).padStart(4, "0") + ".png");
            w.frame++;
            w.grab();
        }, Qt.size(1920, 1080));
    }
}
