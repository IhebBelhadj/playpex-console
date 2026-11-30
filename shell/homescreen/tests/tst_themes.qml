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
