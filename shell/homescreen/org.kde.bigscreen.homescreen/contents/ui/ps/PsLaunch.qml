// Playpex home: the launch screen, in the manner of a console's. The home
// steps aside and the app's own art takes the screen: its wide art sharp at
// the top, the same art soft and dark behind everything, and its logo (or
// name) where the home showed it. While the app starts, the art drifts
// slowly closer and a small amber ring turns beside "Starting". The app's
// window covers it when it appears; the home closes it when it gets the
// focus back. An app with no art opens from inside the black hole: the
// home steps aside, the world alone stays, and it grows over the whole
// screen (ui/world, `engulf`).

import QtQuick
import "../theme"
import QtQuick.Window
import Qt5Compat.GraphicalEffects as GE
import org.kde.kirigami as Kirigami
import "../world" as World

FocusScope {
    id: root

    property real u: 1
    property var translate: function (s) { return s; }
    // the display face (Jost), loaded by the home
    property string displayFont: ConsoleTheme.displayFont
    // the app being started: {id, name, icon, comment, poster?, backdrop?, logo?}
    property var app: null
    readonly property bool open: state !== ""
    readonly property bool hasArt: !!(app && app.backdrop)
    // the home's focus, in uv: the world here lights as the home's did
    property rect focusRect: Qt.rect(0, 0, 0, 0)

    // where the tile was (kept for the caller; the screen no longer grows from it)
    property rect from: Qt.rect(0, 0, 0, 0)

    function start(entry, rect) {
        root.app = entry;
        root.from = rect;
        root.state = "opening";
        enter.restart();
        root.forceActiveFocus();
    }

    // while it is up, the keys stay here (the row under it doesn't move);
    // Back goes on to the home, which closes it
    Keys.onPressed: (event) => {
        const back = event.key === Qt.Key_Escape || event.key === Qt.Key_Back || event.key === Qt.Key_Backspace || event.key === Qt.Key_Cancel;
        event.accepted = !back;
    }

    function close() {
        if (root.state === "") {
            return;
        }
        enter.stop();
        root.state = "closing";
        leave.restart();
    }

    visible: state !== ""
    states: [
        State { name: "opening" },
        State { name: "waiting" },
        State { name: "slow" },
        State { name: "closing" }
    ]

    readonly property bool starting: state === "opening" || state === "waiting" || state === "slow"

    // ── the one moment: the art comes up, the logo settles ──
    ParallelAnimation {
        id: enter
        // no art: the home fades to the world alone, which then swallows the screen
        SequentialAnimation {
            ScriptAction { script: { hole.engulf = 0; hole.opacity = 0; } }
            NumberAnimation { target: hole; property: "opacity"; from: 0; to: 1; duration: PlaypexTheme.reduceMotion ? 0 : 240; easing.type: Easing.OutCubic }
            NumberAnimation { target: hole; property: "engulf"; from: 0; to: 1; duration: PlaypexTheme.reduceMotion ? 0 : 560; easing.type: Easing.InQuart }
        }
        NumberAnimation { target: stage; property: "opacity"; from: 0; to: 1; duration: 320; easing.type: Easing.OutCubic }
        // the art drifts closer the whole time the app starts
        NumberAnimation { target: stage; property: "scale"; from: 1; to: 1.06; duration: 10000; easing.type: Easing.OutSine }
        SequentialAnimation {
            PauseAnimation { duration: 140 }
            ParallelAnimation {
                NumberAnimation { target: title; property: "opacity"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
                NumberAnimation { target: title; property: "lift"; from: 20 * root.u; to: 0; duration: 520; easing.type: Easing.OutQuint }
            }
            ScriptAction { script: if (root.state === "opening") root.state = "waiting" }
        }
    }

    SequentialAnimation {
        id: leave
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 220; easing.type: Easing.OutCubic }
        ScriptAction { script: { root.state = ""; root.opacity = 1; root.app = null; } }
    }

    // a game through Proton can take a while; after a minute, say so
    Timer {
        interval: 60000
        running: root.state === "waiting" && root.Window.window !== null && root.Window.window.active
        onTriggered: root.state = "slow"
    }

    // ── the ground ──
    Rectangle {
        anchors.fill: parent
        visible: root.hasArt
        color: PlaypexTheme.ink
    }
    World.World {
        id: hole
        anchors.fill: parent
        visible: !root.hasArt
        running: root.visible && !root.hasArt
        focusRect: root.focusRect
        opacity: 0
    }

    Item {
        id: stage
        anchors.fill: parent
        transformOrigin: Item.Center
        opacity: 0

        // the art, soft and dark over the whole screen: a tiny copy drawn large
        Image {
            anchors.fill: parent
            visible: root.hasArt
            source: root.app && root.app.backdrop ? root.app.backdrop : ""
            sourceSize.width: 64
            fillMode: Image.PreserveAspectCrop
            smooth: true
            asynchronous: true
            opacity: 0.55
        }
        // darker towards the bottom, where the logo and the words are
        Rectangle {
            anchors.fill: parent
            visible: root.hasArt
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(PlaypexTheme.ink, 0.25) }
                GradientStop { position: 0.6; color: Qt.alpha(PlaypexTheme.ink, 0.7) }
                GradientStop { position: 1; color: Qt.alpha(PlaypexTheme.ink, 0.92) }
            }
        }

        // the wide art, sharp at the top, fading into the rest
        Item {
            width: root.width
            height: Math.round(root.width * 620 / 1920)
            visible: root.hasArt
            layer.enabled: visible
            layer.effect: GE.OpacityMask { maskSource: artFade }

            Image {
                anchors.fill: parent
                source: root.app && root.app.backdrop ? root.app.backdrop : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
    }

    Rectangle {
        id: artFade
        width: root.width
        height: Math.round(root.width * 620 / 1920)
        visible: false
        layer.enabled: true
        gradient: Gradient {
            GradientStop { position: 0; color: PlaypexTheme.white }
            GradientStop { position: 0.6; color: Qt.rgba(1, 1, 1, 0.85) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // ── the logo (or the name) and what is happening ──
    Column {
        id: title
        property real lift: 0
        x: 120 * root.u
        y: root.height * 0.6 + lift
        spacing: 34 * root.u
        opacity: 0

        Image {
            id: logo
            source: root.app && root.app.logo ? root.app.logo : ""
            visible: status === Image.Ready
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            width: 600 * root.u
            height: 170 * root.u
        }

        Row {
            visible: !logo.visible
            spacing: 32 * root.u
            Kirigami.Icon {
                width: 112 * root.u
                height: width
                source: root.app ? root.app.icon : ""
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.app ? root.app.name : ""
                color: PlaypexTheme.white
                font.family: root.displayFont
                font.weight: Font.ExtraBold
                font.variableAxes: ({ "wght": 800 })
                font.pixelSize: Math.round(84 * root.u)
                font.letterSpacing: -0.03 * Math.round(84 * root.u)
            }
        }

        Row {
            spacing: 18 * root.u

            // a small turning ring, amber: it is starting, how long it can't say
            Item {
                id: ring
                width: 30 * root.u
                height: width
                anchors.top: parent.top
                anchors.topMargin: Math.max(0, (statusLine.font.pixelSize * 1.2 - height) / 2)
                Canvas {
                    id: arc
                    anchors.fill: parent
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const w = Math.max(2, 3 * root.u);
                        const r = (width - w) / 2;
                        ctx.lineWidth = w;
                        ctx.lineCap = "round";
                        ctx.strokeStyle = "rgba(255,255,255,0.14)";
                        ctx.beginPath();
                        ctx.arc(width / 2, height / 2, r, 0, 2 * Math.PI);
                        ctx.stroke();
                        ctx.strokeStyle = ConsoleTheme.accent;
                        ctx.beginPath();
                        ctx.arc(width / 2, height / 2, r, -Math.PI / 2, Math.PI / 3);
                        ctx.stroke();
                    }
                    onWidthChanged: requestPaint()
                    RotationAnimation on rotation {
                        running: root.starting && root.visible
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 900
                    }
                }
            }

            Text {
                id: statusLine
                width: 900 * root.u
                text: root.state === "slow"
                    ? root.translate("%1 is taking longer than usual. It keeps starting; B takes you home.").arg(root.app ? root.app.name : "")
                    : root.translate("Starting")
                color: root.state === "slow" ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.66)
                wrapMode: Text.WordWrap
                font.family: PlaypexTheme.fontBook
                font.weight: Font.Medium
                font.pixelSize: Math.round(25 * root.u)
            }
        }
    }

}
