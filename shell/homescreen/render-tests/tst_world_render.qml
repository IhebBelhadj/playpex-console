// The world's pixels (console world plan): the black hole, calm but alive; it
// yields to a picture and takes the background back through its horizon.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/world"

Item {
    id: stage
    width: 960
    height: 540

    // a stand-in for the backdrop: a red band at the top (drawn; the world covers it)
    Rectangle { id: band; width: stage.width; height: stage.height * 0.55; color: "#E01010" }

    Component { id: worldComponent; World { width: stage.width; height: stage.height } }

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
    function mean(img, x0, y0, x1, y1) {
        let s = 0, n = 0;
        for (let y = Math.floor(img.height * y0) + 1; y < img.height * y1 - 1; y += 4)
            for (let x = Math.floor(img.width * x0) + 1; x < img.width * x1 - 1; x += 4) {
                const p = img.pixel(x, y); s += (p.r + p.g + p.b) / 3 * 255; n++;
            }
        return n ? s / n : 0;
    }
    // the share of the band's pixels that are clearly the red picture
    function red(img) {
        let c = 0, n = 0;
        for (let y = 2; y < img.height * 0.55 - 2; y += 4)
            for (let x = 2; x < img.width - 2; x += 4) {
                const p = img.pixel(x, y);
                if (p.r > 0.35 && p.g < 0.2) c++;
                n++;
            }
        return n ? c / n : 0;
    }

    TestCase {
        name: "WorldRender"
        when: windowShown

        function test_calm_but_alive() {
            const w = createTemporaryObject(worldComponent, stage);
            wait(400);
            const a = grabImage(stage);
            wait(1500);
            const b = grabImage(stage);
            const room = stage.changed(a, b, 0.0, 0.0, 0.4, 1.0);
            const rim = stage.changed(a, b, 0.55, 0.0, 1.0, 1.0);
            console.warn("changed: room", room.toFixed(4), "rim", rim.toFixed(4));
            verify(room < 0.002, "the room is still: " + room.toFixed(4));
            verify(rim > 0.02, "the rim's light moves: " + rim.toFixed(4));
        }

        function test_intro_dark() {
            const w = createTemporaryObject(worldComponent, stage, { intro: 0 });
            wait(300);
            const m = stage.mean(grabImage(stage), 0, 0, 1, 1);
            verify(Math.abs(m - 0x14) <= 1.5, "ink before the light: " + m.toFixed(2));
        }

        function test_yields_to_a_picture() {
            const w = createTemporaryObject(worldComponent, stage, { cover: 0 });
            wait(300);
            const m = stage.mean(grabImage(stage), 0.6, 0, 1, 1);
            verify(Math.abs(m - 0x14) <= 1.5, "no black hole under a picture: " + m.toFixed(2));
        }

        function test_horizon_takes_the_picture() {
            const w = createTemporaryObject(worldComponent, stage, { artSource: band, artRect: Qt.rect(0, 0, 1, 0.55), handing: true, cover: 0.02 });
            wait(300);
            const start = stage.red(grabImage(stage));
            w.cover = 0.5;
            wait(200);
            const mid = stage.red(grabImage(stage));
            w.cover = 0.98;
            wait(200);
            const end = stage.red(grabImage(stage));
            console.warn("red share: start", start.toFixed(3), "mid", mid.toFixed(3), "end", end.toFixed(3));
            verify(start >= 0.85, "the picture whole: " + start.toFixed(3));
            verify(mid > 0.05 && mid < 0.7, "half taken: " + mid.toFixed(3));
            verify(end <= 0.03, "gone into the hole: " + end.toFixed(3));
        }

        function test_horizon_line_shows() {
            const w = createTemporaryObject(worldComponent, stage, { artSource: band, artRect: Qt.rect(0, 0, 1, 0.55), handing: true, cover: 0.5 });
            wait(300);
            const img = grabImage(stage);
            // somewhere below the band (no picture), the horizon's light crosses the room
            let brightest = 0;
            for (let x = 2; x < img.width - 2; x += 2) { const p = img.pixel(x, Math.floor(img.height * 0.8)); brightest = Math.max(brightest, (p.r + p.g + p.b) / 3 * 255); }
            console.warn("horizon peak", brightest.toFixed(1));
            verify(brightest > 60, "a bright horizon mid-handover: " + brightest.toFixed(1));
        }

        function test_landing_leaves_the_room_still() {
            const w = createTemporaryObject(worldComponent, stage, { wake: 1 });
            wait(300);
            const still = grabImage(stage);
            w.wake = 0.5;
            wait(100);
            const landed = grabImage(stage);
            const d = stage.changed(still, landed, 0.0, 0.0, 0.45, 1.0);
            verify(d < 0.002, "no ring travels out across the room: " + d.toFixed(4));
        }

        function test_hole_is_big_at_rest() {
            const w = createTemporaryObject(worldComponent, stage);
            wait(300);
            const img = grabImage(stage);
            let n = 0;
            const y = Math.floor(img.height * 0.52);
            for (let x = 0; x < img.width; x++) {
                const p = img.pixel(x, y);
                if ((p.r + p.g + p.b) / 3 * 255 < 15) n++;
            }
            console.warn("face share at rest", (n / img.width).toFixed(3));
            verify(n / img.width > 0.27, "the hole takes over a quarter of the row: " + (n / img.width).toFixed(3));
        }

        function test_landing_swells_the_hole() {
            // the sphere's face (darker than the room) along its middle row
            function face(img) {
                let n = 0;
                const y = Math.floor(img.height * 0.52);
                for (let x = 0; x < img.width; x++) {
                    const p = img.pixel(x, y);
                    if ((p.r + p.g + p.b) / 3 * 255 < 15) n++;
                }
                return n / img.width;
            }
            const w = createTemporaryObject(worldComponent, stage, { wake: 1 });
            wait(300);
            const rest = face(grabImage(stage));
            w.wake = 0.09;
            wait(100);
            const swollen = face(grabImage(stage));
            console.warn("face share", rest.toFixed(3), swollen.toFixed(3));
            verify(swollen > rest + 0.015, "the hole swells after it swallows: " + rest.toFixed(3) + " → " + swollen.toFixed(3));
        }

        function test_depth_recedes() {
            function face(img) {
                let n = 0;
                for (let y = 0; y < img.height; y += 4)
                    for (let x = 0; x < img.width; x += 4) {
                        const p = img.pixel(x, y);
                        if ((p.r + p.g + p.b) / 3 * 255 < 15) n++;
                    }
                return n;
            }
            const w = createTemporaryObject(worldComponent, stage);
            wait(300);
            const near = face(grabImage(stage));
            w.zone = "tabs";
            wait(700);
            const back = face(grabImage(stage));
            w.zone = "quick";
            wait(700);
            const far = face(grabImage(stage));
            console.warn("depth face", near, back, far);
            verify(near > back * 1.08 && back > far * 1.08, "smaller each step back: " + near + " " + back + " " + far);
        }

        function test_engulf_takes_the_screen() {
            const w = createTemporaryObject(worldComponent, stage, { engulf: 1 });
            wait(300);
            const img = grabImage(stage);
            let dark = 0, n = 0;
            for (let y = 0; y < img.height; y += 4)
                for (let x = 0; x < img.width; x += 4) {
                    const p = img.pixel(x, y);
                    if ((p.r + p.g + p.b) / 3 * 255 < 15) dark++;
                    n++;
                }
            verify(dark / n > 0.97, "the black hole's face fills the screen: " + (dark / n).toFixed(3));
        }

        function test_horizon_echo_rings() {
            const w = createTemporaryObject(worldComponent, stage, { artSource: band, artRect: Qt.rect(0, 0, 1, 0.55), handing: true, cover: 0.5 });
            wait(300);
            const img = grabImage(stage);
            // along the lower room (no picture), the light peaks: the horizon and its echoes
            let peaks = 0, prev = 0, rising = false;
            const y = Math.floor(img.height * 0.85);
            for (let x = 2; x < img.width - 2; x += 1) {
                const p = img.pixel(x, y), v = (p.r + p.g + p.b) / 3 * 255;
                if (v > prev + 0.3) rising = true;
                else if (rising && v < prev - 0.3) { if (prev > 26) peaks++; rising = false; }
                prev = v;
            }
            verify(peaks >= 2, "the horizon and at least one echo ring: " + peaks);
        }

        function test_rim_leans_to_focus() {
            const w = createTemporaryObject(worldComponent, stage);
            w.focusRect = Qt.rect(0.85, 0.0, 0.1, 0.05);
            wait(700);
            const up = grabImage(stage);
            w.focusRect = Qt.rect(0.85, 0.95, 0.1, 0.05);
            wait(700);
            const down = grabImage(stage);
            const upTop = stage.mean(up, 0.7, 0.0, 1.0, 0.25), downTop = stage.mean(down, 0.7, 0.0, 1.0, 0.25);
            verify(upTop > downTop + 0.5, "brighter above when the focus is above: " + upTop.toFixed(2) + " vs " + downTop.toFixed(2));
        }
    }
}
