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
    property string chosenId: "eclipse"
    readonly property var current: T.pick(available, chosenId)

    signal changed()
    onCurrentChanged: changed()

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

    function choose(id) {
        themes.chosenId = id;
    }

    // a sound the theme brings, else the console's
    function sound(name, fallback) {
        return (themes.current.sounds && themes.current.sounds[name]) || fallback;
    }
}
