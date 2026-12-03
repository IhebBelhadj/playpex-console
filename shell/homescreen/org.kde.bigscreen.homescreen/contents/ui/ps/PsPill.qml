// The console's pill button, as Games' Open / Close (PsButton) but driven
// from outside (`focused`), for screens that keep their own focus (the title
// page, Downloads, Files). Unfocused: frosted glass (GlassPane), white
// label; focused: white, ink label, a small lift.
//
//   icon      a name of icons/ui/ (white, or -ink on the white pill)
//   text      the label; none: a round icon button
//   large     the screen's main action (taller, larger type)
//   progress  0–1: a thin amber line inside the pill (how far in); < 0: none

import QtQuick
import "../theme"

Item {
    id: root

    property string text: ""
    property string icon: ""
    property bool focused: false
    property bool large: false
    property real progress: -1
    property bool available: true
    property real u: 1
    signal clicked()

    readonly property real h: Math.round((large ? 72 : 60) * u)
    readonly property bool round: text.length === 0
    implicitHeight: h
    implicitWidth: round ? h : row.implicitWidth + (large ? 64 : 52) * u
    opacity: available ? 1 : 0.4

    Item {
        id: body
        anchors.fill: parent
        scale: root.focused ? 1.04 : 1
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        GlassPane {
            anchors.fill: parent
            radius: height / 2
            tint: 0.06
            opacity: root.focused ? 0 : 1
        }
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: PlaypexTheme.white
            opacity: root.focused ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: (root.large ? 14 : 12) * root.u
            Image {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.icon.length > 0
                width: (root.large ? 28 : 26) * root.u
                height: width
                sourceSize.width: 64
                sourceSize.height: 64
                source: root.icon ? Themes.iconFrom(Qt.resolvedUrl("../../icons/ui/"), root.icon + (root.focused ? "-ink" : "")) : ""
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.round
                text: root.text
                color: root.focused ? PlaypexTheme.ink : PlaypexTheme.white
                font.family: ConsoleTheme.displayFont
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600 })
                font.pixelSize: Math.round((root.large ? 28 : 24) * root.u)
            }
        }

        // how far in: amber, inside the pill's lower curve
        Rectangle {
            visible: root.progress >= 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 9 * root.u
            width: parent.width - parent.height
            height: Math.max(2, Math.round(4 * root.u))
            radius: height / 2
            color: root.focused ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.2)
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.progress))
                height: parent.height
                radius: height / 2
                color: ConsoleTheme.accent
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: if (root.available) root.clicked()
    }
}
