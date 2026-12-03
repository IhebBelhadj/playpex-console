// Where the notifications show: a window of the shell's own at the top
// right, over everything (games and films included: the layer-shell's
// overlay layer). It takes neither the keys nor the pointer, and it is there
// only while something shows. The volume's level on top, the card under it.
//
// The window holds its own margins (56u from the top, 72u from the right,
// inside a TV's overscan): it is anchored to the corner and draws inset.

import QtQuick
import QtQuick.Window
import QtMultimedia
import org.kde.layershell as LayerShell
import "../theme"

Window {
    id: window

    property bool soundEnabled: true
    property var translate: function (s) { return s; }

    readonly property real u: (screen ? screen.height : 1080) / 1080
    readonly property real top: 56 * u
    readonly property real right: 72 * u

    LayerShell.Window.scope: "playpex-notify"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.activateOnShow: false

    flags: Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus
    color: "transparent"
    width: Math.round(560 * u + right)
    height: Math.round(top + 88 * u + 16 * u + 220 * u)

    visible: Notify.current !== null || Notify.levelShown || banner.showing || level.onScreen

    NotifyLevel {
        id: level
        u: window.u
        translate: window.translate
        x: window.width - window.right - width
        y: window.top
        value: Notify.levelValue
        muted: Notify.levelMuted
        showing: Notify.levelShown
    }

    NotifyBanner {
        id: banner
        u: window.u
        x: window.width - window.right - width
        y: window.top + (level.onScreen ? 88 * window.u + 16 * window.u : 0)
        Behavior on y { NumberAnimation { duration: PlaypexTheme.dur; easing.type: Easing.OutCubic } }
        notification: Notify.current
    }

    SoundEffect {
        id: chime
        source: Themes.sound("notify", Qt.resolvedUrl("../../sounds/notify.wav"))
        volume: 0.5
    }
    Connections {
        target: Notify
        function onShown(n) { if (window.soundEnabled && !Notify.quiet) chime.play(); }
    }
}
