// games/AddGame.qml: Edit the game keeps to the game; its pictures are in
// "Edit how it looks" (console polish plan, Task 5)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/games" as Games

Item {
    id: stage
    width: 1920
    height: 1080

    Component { id: addComponent; Games.AddGame { anchors.fill: parent } }

    TestCase {
        name: "AddGame"
        when: windowShown

        function keys(a) { return a.rows.map(r => r.key); }

        function test_edit_has_no_pictures() {
            const add = createTemporaryObject(addComponent, stage);
            verify(add);
            add.mode = "edit";
            add.slug = "hollow-knight";
            const k = keys(add);
            verify(k.indexOf("poster") < 0 && k.indexOf("backdrop") < 0 && k.indexOf("logo") < 0, k.join(","));
            verify(add.buttons.some(b => b.key === "look"), JSON.stringify(add.buttons));
        }

        function test_add_keeps_pictures() {
            const add = createTemporaryObject(addComponent, stage);
            add.mode = "add";
            add.slug = "";
            const k = keys(add);
            verify(k.indexOf("poster") >= 0 && k.indexOf("logo") >= 0, k.join(","));
        }

        function test_look_keeps_pictures() {
            const add = createTemporaryObject(addComponent, stage);
            add.mode = "look";
            verify(keys(add).indexOf("backdrop") >= 0);
        }
    }
}
