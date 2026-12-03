// One card of Watch, as Playpex TV's px-card draws a section row's: the
// picture a little dim and grey until focused, then in full colour and 10 %
// larger. `wide` cards (Continue watching, apps, episodes) carry their words
// on the picture, over a dark foot, and the amber line of where you are.

import QtQuick
import "cover.js" as Cover
import org.kde.kirigami as Kirigami
import "../theme"

Item {
    id: card

    property real u: 1
    property url image: ""
    property bool wide: false
    property bool focused: false
    property bool dimmed: false         // a row without the focus
    property string title: ""
    property string subtitle: ""
    property real progress: -1          // 0..1, or -1: no line
    property bool watched: false
    property var iconSource: ""         // an app without art: its icon

    signal clicked()

    width: wide ? 400 * u : 180 * u
    height: wide ? 225 * u : 270 * u
    z: focused ? 2 : 1

    Item {
        id: art
        anchors.fill: parent
        scale: card.focused ? PlaypexTheme.zoomCard : 1
        opacity: card.focused ? 1 : card.dimmed ? 0.45 : 0.75
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: PlaypexTheme.radiusM
            color: PlaypexTheme.surfaceTile

            Image {
                id: picture
                anchors.fill: parent
                source: card.image
                visible: false
                asynchronous: true
                cache: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: Math.ceil(card.width * PlaypexTheme.zoomCard)
                sourceSize.height: Math.ceil(card.height * PlaypexTheme.zoomCard)
            }
            // Playpex's unfocused card: saturate(.6); the corners rounded
            ShaderEffect {
                anchors.fill: parent
                visible: picture.status === Image.Ready
                property variant source: picture
                property real radius: frame.radius
                property size size: Qt.size(width, height)
                property real saturation: card.focused ? 1 : 0.6
                Behavior on saturation { NumberAnimation { duration: 200 } }
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 300 } }
                // the part of the picture that covers the frame (no stretching)
                property vector4d crop: Cover.vec(picture.implicitWidth, picture.implicitHeight, width, height, 0.5)
                fragmentShader: Qt.resolvedUrl("../../shaders/card.frag.qsb")
            }

            Kirigami.Icon {
                anchors.centerIn: parent
                visible: picture.status !== Image.Ready && !!card.iconSource
                width: parent.height * 0.42
                height: width
                source: card.iconSource
            }
            // no picture, no icon: the title on the tile
            Text {
                anchors.fill: parent
                anchors.margins: 14 * card.u
                visible: picture.status !== Image.Ready && !card.iconSource && !card.wide
                text: card.title
                color: PlaypexTheme.colorTextMuted
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: PlaypexTheme.fontBold
                font.weight: PlaypexTheme.fontBoldWeight
                font.pixelSize: Math.round(22 * card.u)
            }

            // the wide card's words, over a dark foot
            Rectangle {
                visible: card.wide && (card.title.length > 0)
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: parent.height * 0.62
                radius: frame.radius
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.82) }
                }
            }
            Column {
                visible: card.wide
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 18 * card.u
                anchors.bottomMargin: (card.progress >= 0 ? 26 : 16) * card.u
                spacing: 2 * card.u
                Text {
                    width: parent.width
                    text: card.title
                    elide: Text.ElideRight
                    color: PlaypexTheme.colorText
                    font.family: PlaypexTheme.fontBold
                    font.weight: PlaypexTheme.fontBoldWeight
                    font.pixelSize: Math.round(24 * card.u)
                }
                Text {
                    width: parent.width
                    visible: text.length > 0
                    text: card.subtitle
                    elide: Text.ElideRight
                    color: PlaypexTheme.colorTextSecondary
                    font.family: PlaypexTheme.fontBook
                    font.weight: PlaypexTheme.fontBookWeight
                    font.pixelSize: Math.round(19 * card.u)
                    font.features: { "tnum": 1 }
                }
            }

            // where you are: Playpex's amber line
            Item {
                visible: card.progress >= 0
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 18 * card.u
                anchors.bottomMargin: 14 * card.u
                height: Math.max(2, 4 * card.u)
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: PlaypexTheme.colorProgressTrack
                }
                Rectangle {
                    width: parent.width * Math.max(0.02, Math.min(1, card.progress))
                    height: parent.height
                    radius: height / 2
                    color: PlaypexTheme.colorProgress
                }
            }

            // seen: a tick, top right
            Rectangle {
                visible: card.watched
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 10 * card.u
                width: 34 * card.u
                height: width
                radius: width / 2
                color: Qt.rgba(0, 0, 0, 0.6)
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 20 * card.u
                    height: width
                    source: Qt.resolvedUrl("../../icons/tick.svg")
                    isMask: true
                    color: PlaypexTheme.colorProgress
                }
            }
        }

        // focus: Playpex's white outline
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3 * card.u
            radius: PlaypexTheme.radiusM + 3 * card.u
            color: "transparent"
            border.width: Math.max(2, Math.round(3 * card.u))
            border.color: PlaypexTheme.colorFocus
            opacity: card.focused ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: card.clicked()
    }
}
