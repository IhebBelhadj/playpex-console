// The Home overlay's card for a running window: what the home shows for the
// same game or app (its poster, or its white line icon), never the window's
// own icon (a game's window is Wine's or gamescope's).
.pragma library
.import "../ps/glyphs.js" as Glyphs

// windows that are the console's own helpers, not apps
const HIDDEN = ["playpex-keyboard"];

function bare(id) {
    return String(id || "").replace(/\.desktop$/, "").toLowerCase();
}

// the game whose slug the unit's name starts with (a scope can add "-<n>");
// the longest wins, so "dead-cells" isn't "dead"
function bySlug(entries, slug) {
    let best = null, bestLength = -1;
    for (const e of entries) {
        const id = bare(e.id);
        const own = e.slug ? String(e.slug).toLowerCase()
            : id.indexOf("playpex-custom-") === 0 ? id.slice(15)
            : id.indexOf("playpex-game-") === 0 ? id.slice(13) : "";
        if (!own) continue;
        const s = String(slug).toLowerCase();
        if ((s === own || s.indexOf(own + "-") === 0) && own.length > bestLength) {
            best = e;
            bestLength = own.length;
        }
    }
    return best;
}

function skip(task) {
    return HIDDEN.indexOf(bare(task.appId)) >= 0;
}

// task: {appId, name, pid}; entries: the home's games and apps ({id, name,
// icon, poster, slug?}); slug: the game launcher unit the window runs in, or ""
function cardFor(task, entries, slug) {
    let entry = null;
    if (slug) entry = bySlug(entries, slug);
    if (!entry) {
        const id = bare(task.appId);
        if (id) entry = entries.find(e => bare(e.id) === id) || null;
    }
    if (!entry) {
        const own = Glyphs.own(String(task.appId || "")) || Glyphs.own(bare(task.appId));
        return { name: task.name, poster: "", glyph: own || Glyphs.appGlyph({ id: task.appId, icon: "", name: task.name }) };
    }
    return {
        name: entry.name || task.name,
        poster: entry.poster || "",
        glyph: entry.poster ? "" : Glyphs.glyphFor(entry)
    };
}
