// Frosted glass, the console's surface for tiles and buttons: what's behind
// it, blurred (shaders/glass.frag), in a rounded rectangle with a faint white
// tint and a thin light edge. `source` is the home's shared copy of its
// backdrop and `behind` the item that copy shows (by default GlassContext's,
// inside the home); the pane finds its part of it from where it is. Without a
// source (a screen over the home) it's smoked glass: a faint white, the edge.

import QtQuick
import "../theme"

Item {
    id: root

    property var source: inHome ? GlassContext.source : null   // a texture provider
    property Item behind: inHome ? GlassContext.behind : null  // what `source` shows
    // inside the home (GlassContext.scope): the home's glass; found once
    property bool inHome: false
    Component.onCompleted: {
        for (let p = root.parent; p; p = p.parent) {
            if (p === GlassContext.scope) { root.inHome = true; break; }
        }
    }
    property real radius: 0
    property real tint: 0.04
    property real edge: 0.16
    // moves that the mapping can't see (a parent's Translate): bump to remap
    property real remap: 0

    // where the pane is over `behind`, in its uv (re-read as either moves)
    readonly property rect area: {
        root.remap; root.x; root.y; root.width; root.height;
        if (!root.behind || root.behind.width <= 0 || root.behind.height <= 0) return Qt.rect(0, 0, 1, 1);
        const p = root.mapToItem(root.behind, 0, 0);
        return Qt.rect(p.x / root.behind.width, p.y / root.behind.height,
                       root.width / root.behind.width, root.height / root.behind.height);
    }

    ShaderEffect {
        anchors.fill: parent
        visible: !!root.source
        property var source: root.source
        property vector4d area: Qt.vector4d(root.area.x, root.area.y, root.area.width, root.area.height)
        property vector2d size: Qt.vector2d(width, height)
        property real radius: Math.min(root.radius, Math.min(width, height) / 2)
        property real tint: root.tint
        property real edge: root.edge
        property real spread: 1.5 / 320
        property color glassTint: ConsoleTheme.glassTint
        fragmentShader: Qt.resolvedUrl("../../shaders/glass.frag.qsb")
    }
    Rectangle {
        anchors.fill: parent
        visible: !root.source
        radius: root.radius
        color: Qt.rgba(1, 1, 1, 0.08)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, root.edge)
    }
}
