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
*/

import QtQuick
import QtQuick.Particles
import QtQuick.Shapes
import QtMultimedia

FocusScope {
    id: root
    anchors.fill: parent

    property bool soundEnabled: true
    property bool running: false
    signal finished()

    readonly property real u: Math.min(width / 1920, height / 1080)
    visible: opacity > 0

    function start() {
        root.opacity = 1;
        root.running = true;
        root.forceActiveFocus();
        sequence.restart();
    }

    // the keys wait while it plays
    Keys.onPressed: (event) => { event.accepted = true; }

    Rectangle {
        anchors.fill: parent
        color: "#141414"            // --px-ink
    }

    // ── the warm glow: a soft amber light behind the mark ──
    Shape {
        id: glow
        anchors.fill: parent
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
        source: "../../boot/boot.wav"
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
}
