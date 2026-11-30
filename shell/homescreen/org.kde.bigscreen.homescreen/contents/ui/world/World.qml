// The console's world (docs/superpowers/specs/2026-11-30-console-world-design.md):
// world.frag over the whole item, at the window's own resolution (no layer),
// alive while it's seen. Behind the home, "Choose a profile" and the start.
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
        property vector4d focusRect: Qt.vector4d(0, 0, 0, 0)
        property real focusGlow: 0
        property point pulseOrigin: Qt.point(0.5, 0.5)
        property real pulse: 0
        property real tab: 0
        property vector4d uiRect: Qt.vector4d(0, 0, 0, 0)
        property vector4d artRect: Qt.vector4d(0, 0, 0, 0)
        property real morph: 0
        property real morphDir: 1
        property real hasArt: 0
        property var ui: blank
        property var art: blank
        fragmentShader: Qt.resolvedUrl("../../shaders/world.frag.qsb")
    }
}
