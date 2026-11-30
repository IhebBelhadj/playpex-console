// The world's pixels (console world plan): "the lacquer". Calm at rest, alive
// in its floor; the UI on top is mirrored in it, lights it, ripples it.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/world"

Item {
    id: stage
    width: 960
    height: 540

    // a stand-in for the home's content: a white tile at the left of the row
    Item {
        id: content
        width: stage.width; height: 200
        // drawn (a hidden item gives an empty texture); the world covers it
        Rectangle { id: tile; x: 60; y: 130; width: 200; height: 120; radius: 12; color: whiteTile ? "white" : "black" }
    }
    property bool whiteTile: true

    Component {
        id: worldComponent
        World {
            width: stage.width; height: stage.height
            uiSource: content
            uiRect: Qt.rect(0, 0.1, 1, 200 / stage.height)
        }
    }

    // mean of r+g+b (0..255) over a region of an image, fractions of its size
    function mean(img, x0, y0, x1, y1) {
        let s = 0, n = 0;
        for (let y = Math.floor(img.height * y0) + 1; y < img.height * y1 - 1; y += 5)
            for (let x = Math.floor(img.width * x0) + 1; x < img.width * x1 - 1; x += 5) {
                const p = img.pixel(x, y); s += (p.r + p.g + p.b) / 3 * 255; n++;
            }
        return n ? s / n : 0;
    }
    function diff(a, b, x0, y0, x1, y1) {
        let s = 0, n = 0;
        for (let y = Math.floor(a.height * y0) + 1; y < a.height * y1 - 1; y += 3)
            for (let x = Math.floor(a.width * x0) + 1; x < a.width * x1 - 1; x += 3) {
                const p = a.pixel(x, y), q = b.pixel(x, y);
                s += (Math.abs(p.r - q.r) + Math.abs(p.g - q.g) + Math.abs(p.b - q.b)) / 3 * 255; n++;
            }
        return n ? s / n : 0;
    }
    // the share of pixels (0..1) that changed by at least 2/255 between two grabs
    function changed(a, b, x0, y0, x1, y1) {
        let c = 0, n = 0;
        for (let y = Math.floor(a.height * y0) + 1; y < a.height * y1 - 1; y += 2)
            for (let x = Math.floor(a.width * x0) + 1; x < a.width * x1 - 1; x += 2) {
                const p = a.pixel(x, y), q = b.pixel(x, y);
                if (Math.max(Math.abs(p.r - q.r), Math.abs(p.g - q.g), Math.abs(p.b - q.b)) * 255 >= 2) c++;
                n++;
            }
        return n ? c / n : 0;
    }
    // the floor starts under the content (uiRect's foot + 0.035)
    readonly property real floorTop: 0.1 + 200 / stage.height + 0.04

    TestCase {
        name: "WorldRender"
        when: windowShown

        function init() { stage.whiteTile = true; }

        function test_calm_wall_alive_floor() {
            const w = createTemporaryObject(worldComponent, stage);
            wait(400);
            const a = grabImage(stage);
            wait(1000);
            const b = grabImage(stage);
            const wall = stage.diff(a, b, 0.0, 0.0, 0.5, 0.1);
            const floor = stage.changed(a, b, 0.0, stage.floorTop, 0.35, stage.floorTop + 0.12);
            const room = stage.changed(a, b, 0.0, 0.0, 0.5, 0.1);
            console.warn("motion: wall", wall.toFixed(3), "room changed", room.toFixed(4), "floor changed", floor.toFixed(4));
            verify(wall < 0.15, "the room stays still: " + wall.toFixed(3));
            verify(room < 0.002, "nothing moves in the room: " + room.toFixed(4));
            verify(floor > 0.005, "the reflection shimmers: " + floor.toFixed(4));
        }

        function test_intro_dark() {
            const w = createTemporaryObject(worldComponent, stage, { intro: 0 });
            wait(300);
            const img = grabImage(stage);
            const wall = stage.mean(img, 0, 0, 1, 0.3);
            verify(Math.abs(wall - 0x14) <= 1.5, "ink before the light: " + wall.toFixed(2));
        }

        function test_reflection_visible() {
            const w = createTemporaryObject(worldComponent, stage);
            wait(300);
            const g0 = grabImage(stage);
            const lit = stage.mean(g0, 0.08, stage.floorTop, 0.24, stage.floorTop + 0.08);
            stage.whiteTile = false;
            wait(300);
            const dark = stage.mean(grabImage(stage), 0.08, stage.floorTop, 0.24, stage.floorTop + 0.08);
            console.warn("reflection", lit.toFixed(2), "vs", dark.toFixed(2));
            verify(lit - dark >= 8, "the tile shows in the floor: " + (lit - dark).toFixed(2));
        }

        function test_spill_follows_focus() {
            const w = createTemporaryObject(worldComponent, stage);
            stage.whiteTile = false;
            w.focusGlow = 1;
            w.focusRect = Qt.rect(0.1, 0.15, 0.1, 0.2);
            wait(500);
            const a = grabImage(stage);
            w.focusRect = Qt.rect(0.75, 0.15, 0.1, 0.2);
            wait(500);
            const b = grabImage(stage);
            const y0 = stage.floorTop + 0.02, y1 = stage.floorTop + 0.1;
            verify(stage.mean(a, 0.1, y0, 0.2, y1) > stage.mean(b, 0.1, y0, 0.2, y1) + 2, "the pool under the left tile");
            verify(stage.mean(b, 0.75, y0, 0.85, y1) > stage.mean(a, 0.75, y0, 0.85, y1) + 2, "then under the right one");
        }

        function test_ripple() {
            const w = createTemporaryObject(worldComponent, stage);
            wait(400);
            const still = grabImage(stage);
            w.pulseAt(Qt.point(0.5, 0.3), 1);
            wait(150);
            const rippled = grabImage(stage);
            const d = stage.changed(still, rippled, 0.3, stage.floorTop, 0.7, stage.floorTop + 0.15);
            console.warn("ripple changed", d.toFixed(4));
            verify(d > 0.02, "a ring crosses the floor: " + d.toFixed(4));
        }
    }
}
