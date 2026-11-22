/*
    Playpex splash for Plasma Bigscreen: the Playpex mark on the app's ink
    ground, and a thin amber line for progress (amber means progress in
    Playpex). Based on org.kde.plasma.bigscreen's splash.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    color: "#141414"            // --px-ink
    anchors.fill: parent

    // ksplash counts the session's startup stages up to 6
    property int stage
    readonly property real progress: Math.min(1, Math.max(0, stage / 6))

    onStageChanged: {
        if (stage == 1) {
            fadeIn.running = true;
        }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        Image {
            id: logo
            asynchronous: true
            source: "images/logo.svg"
            // the mark's weight sits on its left: centred by eye, it goes
            // ~5.5 % of its width to the right of the geometric centre
            readonly property real size: Math.round(Math.min(root.width, root.height) * 0.2)
            sourceSize.width: size
            sourceSize.height: size
            width: size
            height: size * 677.16 / 762
            fillMode: Image.PreserveAspectFit
            x: (root.width - width) / 2 + width * 0.055
            y: (root.height - height) / 2 - root.height * 0.03
        }

        // progress: a short track under the mark, filling in amber
        Rectangle {
            id: track
            width: logo.width * 1.1
            height: Math.max(2, Math.round(root.height / 360))
            radius: height / 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: logo.y + logo.height + root.height * 0.07
            color: Qt.rgba(1, 1, 1, 0.22)           // --px-color-progress-track

            Rectangle {
                width: parent.width * root.progress
                height: parent.height
                radius: parent.radius
                color: "#ffc107"                    // --px-amber
                Behavior on width {
                    NumberAnimation { duration: 600; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    OpacityAnimator {
        id: fadeIn
        target: content
        from: 0
        to: 1
        duration: 600
        easing.type: Easing.OutCubic
    }
}
