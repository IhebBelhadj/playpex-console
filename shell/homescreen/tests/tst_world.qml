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
    
        function test_owns_by_default() {
            const w = createTemporaryObject(worldComponent, stage);
            compare(w.cover, 1, "the black hole owns the background until a picture takes it");
            compare(w.effect.morph, 1);
            compare(w.effect.hasArt, 0);
        }

        function test_handing_feeds_the_shader() {
            const w = createTemporaryObject(worldComponent, stage, { artSource: stage, artRect: Qt.rect(0, 0, 1, 0.5), handing: true, cover: 0.4 });
            compare(w.effect.hasArt, 1);
            compare(w.effect.morph, 0.4);
            compare(w.effect.artRect, Qt.vector4d(0, 0, 1, 0.5));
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

        function test_reduced_motion_no_ripple() {
            PlaypexTheme.reduceMotion = true;
            const w = createTemporaryObject(worldComponent, stage);
            w.pulseAt(Qt.point(0.3, 0.4), 1);
            compare(w.pulse, 0);
        }

        function test_depth_by_zone() {
            const w = createTemporaryObject(worldComponent, stage);
            compare(w.zone, "content");
            compare(w.effect.depth, 0, "close up in a section");
            w.zone = "tabs";
            verify(w.effect.depth < 1, "it pulls back, not jumps");
            tryVerify(() => w.effect.depth === 1, 600, "one step back on the tabs");
            w.zone = "quick";
            tryVerify(() => w.effect.depth === 2, 600, "two in quick settings");
            w.zone = "content";
            tryVerify(() => w.effect.depth === 0, 700, "and back");
        }

        function test_depth_reduced_motion_jumps() {
            PlaypexTheme.reduceMotion = true;
            const w = createTemporaryObject(worldComponent, stage);
            w.zone = "quick";
            compare(w.effect.depth, 2);
        }

        function test_placed_hole_feeds_the_shader() {
            const w = createTemporaryObject(worldComponent, stage);
            compare(w.effect.hole.w, 0, "at rest by default: half off the right edge");
            w.placed = true;
            w.holeCentre = Qt.point(320, 180);
            w.holeRadius = 36;
            compare(w.effect.hole, Qt.vector4d(0.5, 0.5, 0.1, 1), "uv centre, radius in screen heights");
        }

        function test_mark_feeds_the_shader_only_while_eaten() {
            const w = createTemporaryObject(worldComponent, stage);
            compare(w.effect.hasMark, 0);
            w.markSource = stage;
            w.markRect = Qt.rect(160, 90, 320, 180);
            w.markFall = 72;
            w.eat = 0.5;
            compare(w.effect.hasMark, 1);
            compare(w.effect.markRect, Qt.vector4d(0.25, 0.25, 0.5, 0.5));
            fuzzyCompare(w.effect.markFall, 0.2, 1e-6);
            w.eat = 1;
            compare(w.effect.hasMark, 0, "nothing left to draw");
        }

        function test_engulf_feeds_the_shader() {
            const w = createTemporaryObject(worldComponent, stage);
            compare(w.effect.engulf, 0, "at rest it stays half off the edge");
            w.engulf = 0.5;
            compare(w.effect.engulf, 0.5);
        }
    }
}
