// The world's pixels (console world plan): it moves, it starts dark.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/world"

Item {
    id: stage
    width: 960
    height: 540

    Component { id: worldComponent; World { anchors.fill: parent } }

    // mean absolute difference (0..255) between two grabs over a region (fractions of the size)
    function diff(a, b, x0, x1) {
        let s = 0, n = 0;
        // the image's own size (the window manager may resize the window)
        for (let y = 4; y < a.height; y += 9)
            for (let x = Math.floor(a.width * x0); x < a.width * x1 - 1; x += 9) {
                const p = a.pixel(x, y), q = b.pixel(x, y);
                s += Math.abs(p.r - q.r) + Math.abs(p.g - q.g) + Math.abs(p.b - q.b);
                n += 3;
            }
        return s / n * 255;
    }
    function mean(img) {
        let s = 0, n = 0;
        for (let y = 4; y < img.height; y += 9)
            for (let x = 4; x < img.width; x += 9) { const p = img.pixel(x, y); s += (p.r + p.g + p.b) / 3; n++; }
        return s / n * 255;
    }

    TestCase {
        name: "WorldRender"
        when: windowShown

        function test_alive() {
            const w = createTemporaryObject(worldComponent, stage);
            wait(400);
            const a = grabImage(stage);
            wait(1000);
            const b = grabImage(stage);
            const rim = stage.diff(a, b, 0.6, 1.0), room = stage.diff(a, b, 0, 0.25);
            console.warn("rim motion", rim.toFixed(2), "room", room.toFixed(2));
            verify(rim >= 1.5, "the rim moves within a second: " + rim.toFixed(2));
            verify(room < 1.2, "the room stays calm (grain only): " + room.toFixed(2));
        }

        function test_intro_dark() {
            const w = createTemporaryObject(worldComponent, stage, { intro: 0 });
            wait(300);
            const m = stage.mean(grabImage(stage));
            verify(Math.abs(m - 0x14) <= 2.5, "ink before the light: " + m.toFixed(2));
        }
    }
}
