// A profile's picture on the console: the avatar (Playpex's ids,
// avatar-01 … avatar-12), round, with an optional ring.

import QtQuick
import Qt5Compat.GraphicalEffects as GE
import "../theme"

Item {
    id: root

    property string avatar: "avatar-01"
    property real radius: Math.min(width, height) / 2
    // the ring around it (Playpex: a 4 dp white border on the focused tile)
    property real ringWidth: 0
    property color ringColor: PlaypexTheme.colorFocus

    implicitWidth: PlaypexTheme.dp(160)
    implicitHeight: implicitWidth

    Image {
        id: picture
        anchors.fill: parent
        source: ConsoleTheme.avatar(root.avatar)
        sourceSize.width: Math.ceil(width * 1.2)
        sourceSize.height: Math.ceil(height * 1.2)
        smooth: true
        visible: false
    }
    Rectangle {
        id: shape
        anchors.fill: parent
        radius: root.radius
        visible: false
    }
    GE.OpacityMask {
        anchors.fill: parent
        source: picture
        maskSource: shape
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: root.ringWidth
        border.color: root.ringColor
        visible: root.ringWidth > 0
    }
}
