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
    Component { id: freeWorldComponent; World { width: 640; height: 360 } }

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
    
        function test_pulse_decays() {
            const w = createTemporaryObject(worldComponent, stage);
            w.pulseAt(Qt.point(0.3, 0.4), 1);
            compare(w.pulse, 1);
            compare(w.pulseOrigin, Qt.point(0.3, 0.4));
            wait(300);
            verify(w.pulse < 0.5, "pulse " + w.pulse);
            tryVerify(() => w.pulse === 0, 500, "0 by 700 ms");
        }

        function test_launch_pulse() {
            const w = createTemporaryObject(worldComponent, stage);
            w.pulseAt(Qt.point(0.3, 0.4), 2);
            compare(w.pulse, 2);
            tryVerify(() => w.pulse === 0, 1000, "0 by 1000 ms");
        }

        function test_focus_eases() {
            const w = createTemporaryObject(worldComponent, stage);
            w.focusRect = Qt.rect(0.1, 0.1, 0.1, 0.1);
            wait(400);
            w.focusRect = Qt.rect(0.7, 0.1, 0.1, 0.1);
            verify(w.effect.focusRect.x < 0.2, "not there at once");
            tryVerify(() => Math.abs(w.effect.focusRect.x - 0.7) < 0.01, 350, "there within 350 ms");
        }

        function test_tab_eases() {
            const w = createTemporaryObject(worldComponent, stage);
            w.tab = 2;
            verify(w.effect.tab < 0.5);
            tryVerify(() => Math.abs(w.effect.tab - 2) < 0.01, 700);
        }

        function test_reflection_scales_with_window() {
            const w = createTemporaryObject(freeWorldComponent, stage, { uiSource: stage, uiRect: Qt.rect(0, 0, 1, 0.5) });
            compare(w.uiTexture.textureSize, Qt.size(Math.round(stage.width / 4), Math.round(stage.height * 0.5 / 4)));
            w.width = 3840; w.height = 2160;
            compare(w.uiTexture.textureSize, Qt.size(960, 270));
        }

        function test_reduced_motion_no_ripple() {
            PlaypexTheme.reduceMotion = true;
            const w = createTemporaryObject(worldComponent, stage);
            w.pulseAt(Qt.point(0.3, 0.4), 1);
            compare(w.pulse, 0);
        }
    }
}
