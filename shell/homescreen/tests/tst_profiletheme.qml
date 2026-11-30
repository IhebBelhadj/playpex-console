// theme/ProfileTheme.qml: the signed-in profile's theme, read from and written
// to the Playpex server (console themes plan, Task 15; the final review's fix)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/theme"

Item {
    id: stage

    QtObject {
        id: fakeClient
        signal event(string topic, var data)
        property string stored: "mine"
        property var patched: []
        property int reads: 0
        function get(path) { reads++; return Promise.resolve({ profile: { "client.console.theme": stored } }); }
        function patch(path, body) {
            patched = patched.concat([{ path: path, body: body }]);
            stored = body["client.console.theme"];
            Qt.callLater(() => fakeClient.event("settings.changed", { scope: "profile", ownerId: "p1", keys: ["client.console.theme"] }));
            return Promise.resolve({});
        }
    }
    property var seen: []
    Connections { target: Themes; function onProfileIdChanged() { stage.seen = stage.seen.concat([Themes.profileId]); } }

    Component { id: ptComponent; ProfileTheme { client: fakeClient } }

    TestCase {
        name: "ProfileTheme"
        when: windowShown

        function init() { fakeClient.stored = "mine"; fakeClient.patched = []; Themes.profileId = ""; Themes.profileWriter = null; stage.seen = []; }

        function test_reads_on_sign_in() {
            const pt = createTemporaryObject(ptComponent, stage, { profile: "p1" });
            tryCompare(Themes, "profileId", "mine");
            verify(Themes.profileWriter, "someone is signed in");
        }

        function test_choose_writes_without_flicker() {
            const pt = createTemporaryObject(ptComponent, stage, { profile: "p1" });
            tryCompare(Themes, "profileId", "mine");
            stage.seen = [];
            Themes.choose("classic");
            compare(fakeClient.patched.length, 1);
            compare(fakeClient.patched[0].path, "/profiles/p1/settings");
            const reads = fakeClient.reads;
            tryVerify(() => fakeClient.reads > reads, 1000, "the echo is read");
            wait(50);
            compare(stage.seen, ["classic"], "never back to the console's theme in between");
        }

        function test_sign_out_clears() {
            const pt = createTemporaryObject(ptComponent, stage, { profile: "p1" });
            tryCompare(Themes, "profileId", "mine");
            pt.profile = "";
            compare(Themes.profileId, "");
            compare(Themes.profileWriter, null);
        }

        function test_other_profile_event_ignored() {
            const pt = createTemporaryObject(ptComponent, stage, { profile: "p1" });
            tryCompare(Themes, "profileId", "mine");
            const reads = fakeClient.reads;
            fakeClient.event("settings.changed", { scope: "profile", ownerId: "p2", keys: ["client.console.theme"] });
            wait(50);
            compare(fakeClient.reads, reads);
        }
    }
}
