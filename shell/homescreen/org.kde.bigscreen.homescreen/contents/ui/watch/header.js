// The words of Watch's header (WatchHeader.qml): the focused entry's own
// (WatchView.entry()) and, once asked for, its title page's details
// (PlaypexClient.title(): overview, genres, runtime), as Playpex TV's
// title info lays them out.
.pragma library

const SEP = "  ·  ";

function runtimeText(minutes, translate) {
    if (!(minutes > 0)) return "";
    const h = Math.floor(minutes / 60), m = minutes % 60;
    if (!h) return m + " " + translate("min");
    return h + " " + translate("h") + (m ? " " + m + " " + translate("min") : "");
}

// what it is: the entry's line, and the runtime for a title
function metaLine(entry, details, translate) {
    if (!entry) return "";
    const parts = [entry.meta || ""];
    if (entry.kind === "title" && details) parts.push(runtimeText(details.runtime, translate));
    return parts.filter(Boolean).join(SEP);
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
