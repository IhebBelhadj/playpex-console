// The titles Watch's spotlight shows: from the rows in order (not Continue
// watching), only titles with a backdrop, each title once, at most `max`.
.pragma library

function pick(rails, max) {
    const out = [], seen = {};
    for (const rail of rails || []) {
        if (rail.kind === "progress") continue;
        for (const e of rail.items || []) {
            if (out.length >= max) return out;
            if (e.kind !== "title" || !e.backdrop) continue;
            const id = e.mediaType + ":" + e.tmdbId;
            if (seen[id]) continue;
            seen[id] = true;
            out.push(e);
        }
    }
    return out;
}
