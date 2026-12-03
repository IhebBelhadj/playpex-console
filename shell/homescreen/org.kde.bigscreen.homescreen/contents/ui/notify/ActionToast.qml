// What a screen answers to what you just did in it ("Saved", "Forgot
// Home-Wifi", "The server didn't take that"): a dark pill at the bottom of
// that screen, a few seconds. (What happens on its own, wherever you are,
// is a notification at the top right: Notify.qml.) A newer answer takes the
// pill's place at once; one that went wrong has a red dot before it.
//
//   show(text, isError)

import QtQuick
import "../theme"

Item {
    id: root

    property real u: height / 1080
    property int life: 4000

    property bool on: false
    property bool isError: false

    function show(text, isError) {
        label.text = text;
        root.isError = !!isError;
        root.on = true;
        timer.interval = root.life;
        timer.restart();
    }

    Timer { id: timer; onTriggered: root.on = false }

    Rectangle {
        id: pill
        objectName: "toast"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 120 * root.u
        width: Math.min(content.implicitWidth + 64 * root.u, root.width * 0.7)
        height: 72 * root.u
        radius: height / 2
        color: PlaypexTheme.surfacePaneSolid
        border.width: Math.max(1, Math.round(root.u))
        border.color: PlaypexTheme.colorLine
        opacity: root.on ? 1 : 0
        visible: root.on || opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.on ? 200 : 300; easing.type: root.on ? Easing.OutCubic : Easing.InCubic } }

        Row {
            id: content
            anchors.centerIn: parent
            spacing: 16 * root.u
            Rectangle {
                objectName: "toastDot"
                visible: root.isError
                anchors.verticalCenter: parent.verticalCenter
                width: 12 * root.u
                height: width
                radius: width / 2
                color: PlaypexTheme.red
            }
            Text {
                id: label
                objectName: "toastText"
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, root.width * 0.7 - 64 * root.u - (root.isError ? 28 * root.u : 0))
                elide: Text.ElideRight
                textFormat: Text.PlainText
                color: PlaypexTheme.colorText
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(24 * root.u)
            }
        }
    }
}
