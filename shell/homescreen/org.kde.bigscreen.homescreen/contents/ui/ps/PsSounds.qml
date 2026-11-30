// Playpex home: navigation sounds (contents/sounds/*.wav, made by
// sounds/make-sounds.py), or the theme's own (Themes.sound). Each sound restarts when played again, so holding
// an arrow gives a quick, even ticking instead of a pile-up.

import QtQuick
import QtMultimedia
import "../theme"

QtObject {
    id: root

    property bool enabled: true

    readonly property SoundEffect move: SoundEffect { source: Themes.sound("move", Qt.resolvedUrl("../../sounds/moving.wav")); volume: 0.5 }
    readonly property SoundEffect row: SoundEffect { source: Themes.sound("row", Qt.resolvedUrl("../../sounds/row.wav")); volume: 0.5 }
    readonly property SoundEffect select: SoundEffect { source: Themes.sound("select", Qt.resolvedUrl("../../sounds/clicked.wav")); volume: 0.5 }
    readonly property SoundEffect back: SoundEffect { source: Themes.sound("back", Qt.resolvedUrl("../../sounds/back.wav")); volume: 0.5 }
    readonly property SoundEffect edge: SoundEffect { source: Themes.sound("edge", Qt.resolvedUrl("../../sounds/edge.wav")); volume: 0.5 }
    // the Home overlay coming up
    readonly property SoundEffect open: SoundEffect { source: Themes.sound("open", Qt.resolvedUrl("../../sounds/open.wav")); volume: 0.5 }
    // going to another app (one already running, or Home)
    readonly property SoundEffect swap: SoundEffect { source: Themes.sound("swap", Qt.resolvedUrl("../../sounds/switch.wav")); volume: 0.5 }
    // starting a game or an app
    readonly property SoundEffect launch: SoundEffect { source: Themes.sound("launch", Qt.resolvedUrl("../../sounds/launch.wav")); volume: 0.5 }

    function play(effect) {
        if (!root.enabled || !effect) {
            return;
        }
        effect.stop();
        effect.play();
    }
}
