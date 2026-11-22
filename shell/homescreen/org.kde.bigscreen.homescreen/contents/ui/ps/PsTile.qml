// Playpex home: one app tile of the row. A rounded square of glass tinted
// by the icon's own colour; the focused one is bigger, lit, with a white
// ring (Playpex's focus). An amber dot under it while the app runs.

import QtQuick
import "../theme"
import QtQuick.Effects
import org.kde.kirigami as Kirigami

Item {
    id: root

    property var iconSource
    // the app's own art for its tile (fills it), when it has some
    property url poster
    readonly property bool hasPoster: posterImage.status === Image.Ready
    property bool current: false
    property bool running: false
    property real u: 1                  // one design pixel (1080p)
    // the dominant colour of the icon, for the tile and the home's ambience
    // the colour the tile's glass takes (the home passes the focused app's;
    // tiles don't read their icons' colours themselves: Kirigami's ImageColors
    // crashes when a tile is destroyed while it is still reading)
    property color tint: Qt.rgba(1, 1, 1, 0.2)
    // a symbolic icon drawn in white (the Home card's house)
    property bool mono: false

    // a short shake at the end of the row
    function bump(direction) {
        bumpAnim.direction = direction;
        bumpAnim.restart();
    }


    Kirigami.ShadowedRectangle {
        id: card
        anchors.fill: parent
        radius: Math.min(width, height) * 0.14
        shadow.size: root.current ? 36 * root.u : 8 * root.u
        shadow.yOffset: root.current ? 14 * root.u : 4 * root.u
        shadow.color: root.current ? Qt.rgba(root.tint.r * 0.4, root.tint.g * 0.4, root.tint.b * 0.4, 0.6) : Qt.rgba(0, 0, 0, 0.35)
        // dark glass, tinted by the icon: stronger when focused
        readonly property real k: root.current ? 0.42 : 0.16
        color: Qt.rgba(0.17 + (root.tint.r - 0.17) * k, 0.17 + (root.tint.g - 0.17) * k, 0.18 + (root.tint.b - 0.18) * k, root.current ? 0.95 : 0.6)
        Behavior on color { ColorAnimation { duration: 260 } }
        border.width: root.current ? Math.max(2, Math.round(3 * root.u)) : Math.max(1, Math.round(root.u))
        border.color: root.current ? PlaypexTheme.white : PlaypexTheme.surface1

        transform: Translate { id: shake }

        // the poster, its corners rounded like the tile's
        Image {
            id: posterImage
            anchors.fill: parent
            anchors.margins: card.border.width
            source: root.poster
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: Math.max(512, width * 1.5)
            visible: false
        }
        Rectangle {
            id: posterMask
            anchors.fill: posterImage
            radius: Math.max(0, card.radius - card.border.width)
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            anchors.fill: posterImage
            source: posterImage
            maskEnabled: true
            maskSource: posterMask
            visible: root.hasPoster
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(Math.min(parent.width, parent.height) * 0.58)
            height: width
            source: root.iconSource
            isMask: root.mono
            color: root.mono ? PlaypexTheme.white : "transparent"
            visible: !root.hasPoster
            opacity: root.current ? 1 : 0.85
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }
    }

    Rectangle {
        visible: root.running
        width: Math.round(7 * root.u)
        height: width
        radius: width / 2
        color: PlaypexTheme.amber                // --px-amber: on
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: Math.round(10 * root.u)
    }

    SequentialAnimation {
        id: bumpAnim
        property real direction: 1
        NumberAnimation { target: shake; property: "x"; to: 10 * root.u * bumpAnim.direction; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: shake; property: "x"; to: -4 * root.u * bumpAnim.direction; duration: 90; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: 110; easing.type: Easing.OutQuad }
    }
}
