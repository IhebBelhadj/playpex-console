// The accents of a held letter, in a row above it: Left / Right pick, A
// types, B closes (the keyboard drives it). Rises into place as it opens.
import QtQuick
import "../theme"

Rectangle {
    id: strip

    property var accents: []
    property int index: 0
    property bool open: false
    property real unit: PlaypexTheme.dp(80)
    property real gap: PlaypexTheme.dp(8)
    // where it rises from (0 in place)
    property real rise: open ? 0 : PlaypexTheme.dp(10)

    function motion(ms) { return PlaypexTheme.reduceMotion ? 0 : ms; }

    visible: opacity > 0.01
    opacity: open ? 1 : 0
    width: row.width + gap * 2
    height: unit + gap * 2
    radius: PlaypexTheme.radiusL + gap
    color: PlaypexTheme.ink
    border.width: PlaypexTheme.dp(1)
    border.color: PlaypexTheme.surface3
    transform: Translate { y: strip.rise }
    Behavior on opacity { NumberAnimation { duration: strip.motion(strip.open ? 160 : 100); easing.type: Easing.OutCubic } }
    Behavior on rise { NumberAnimation { duration: strip.motion(160); easing.type: Easing.OutCubic } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: strip.gap
        Repeater {
            model: strip.accents
            KeyCap {
                required property string modelData
                required property int index
                width: strip.unit
                height: strip.unit
                label: modelData
                focused: strip.open && index === strip.index
            }
        }
    }
}
