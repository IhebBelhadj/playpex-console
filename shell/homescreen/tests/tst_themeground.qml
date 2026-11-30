// theme/ThemeGround.qml: a theme's ground (console themes plan, Task 4).
// A ShaderEffect draws nothing offscreen: these check its state.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/theme"
import "../org.kde.bigscreen.homescreen/contents/ui/theme/themes.js" as T

Item {
    id: stage
    width: 640
    height: 360

    // contents/themes/eclipse/theme.json, as the helper hands it over
    readonly property var eclipse: T.normalize({ version: 1, id: "eclipse", name: "Eclipse",
        colors: { ground: "#141414", accent: "#F2CE85", glow: "#FFF6E0" },
        ground: { shader: "ground.frag.qsb", speed: 0.6, uniforms: { rim: "#F2CE85", hot: "#FFF6E0", size: 1.0, glow: 1.0 } },
        morph: { x: 0.93, y: 0.47, radius: 0.24 } },
        Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/themes/eclipse/")).theme
    readonly property var classic: T.CLASSIC

    Component { id: groundComponent; ThemeGround { anchors.fill: parent } }

    TestCase {
        name: "ThemeGround"
        when: windowShown

        function cleanup() { PlaypexTheme.reduceMotion = false; }

        function test_uniforms_from_theme() {
            const g = createTemporaryObject(groundComponent, stage, { theme: stage.eclipse });
            verify(g.effect, "a shader for a theme with a ground");
            verify(Qt.colorEqual(g.effect.rim, "#F2CE85"), String(g.effect.rim));
            compare(g.effect.size, 1);
            compare(g.effect.intro, 1);
        }

        function test_classic_draws_nothing() {
            const g = createTemporaryObject(groundComponent, stage, { theme: stage.classic });
            verify(!g.effect || !g.effect.visible);
        }

        function test_time_runs() {
            const g = createTemporaryObject(groundComponent, stage, { theme: stage.eclipse });
            const t0 = g.time;
            wait(300);
            verify(g.time > t0, "time advances: " + t0 + " -> " + g.time);
        }

        function test_reduced_motion_stops_time() {
            PlaypexTheme.reduceMotion = true;
            const g = createTemporaryObject(groundComponent, stage, { theme: stage.eclipse });
            const t0 = g.time;
            wait(300);
            compare(g.time, t0);
            verify(g.sleeping);
        }

        function test_ground_sleeps_when_hidden() {
            const g = createTemporaryObject(groundComponent, stage, { theme: stage.eclipse });
            g.visible = false;
            verify(g.sleeping);
            const t0 = g.time;
            wait(300);
            compare(g.time, t0);
            g.visible = true;
            verify(!g.sleeping);
        }

        function test_intro_reaches_the_shader() {
            const g = createTemporaryObject(groundComponent, stage, { theme: stage.eclipse, intro: 0.25 });
            compare(g.effect.intro, 0.25);
        }

        function test_switching_theme_rebuilds() {
            const g = createTemporaryObject(groundComponent, stage, { theme: stage.eclipse });
            g.theme = stage.classic;
            verify(!g.effect || !g.effect.visible);
            g.theme = stage.eclipse;
            verify(g.effect && g.effect.visible);
        }
    }
}
