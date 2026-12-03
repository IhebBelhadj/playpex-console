// notify/ActionToast.qml: what a screen answers to a press, at its bottom
// (console notifications plan, Task 8)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/notify" as N

Item {
    id: stage
    width: 1920
    height: 1080

    Component { id: toastC; N.ActionToast { anchors.fill: parent; u: 1; life: 400 } }

    TestCase {
        name: "ActionToast"
        when: windowShown

        function test_show_and_go() {
            const t = createTemporaryObject(toastC, stage);
            t.show("Saved", false);
            compare(findChild(t, "toastText").text, "Saved");
            tryCompare(findChild(t, "toast"), "opacity", 1, 1000);
            tryCompare(findChild(t, "toast"), "opacity", 0, 1500);
        }

        function test_replace_restarts() {
            const t = createTemporaryObject(toastC, stage);
            t.show("A", false);
            wait(300);
            t.show("B", false);
            compare(findChild(t, "toastText").text, "B");
            wait(200);
            verify(findChild(t, "toast").opacity > 0, "still showing");
        }

        function test_error_dot() {
            const t = createTemporaryObject(toastC, stage);
            t.show("The server didn't take that", true);
            verify(findChild(t, "toastDot").visible);
            t.show("Saved", false);
            verify(!findChild(t, "toastDot").visible);
        }
    }
}
