// world/World.qml: the console's live world (console world plan, Task 1).
// Offscreen: its state; the pixels are tests/render/.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/world"
import "../org.kde.bigscreen.homescreen/contents/ui/theme"

Item {
    id: stage
    width: 640
    height: 360

    Component { id: worldComponent; World { anchors.fill: parent } }

    TestCase {
        name: "World"
        when: windowShown

        function cleanup() { PlaypexTheme.reduceMotion = false; }

        function test_no_layer() {
            const w = createTemporaryObject(worldComponent, stage);
            verify(w.effect, "a shader");
            verify(!w.effect.layer.enabled, "drawn at the window's own resolution");
            compare(w.effect.width, w.width);
        }

        function test_time_runs() {
            const w = createTemporaryObject(worldComponent, stage);
            const t0 = w.time;
            wait(300);
            verify(w.time > t0 + 0.2, t0 + " -> " + w.time);
        }

        function test_reduced_motion_stops() {
            PlaypexTheme.reduceMotion = true;
            const w = createTemporaryObject(worldComponent, stage);
            const t0 = w.time;
            wait(300);
            compare(w.time, t0);
            verify(w.sleeping);
        }

        function test_sleeps_when_not_running() {
            const w = createTemporaryObject(worldComponent, stage, { running: false });
            const t0 = w.time;
            wait(300);
            compare(w.time, t0);
            verify(w.sleeping);
        }
    }
}
