// One tile of Watch's rows, in the TV home layout: a landscape picture in
// full colour; focused, it grows a little and gets a white ring, and once
// the focus rests (`showText`) its name and what it is show under it.
// Continue watching's tiles carry the amber line of where you are.

import QtQuick
import "cover.js" as Cover
import "../theme"

Item {
    id: tile

    property real u: 1
    property url image: ""
    property url fallbackImage: ""      // the poster, when there's no landscape picture
    property string title: ""
    property string subtitle: ""
    property real progress: -1          // 0..1, or -1: no line
    property bool focused: false
    property bool showText: false

    signal clicked()

    readonly property real radius: 12 * u
    property bool imageFailed: false
    onImageChanged: imageFailed = false
    function ms(d) { return PlaypexTheme.reduceMotion ? 0 : d; }

    width: 320 * u
    height: 180 * u
    z: focused ? 2 : 1

    Item {
        id: art
        objectName: "tileArt"
        anchors.fill: parent
        scale: tile.focused ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: tile.ms(200); easing.type: Easing.OutCubic } }

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: tile.radius
            color: PlaypexTheme.surfaceTile

            Image {
                id: picture
                anchors.fill: parent
                // the landscape picture, else (none, or it failed) the poster
                source: tile.image != "" && !tile.imageFailed ? tile.image : tile.fallbackImage
                onStatusChanged: if (status === Image.Error && source == tile.image) tile.imageFailed = true
                visible: false
                asynchronous: true
                cache: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: Math.ceil(tile.width * 1.08)
            }
            ShaderEffect {
                anchors.fill: parent
                visible: picture.status === Image.Ready
                property variant source: picture
                property real radius: frame.radius
                property size size: Qt.size(width, height)
                property real saturation: 1
                // the part of the picture that covers the frame (no stretching)
                property vector4d crop: Cover.vec(picture.implicitWidth, picture.implicitHeight, width, height, 0.5)
                fragmentShader: Qt.resolvedUrl("../../shaders/card.frag.qsb")
            }

            // a poster or no picture: the name on the tile, over a dark foot
            Rectangle {
                anchors.fill: parent
                radius: frame.radius
                visible: picture.status !== Image.Ready || picture.source == tile.fallbackImage
                gradient: Gradient {
                    GradientStop { position: 0.45; color: "transparent" }
                    GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.82) }
                }
                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 16 * tile.u
                    anchors.bottomMargin: (tile.progress >= 0 ? 26 : 16) * tile.u
                    text: tile.title
                    color: PlaypexTheme.white
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                    font.family: PlaypexTheme.fontBold
                    font.weight: PlaypexTheme.fontBoldWeight
                    font.pixelSize: Math.round(22 * tile.u)
                }
            }

            // where you are (Continue watching)
            Rectangle {
                visible: tile.progress >= 0
                x: 12 * tile.u
                y: parent.height - height - 12 * tile.u
                width: parent.width - 24 * tile.u
                height: 4 * tile.u
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.3)
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, tile.progress))
                    height: parent.height
                    radius: parent.radius
                    color: ConsoleTheme.accent
                }
            }
        }

        // the focus: a white ring just outside
        Rectangle {
            anchors.fill: parent
            anchors.margins: -7 * tile.u
            radius: tile.radius + 7 * tile.u
            color: "transparent"
            border.width: 3 * tile.u
            border.color: PlaypexTheme.white
            visible: tile.focused
        }
    }

    // its name and what it is, under it, once the focus rests
    Column {
        id: words
        objectName: "tileName"
        y: tile.height + 16 * tile.u
        width: tile.width * 1.5
        spacing: 4 * tile.u
        opacity: 0
        visible: opacity > 0
        NumberAnimation { id: wordsIn; target: words; property: "opacity"; to: 1; duration: tile.ms(200); easing.type: Easing.OutCubic }

        Text {
            width: parent.width
            text: tile.title
            color: PlaypexTheme.white
            elide: Text.ElideRight
            font.family: PlaypexTheme.fontBold
            font.weight: PlaypexTheme.fontBoldWeight
            font.pixelSize: Math.round(24 * tile.u)
        }
        Text {
            width: parent.width
            visible: text.length > 0
            text: tile.subtitle
            color: PlaypexTheme.colorTextMuted
            elide: Text.ElideRight
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: Math.round(20 * tile.u)
            font.features: { "tnum": 1 }
        }
    }
    // in after the rest; gone at once when the focus moves on
    onShowTextChanged: {
        wordsIn.stop();
        if (showText) wordsIn.start();
        else words.opacity = 0;
    }

    MouseArea {
        anchors.fill: parent
        onClicked: tile.clicked()
    }
}
