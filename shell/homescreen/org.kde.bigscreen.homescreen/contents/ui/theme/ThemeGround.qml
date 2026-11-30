// A theme's ground (docs/themes.md): its shader over the whole screen, at
// half resolution, its clock running only while it is seen. The console sets
// time, intro, resolution, focusAt, tab and pulse; the theme's own uniforms
// come from its theme.json, so the ShaderEffect is built for each theme with
// one property per uniform (ShaderEffect maps properties to uniforms by name).
// A theme without a ground (Classic) draws nothing: what is behind shows.
import QtQuick
import "themes.js" as T

Item {
    id: root

    property var theme: T.CLASSIC
    // 0 to 1 during the start animation, then 1
    property real intro: 1
    // the home tells it when nobody sees it (an app or a game in front)
    property bool running: true
    // fed by the home (Task 9): the focused tile's centre, the tab, a pulse
    property point focusAt: Qt.point(0.5, 0.5)
    property real tab: 0
    property real pulse: 0

    // the shared clock (Themes.time), running while any ground is awake
    readonly property real time: Themes.time
    readonly property bool sleeping: !(running && visible && !PlaypexTheme.reduceMotion && !!effect)
    readonly property alias effect: holder.effect

    property bool counted: false
    function count() {
        const want = !root.sleeping;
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
            const fx = Qt.createQmlObject(qml, holder, "ThemeGround:" + root.theme.id);
            // the ground at half resolution: a slow, soft image, lighter on the TV's GPU
            fx.layer.textureSize = Qt.binding(() => Qt.size(Math.max(1, Math.round(holder.width / 2)), Math.max(1, Math.round(holder.height / 2))));
            fx.time = Qt.binding(() => root.time);
            fx.intro = Qt.binding(() => root.intro);
            fx.resolution = Qt.binding(() => Qt.size(Math.max(1, holder.width / 2), Math.max(1, holder.height / 2)));
            fx.focusAt = Qt.binding(() => root.focusAt);
            fx.tab = Qt.binding(() => root.tab);
            fx.pulse = Qt.binding(() => root.pulse);
            holder.effect = fx;
        }
    }

    onThemeChanged: holder.build()
    Component.onCompleted: { holder.build(); count(); }
}
