// A short word at the bottom of the home about a download: one started (a
// magnet opened anywhere on the console), one finished. Playpex's toast: a
// dark pill, an amber icon, a few seconds.
//
//   show(text, done)    done: the tick instead of the download arrow

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"

Item {
    id: root

    readonly property real u: height / 1080
    property var queue: []

    function show(text, done) {
        root.queue = root.queue.concat([{ text: text, done: !!done }]);
        if (!life.running) {
            next();
        }
    }

    function next() {
        if (root.queue.length === 0) {
            return;
        }
        const t = root.queue[0];
        root.queue = root.queue.slice(1);
        label.text = t.text;
        icon.source = Qt.resolvedUrl(t.done ? "../../icons/tick.svg" : "../../icons/download.svg");
        life.restart();
    }

    SequentialAnimation {
        id: life
        ParallelAnimation {
            NumberAnimation { target: pill; property: "opacity"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { target: lift; property: "y"; from: 24 * root.u; to: 0; duration: 360; easing.type: Easing.OutCubic }
        }
        PauseAnimation { duration: 4000 }
        NumberAnimation { target: pill; property: "opacity"; to: 0; duration: 300; easing.type: Easing.InCubic }
        ScriptAction { script: root.next() }
    }

    Rectangle {
        id: pill
        opacity: 0
        visible: opacity > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 64 * root.u
        width: Math.min(content.implicitWidth + 64 * root.u, root.width * 0.7)
        height: 72 * root.u
        radius: height / 2
        color: PlaypexTheme.surfacePaneSolid
        border.width: Math.max(1, Math.round(root.u))
        border.color: PlaypexTheme.colorLine
        transform: Translate { id: lift }

        Row {
            id: content
            anchors.centerIn: parent
            width: Math.min(implicitWidth, pill.width - 64 * root.u)
            spacing: 16 * root.u
            Kirigami.Icon {
                id: icon
                anchors.verticalCenter: parent.verticalCenter
                width: 28 * root.u
                height: width
                isMask: true
                color: ConsoleTheme.accent
            }
            Text {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, pill.width - 64 * root.u - icon.width - content.spacing)
                elide: Text.ElideRight
                color: PlaypexTheme.colorText
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(24 * root.u)
            }
        }
    }
}
