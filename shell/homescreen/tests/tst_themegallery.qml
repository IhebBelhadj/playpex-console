// settings/ThemeGallery.qml: themes chosen from a row of previews (console
// themes plan, Task 13)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/settings" as Settings
import "../org.kde.bigscreen.homescreen/contents/ui/theme/themes.js" as T

Item {
    id: stage
    width: 1280
    height: 720

    readonly property var themes: [
        T.CLASSIC,
        T.normalize({ version: 1, id: "eclipse", name: "Eclipse", author: "Playpex", colors: { accent: "#F2CE85" } }, "file:///t/eclipse/").theme,
        T.normalize({ version: 1, id: "mine", name: "Mine", author: "Iheb", origin: "user", colors: { ground: "#101830", accent: "#7FB2FF" } }, "file:///u/mine/").theme
    ]

    Component { id: galleryComponent; Settings.ThemeGallery { anchors.fill: parent; soundsEnabled: false } }
    SignalSpy { id: appliedSpy; signalName: "applied" }
    SignalSpy { id: removeSpy; signalName: "removeRequested" }
    SignalSpy { id: closedSpy; signalName: "closed" }

    TestCase {
        name: "ThemeGallery"
        when: windowShown

        function make() {
            const g = createTemporaryObject(galleryComponent, stage, { themes: stage.themes, currentId: "eclipse" });
            appliedSpy.clear(); removeSpy.clear(); closedSpy.clear();
            appliedSpy.target = g; removeSpy.target = g; closedSpy.target = g;
            g.open();
            tryVerify(() => g.activeFocus || g.focusedId !== "", 1000);
            return g;
        }

        function test_starts_on_current() {
            const g = make();
            compare(g.focusedId, "eclipse");
        }

        function test_apply() {
            const g = make();
            keyClick(Qt.Key_Right);
            compare(g.focusedId, "mine");
            keyClick(Qt.Key_Return);
            compare(appliedSpy.count, 1);
            compare(appliedSpy.signalArguments[0][0], "mine");
        }

        function test_builtin_not_removable() {
            const g = make();
            keyClick(Qt.Key_Space);     // X
            compare(removeSpy.count, 0);
            verify(!g.asking);
        }

        function test_user_removable() {
            const g = make();
            keyClick(Qt.Key_Right);
            keyClick(Qt.Key_Space);     // X
            verify(g.asking, "asks first");
            compare(g.answer, 1, "Cancel first: removing takes a deliberate move");
            keyClick(Qt.Key_Left);
            keyClick(Qt.Key_Return);    // A on Remove
            compare(removeSpy.count, 1);
            compare(removeSpy.signalArguments[0][0], "mine");
            verify(!g.asking);
        }

        function test_quick_x_a_keeps_it() {
            const g = make();
            keyClick(Qt.Key_Right);
            keyClick(Qt.Key_Space);
            keyClick(Qt.Key_Return);
            compare(removeSpy.count, 0);
        }

        function test_remove_cancelled() {
            const g = make();
            keyClick(Qt.Key_Right);
            keyClick(Qt.Key_Space);
            keyClick(Qt.Key_Escape);    // B: not removed, still in the gallery
            compare(removeSpy.count, 0);
            compare(closedSpy.count, 0);
            verify(!g.asking);
        }

        function test_names_are_plain_text() {
            const g = make();
            for (const n of ["cardName", "cardAuthor", "askTitle"]) {
                const t = findChild(g, n);
                verify(t, n);
                compare(t.textFormat, Text.PlainText, n);
            }
        }

        function test_back() {
            const g = make();
            keyClick(Qt.Key_Escape);
            compare(closedSpy.count, 1);
        }
    }
}
