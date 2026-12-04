// The words of Watch's header (WatchHeader.qml): the focused entry's own
// (WatchView.entry()) and, once asked for, its title page's details
// (PlaypexClient.title(): overview, genres, runtime, imdbId) and its IMDb
// rating (PlaypexClient.imdb()), as Playpex TV's title info lays them out.
.pragma library

const SEP = "  ·  ";

// the story, told short: about two lines of the header's (and the
// spotlight's) story at 22 px, read from the sofa in a glance
var STORY_CHARS = 140;

function runtimeText(minutes, translate) {
    if (!(minutes > 0)) return "";
    const h = Math.floor(minutes / 60), m = minutes % 60;
    if (!h) return m + " " + translate("min");
    return h + " " + translate("h") + (m ? " " + m + " " + translate("min") : "");
}

// the key a title's details and rating are kept by
function key(entry) {
    return entry ? entry.mediaType + ":" + entry.tmdbId : "";
}

// the score shown for an entry: IMDb's when known (Playpex TV's logo and
// the rating), else TMDB's vote as a star; a card has none
function score(entry, imdb) {
    if (!entry || entry.kind !== "title") return null;
    if (imdb && typeof imdb.rating === "number") return { source: "imdb", text: imdb.rating.toFixed(1) };
    if (entry.vote > 0) return { source: "tmdb", text: entry.vote.toFixed(1) };
    return null;
}

// what it is, in parts: the entry's line, its score, the runtime for a title.
// A part is { source: "" | "imdb" | "tmdb", text }
function metaParts(entry, details, translate, imdb) {
    if (!entry) return [];
    const out = [];
    if (entry.meta) out.push({ source: "", text: entry.meta });
    const s = score(entry, imdb);
    if (s) out.push(s);
    if (entry.kind === "title" && details) {
        const r = runtimeText(details.runtime, translate);
        if (r) out.push({ source: "", text: r });
    }
    return out;
}

function partText(p) {
    return p.source === "imdb" ? "IMDb " + p.text : p.source === "tmdb" ? "★ " + p.text : p.text;
}

// the same as one line of text
function metaLine(entry, details, translate, imdb) {
    return metaParts(entry, details, translate, imdb).map(partText).join(SEP);
}

// up to three genres
function genreLine(details) {
    if (!details || !details.genres) return "";
    return details.genres.slice(0, 3).map(g => g.name).filter(Boolean).join(", ");
}

// its story: the entry's, else the title page's
function story(entry, details) {
    if (!entry) return "";
    return entry.overview || (details && details.overview) || "";
}

// "Dr." or "J." end no sentence
const ABBREV = /(?:^|\s)(?:Dr|Mr|Mrs|Ms|Mt|St|Jr|Sr|vs|No|[A-Z])\.$/;

// a story at most `max` characters long: whole sentences when they fill
// most of it, else whole words and "…"
function shortStory(text, max) {
    text = (text || "").trim();
    if (text.length <= max) return text;
    const head = text.slice(0, max + 1);
    const ends = /[.!?]["”’)]?(?=\s)/g;
    let best = -1, m;
    while ((m = ends.exec(head)) !== null) {
        const end = m.index + m[0].length;
        if (end > max) break;
        if (!ABBREV.test(head.slice(0, m.index + 1))) best = end;
    }
    if (best >= Math.round(max * 0.6)) return text.slice(0, best);
    const space = head.lastIndexOf(" ");
    if (space <= 0) return text.slice(0, max) + "…";
    return text.slice(0, space).replace(/[\s,;:—–-]+$/, "") + "…";
}

// what to ask the server next for a title, by its key: its details, then
// (with an IMDb id among them) its IMDb rating; "" when asked or known.
// In both maps, null is "asked", a missing key "not yet" (or failed)
function nextLookup(details, ratings, k) {
    const d = details[k];
    if (d === undefined) return "details";
    if (!d || !/^tt\d+$/.test(d.imdbId || "")) return "";
    return ratings[k] === undefined ? "rating" : "";
}
