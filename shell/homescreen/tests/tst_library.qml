// ps/PsLibrary.qml: the grid scrolls to the focused app (Down past the
// visible rows brings them up), and back up again
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/ps" as Ps

Item {
    id: stage
    width: 1920
    height: 1080

    Component { id: soundsComponent; Ps.PsSounds { enabled: false } }
    Component {
        id: libraryComponent
        Ps.PsLibrary {
            anchors.fill: parent
            translate: s => s
        }
    }

    TestCase {
        name: "Library"
        when: windowShown

        function makeApps(n) {
            const list = [];
            for (let i = 0; i < n; i++)
                list.push({ id: "app" + i, name: "App " + i, icon: "", category: "apps" });
            return list;
        }

        function open() {
            const library = createTemporaryObject(libraryComponent, stage);
            verify(library);
            library.sounds = createTemporaryObject(soundsComponent, stage);
            library.apps = makeApps(60);       // 12 rows of 5: more than fit
            library.show("all");
            tryVerify(() => library.open);
            return library;
        }

        function grid(library) { return findChild(library, "libraryGrid"); }

        // the focused tile is inside the grid's visible area
        function onScreen(g) {
            const cell = g.currentItem;
            return cell && cell.y >= g.contentY - 1 && cell.y + cell.height <= g.contentY + g.height + 1;
        }

        function test_down_scrolls_to_the_focused_app() {
            const library = open();
            const g = grid(library);
            verify(g, "the grid (objectName libraryGrid)");
            verify(g.activeFocus);
            compare(g.contentY, g.originY);
            for (let i = 0; i < 9; i++)
                keyClick(Qt.Key_Down);
            compare(g.currentIndex, 45);
            tryVerify(() => onScreen(g), 2000, "row 10's tile is scrolled into view");
            verify(g.contentY > g.originY);
        }

        function test_up_scrolls_back() {
            const library = open();
            const g = grid(library);
            for (let i = 0; i < 11; i++)
                keyClick(Qt.Key_Down);
            tryVerify(() => onScreen(g), 2000);
            for (let i = 0; i < 11; i++)
                keyClick(Qt.Key_Up);
            compare(g.currentIndex, 0);
            tryVerify(() => onScreen(g) && Math.abs(g.contentY - g.originY) < 1, 2000, "back at the top");
        }
    }
}
