// What the controller's buttons do here: one quiet line, bottom right, for
// every screen of the home (each says its own: `hints` of PsHome, the title
// page, Search, Downloads). The buttons are the input handler's
// (plasma-bigscreen inputhandler/sdlcontroller.cpp):
//
//   A Enter · B Escape (Back) · X Menu key · LB / RB Shift+Tab / Tab ·
//   Home (drawn as Playpex's mark): the Home overlay
//
//   hints: [{ button: "A" | "B" | "X" | "LB RB" | "home", label, hold?, keyboard? }]
//
// The buttons are the device in use (theme/InputMode.qml): the controller's;
// with a keyboard Enter, Esc, Space and Tab as keycaps (a hint's `keyboard`
// names another key); with the mouse a click
// for A.
//
// A hint with `hold` is a long press: `holdProgress` (0–1) draws round its
// button while it is held.

import QtQuick
import QtQuick.Shapes
import "../theme"

Item {
    id: root

    property var hints: []
    property real u: 1
    // the ink fade under it (off where the ground is ink already)
    property bool ground: true
    property real holdProgress: 0

    implicitHeight: 96 * u

    // the ground fades to ink under it, so it reads over posters
    Rectangle {
        anchors.fill: parent
        visible: root.ground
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
                spacing: 14 * root.u
                visible: !!modelData.label

                // the button: a white disc with its letter in ink, readable across
                // the room; the shoulders a pill; Home the mark. A keyboard's: a
                // white keycap with the key's name; the mouse's: a mouse
                Rectangle {
                    id: glyph
                    readonly property bool keys: !InputMode.controller
                    readonly property bool click: InputMode.mouse && modelData.button === "A"
                    readonly property string label: !keys ? modelData.button
                        : modelData.keyboard || ({ "A": "Enter", "B": "Esc", "X": "Space", "LB RB": "Tab" })[modelData.button] || modelData.button
                    readonly property bool pill: !keys && modelData.button === "LB RB"
                    anchors.verticalCenter: parent.verticalCenter
                    width: click ? 40 * root.u
                        : keys ? Math.max(40 * root.u, letter.implicitWidth + 24 * root.u)
                        : pill ? letter.implicitWidth + 26 * root.u : 40 * root.u
                    height: 40 * root.u
                    radius: keys && !click ? 9 * root.u : height / 2
                    color: PlaypexTheme.white
                    Image {
                        anchors.centerIn: parent
                        visible: glyph.click
                        width: 26 * root.u
                        height: width
                        sourceSize.width: 64
                        sourceSize.height: 64
                        source: Qt.resolvedUrl("../../icons/mouse-ink.svg")
                    }
                    Text {
                        id: letter
                        anchors.centerIn: parent
                        visible: modelData.button !== "home" && !glyph.click
                        text: glyph.label
                        color: PlaypexTheme.ink
                        font.family: PlaypexTheme.fontBold
                        font.weight: PlaypexTheme.fontBoldWeight
                        font.pixelSize: Math.round((glyph.pill || glyph.keys ? 17 : 21) * root.u)
                        font.letterSpacing: glyph.pill ? 1.5 * root.u : 0
                    }
                    // a long press: a ring fills round the button as it is held
                    Shape {
                        visible: !!modelData.hold && root.holdProgress > 0
                        anchors.centerIn: parent
                        width: parent.width + 12 * root.u
                        height: width
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: PlaypexTheme.white
                            strokeWidth: Math.max(2, 3 * root.u)
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: (glyph.width + 12 * root.u) / 2
                                centerY: centerX
                                radiusX: centerX - 2 * root.u
                                radiusY: radiusX
                                startAngle: -90
                                sweepAngle: 360 * root.holdProgress
                            }
                        }
                    }
                    // Home opens the console's menu: Playpex's mark
                    Image {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: 1.5 * root.u
                        visible: modelData.button === "home"
                        width: 19 * root.u
                        height: width
                        source: ConsoleTheme.markInk
                        sourceSize.width: 48
                        fillMode: Image.PreserveAspectFit
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.label
                    color: PlaypexTheme.colorTextSoft
                    font.family: PlaypexTheme.fontBook
                    font.weight: PlaypexTheme.fontBookWeight
                    font.pixelSize: Math.round(24 * root.u)
                }
            }
        }
    }
}
