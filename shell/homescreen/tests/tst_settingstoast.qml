// settings/SettingsScreen.qml and files/FileExplorer.qml: the same answer
// twice shows twice (console notifications, review fix)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/settings" as S
import "../org.kde.bigscreen.homescreen/contents/ui/files" as F

Item {
    id: stage
    width: 1920
    height: 1080

    Component { id: settingsC; S.SettingsScreen { anchors.fill: parent } }
    Component { id: filesC; F.FileExplorer { anchors.fill: parent } }

    TestCase {
        name: "SettingsToast"
        when: windowShown

        function twice(screen) {
            const text = findChild(screen, "toastText"), pill = findChild(screen, "toast");
            screen.message = "Saved";
            compare(text.text, "Saved");
            text.text = "";                       // the pill has said it and gone
            screen.message = "Saved";
            compare(text.text, "Saved", "said again");
        }

        function test_settings_twice() { twice(createTemporaryObject(settingsC, stage)); }
        function test_files_twice() { twice(createTemporaryObject(filesC, stage)); }
    }
}
