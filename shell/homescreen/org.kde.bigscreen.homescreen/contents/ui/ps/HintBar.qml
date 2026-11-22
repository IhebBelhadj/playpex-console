// What the controller's buttons do here: one quiet line, bottom right, for
// every screen of the home (each says its own: `hints` of PsHome, the title
// page, Search, Downloads). The buttons are the input handler's
// (plasma-bigscreen inputhandler/sdlcontroller.cpp):
//
//   A Enter · B Escape (Back) · X Menu key · LB / RB Shift+Tab / Tab ·
//   Home (drawn as Playpex's mark): the Home overlay
//
//   hints: [{ button: "A" | "B" | "X" | "LB RB" | "home", label }]

import QtQuick
import "../theme"

Item {
    id: root

    property var hints: []
    property real u: 1

    implicitHeight: 96 * u

    // the ground fades to ink under it, so it reads over posters
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Qt.rgba(0.078, 0.078, 0.078, 0.85) }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 120 * root.u
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 8 * root.u
        spacing: 36 * root.u

        Repeater {
            model: root.hints
            Row {
                required property var modelData
                spacing: 12 * root.u
                visible: !!modelData.label

                // the button: a ring with its letter; the shoulders a pill; Home its house
                Rectangle {
                    id: glyph
                    readonly property bool pill: modelData.button === "LB RB"
                    anchors.verticalCenter: parent.verticalCenter
                    width: pill ? letter.implicitWidth + 22 * root.u : 34 * root.u
                    height: 34 * root.u
                    radius: height / 2
                    color: "transparent"
                    border.width: Math.max(1, Math.round(2 * root.u))
                    border.color: Qt.rgba(1, 1, 1, 0.55)
                    Text {
                        id: letter
                        anchors.centerIn: parent
                        visible: modelData.button !== "home"
                        text: modelData.button
                        color: PlaypexTheme.white
                        font.family: PlaypexTheme.fontBold
                        font.weight: PlaypexTheme.fontBoldWeight
                        font.pixelSize: Math.round((glyph.pill ? 15 : 17) * root.u)
                        font.letterSpacing: glyph.pill ? 1.5 * root.u : 0
                    }
                    // Home opens the console's menu: Playpex's mark
                    Image {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: 1.5 * root.u
                        visible: modelData.button === "home"
                        width: 16 * root.u
                        height: width
                        source: ConsoleTheme.mark
                        sourceSize.width: 48
                        fillMode: Image.PreserveAspectFit
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.label
                    color: PlaypexTheme.colorTextSecondary
                    font.family: PlaypexTheme.fontBook
                    font.weight: PlaypexTheme.fontBookWeight
                    font.pixelSize: Math.round(22 * root.u)
                }
            }
        }
    }
}
