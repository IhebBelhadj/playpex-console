// A theme's music (docs/themes.md): one looped track, heard only while the
// home or "Choose a profile" shows. It rises over 1.5 s when `playing` turns
// on and falls away over 0.8 s when it turns off (a game, an app, Playpex TV
// in front), then pauses where it was, to go on from there next time.
import QtQuick
import QtMultimedia

Item {
    id: root

    property url source: ""
    property bool playing: false
    // the volume it settles at, 0 to 1
    property real level: 0.4

    readonly property alias volume: out.volume
    readonly property bool playerPlaying: player.playbackState === MediaPlayer.PlayingState
    readonly property bool audible: playerPlaying && out.volume > 0.001

    readonly property bool wanted: root.playing && root.source.toString() !== ""
    onWantedChanged: wanted ? rise() : fall()
    onSourceChanged: {
        player.stop();
        out.volume = 0;
        if (wanted) rise();
    }
    onLevelChanged: if (wanted && !riseAnim.running) out.volume = root.level

    function rise() {
        fallAnim.stop();
        if (!player.playing) out.volume = 0;
        player.play();
        riseAnim.from = out.volume;
        riseAnim.to = root.level;
        riseAnim.restart();
    }
    function fall() {
        riseAnim.stop();
        if (!root.playerPlaying) { out.volume = 0; return; }
        fallAnim.from = out.volume;
        fallAnim.restart();
    }

    MediaPlayer {
        id: player
        source: root.source
        loops: MediaPlayer.Infinite
        audioOutput: AudioOutput { id: out; volume: 0 }
    }
    NumberAnimation {
        id: riseAnim
        target: out
        property: "volume"
        duration: 1500
        easing.type: Easing.InOutSine
    }
    SequentialAnimation {
        id: fallAnim
        property alias from: fallStep.from
        NumberAnimation { id: fallStep; target: out; property: "volume"; to: 0; duration: 800; easing.type: Easing.InOutSine }
        ScriptAction { script: player.pause() }
    }
}
