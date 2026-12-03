// A theme's ground (docs/themes.md): its shader over the whole screen, at
// half resolution, its clock running only while it is seen; or its picture
// (cropped to fill); or its looped, silent video, playing only while seen,
// its poster shown until the first frame, while paused and with reduced motion. The console sets
// time, intro, resolution, focusAt, tab and pulse; the theme's own uniforms
// come from its theme.json, so the ShaderEffect is built for each theme with
// one property per uniform (ShaderEffect maps properties to uniforms by name).
// A theme without a ground (Classic) draws nothing: what is behind shows.
import QtQuick
import QtMultimedia
import "themes.js" as T

Item {
    id: root

    property var theme: T.CLASSIC
    // 0 to 1 during the start animation, then 1
    property real intro: 1
    // the home tells it when nobody sees it (an app or a game in front)
    property bool running: true
    // fed by the home through Themes: the focused item's centre, the tab, a
    // pulse; the centre and the tab are eased here (400 ms), so the light glides
    property point focusAt: Themes.focusAt
    property real tab: Themes.tab
    property real pulse: Themes.pulse
    property real focusX: focusAt.x
    property real focusY: focusAt.y
    property real easedTab: tab
    Behavior on focusX { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    Behavior on focusY { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    Behavior on easedTab { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

    // the shared clock (Themes.time), running while any ground is awake
    readonly property real time: Themes.time
    // "shader", "image", "video", or "" (Classic: nothing drawn)
    readonly property string kind: root.theme && root.theme.ground ? root.theme.ground.kind : ""
    readonly property bool sleeping: !(running && visible && !PlaypexTheme.reduceMotion && kind !== "")
    readonly property alias effect: holder.effect
    readonly property bool videoPlaying: player.playbackState === MediaPlayer.PlayingState

    property bool counted: false
    function count() {
        // only a shader needs the clock
        const want = !root.sleeping && root.kind === "shader";
        if (want === root.counted) return;
        Themes.awake += want ? 1 : -1;
        root.counted = want;
    }
    onSleepingChanged: count()
    Component.onDestruction: if (root.counted) Themes.awake -= 1

    Item {
        id: holder
        anchors.fill: parent
        property Item effect: null

        function build() {
            if (holder.effect) {
                holder.effect.destroy();
                holder.effect = null;
            }
            const g = root.theme && root.theme.ground;
            if (!g || g.kind !== "shader") return;
            let props = "";
            for (const u of g.uniforms) {
                props += u.type === "color"
                    ? "property color " + u.name + ": " + JSON.stringify(u.value) + "\n"
                    : "property real " + u.name + ": " + Number(u.value) + "\n";
            }
            const qml = "import QtQuick\n"
                + "ShaderEffect {\n"
                + "anchors.fill: parent\n"
                + "property real time: 0\nproperty real intro: 1\nproperty size resolution\n"
                + "property point focusAt\nproperty real tab: 0\nproperty real pulse: 0\n"
                + props
                + "fragmentShader: " + JSON.stringify(String(g.shader)) + "\n"
                + "layer.enabled: true\nlayer.smooth: true\n"
                + "}\n";
            let fx = null;
            try {
                fx = Qt.createQmlObject(qml, holder, "ThemeGround:" + root.theme.id);
            } catch (e) {
                // a theme the checks didn't catch: set aside, Classic takes over
                Themes.markBroken(root.theme.id, "its ground couldn't be built: " + (e.message || e));
                return;
            }
            // its shader didn't load (a damaged .qsb): set aside too
            const id = root.theme.id;
            fx.statusChanged.connect(() => { if (fx.status === ShaderEffect.Error) Themes.markBroken(id, "its shader couldn't be loaded"); });
            if (fx.status === ShaderEffect.Error) Themes.markBroken(id, "its shader couldn't be loaded");
            // the ground at half resolution: a slow, soft image, lighter on the TV's GPU
            fx.layer.textureSize = Qt.binding(() => Qt.size(Math.max(1, Math.round(holder.width / 2)), Math.max(1, Math.round(holder.height / 2))));
            fx.time = Qt.binding(() => root.time);
            fx.intro = Qt.binding(() => root.intro);
            fx.resolution = Qt.binding(() => Qt.size(Math.max(1, holder.width / 2), Math.max(1, holder.height / 2)));
            fx.focusAt = Qt.binding(() => Qt.point(root.focusX, root.focusY));
            fx.tab = Qt.binding(() => root.easedTab);
            fx.pulse = Qt.binding(() => root.pulse);
            holder.effect = fx;
        }
    }

    onThemeChanged: { holder.build(); count(); }
    onKindChanged: count()
    Component.onCompleted: { holder.build(); count(); }

    // ── a picture ──
    Image {
        objectName: "groundImage"
        anchors.fill: parent
        visible: root.kind === "image"
        source: visible ? root.theme.ground.image : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(root.width, root.height)
    }

    // ── a looped video, silent (no audio output) ──
    MediaPlayer {
        id: player
        source: root.kind === "video" ? root.theme.ground.video : ""
        loops: MediaPlayer.Infinite
        videoOutput: video
        // a frame has been shown since it last started playing
        property bool framed: false
        onPlaybackStateChanged: if (playbackState !== MediaPlayer.PlayingState) framed = false
        onPositionChanged: if (position > 0 && playbackState === MediaPlayer.PlayingState) framed = true
        readonly property bool wanted: root.kind === "video" && !root.sleeping
        onWantedChanged: wanted ? play() : pause()
        onSourceChanged: if (wanted) play()
        Component.onCompleted: if (wanted) play()
    }
    VideoOutput {
        id: video
        anchors.fill: parent
        visible: root.kind === "video"
        fillMode: VideoOutput.PreserveAspectCrop
    }
    Image {
        objectName: "groundPoster"
        anchors.fill: parent
        visible: root.kind === "video" && source.toString() !== ""
        source: root.kind === "video" ? root.theme.ground.poster : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(root.width, root.height)
        opacity: root.videoPlaying && player.framed ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }
}
