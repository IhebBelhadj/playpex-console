// Playpex home: a pill button. Focused: a white pill with ink text
// (Playpex's focus); otherwise a quiet glass pill. With an `icon` (a name of
// icons/ui/) and no text: a round icon button (More: "more", the ⋯).

import QtQuick
import "../theme"

FocusScope {
    id: root

    property string text
    property string icon: ""
    property real u: 1
    signal clicked

    implicitWidth: !text && icon ? implicitHeight : Math.max(label.implicitWidth + 64 * u, 200 * u)
    implicitHeight: Math.round(60 * u)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.activeFocus ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.12)
        scale: root.activeFocus ? 1.04 : 1
        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Image {
            anchors.centerIn: parent
            visible: !root.text && root.icon.length > 0
            width: 28 * root.u
            height: width
            sourceSize.width: 64
            sourceSize.height: 64
            source: root.icon ? Qt.resolvedUrl("../../icons/ui/" + root.icon + (root.activeFocus ? "-ink" : "") + ".svg") : ""
        }
        Text {
            id: label
            anchors.centerIn: parent
            text: root.text
            color: root.activeFocus ? PlaypexTheme.ink : PlaypexTheme.white
            font.family: PlaypexTheme.fontBook
            font.weight: Font.Medium
            font.pixelSize: Math.round(23 * root.u)
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            root.forceActiveFocus();
            root.clicked();
        }
    }

    Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) root.clicked(); }
    Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) root.clicked(); }
}
