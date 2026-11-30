// ps/morph.js and PlaypexBackdrop's handover with the world (console world
// plan): who owns the background, and how it changes hands
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
import "../org.kde.bigscreen.homescreen/contents/ui/ps/morph.js" as M
import "../org.kde.bigscreen.homescreen/contents/ui/theme"

Item {
    id: stage
    width: 960
    height: 310

    readonly property string a: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/art/playpex-game-rdr2/backdrop.jpg")
    readonly property string b: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/art/playpex-tv/backdrop.jpg")

    Component { id: backdropComponent; Ps.PlaypexBackdrop { anchors.fill: parent; depth: false } }

    TestCase {
        name: "Morph"
        when: windowShown

        function cleanup() { PlaypexTheme.reduceMotion = false; }

        // the plan
        function test_picture_to_world() { compare(M.plan("file:///a.jpg", "", false), { kind: "morph-out", duration: 260 }); }
        function test_world_to_picture() { compare(M.plan("", "file:///a.jpg", false), { kind: "morph-in", duration: 240 }); }
        function test_picture_to_picture() { compare(M.plan("file:///a.jpg", "file:///b.jpg", false), { kind: "fade", duration: 1000 }); }
        function test_reduced_motion_fades() { compare(M.plan("file:///a.jpg", "", true), { kind: "fade", duration: 300 }); }
        function test_nothing_to_nothing() { compare(M.plan("", "", false).kind, "none"); }

        // the backdrop
        function test_world_owns_with_no_picture() {
            const bd = createTemporaryObject(backdropComponent, stage);
            compare(bd.cover, 1);
            verify(!bd.handing);
        }

        function test_picture_takes_the_background() {
            const bd = createTemporaryObject(backdropComponent, stage);
            bd.source = stage.a;
            tryVerify(() => bd.handing, 3000, "handed to the world while it emerges");
            tryVerify(() => !bd.handing && bd.cover === 0, 1500, "then the picture owns it");
            compare(bd.front.opacity, 1);
        }

        function test_world_takes_it_back() {
            const bd = createTemporaryObject(backdropComponent, stage);
            bd.source = stage.a;
            tryVerify(() => !bd.handing && bd.cover === 0, 4000);
            const old = bd.front;
            bd.source = "";
            tryVerify(() => bd.handing, 1000);
            verify(old.opacity === 1, "the picture stays drawn (by the world) while it's taken");
            tryVerify(() => !bd.handing && bd.cover === 1, 1700, "the black hole owns it again");
            compare(old.opacity, 0, "and the picture is gone");
        }

        function test_landing_swells_the_hole() {
            const bd = createTemporaryObject(backdropComponent, stage);
            compare(bd.wake, 1, "no swell at rest");
            bd.source = stage.a;
            tryVerify(() => !bd.handing && bd.cover === 0, 4000);
            bd.source = "";
            tryVerify(() => bd.cover === 1 && bd.wake < 0.5, 1000, "the swell starts as the horizon lands");
            wait(600);
            verify(bd.wake < 1, "still settling at 600 ms: " + bd.wake);
            tryVerify(() => bd.wake === 1, 800, "and settled by 900 ms");
        }

        function test_latest_request_wins() {
            const bd = createTemporaryObject(backdropComponent, stage);
            bd.source = stage.a;
            tryVerify(() => !bd.handing && bd.cover === 0, 4000);
            bd.source = "";
            wait(150);
            const mid = bd.cover;
            verify(mid > 0 && mid < 1, "mid-way: " + mid);
            bd.source = stage.b;
            tryVerify(() => String(bd.front.wanted) === stage.b && bd.front.opacity === 1, 3000);
            tryVerify(() => !bd.handing && bd.cover === 0, 1500, "the new picture owns it");
            const others = bd.slots.filter(s => s !== bd.front);
            compare(others[0].opacity, 0, "nothing left half-taken");
        }

        function test_picture_to_picture_stays_out_of_the_world() {
            const bd = createTemporaryObject(backdropComponent, stage);
            bd.source = stage.a;
            tryVerify(() => !bd.handing && bd.cover === 0, 4000);
            bd.source = stage.b;
            tryVerify(() => String(bd.front.wanted) === stage.b, 3000);
            wait(100);
            verify(!bd.handing);
            compare(bd.cover, 0);
        }

        function test_reduced_motion_no_handover() {
            PlaypexTheme.reduceMotion = true;
            const bd = createTemporaryObject(backdropComponent, stage);
            bd.source = stage.a;
            tryVerify(() => bd.cover === 0, 3000);
            bd.source = "";
            wait(50);
            verify(!bd.handing, "a short fade, no horizon");
            tryVerify(() => bd.cover === 1, 600);
        }
    }
}
