/*
    Playpex Console's splash, shown by ksplash while the session starts:
    Playpex's ink and a warm glow opening on it. ksplash closes as soon as
    the session is ready (a couple of seconds), too soon for the boot
    sequence, so the home plays that itself from this same picture
    (homescreen/…/contents/ui/boot/BootSequence.qml).

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root
    color: "#141414"            // --px-ink
    anchors.fill: parent

    // ksplash's startup stages (unused: nothing here counts them)
    property int stage

    Shape {
        id: glow
        anchors.fill: parent
        opacity: 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: root.width / 2; centerY: root.height * 0.47
                focalX: centerX; focalY: centerY
                centerRadius: root.height * 0.75 * 0.6
                GradientStop { position: 0; color: Qt.rgba(1, 0.76, 0.03, 0.13) }     // --px-amber
                GradientStop { position: 0.45; color: Qt.rgba(1, 0.76, 0.03, 0.04) }
                GradientStop { position: 1; color: "transparent" }
            }
            startX: 0; startY: 0
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }
        }
        NumberAnimation on opacity { from: 0; to: 1; duration: 1600; easing.type: Easing.OutCubic }
    }
}
