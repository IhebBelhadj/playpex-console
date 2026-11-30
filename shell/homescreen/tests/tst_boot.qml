// boot/BootSequence.qml: the start on the world (console world plan, Task 5,
// the ignite design): the mark strikes in, a black hole is born at its heart
// and swallows it, then "Choose a profile" takes the black hole where it is.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/boot" as Boot
import "../org.kde.bigscreen.homescreen/contents/ui/theme"

Item {
    id: stage
    width: 960
    height: 540

    Component { id: bootComponent; Boot.BootSequence { soundEnabled: false } }
    SignalSpy { id: finishedSpy; signalName: "finished" }

    TestCase {
        name: "Boot"
        when: windowShown

        function init() { finishedSpy.clear(); }
        function cleanup() { PlaypexTheme.reduceMotion = false; Themes.loaded = true; }

        function test_always_the_world() {
            const b = createTemporaryObject(bootComponent, stage);
            verify(b.world, "the world draws it, whatever the theme");
            verify(b.world.placed, "its black hole placed by the boot");
            compare(b.world.intro, 0, "dark until the black hole is born");
        }

        function test_strike_then_born() {
            const b = createTemporaryObject(bootComponent, stage);
            b.t = 1.0;
            verify(b.markShown, "the mark, struck");
            compare(b.world.intro, 0);
            compare(b.world.effect.hasMark, 0, "the shader doesn't draw the mark yet");
            b.t = b.born + 0.25;
            compare(b.world.effect.hasMark, 1, "the shader draws it while it eats it");
            verify(!b.markShown, "never twice");
            verify(b.world.eat > 0 && b.world.eat < 1, "eat " + b.world.eat);
            verify(b.world.intro > 0, "the rim lights");
            verify(b.world.holeRadius > 0);
        }

        function test_eaten() {
            const b = createTemporaryObject(bootComponent, stage);
            b.t = b.eaten + 0.05;
            compare(b.world.eat, 1, "nothing of the mark left");
            fuzzyCompare(b.world.holeRadius, stage.height * 0.13, 1);
            verify(b.world.wake < 0.2, "it gulps as it finishes");
        }

        function test_hole_on_the_profiles_line() {
            const b = createTemporaryObject(bootComponent, stage);
            b.t = b.born + 0.2;
            compare(b.world.holeCentre, Qt.point(stage.width / 2, b.lineY));
            fuzzyCompare(b.lineY, stage.height * 555 / 1080, 0.01);
        }

        function test_finishes_and_hands_over() {
            const b = createTemporaryObject(bootComponent, stage);
            finishedSpy.target = b;
            b.start();
            tryVerify(() => finishedSpy.count === 1, 3000, "finished by about 2 s");
            const h = b.handoff;
            compare(h.x, stage.width / 2);
            fuzzyCompare(h.y, b.lineY, 0.01);
            fuzzyCompare(h.r, stage.height * 0.13, 1);
            verify(h.wake > 0 && h.wake < 1, "the gulp still settling: " + h.wake);
            compare(b.opacity, 0, "gone at once: the picker shows the same black hole");
        }

        function test_reduced_motion_goes_at_once() {
            PlaypexTheme.reduceMotion = true;
            const b = createTemporaryObject(bootComponent, stage);
            finishedSpy.target = b;
            b.start();
            tryVerify(() => finishedSpy.count === 1, 300);
        }

        // on the TV the list comes from a helper process: the boot sound is the theme's
        function test_waits_for_themes() {
            Themes.loaded = false;
            const b = createTemporaryObject(bootComponent, stage);
            b.start();
            verify(b.waiting, "waits for the list, for its sound");
            Themes.loaded = true;
            verify(!b.waiting);
            tryVerify(() => b.t > 0.2, 1000, "and plays");
        }
    }
}
