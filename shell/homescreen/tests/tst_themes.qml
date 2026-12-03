// theme/themes.js: what a theme is, checked and filled in (console themes plan, Task 1)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/theme/themes.js" as T

TestCase {
    name: "Themes"

    function test_minimal_manifest() {
        const r = T.normalize({ version: 1, id: "x", name: "X" }, "file:///t/x/");
        verify(r.ok, r.reason);
        compare(r.theme.ground, null);
        compare(r.theme.colors.ground, "#141414");
        compare(r.theme.dir, "file:///t/x/");
    }

    function test_eclipse_manifest() {
        const r = T.normalize({ version: 1, id: "eclipse", name: "Eclipse",
            ground: { shader: "ground.frag.qsb", speed: 0.6, uniforms: { rim: "#F2CE85", size: 1 } },
            morph: { x: 0.93, y: 0.47, radius: 0.24 }, sounds: { boot: "sounds/boot.wav" } }, "file:///t/eclipse/");
        verify(r.ok, r.reason);
        compare(r.theme.ground.kind, "shader");
        compare(r.theme.ground.shader, "file:///t/eclipse/ground.frag.qsb");
        compare(r.theme.ground.uniforms, [{ name: "rim", value: "#F2CE85", type: "color" }, { name: "size", value: 1, type: "float" }]);
        compare(r.theme.morph, { x: 0.93, y: 0.47, radius: 0.24 });
        compare(r.theme.sounds.boot, "file:///t/eclipse/sounds/boot.wav");
    }

    function test_rejects() {
        verify(!T.normalize({ version: 2, id: "x", name: "X" }, "file:///t/").ok, "unknown version");
        verify(!T.normalize({ version: 1, name: "X" }, "file:///t/").ok, "no id");
        verify(!T.normalize({ version: 1, id: "../x", name: "X" }, "file:///t/").ok, "bad id");
        verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "../../etc/x.qsb" } }, "file:///t/x/").ok, "leaves the folder");
        verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "/etc/x.qsb" } }, "file:///t/x/").ok, "absolute");
        verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "g.qsb", uniforms: { time: 1 } } }, "file:///t/x/").ok, "reserved");
        verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "g.qsb", uniforms: { qt_x: 1 } } }, "file:///t/x/").ok, "reserved qt_");
        verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "g.qsb", uniforms: { a: [1, 2] } } }, "file:///t/x/").ok, "bad uniform type");
        verify(!T.normalize(null, "file:///t/").ok, "not an object");
    }

    function test_image_ground() {
        const r = T.normalize({ version: 1, id: "pic", name: "Pic", ground: { kind: "image", image: "bg.jpg" } }, "file:///t/pic/");
        verify(r.ok, r.reason);
        compare(r.theme.ground.kind, "image");
        compare(r.theme.ground.image, "file:///t/pic/bg.jpg");
        verify(!T.normalize({ version: 1, id: "pic", name: "Pic", ground: { kind: "image", image: "../bg.jpg" } }, "file:///t/pic/").ok, "leaves the folder");
    }

    function test_video_ground() {
        const r = T.normalize({ version: 1, id: "vid", name: "Vid", ground: { kind: "video", video: "loop.webm", poster: "poster.png" } }, "file:///t/vid/");
        verify(r.ok, r.reason);
        compare(r.theme.ground.kind, "video");
        compare(r.theme.ground.video, "file:///t/vid/loop.webm");
        compare(r.theme.ground.poster, "file:///t/vid/poster.png");
        const noPoster = T.normalize({ version: 1, id: "vid", name: "Vid", ground: { kind: "video", video: "loop.webm" } }, "file:///t/vid/");
        verify(noPoster.ok, "a poster is optional");
        compare(noPoster.theme.ground.poster, "");
    }

    function test_video_needs_file() {
        verify(!T.normalize({ version: 1, id: "vid", name: "Vid", ground: { kind: "video" } }, "file:///t/vid/").ok);
        verify(!T.normalize({ version: 1, id: "pic", name: "Pic", ground: { kind: "image" } }, "file:///t/pic/").ok);
        verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { kind: "flash", shader: "g.qsb" } }, "file:///t/x/").ok, "unknown kind");
    }

    function test_low_contrast_accent() {
        const r = T.normalize({ version: 1, id: "dim", name: "Dim", colors: { ground: "#141414", accent: "#202020" } }, "file:///t/dim/");
        verify(r.ok, r.reason);
        compare(r.theme.colors.accent, "#FFC107");
        compare(r.theme.warnings.length, 1);
    }

    function test_good_accent() {
        const r = T.normalize({ version: 1, id: "gold", name: "Gold", colors: { ground: "#141414", accent: "#F2CE85", glass: "#E8DCC0" } }, "file:///t/gold/");
        compare(r.theme.colors.accent, "#F2CE85");
        compare(r.theme.colors.glass, "#E8DCC0");
        compare(r.theme.warnings.length, 0);
    }

    function test_contrast() {
        fuzzyCompare(T.contrast("#FFFFFF", "#000000"), 21, 0.01);
        fuzzyCompare(T.contrast("#141414", "#141414"), 1, 0.001);
    }

    function test_item_names_refused() {
        for (const n of ["scale", "opacity", "width", "visible", "z", "rotation", "enabled"])
            verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "g.qsb", uniforms: { [n]: 1 } } }, "file:///t/x/").ok, n);
        verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "g.qsb", speed: "fast" } }, "file:///t/x/").ok, "speed");
    }

    function test_merge_and_pick() {
        const a = [{ id: "classic" }, { id: "eclipse", name: "built-in" }];
        const b = [{ id: "eclipse", name: "user" }, { id: "mine" }];
        const m = T.merge([a, b]);
        compare(m.map(t => t.id), ["classic", "eclipse", "mine"]);
        compare(m[1].name, "user");
        compare(T.pick(m, "nope").id, "classic");
        compare(T.pick([], "nope").id, "classic");
        compare(T.pick(m, "mine").id, "mine");
    }
}
