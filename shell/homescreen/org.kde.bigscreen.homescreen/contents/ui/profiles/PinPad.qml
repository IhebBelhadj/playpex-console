// Playpex's PIN pad (apps/tv/src/app/pin-pad), for the console: the
// profile's picture, a title, four boxes, the number keys. Arrows move on
// the keys, A presses one; digits and Backspace also come straight from a
// keyboard or a remote; B (Back, Escape) cancels.
//
// Emits `completed(pin)` once four digits are in and waits (`busy`) for the
// answer: `fail(message)` shakes and clears, `reset()` starts again.

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"

FocusScope {
    id: root

    property string avatar: ""
    property string title: ""
    property string subtitle: ""
    property string error: ""
    property bool busy: false
    property var sounds: null

    readonly property int length: 4
    property string digits: ""
    readonly property var keys: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "cancel", "0", "del"]
    property int index: 0

    signal completed(string pin)
    signal cancelled()

    function play(effect) {
        if (root.sounds) root.sounds.play(effect);
    }

    function reset() {
        root.digits = "";
        root.error = "";
        root.busy = false;
    }

    function fail(message) {
        root.digits = "";
        root.error = message;
        root.busy = false;
        shake.restart();
    }

    function press(key) {
        if (root.busy) {
            return;
        }
        if (key === "cancel") {
            root.cancelled();
            return;
        }
        if (key === "del") {
            root.digits = root.digits.slice(0, -1);
            return;
        }
        if (root.digits.length >= root.length) {
            return;
        }
        root.error = "";
        root.digits += key;
        if (root.digits.length === root.length) {
            root.busy = true;
            root.completed(root.digits);
        }
    }

    Keys.onPressed: (event) => {
        if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
            root.play(root.sounds && root.sounds.move);
            root.press(String(event.key - Qt.Key_0));
            event.accepted = true;
        } else if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) {
            root.play(root.sounds && root.sounds.back);
            root.press("del");
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
            root.play(root.sounds && root.sounds.back);
            root.cancelled();
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Select || event.key === Qt.Key_Space) {
            if (!event.isAutoRepeat) {
                root.play(root.sounds && root.sounds.select);
                root.press(root.keys[root.index]);
            }
            event.accepted = true;
        }
    }
    Keys.onLeftPressed: move(-1, 0)
    Keys.onRightPressed: move(1, 0)
    Keys.onUpPressed: move(0, -1)
    Keys.onDownPressed: move(0, 1)

    function move(dx, dy) {
        const col = root.index % 3, rowNo = Math.floor(root.index / 3);
        const c = col + dx, r = rowNo + dy;
        if (c < 0 || c > 2 || r < 0 || r > 3) {
            root.play(root.sounds && root.sounds.edge);
            return;
        }
        root.play(root.sounds && root.sounds.move);
        root.index = r * 3 + c;
    }

    // Playpex's full-screen panel ground
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.scrimPanel
    }

    Column {
        id: panel
        anchors.centerIn: parent
        spacing: 0

        // the profile's picture, round and ringed as on "Choose a profile"
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: PlaypexTheme.dp(132)
            height: width
            visible: root.avatar !== ""
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: PlaypexTheme.dp(3)
                border.color: PlaypexTheme.white
            }
            ProfileAvatar {
                anchors.centerIn: parent
                width: parent.width - PlaypexTheme.dp(16)
                height: width
                avatar: root.avatar
            }
        }
        Item { width: 1; height: PlaypexTheme.dp(28); visible: root.avatar !== "" }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.title
            color: PlaypexTheme.colorText
            font.family: PlaypexTheme.fontBold
            font.weight: PlaypexTheme.fontBoldWeight
            font.pixelSize: PlaypexTheme.textLarge
        }
        Item { width: 1; height: PlaypexTheme.dp(12) }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.subtitle
            visible: text !== ""
            color: PlaypexTheme.colorTextSecondary
            font.family: PlaypexTheme.fontLight
            font.weight: PlaypexTheme.fontLightWeight
            font.pixelSize: PlaypexTheme.textLead
        }
        Item { width: 1; height: PlaypexTheme.dp(40) }

        Row {
            id: boxes
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: PlaypexTheme.dp(16)
            transform: Translate { id: shakeShift }

            Repeater {
                model: root.length
                Rectangle {
                    required property int index
                    readonly property bool filled: root.digits.length > index
                    readonly property bool current: root.digits.length === index && !root.busy
                    width: PlaypexTheme.dp(72)
                    height: width
                    radius: PlaypexTheme.radiusM
                    color: "transparent"
                    border.width: PlaypexTheme.dp(2)
                    border.color: current ? PlaypexTheme.white : filled ? PlaypexTheme.colorOutline : PlaypexTheme.grey4
                    scale: current ? 1.06 : 1
                    Behavior on scale { NumberAnimation { duration: PlaypexTheme.durFast } }
                    Behavior on border.color { ColorAnimation { duration: PlaypexTheme.durFast } }

                    Rectangle {
                        anchors.centerIn: parent
                        width: PlaypexTheme.dp(16)
                        height: width
                        radius: width / 2
                        color: PlaypexTheme.white
                        visible: parent.filled
                    }
                }
            }
        }

        // the error's line, always the same height: the keys never move up
        // under the boxes (the focused key zooms into this room)
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: boxes.width
            height: PlaypexTheme.dp(64)
            Text {
                anchors.centerIn: parent
                text: root.error
                color: PlaypexTheme.colorError
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: PlaypexTheme.textLabel
            }
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 3
            spacing: PlaypexTheme.dp(12)

            Repeater {
                model: root.keys
                Rectangle {
                    id: key
                    required property string modelData
                    required property int index
                    readonly property bool focused: root.activeFocus && root.index === index
                    width: PlaypexTheme.dp(96)
                    height: PlaypexTheme.dp(64)
                    radius: PlaypexTheme.radiusM
                    color: focused ? PlaypexTheme.colorFocus : PlaypexTheme.surface1
                    scale: focused ? PlaypexTheme.zoomKey : 1
                    Behavior on scale { NumberAnimation { duration: PlaypexTheme.durQuick } }
                    Behavior on color { ColorAnimation { duration: PlaypexTheme.durQuick } }

                    Text {
                        anchors.centerIn: parent
                        visible: key.modelData !== "del"
                        text: key.modelData === "cancel" ? "Cancel" : key.modelData
                        color: key.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSoft
                        font.family: PlaypexTheme.fontBook
                        font.weight: PlaypexTheme.fontBookWeight
                        font.pixelSize: key.modelData === "cancel" ? PlaypexTheme.textLabel : PlaypexTheme.textHeadline
                    }
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        visible: key.modelData === "del"
                        width: PlaypexTheme.dp(30)
                        height: width
                        source: Qt.resolvedUrl("../../icons/keyboardDelete.svg")
                        isMask: true
                        color: key.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSoft
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.index = key.index; root.press(key.modelData); }
                    }
                }
            }
        }
    }

    SequentialAnimation {
        id: shake
        // Playpex's shake: .35 s, 10 dp each way
        NumberAnimation { target: shakeShift; property: "x"; to: -PlaypexTheme.dp(10); duration: 70 }
        NumberAnimation { target: shakeShift; property: "x"; to: PlaypexTheme.dp(10); duration: 70 }
        NumberAnimation { target: shakeShift; property: "x"; to: -PlaypexTheme.dp(10); duration: 70 }
        NumberAnimation { target: shakeShift; property: "x"; to: PlaypexTheme.dp(10); duration: 70 }
        NumberAnimation { target: shakeShift; property: "x"; to: 0; duration: 70 }
    }
}
