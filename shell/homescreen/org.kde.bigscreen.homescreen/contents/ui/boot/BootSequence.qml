/*
    Playpex Console's boot sequence, played by the home as the session
    comes up (ksplash closes as soon as the session is ready, too soon to
    show it; its theme only holds the ink and the glow, so this picks up
    from the same picture):

      a warm glow opens on Playpex's ink ground; the Playpex mark is drawn
      in from the left behind a soft edge of light; a sheen lights it; gold
      dust drifts up slowly; one calm D chord swells under it (boot.wav,
      made by shell/sounds/make-sounds.py). Then it fades into "Choose a
      profile".

      start()      plays it (the keys wait meanwhile)
      finished()   it has faded out
    With a theme that has a ground (docs/themes.md: Eclipse), that ground is
    the picture instead: its light rises from nothing (intro 0 to 1), the mark
    is drawn in over it, the theme's boot sound plays; at finished() the mark
    has gone but the ground stays, over "Choose a profile" coming in under it
    on the same ground, and only then does this fade (no black between).
*/

import QtQuick
import QtQuick.Particles
import QtQuick.Shapes
import QtMultimedia
import "../theme"

FocusScope {
    id: root
    anchors.fill: parent

    property bool soundEnabled: true
    property bool running: false
    signal finished()

    // the theme's ground leads, when it has one; decided once, when it starts
    // playing (a list arriving mid-run doesn't change it)
    property bool themed: false
    // asked to start before the theme list came (it comes from a helper
    // process): it waits for it, 1.5 s at most, then plays what it knows
    property bool waiting: false
    Timer { id: waitList; interval: 1500; onTriggered: root.play() }
    Connections {
        target: Themes
        enabled: root.waiting
        function onLoadedChanged() { if (Themes.loaded) root.play(); }
    }
    readonly property alias ground: themeGround

    readonly property real u: Math.min(width / 1920, height / 1080)
    visible: opacity > 0

    function start() {
        root.opacity = 1;
        root.running = true;
        root.forceActiveFocus();
        if (Themes.loaded) { root.play(); return; }
        root.waiting = true;
        waitList.restart();
    }
    function play() {
        waitList.stop();
        root.waiting = false;
        root.themed = !!Themes.current.ground;
        markBox.opacity = 1;
        themeGround.intro = 0;
        if (root.themed) themedSequence.restart();
        else sequence.restart();
    }

    // the keys wait while it plays
    Keys.onPressed: (event) => { event.accepted = true; }

    Rectangle {
        objectName: "ink"
        anchors.fill: parent
        visible: !root.themed
        color: "#141414"            // --px-ink
    }

    // ── the theme's ground: its light rising from nothing ──
    ThemeGround {
        id: themeGround
        anchors.fill: parent
        visible: root.themed
        theme: Themes.current
        intro: 0
    }

    // ── the warm glow: a soft amber light behind the mark ──
    Shape {
        id: glow
        anchors.fill: parent
        visible: !root.themed
        opacity: 1                      // as ksplash left it
        property real spread: 0.6
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: root.width / 2; centerY: root.height * 0.47
                focalX: centerX; focalY: centerY
                centerRadius: root.height * 0.75 * glow.spread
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
    }

    // ── gold dust, drifting up ──
    ParticleSystem {
        id: dust
        anchors.fill: parent
        visible: !root.themed
        running: false
    }
    ImageParticle {
        system: dust
        source: "../../boot/mote.png"
        color: "#ffe2a0"
        colorVariation: 0.08
        alpha: 0.9
        entryEffect: ImageParticle.Fade
        opacity: 0.45
    }
    Emitter {
        system: dust
        width: root.width
        height: root.height * 0.3
        y: root.height * 0.7
        emitRate: 9
        lifeSpan: 7000
        lifeSpanVariation: 2000
        size: 9 * root.u
        sizeVariation: 6 * root.u
        endSize: 2 * root.u
        velocity: AngleDirection { angle: -90; angleVariation: 14; magnitude: 26 * root.u; magnitudeVariation: 12 * root.u }
    }

    // ── the mark ──
    Item {
        id: markBox
        // the mark's weight sits on its left: centred by eye, it goes
        // ~5.5 % of its width to the right of the geometric centre
        readonly property real size: Math.round(Math.min(root.width, root.height) * 0.2)
        width: size
        height: size * 677.16 / 762
        x: (root.width - width) / 2 + width * 0.055
        y: (root.height - height) / 2 - root.height * 0.03
        scale: 0.97
        transform: Scale { id: breathe; origin.x: markBox.width / 2; origin.y: markBox.height / 2 }

        Image {
            id: logo
            anchors.fill: parent
            source: "../../boot/logo.svg"
            sourceSize.width: markBox.width * 2
            sourceSize.height: markBox.height * 2
            fillMode: Image.PreserveAspectFit
            visible: false
        }
        ShaderEffect {
            id: markFx
            anchors.fill: parent
            property variant source: logo
            property real reveal: 0
            property real sheen: -0.4
            property real glow: 1.2
            fragmentShader: "../../shaders/mark.frag.qsb"
        }
    }

    SoundEffect {
        id: chord
        source: Themes.sound("boot", Qt.resolvedUrl("../../boot/boot.wav"))
        volume: 0.6
    }

    // ── the sequence ──
    SequentialAnimation {
        id: sequence

        ParallelAnimation {
            NumberAnimation { target: glow; property: "spread"; from: 0.6; to: 1; duration: 2600; easing.type: Easing.OutCubic }
            SequentialAnimation {
                PauseAnimation { duration: 250 }
                ScriptAction { script: { if (root.soundEnabled) chord.play(); dust.running = true; } }
            }
            SequentialAnimation {
                PauseAnimation { duration: 320 }
                // drawn in, the light at its edge
                NumberAnimation { target: markFx; property: "reveal"; from: 0; to: 1.12; duration: 1250; easing.type: Easing.InOutCubic }
            }
            SequentialAnimation {
                PauseAnimation { duration: 1300 }
                ParallelAnimation {
                    // lit: a sheen across, the edge's light goes, it settles to size
                    NumberAnimation { target: markFx; property: "sheen"; from: -0.4; to: 1.4; duration: 1100; easing.type: Easing.InOutSine }
                    NumberAnimation { target: markFx; property: "glow"; to: 0; duration: 500 }
                    NumberAnimation { target: markBox; property: "scale"; to: 1; duration: 1400; easing.type: Easing.OutCubic }
                }
            }
        }
        // a moment lit, then into "Choose a profile"
        PauseAnimation { duration: 700 }
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 650; easing.type: Easing.InOutCubic }
        ScriptAction { script: { dust.running = false; root.running = false; root.finished(); } }
    }

    // ── the themed sequence: the ground's light, the mark over it, a handover ──
    SequentialAnimation {
        id: themedSequence
        ParallelAnimation {
            NumberAnimation { target: themeGround; property: "intro"; from: 0; to: 1; duration: 1800; easing.type: Easing.InOutCubic }
            SequentialAnimation {
                PauseAnimation { duration: 250 }
                ScriptAction { script: { if (root.soundEnabled) chord.play(); } }
            }
            SequentialAnimation {
                PauseAnimation { duration: 900 }
                NumberAnimation { target: markFx; property: "reveal"; from: 0; to: 1.12; duration: 1250; easing.type: Easing.InOutCubic }
            }
            SequentialAnimation {
                PauseAnimation { duration: 1900 }
                ParallelAnimation {
                    NumberAnimation { target: markFx; property: "sheen"; from: -0.4; to: 1.4; duration: 1100; easing.type: Easing.InOutSine }
                    NumberAnimation { target: markFx; property: "glow"; to: 0; duration: 500 }
                    NumberAnimation { target: markBox; property: "scale"; to: 1; duration: 1400; easing.type: Easing.OutCubic }
                }
            }
        }
        PauseAnimation { duration: 300 }
        // the mark goes; the ground stays
        NumberAnimation { target: markBox; property: "opacity"; to: 0; duration: 450; easing.type: Easing.InOutCubic }
        // "Choose a profile" comes in under it, on the same ground...
        ScriptAction { script: { root.running = false; root.finished(); } }
        PauseAnimation { duration: 450 }
        // ...then this goes
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 400; easing.type: Easing.InOutCubic }
    }
}
