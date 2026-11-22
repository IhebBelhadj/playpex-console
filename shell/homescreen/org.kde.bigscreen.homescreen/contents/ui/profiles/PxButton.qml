// Playpex's button (apps/tv/src/app/ui/atoms/px-button): a pill, a thin
// outline, muted text; focused: white with ink text. variant "filled" is
// the soft-white primary, "primary" a white outline. caps: spaced capitals.

import QtQuick
import "../theme"

Rectangle {
    id: root

    property string label: ""
    property string variant: "outline"     // outline | filled | primary
    property bool caps: true
    property bool large: false
    property bool focused: false
    property bool available: true
    // the label's colour, when the ground isn't Playpex's (transparent: the variant's)
    property color labelColor: "transparent"

    signal clicked()

    implicitWidth: text.implicitWidth + (large ? PlaypexTheme.dp(80) : PlaypexTheme.dp(68))
    implicitHeight: text.implicitHeight + PlaypexTheme.dp(24)
    opacity: available ? 1 : 0.4
    radius: height / 2
    scale: focused ? 1.04 : 1
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    color: focused ? PlaypexTheme.colorFocus
        : variant === "filled" ? PlaypexTheme.surfaceFillSoft : "transparent"
    border.width: PlaypexTheme.dp(1)
    border.color: focused ? PlaypexTheme.colorFocus
        : variant === "filled" ? PlaypexTheme.surfaceFillSoft
        : variant === "primary" ? PlaypexTheme.colorFocus : PlaypexTheme.colorOutline
    Behavior on color { ColorAnimation { duration: PlaypexTheme.durFast } }

    Text {
        id: text
        anchors.centerIn: parent
        text: root.caps ? root.label.toUpperCase() : root.label
        color: root.labelColor.a > 0 ? root.labelColor
            : root.focused || root.variant === "filled" ? PlaypexTheme.colorOnFocus
            : root.variant === "primary" ? PlaypexTheme.colorText : PlaypexTheme.colorTextMuted
        font.family: PlaypexTheme.fontBook
        font.weight: PlaypexTheme.fontBookWeight
        font.pixelSize: root.large ? PlaypexTheme.textLead : PlaypexTheme.textLabel
        font.letterSpacing: root.caps ? PlaypexTheme.dp(2) : 0
    }

    MouseArea {
        anchors.fill: parent
        onClicked: if (root.available) root.clicked()
    }
}
