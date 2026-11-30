// The console's themes (docs/themes.md): the ones there are (the
// playpex-themes helper lists them; HomeScreen hands its reply to load()),
// the one chosen, and the one in use: the chosen one, or Classic when it
// is missing or broken.
pragma Singleton
import QtQuick
import "themes.js" as T

QtObject {
    id: themes

    property var available: [T.CLASSIC]
    // the ones left out, and why: { dir, reason }
    property var invalid: []
    // the console's own choice (Plasmoid.configuration.theme): before anyone
    // signs in, and for profiles without one; the signed-in profile's
    // (its Playpex setting client.console.theme), which wins
    property string consoleId: "eclipse"
    property string profileId: ""
    readonly property string chosenId: profileId || consoleId
    // set by HomeScreen while someone is signed in: writes the profile's choice
    property var profileWriter: null
    // the theme's music (Settings › Display): on or off, and its volume
    property bool musicOn: true
    property real musicVolume: 0.4
    readonly property var current: T.pick(available, chosenId)

    signal changed()
    onCurrentChanged: changed()

    // one clock for every ground on screen (the boot's, the picker's, the
    // home's draw the same moment, so handing one to the next shows no jump);
    // it runs while any ground is awake (ThemeGround counts itself in `awake`)
    property real time: 12
    property int awake: 0
    readonly property FrameAnimation clock: FrameAnimation {
        running: themes.awake > 0 && !PlaypexTheme.reduceMotion
        onTriggered: themes.time += frameTime * (themes.current.ground ? themes.current.ground.speed : 1)
    }

    // an icon of the console's (docs/themes.md, "Icon sets"): the theme's
    // icons/<name>.svg when it has one, else the console's own
    function icon(name, fallback) {
        const t = themes.current;
        return t.icons && t.icons.indexOf(name) >= 0 ? t.dir + "icons/" + name + ".svg" : fallback;
    }

    // the same, for a console icon at <dir><name>.svg
    function iconFrom(dir, name) {
        return themes.icon(name, dir + name + ".svg");
    }

    // what the home tells the ground (docs/themes.md, "Reactive grounds"):
    // the focused item's centre (0 to 1 of the screen, y down), the tab's
    // index, and a pulse on each focus move; ThemeGround eases focusAt and tab
    property point focusAt: Qt.point(0.5, 0.5)
    property real tab: 0
    property real pulse: 0
    readonly property NumberAnimation pulseDecay: NumberAnimation {
        target: themes
        property: "pulse"
        from: 1
        to: 0
        duration: 600
        easing.type: Easing.OutCubic
    }
    function nudge() {
        if (PlaypexTheme.reduceMotion) return;
        themes.pulse = 1;
        pulseDecay.restart();
    }

    // the helper's reply: { themes: [{ dir, origin, manifest }], invalid: [{ dir, reason }] }
    function load(reply) {
        const out = [];
        const bad = (reply && reply.invalid ? reply.invalid : []).slice();
        for (const entry of (reply && reply.themes) || []) {
            const r = T.normalize(Object.assign({}, entry.manifest, { origin: entry.origin }), entry.dir);
            if (r.ok) out.push(r.theme);
            else bad.push({ dir: entry.dir, reason: r.reason });
        }
        themes.invalid = bad;
        themes.available = T.merge([[T.CLASSIC], out]);
    }

    // Settings and the gallery: the signed-in profile's theme, else the console's
    function choose(id) {
        if (themes.profileWriter) {
            themes.profileId = id;
            themes.profileWriter(id);
        } else {
            themes.consoleId = id;
        }
    }

    // a sound the theme brings, else the console's
    function sound(name, fallback) {
        return (themes.current.sounds && themes.current.sounds[name]) || fallback;
    }
}
