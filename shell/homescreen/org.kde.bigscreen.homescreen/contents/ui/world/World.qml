// The console's world (docs/superpowers/specs/2026-11-30-console-world-design.md):
// the black hole, world.frag over the whole item at the window's own
// resolution (no layer), alive while it's seen. Behind the home, "Choose a
// profile" and the start. What it's told:
//   cover              1: it owns the background; 0: it yields (a picture has
//                      it); between: the handover
//   artSource, artRect while `handing`, the picture it draws through its
//                      horizon (an item, and where it sits, in uv)
//   focusRect          the focused item, in uv: the rim's light leans to it
//   pulseAt(p, s)      a move (1) or a launch (2): the rim brightens a little
//   engulf             0 at rest; 1: grown over the whole screen (an app with
//                      no art opening from inside it)
//   placed             the boot and "Choose a profile" place the black hole
//                      themselves: holeCentre (px) and holeRadius (px);
//                      otherwise it rests half off the right edge
//   markSource, markRect, markFall, eat
//                      the boot's mark, as it is eaten (0 → 1; 1: none):
//                      drawn here, falling into the black hole (markRect in
//                      px, markFall: how far it falls, px)
//   zone               where the focus is: "content" (close up), "tabs" (one
//                      step back), "quick" (quick settings: two); the black
//                      hole recedes and comes back like a camera moving
import QtQuick
import "../theme"

Item {
    id: root

    // 0 to 1 while the start animation lights it, then 1
    property real intro: 1
    // the home says when nobody sees it (an app or a game has the screen)
    property bool running: true
    property color accent: Themes.current.colors.accent
    property color glow: Themes.current.colors.glow

    property real cover: 1
    property Item artSource: null
    property rect artRect: Qt.rect(0, 0, 0, 0)
    property bool handing: false
    // the rim's flash after the black hole lands: 0 → 1 as it fades; 1: none
    property real wake: 1
    property rect focusRect: Qt.rect(0, 0, 0, 0)
    property real focusGlow: 1
    property point pulseOrigin: Qt.point(0.5, 0.5)
    property real pulse: 0
    property string zone: "content"
    property real engulf: 0
    property bool placed: false
    property point holeCentre: Qt.point(0, 0)
    property real holeRadius: 0
    property Item markSource: null
    property rect markRect: Qt.rect(0, 0, 0, 0)
    property real markFall: 0
    property real eat: 1
    readonly property bool eating: !!markSource && eat < 1
    readonly property real depthTarget: zone === "quick" ? 2 : zone === "tabs" ? 1 : 0
    // eased: pulling back glides (450 ms), coming forward arrives a little longer (550 ms)
    property real depth: depthTarget
    Behavior on depth {
        enabled: !PlaypexTheme.reduceMotion
        NumberAnimation { duration: root.depthTarget < root.depth ? 550 : 450; easing.type: Easing.OutCubic }
    }

    function pulseAt(p, strength) {
        if (PlaypexTheme.reduceMotion) return;
        root.pulseOrigin = p;
        pulseDecay.stop();
        pulseDecay.from = strength;
        pulseDecay.duration = strength > 1 ? 900 : 600;
        root.pulse = strength;
        pulseDecay.start();
    }
    NumberAnimation { id: pulseDecay; target: root; property: "pulse"; to: 0; easing.type: Easing.OutQuad }

    // the focus, eased (400 ms): the light glides to it
    property real fx: focusRect.x
    property real fy: focusRect.y
    property real fw: focusRect.width
    property real fh: focusRect.height
    Behavior on fx { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    Behavior on fy { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    Behavior on fw { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    Behavior on fh { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

    readonly property real time: WorldClock.time
    readonly property bool sleeping: !(running && visible && !PlaypexTheme.reduceMotion)
    readonly property alias effect: fx

    property bool counted: false
    function count() {
        const want = !root.sleeping;
        if (want === root.counted) return;
        WorldClock.awake += want ? 1 : -1;
        root.counted = want;
    }
    onSleepingChanged: count()
    Component.onCompleted: count()
    Component.onDestruction: if (root.counted) WorldClock.awake -= 1

    // the picture during a handover, as the art item draws it
    ShaderEffectSource {
        id: artTex
        visible: false
        sourceItem: root.handing ? root.artSource : null
        // the picture is drawn here only, never twice
        hideSource: true
        live: true
        smooth: true
    }
    // the mark while it's eaten, drawn here only
    ShaderEffectSource {
        id: markTex
        visible: false
        sourceItem: root.eating ? root.markSource : null
        hideSource: true
        live: true
        smooth: true
        mipmap: true
    }
    // nothing (transparent), for the samplers not in use
    Item { id: nothing; width: 1; height: 1; visible: false }
    ShaderEffectSource { id: blank; sourceItem: nothing; textureSize: Qt.size(1, 1); hideSource: true; visible: false }

    ShaderEffect {
        id: fx
        anchors.fill: parent
        property real time: root.time
        property real intro: root.intro
        property size resolution: Qt.size(Math.max(1, width), Math.max(1, height))
        property color accent: root.accent
        property color glow: root.glow
        property vector4d focusRect: Qt.vector4d(root.fx, root.fy, root.fw, root.fh)
        property real focusGlow: root.focusGlow
        property point pulseOrigin: root.pulseOrigin
        property real pulse: root.pulse
        property real depth: root.depth
        property vector4d uiRect: Qt.vector4d(0, 0, 0, 0)
        property vector4d artRect: Qt.vector4d(root.artRect.x, root.artRect.y, root.artRect.width, root.artRect.height)
        property real morph: root.cover
        property real wake: root.wake
        property real hasArt: root.handing && root.artSource ? 1 : 0
        property real engulf: root.engulf
        readonly property real h: Math.max(1, root.height)
        property vector4d hole: root.placed
            ? Qt.vector4d(root.holeCentre.x / Math.max(1, root.width), root.holeCentre.y / h, root.holeRadius / h, 1)
            : Qt.vector4d(0, 0, 0, 0)
        property real eat: root.eat
        property real markFall: root.markFall / h
        property vector4d markRect: Qt.vector4d(root.markRect.x / Math.max(1, root.width), root.markRect.y / h,
                                                root.markRect.width / Math.max(1, root.width), root.markRect.height / h)
        property real hasMark: root.eating ? 1 : 0
        property var mark: root.eating ? markTex : blank
        property var ui: blank
        property var art: root.handing && root.artSource ? artTex : blank
        fragmentShader: Qt.resolvedUrl("../../shaders/world.frag.qsb")
    }
}
