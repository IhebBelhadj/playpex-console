// boot/BootSequence.qml with a theme: the rim lights up from nothing, the
// mark over it, then the ground handed to the picker (console themes plan, Task 6)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/boot" as Boot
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

    Component { id: bootComponent; Boot.BootSequence { soundEnabled: false } }
    SignalSpy { id: finishedSpy; signalName: "finished" }

    TestCase {
        name: "Boot"
        when: windowShown

        function init() { Themes.load(stage.reply); finishedSpy.clear(); }

        function test_themed_boot() {
            Themes.consoleId = "eclipse";
            const b = createTemporaryObject(bootComponent, stage);
            finishedSpy.target = b;
            verify(b.themed);
            b.start();
            compare(b.ground.intro, 0);
            wait(2000);
            verify(b.ground.intro >= 0.99, "intro " + b.ground.intro);
            tryVerify(() => finishedSpy.count === 1, 2600, "finished by about 4.2 s");
            verify(b.opacity > 0.99, "still over everything: the picker fades in under it");
            tryVerify(() => b.opacity === 0, 1500, "then it goes");
        }

        function test_classic_boot() {
            Themes.consoleId = "classic";
            const b = createTemporaryObject(bootComponent, stage);
            finishedSpy.target = b;
            verify(!b.themed);
            b.start();
            verify(findChild(b, "ink").visible);
            tryVerify(() => finishedSpy.count === 1, 4600, "finished by 4.2 s, as today");
        }

        function test_one_clock() {
            Themes.consoleId = "eclipse";
            const b = createTemporaryObject(bootComponent, stage);
            b.start();
            wait(200);
            compare(b.ground.time, Themes.time, "every ground draws the same moment");
        }
    }
}
