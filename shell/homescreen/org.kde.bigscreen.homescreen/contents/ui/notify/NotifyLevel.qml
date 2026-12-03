// The volume, as it changes: a capsule (420u) at the top right, above any card:
// the speaker, a bar, the number (or "Muted").

import QtQuick
import "../theme"

Item {
    id: root

    property real value: 0          // 0..1.5 (1 = 100 %)
    property bool muted: false
    property bool showing: false
    property real u: 1
    property var translate: function (s) { return s; }

    // still on screen (going out included)
    readonly property bool onScreen: capsule.opacity > 0

    implicitWidth: capsule.width
    implicitHeight: capsule.height

    Rectangle {
        id: capsule
        width: 420 * root.u
        height: 88 * root.u
        radius: height / 2
        color: PlaypexTheme.surfacePaneSolid
        border.width: Math.max(1, Math.round(root.u))
        border.color: PlaypexTheme.colorLine
        opacity: root.showing ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.showing ? 160 : 260; easing.type: Easing.OutCubic } }

        Image {
            id: speaker
            x: 32 * root.u
            anchors.verticalCenter: parent.verticalCenter
            width: 36 * root.u
            height: width
            sourceSize: Qt.size(width, height)
            source: Qt.resolvedUrl("../../icons/ui/" + (root.muted || root.value <= 0 ? "sys-volume-muted" : "sys-volume") + ".svg")
        }
        Rectangle {
            id: bar
            objectName: "levelBar"
            x: speaker.x + speaker.width + 20 * root.u
            anchors.verticalCenter: parent.verticalCenter
            width: 200 * root.u
            height: 8 * root.u
            radius: 4 * root.u
            color: PlaypexTheme.surface3
            opacity: root.muted ? 0.4 : 1
            Rectangle {
                objectName: "levelFill"
                width: Math.max(0, Math.min(1, root.value)) * bar.width
                height: parent.height
                radius: parent.radius
                color: PlaypexTheme.white
                Behavior on width { NumberAnimation { duration: PlaypexTheme.durFast } }
            }
        }
        Text {
            objectName: "levelValue"
            anchors.left: bar.right
            anchors.leftMargin: 20 * root.u
            anchors.right: parent.right
            anchors.rightMargin: 32 * root.u
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: root.muted ? root.translate("Muted") : String(Math.round(root.value * 100))
            color: PlaypexTheme.colorText
            font.family: PlaypexTheme.fontBold
            font.weight: PlaypexTheme.fontBoldWeight
            font.pixelSize: Math.round(26 * root.u)
            font.features: { "tnum": 1 }
        }
    }
}
