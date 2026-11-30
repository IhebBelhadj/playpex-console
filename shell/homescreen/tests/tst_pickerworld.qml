// "Choose a profile" on the world (console world plan, Task 5, the ignite
// design): the black hole sits behind the focused profile, wider than it,
// and slides sideways (never up or down) with the focus; choosing a profile,
// it swallows it and leans to its place at the right edge: the home's.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/profiles" as Profiles
import "../org.kde.bigscreen.homescreen/contents/ui/playpex"
import "../org.kde.bigscreen.homescreen/contents/ui/theme"

Item {
    id: stage
    width: 960
    height: 540

    readonly property var people: [
        { id: "a", name: "Nour", avatar: "avatar-01", isKid: false, hasPin: false },
        { id: "b", name: "Sam", avatar: "avatar-02", isKid: false, hasPin: false },
        { id: "c", name: "Lina", avatar: "avatar-03", isKid: false, hasPin: false }
    ]

    Component { id: pickerComponent; Profiles.ProfilePicker { anchors.fill: parent; soundsEnabled: false } }
    SignalSpy { id: doneSpy; signalName: "done" }

    TestCase {
        name: "PickerWorld"
        when: windowShown

        // no server here: whatever the client asks fails, so the profiles stay these
        function initTestCase() {
            PlaypexClient.baseUrl = "http://127.0.0.1:9";
            wait(500);
        }

        function init() {
            PlaypexClient.online = true;
            PlaypexClient.profiles = stage.people;
            doneSpy.clear();
        }
        function cleanup() { PlaypexTheme.reduceMotion = false; PlaypexClient.profiles = []; PlaypexClient.online = false; }

        function picker() {
            const p = createTemporaryObject(pickerComponent, stage, { active: true });
            tryVerify(() => p.visible);
            return p;
        }

        function test_on_the_world() {
            const p = picker();
            const w = findChild(p, "pickerWorld");
            verify(w, "the console's world");
            verify(w.placed, "its black hole placed by the picker");
            verify(!findChild(p, "pickerInk"), "no ink of its own");
            verify(!findChild(p, "auraFirstStop"), "no aura: the black hole is the focus");
        }

        function test_behind_the_focused_profile_and_wider() {
            const p = picker();
            const w = findChild(p, "pickerWorld");
            p.index = 1;
            tryVerify(() => Math.abs(w.holeCentre.x - p.tileCentreX(1)) < 1, 1000, "slides to it");
            fuzzyCompare(w.holeCentre.y, stage.height * 555 / 1080, 0.5);
            tryVerify(() => 2 * w.holeRadius > 2.5 * p.bigTile, 1000, "much wider than a profile: " + w.holeRadius);
        }

        function test_only_sideways() {
            const p = picker();
            const w = findChild(p, "pickerWorld");
            const y0 = w.holeCentre.y;
            p.index = 2;
            wait(120);
            compare(w.holeCentre.y, y0, "never up or down");
            verify(Math.abs(w.holeCentre.x - p.tileCentreX(2)) > 1, "it glides, it doesn't snap");
            tryVerify(() => Math.abs(w.holeCentre.x - p.tileCentreX(2)) < 1, 1000);
            compare(w.holeCentre.y, y0);
        }

        function test_starts_where_the_boot_left_it() {
            const p = createTemporaryObject(pickerComponent, stage);
            p.open({ x: stage.width / 2, y: stage.height * 555 / 1080, r: 70, wake: 0.3 });
            const w = findChild(p, "pickerWorld");
            fuzzyCompare(w.holeCentre.x, stage.width / 2, 1);
            fuzzyCompare(w.holeRadius, 70, 1);
            fuzzyCompare(w.wake, 0.3, 0.05);
        }

        function test_choosing_swallows_and_leans_right() {
            const p = picker();
            const w = findChild(p, "pickerWorld");
            doneSpy.target = p;
            p.index = 1;
            tryVerify(() => Math.abs(w.holeCentre.x - p.tileCentreX(1)) < 1, 1000);
            p.leaveWith(stage.people[1], 1);
            tryVerify(() => p.chosenScale < 0.05, 800, "the profile swallowed");
            tryVerify(() => doneSpy.count === 1, 2500, "then the home");
            tryVerify(() => !p.visible, 1500, "then it goes");
            compare(findChild(p, "pickerWorld").holeCentre.x, w.holeCentre.x);
            verify(p.leaveFade === 1, "what left stays gone while it fades");
            const rest = p.restHole();
            fuzzyCompare(w.holeCentre.x, rest.x, 2);
            fuzzyCompare(w.holeCentre.y, rest.y, 2);
            fuzzyCompare(w.holeRadius, rest.r, 2);
            compare(doneSpy.signalArguments[0][0].id, "b");
        }

        function test_reduced_motion_no_glide() {
            PlaypexTheme.reduceMotion = true;
            const p = picker();
            const w = findChild(p, "pickerWorld");
            p.index = 2;
            fuzzyCompare(w.holeCentre.x, p.tileCentreX(2), 1);
        }
    }
}
