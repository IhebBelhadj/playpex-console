// The console's world (docs/superpowers/specs/2026-11-30-console-world-design.md),
// "the lacquer": world.frag over the whole item, at the window's own resolution
// (no layer), alive while it's seen. Behind the home, "Choose a profile" and
// the start. The home tells it about the UI on top:
//   uiSource, uiRect   what stands on the floor (an item laid over the world at
//                      its origin) and where, in uv: mirrored in the floor
//   focusRect          the focused item, in uv: its light pools on the floor
//   pulseAt(p, s)      a ripple from p (uv), strength 1 a move, 2 a launch
//   tab                the tab's index: the key light glides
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

    property Item uiSource: null
    property rect uiRect: Qt.rect(0, 0, 0, 0)
    property rect focusRect: Qt.rect(0, 0, 0, 0)
    property real focusGlow: 1
    property real tab: 0
    property point pulseOrigin: Qt.point(0.5, 0.5)
    property real pulse: 0
    readonly property alias uiTexture: uiTex

    function pulseAt(p, strength) {
        if (PlaypexTheme.reduceMotion) return;
        root.pulseOrigin = p;
        pulseDecay.stop();
        pulseDecay.from = strength;
        pulseDecay.duration = strength > 1 ? 900 : 600;
        root.pulse = strength;
        pulseDecay.start();
    }
    // OutQuad: the shader takes its root, a steady travel and fade
    NumberAnimation { id: pulseDecay; target: root; property: "pulse"; to: 0; easing.type: Easing.OutQuad }

    // the UI's answers, eased (the focus 300 ms, the tab 600 ms)
    property real fx: focusRect.x
    property real fy: focusRect.y
    property real fw: focusRect.width
    property real fh: focusRect.height
    property real easedTab: tab
    Behavior on fx { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    Behavior on fy { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    Behavior on fw { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    Behavior on fh { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    Behavior on easedTab { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 600; easing.type: Easing.InOutCubic } }

    // what stands on the floor, at a quarter of the window
    ShaderEffectSource {
        id: uiTex
        visible: false
        sourceItem: root.uiSource
        hideSource: false
        live: true
        sourceRect: Qt.rect(root.uiRect.x * root.width, root.uiRect.y * root.height,
                            root.uiRect.width * root.width, root.uiRect.height * root.height)
        textureSize: Qt.size(Math.max(1, Math.round(root.uiRect.width * root.width / 4)),
                             Math.max(1, Math.round(root.uiRect.height * root.height / 4)))
        smooth: true
    }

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

    // the textures Tasks 2 and 3 feed; until then, nothing (transparent)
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
        property real tab: root.easedTab
        property vector4d uiRect: root.uiSource ? Qt.vector4d(root.uiRect.x, root.uiRect.y, root.uiRect.width, root.uiRect.height)
                                                : Qt.vector4d(0, 0, 0, 0)
        property vector4d artRect: Qt.vector4d(0, 0, 0, 0)
        property real morph: 0
        property real morphDir: 1
        property real hasArt: 0
        property var ui: root.uiSource ? uiTex : blank
        property var art: blank
        fragmentShader: Qt.resolvedUrl("../../shaders/world.frag.qsb")
    }
}
