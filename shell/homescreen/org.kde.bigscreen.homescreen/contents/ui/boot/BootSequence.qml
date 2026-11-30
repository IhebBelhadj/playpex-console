/*
    Playpex Console's start, played by the home as the session comes up
    (ksplash closes as soon as the session is ready; its theme holds only
    the ink, so this begins from the same dark):

      light gathers at a point; the Playpex mark strikes in, white-hot, with a
      shockwave and a bloom, and cools to its gold; a sheen crosses it. Then
      a black hole is born at its heart (the console's world, ui/world) and
      swallows it: the mark falls in, turning a little, heats white at the
      edge and dissolves, the rim burning while it feeds; it gulps as it
      finishes. "Choose a profile" takes the black hole where it is.

      start()      plays it (the keys wait meanwhile)
      finished()   the mark is eaten; `handoff` is the black hole's state
                   ({ x, y, r, wake }, px) for the picker, which shows the
                   same picture: this goes at once

    One clock, `t` (seconds), drives every part, so a moment can be held
    (tests, tools). The black hole sits on the line of the profiles'
    pictures (`lineY`), so it never moves up or down after.
*/

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import QtMultimedia
import "../theme"
import "../world" as World

FocusScope {
    id: root
    anchors.fill: parent

    property bool soundEnabled: true
    property bool running: false
    signal finished()

    // ── the timeline (s) ──
    readonly property real hit: 0.62      // the strike
    readonly property real born: 1.35     // the black hole opens in the mark…
    readonly property real eaten: 1.85    // …and has swallowed it
    readonly property real pick: 2.0      // "Choose a profile"
    property real t: 0

    // the profiles' line: their pictures' centres (ProfilePicker: tiles at
    // 430, the large picture 250 high)
    readonly property real lineY: height * 555 / 1080
    readonly property real eatR: height * 0.13
    readonly property var handoff: ({ x: width / 2, y: lineY, r: world.holeRadius, wake: world.wake })

    readonly property alias world: world
    readonly property bool markShown: t >= hit && t < born

    // the theme's boot sound: asked to start before the theme list came (it
    // comes from a helper process), it waits for it, 1.5 s at most
    property bool waiting: false
    Timer { id: waitList; interval: 1500; onTriggered: root.play() }
    Connections {
        target: Themes
        enabled: root.waiting
        function onLoadedChanged() { if (Themes.loaded) root.play(); }
    }

    visible: opacity > 0

    function start() {
        root.opacity = 1;
        root.t = 0;
        root.running = true;
        root.forceActiveFocus();
        if (PlaypexTheme.reduceMotion) { root.end(); return; }
        if (Themes.loaded) { root.play(); return; }
        root.waiting = true;
        waitList.restart();
    }
    function play() {
        waitList.stop();
        root.waiting = false;
        sequence.restart();
    }
    function end() {
        root.t = root.pick;
        root.running = false;
        root.finished();
        root.opacity = 0;
    }

    // the keys wait while it plays
    Keys.onPressed: (event) => { event.accepted = true; }

    // ── easing, as the design has it ──
    function clamp01(x) { return Math.max(0, Math.min(1, x)); }
    function seg(a, d) { return clamp01((root.t - a) / d); }
    function outExpo(x) { return x >= 1 ? 1 : 1 - Math.pow(2, -10 * x); }
    function outCubic(x) { return 1 - Math.pow(1 - x, 3); }
    function inQuad(x) { return x * x; }

    readonly property real eatK: t < born ? 0 : seg(born, eaten - born)

    // ── the world: dark until the black hole is born in the mark ──
    World.World {
        id: world
        anchors.fill: parent
        running: root.visible
        placed: true
        holeCentre: Qt.point(root.width / 2, root.lineY)
        holeRadius: root.t < root.born ? 0
            : root.eatR * (0.1 * root.outCubic(root.seg(root.born, 0.12)) + 0.9 * Math.pow(root.eatK, 2.4))
        intro: root.outCubic(root.seg(root.born, 0.5))
        wake: root.t < root.eaten ? 1 : root.seg(root.eaten, 0.9)
        markSource: markBox
        markRect: Qt.rect(markBox.x, markBox.y, markBox.width, markBox.height)
        markFall: 0.5 * Math.hypot(logo.width, logo.height) * 0.82
        eat: root.t < root.born ? 1 : root.eatK
    }

    // ── the strike ──
    readonly property real cx: width / 2
    readonly property real far: Math.hypot(width, height) * 0.62
    readonly property bool struck: t >= hit

    // light gathering at a point
    Shape {
        id: core
        anchors.fill: parent
        readonly property real gather: root.struck ? 0 : root.inQuad(root.seg(0.12, root.hit - 0.12))
        opacity: gather
        visible: gather > 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: root.cx; centerY: root.lineY
                focalX: centerX; focalY: centerY
                centerRadius: (4 + 70 * core.gather) * root.height / 1080
                GradientStop { position: 0; color: "#fffaf0" }
                GradientStop { position: 0.35; color: Qt.rgba(0.965, 0.878, 0.518, 0.8) }
                GradientStop { position: 1; color: "transparent" }
            }
            startX: 0; startY: 0
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }
        }
    }

    // the bloom: a wash of warm light from the strike, gone as the mark is eaten
    Shape {
        id: bloom
        anchors.fill: parent
        opacity: (root.struck ? 0.9 * (1 - root.outCubic(root.seg(root.hit, 0.8))) + 0.12 : 0) * (1 - root.outCubic(root.eatK))
        visible: opacity > 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: root.cx; centerY: root.lineY
                focalX: centerX; focalY: centerY
                centerRadius: Math.max(root.width, root.height) * 0.6
                GradientStop { position: 0; color: Qt.rgba(1, 0.925, 0.745, 0.5) }
                GradientStop { position: 0.35; color: Qt.rgba(0.949, 0.808, 0.522, 0.16) }
                GradientStop { position: 0.7; color: "transparent" }
            }
            startX: 0; startY: 0
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }
        }
    }

    // the shockwave: two rings racing out
    Repeater {
        model: [{ delay: 0, dur: 1, w: 7, o: 0.95, c: "#fff0cf" }, { delay: 0.07, dur: 1.1, w: 3, o: 0.5, c: "#f2ce85" }]
        Rectangle {
            required property var modelData
            readonly property real v: root.struck ? root.outExpo(root.seg(root.hit + modelData.delay, modelData.dur)) : 0
            readonly property real r: 20 * root.height / 1080 + root.far * 1.15 * v
            x: root.cx - r
            y: root.lineY - r
            width: 2 * r
            height: width
            radius: r
            color: "transparent"
            border.color: modelData.c
            border.width: (modelData.w * (1 - v) + 0.4) * root.height / 1080
            opacity: v > 0 ? modelData.o * Math.pow(1 - v, 1.4) : 0
            visible: opacity > 0.002
        }
    }

    // the mark: padded, so its glow is part of what the world eats
    Item {
        id: markBox
        readonly property real markH: Math.min(root.height * 0.3, root.width * 0.36)
        width: markH * 762 / 677.16 * 1.6
        height: markH * 1.6
        // a hard shake as it lands
        readonly property real shake: root.struck && root.t < root.hit + 0.14 ? 1 - root.seg(root.hit, 0.14) : 0
        x: root.cx - width / 2 + shake * 6 * Math.sin(root.t * 190) * root.height / 1080
        y: root.lineY - height / 2 + shake * 4 * Math.cos(root.t * 230) * root.height / 1080
        // drawn here until the black hole takes it (the world then draws it,
        // hiding this), and never again once eaten
        opacity: root.struck && root.t < root.eaten ? 1 : 0
        scale: root.struck ? 1.4 - 0.4 * root.outExpo(root.seg(root.hit, 0.5)) : 1.4

        Image {
            id: logo
            anchors.centerIn: parent
            height: markBox.markH
            width: height * 762 / 677.16
            source: "../../boot/logo.svg"
            sourceSize.width: Math.ceil(width * 2)
            sourceSize.height: Math.ceil(height * 2)
            visible: false
        }
        MultiEffect {
            source: logo
            anchors.fill: logo
            blurEnabled: true
            blurMax: 64
            blur: 0.8
            colorization: 1
            colorizationColor: "#f6d58a"
            opacity: root.struck ? 0.25 + 0.75 * (1 - root.outCubic(root.seg(root.hit, 0.9))) : 0
        }
        ShaderEffect {
            anchors.fill: logo
            property variant source: logo
            property real hot: root.struck ? 1 - root.outCubic(root.seg(root.hit, 0.55)) : 0
            property real sheen: root.t >= 1.0 && root.t < 1.3 ? -0.25 + 1.5 * root.seg(1.0, 0.3) : -1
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
            NumberAnimation { target: root; property: "t"; from: 0; to: root.pick; duration: root.pick * 1000 }
            SequentialAnimation {
                PauseAnimation { duration: root.hit * 1000 - 30 }
                ScriptAction { script: if (root.soundEnabled) chord.play() }
            }
        }
        ScriptAction { script: root.end() }
    }
}
