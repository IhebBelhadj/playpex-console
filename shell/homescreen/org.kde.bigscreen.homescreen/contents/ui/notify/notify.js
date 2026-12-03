// The console's notifications, their rules (Notify.qml keeps the state):
//
//   normalize(n)          every field there, a key when it has none
//   enqueue(queue, n)     one card per key: a newer one takes its place
//   coalesce(queue, t)    a run of one group's cards becomes one
//                         (t.groupTitle(group, count) names it)
//   life(n)               how long a card stays
//   shows(n, quiet)       while a film plays here, only what matters shows
//   remember(history, n, max)   the newest first, one per key, unread
.pragma library

var counter = 0;

function normalize(n) {
    n = n || {};
    return {
        key: n.key ? String(n.key) : "n:" + (++counter),
        kind: ["info", "success", "error", "app"].indexOf(n.kind) >= 0 ? n.kind : "info",
        title: n.title ? String(n.title) : "",
        text: n.text ? String(n.text) : "",
        source: n.source ? String(n.source) : "",
        icon: n.icon ? String(n.icon) : "",
        important: !!n.important,
        group: n.group ? String(n.group) : "",
        action: n.action ? String(n.action) : ""
    };
}

function enqueue(queue, n) {
    var i = queue.findIndex(function (q) { return q.key === n.key; });
    if (i < 0) return queue.concat([n]);
    var out = queue.slice();
    out[i] = n;
    return out;
}

function coalesce(queue, t) {
    // a card already merged carries its members: they count, not the card
    var out = [], firstOf = {}, members = {};
    queue.forEach(function (q) {
        if (!q.group) { out.push(q); return; }
        if (firstOf[q.group] === undefined) {
            firstOf[q.group] = out.length;
            members[q.group] = [];
            out.push(q);
        }
        members[q.group] = members[q.group].concat(q.members || [q]);
    });
    Object.keys(members).forEach(function (g) {
        var m = members[g];
        if (m.length < 2) return;
        var merged = Object.assign({}, m[0]);
        merged.title = t.groupTitle(g, m.length);
        merged.text = m.map(function (x) { return x.text || x.title; }).join(", ");
        merged.key = "group:" + g;
        merged.members = m;
        out[firstOf[g]] = merged;
    });
    return out;
}

function life(n) {
    return n && n.kind === "error" ? 8000 : 5000;
}

function shows(n, quiet) {
    return !quiet || !!n.important;
}

function remember(history, n, max) {
    var entry = Object.assign({}, n, { at: Date.now(), unread: true });
    return [entry].concat(history.filter(function (h) { return h.key !== n.key; })).slice(0, max);
}

// an app's notification (freedesktop: apps, KDE Connect's phone ones), as a
// card: {id, summary, body, appName, appIcon, critical}. Its body may carry
// a little markup: the words only.
function fromApp(a) {
    var body = String(a.body || "").replace(/<[^>]*>/g, "")
        .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"")
        .replace(/&#39;/g, "'").replace(/&amp;/g, "&").trim();
    return normalize({
        key: "app:" + a.id,
        kind: "app",
        title: a.summary || a.appName || "",
        text: body,
        source: a.appName || "",
        icon: a.appIcon || "",
        important: !!a.critical
    });
}
