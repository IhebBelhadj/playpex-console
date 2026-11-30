// Playpex home: one app tile of the row. A rounded square of glass tinted
// by the icon's own colour; the focused one is bigger, lit, with a white
// ring (Playpex's focus). An amber dot under it while the app runs.
//
// The console's own apps (Media Manager, Downloads, Files, Add a game, the
// Library: `glyph`) are frosted glass with their white line icon instead
// (icons/ui/sys-<glyph>.svg); focused, a white tile with the icon in ink.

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
    // a console app: its icon (sys-<glyph>), on frosted glass
    property string glyph: ""
    // its name, on it (a console app's tile, when `labelled`: the focused one;
    // the small ones are the icon alone, centred)
    property string label: ""
    property bool labelled: false
    readonly property bool system: glyph !== ""
    // the glass: the home's shared copy of its backdrop, what it shows, and a
    // number that changes as the tile moves (to find its part again)
    property var glassSource: null
    property Item glassBehind: null
    property real glassRemap: 0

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
        shadow.color: root.current && !root.system ? Qt.rgba(root.tint.r * 0.4, root.tint.g * 0.4, root.tint.b * 0.4, 0.6) : Qt.rgba(0, 0, 0, 0.35)
        // dark glass, tinted by the icon: stronger when focused (a console
        // app: clear over its frosted pane, white when focused)
        readonly property real k: root.current ? 0.42 : 0.16
        color: root.system ? (root.current ? PlaypexTheme.white : "transparent")
            : Qt.rgba(0.17 + (root.tint.r - 0.17) * k, 0.17 + (root.tint.g - 0.17) * k, 0.18 + (root.tint.b - 0.18) * k, root.current ? 0.95 : 0.6)
        Behavior on color { ColorAnimation { duration: 200 } }
        border.width: root.current ? Math.max(2, Math.round(3 * root.u)) : root.system ? 0 : Math.max(1, Math.round(root.u))
        border.color: root.current ? PlaypexTheme.white : PlaypexTheme.surface1

        transform: Translate { id: shake }

        // a console app's frosted pane (under the white of its focus)
        GlassPane {
            anchors.fill: parent
            z: -1
            visible: root.system
            opacity: root.current ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
            radius: card.radius
            source: root.glassSource
            behind: root.glassBehind
            remap: root.glassRemap + root.width + root.height + shake.x
        }
        // as a quick settings tile: the icon top left, the name below
        Item {
            id: glyphFace
            anchors.fill: parent
            visible: root.system
            readonly property real pad: Math.round(Math.min(width, height) * 0.13)
            Image {
                x: root.labelled ? glyphFace.pad : (parent.width - width) / 2
                y: root.labelled ? glyphFace.pad : (parent.height - height) / 2
                width: Math.round(Math.min(parent.width, parent.height) * (root.labelled ? 0.26 : 0.36))
                height: width
                sourceSize.width: 128
                sourceSize.height: 128
                source: root.system ? Themes.iconFrom(Qt.resolvedUrl("../../icons/ui/"), "sys-" + root.glyph + (root.current ? "-ink" : "")) : ""
            }
            Text {
                visible: root.labelled
                x: glyphFace.pad
                width: parent.width - glyphFace.pad * 2
                anchors.bottom: parent.bottom
                anchors.bottomMargin: glyphFace.pad * 0.85
                text: root.label
                elide: Text.ElideRight
                color: root.current ? PlaypexTheme.ink : PlaypexTheme.white
                font.family: ConsoleTheme.displayFont
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600 })
                font.pixelSize: Math.max(Math.round(15 * root.u), Math.round(Math.min(parent.width, parent.height) * 0.12))
            }
        }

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
            visible: root.hasPoster && !root.system
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(Math.min(parent.width, parent.height) * 0.58)
            height: width
            source: root.iconSource
            isMask: root.mono
            color: root.mono ? PlaypexTheme.white : "transparent"
            visible: !root.hasPoster && !root.system
            opacity: root.current ? 1 : 0.85
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }
    }

    Rectangle {
        visible: root.running
        width: Math.round(7 * root.u)
        height: width
        radius: width / 2
        color: ConsoleTheme.accent                // --px-amber: on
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
