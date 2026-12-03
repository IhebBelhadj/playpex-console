// One notification, as the console shows it at the top right (in the manner
// of a PS5): a dark card, a coloured square with the glyph (grey for news,
// the theme's accent when something is done, red when it went wrong, the
// app's own icon for an app's), the title, a line or two under it.
//
//   notification   {kind, title, text, source, icon}, or null: in, out
//   still          no motion (the control center's list)
//   showing        it's on screen (going out included)

import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import "../theme"

Item {
    id: root

    property var notification: null
    property real u: 1
    property bool still: false
    readonly property bool showing: card.opacity > 0

    // what the card draws: the last notification, kept while it goes out
    property var shown: null
    readonly property string kind: shown ? shown.kind : "info"

    implicitWidth: card.width
    implicitHeight: card.height

    onNotificationChanged: {
        if (root.still) { root.shown = root.notification; card.opacity = root.notification ? 1 : 0; return; }
        if (root.notification) {
            const same = root.shown && root.showing && root.shown.key === root.notification.key;
            if (same) {
                swap.restart();
            } else {
                outro.stop();
                root.shown = root.notification;
                intro.restart();
            }
        } else if (root.showing) {
            intro.stop();
            outro.restart();
        }
    }

    // a still one is drawn as it's made (the list's)
    Component.onCompleted: if (root.still && root.notification) { root.shown = root.notification; card.opacity = 1; }

    function glyph(name, ink) {
        return Qt.resolvedUrl("../../icons/ui/" + name + (ink ? "-ink" : "") + ".svg");
    }
    readonly property string glyphName: shown && shown.icon ? shown.icon
        : kind === "success" ? "check" : "sys-system"

    Rectangle {
        id: card
        objectName: "card"
        width: 560 * root.u
        height: Math.max(112 * root.u, words.height + 48 * root.u)
        radius: 18 * root.u
        color: PlaypexTheme.surfacePaneSolid
        border.width: Math.max(1, Math.round(root.u))
        border.color: PlaypexTheme.colorLine
        opacity: 0
        transform: Translate { id: slide }

        layer.enabled: !root.still && root.showing
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.55)
            shadowVerticalOffset: 12 * root.u
            shadowBlur: 1.0
            blurMax: 40
        }

        Rectangle {
            id: tile
            objectName: "iconTile"
            x: 24 * root.u
            anchors.verticalCenter: parent.verticalCenter
            width: 64 * root.u
            height: width
            radius: 14 * root.u
            color: root.kind === "success" ? ConsoleTheme.accent
                 : root.kind === "error" ? PlaypexTheme.red
                 : root.kind === "app" ? PlaypexTheme.surface2
                 : PlaypexTheme.surface3
            Image {
                visible: root.kind !== "app"
                anchors.centerIn: parent
                width: 34 * root.u
                height: width
                sourceSize: Qt.size(width, height)
                source: root.glyph(root.glyphName, root.kind === "success")
            }
            Kirigami.Icon {
                visible: root.kind === "app"
                anchors.centerIn: parent
                width: 44 * root.u
                height: width
                source: root.shown && root.shown.icon ? root.shown.icon : "preferences-desktop-notification"
            }
        }

        Column {
            id: words
            x: tile.x + tile.width + 20 * root.u
            width: card.width - x - 24 * root.u
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4 * root.u

            Text {
                objectName: "source"
                visible: root.kind === "app" && text !== ""
                width: parent.width
                text: root.shown ? root.shown.source : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: PlaypexTheme.colorTextMuted
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(18 * root.u)
            }
            Text {
                objectName: "title"
                width: parent.width
                text: root.shown ? root.shown.title : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: PlaypexTheme.colorText
                font.family: PlaypexTheme.fontBold
                font.weight: PlaypexTheme.fontBoldWeight
                font.pixelSize: Math.round(26 * root.u)
            }
            Text {
                objectName: "body"
                visible: text !== ""
                width: parent.width
                text: root.shown ? root.shown.text : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                lineHeight: 1.1
                color: PlaypexTheme.colorTextSecondary
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(22 * root.u)
            }
        }
    }

    // in from the right; out a little to the right
    ParallelAnimation {
        id: intro
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 320; easing.type: Easing.OutCubic }
        NumberAnimation { target: slide; property: "x"; from: PlaypexTheme.reduceMotion ? 0 : 48 * root.u; to: 0; duration: PlaypexTheme.reduceMotion ? 0 : 320; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: outro
        ParallelAnimation {
            NumberAnimation { target: card; property: "opacity"; to: 0; duration: PlaypexTheme.reduceMotion ? 120 : 220; easing.type: Easing.InCubic }
            NumberAnimation { target: slide; property: "x"; to: PlaypexTheme.reduceMotion ? 0 : 24 * root.u; duration: PlaypexTheme.reduceMotion ? 0 : 220; easing.type: Easing.InCubic }
        }
        ScriptAction { script: root.shown = null }
    }
    // the same notification, newer words: they cross, the card stays
    SequentialAnimation {
        id: swap
        NumberAnimation { target: words; property: "opacity"; to: 0; duration: 75 }
        ScriptAction { script: root.shown = root.notification }
        NumberAnimation { target: words; property: "opacity"; to: 1; duration: 75 }
    }
}
