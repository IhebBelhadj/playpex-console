// ps/morph.js and PlaypexBackdrop's morph: a picture pulled into the theme's
// point when it leaves, grown out of it when it comes (console themes plan, Task 5)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
import "../org.kde.bigscreen.homescreen/contents/ui/ps/morph.js" as M

Item {
    id: stage
    width: 960
    height: 310

    readonly property var eclipse: ({ id: "eclipse", morph: { x: 0.93, y: 0.47, radius: 0.24 }, colors: { accent: "#F2CE85" } })
    readonly property var classic: ({ id: "classic", morph: null, colors: { accent: "#FFC107" } })
    readonly property string a: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/art/playpex-game-rdr2/backdrop.jpg")
    readonly property string b: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/art/playpex-tv/backdrop.jpg")

    Component { id: backdropComponent; Ps.PlaypexBackdrop { anchors.fill: parent; depth: false } }

    TestCase {
        name: "Morph"
        when: windowShown

        function test_picture_to_ground() { compare(M.plan("file:///a.jpg", "", stage.eclipse, false), { kind: "morph-out", duration: 900 }); }
        function test_ground_to_picture() { compare(M.plan("", "file:///a.jpg", stage.eclipse, false), { kind: "morph-in", duration: 900 }); }
        function test_picture_to_picture() { compare(M.plan("file:///a.jpg", "file:///b.jpg", stage.eclipse, false), { kind: "fade", duration: 1000 }); }
        function test_classic_fades() { compare(M.plan("file:///a.jpg", "", stage.classic, false).kind, "fade"); }
        function test_reduced_motion_fades() { compare(M.plan("file:///a.jpg", "", stage.eclipse, true), { kind: "fade", duration: 300 }); }
        function test_nothing_to_nothing() { compare(M.plan("", "", stage.eclipse, false).kind, "none"); }
        function test_no_theme() { compare(M.plan("file:///a.jpg", "", null, false).kind, "fade"); }

        function test_morph_out_runs() {
            const bd = createTemporaryObject(backdropComponent, stage, { theme: stage.eclipse });
            bd.source = stage.a;
            tryVerify(() => bd.front && String(bd.front.wanted) === stage.a && bd.front.opacity === 1, 3000);
            bd.source = "";
            tryVerify(() => bd.morphing, 500, "the picture starts its morph");
            tryVerify(() => !bd.morphing, 1500, "and it's done in about 900 ms");
        }

        function test_latest_request_wins() {
            const bd = createTemporaryObject(backdropComponent, stage, { theme: stage.eclipse });
            bd.source = stage.a;
            tryVerify(() => bd.front && String(bd.front.wanted) === stage.a && bd.front.opacity === 1, 3000);
            bd.source = "";
            wait(300);
            bd.source = stage.b;
            wait(1300);
            compare(String(bd.front.wanted), stage.b);
            compare(bd.front.opacity, 1);
            compare(bd.front.morph, 0);
            verify(!bd.morphing, "nothing left half-morphed");
        }
    }
}
