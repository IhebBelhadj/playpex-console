// "Choose a profile" over the theme's ground (console themes plan, Task 7)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/profiles" as Profiles
import "../org.kde.bigscreen.homescreen/contents/ui/theme"

Item {
    id: stage
    width: 960
    height: 540

    readonly property var reply: ({ themes: [
        { dir: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/themes/eclipse/"), origin: "builtin", manifest: { version: 1, id: "eclipse", name: "Eclipse",
            ground: { shader: "ground.frag.qsb", speed: 0.6, uniforms: { rim: "#F2CE85", hot: "#FFF6E0", size: 1.0, glow: 1.0 } },
            morph: { x: 0.93, y: 0.47, radius: 0.24 } } }
    ], invalid: [] })

    Component { id: pickerComponent; Profiles.ProfilePicker { anchors.fill: parent; soundsEnabled: false } }

    TestCase {
        name: "PickerTheme"
        when: windowShown

        function init() { Themes.load(stage.reply); }

        function test_picker_uses_theme_ground() {
            Themes.consoleId = "eclipse";
            const p = createTemporaryObject(pickerComponent, stage, { active: true });
            tryVerify(() => p.visible);
            const g = findChild(p, "pickerGround");
            verify(g && g.theme, "a ThemeGround");
            compare(g.theme.id, "eclipse");
            verify(g.visible);
            verify(!findChild(p, "pickerInk").visible);
            fuzzyCompare(findChild(p, "auraFirstStop").color.a, 0.21, 0.01);
        }

        function test_classic_keeps_ink() {
            Themes.consoleId = "classic";
            const p = createTemporaryObject(pickerComponent, stage, { active: true });
            tryVerify(() => p.visible);
            verify(findChild(p, "pickerInk").visible);
            verify(!findChild(p, "pickerGround").visible);
            fuzzyCompare(findChild(p, "auraFirstStop").color.a, 0.42, 0.01);
        }
    }
}
