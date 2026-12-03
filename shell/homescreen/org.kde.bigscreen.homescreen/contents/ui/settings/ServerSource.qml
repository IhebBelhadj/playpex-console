// Settings › Downloads and Settings › Playpex server: the server's own
// settings (GET / PUT /admin/settings), the ones the dashboard's Settings page
// has, from the couch. The console on this machine acts as the server's admin
// (security.consoleAdmin, on by default on Playpex Console).
// `part` picks which: "downloads" or "server". Rows by kind:
//   switch    A turns it on / off
//   number    Left / Right by its step (0 reads as its `zero` words)
//   choice    Left / Right through its choices
//   text      A types it on the on-screen keys (`secret`: the password keys)
//   folder    A chooses it in Files
// A change the server applies only after a restart says so, and Playpex
// server › General then offers "Restart the server".
// The same source shape as NetworkSource.

import QtQuick
import "../playpex"

Item {
    id: root

    property string part: "server"
    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }
    property var askText: null
    // pickFolder({ title, folder }, cb): Files' folder chooser
    property var pickFolder: null
    signal message(string text)
    // the same, for what went wrong (a red dot before it)
    signal failed(string text)

    // GET /admin/settings: { settings, sources, env, logLevels, engines, engine }
    property var view: null
    property bool allowed: true
    // keys saved that wait for a restart
    property var pending: []

    function load() {
        PlaypexClient.get("/admin/settings").then(r => { root.view = r; root.allowed = true; })
            .catch(e => { root.view = null; root.allowed = !(e && (e.status === 401 || e.status === 403)); });
    }
    function shown(key) { root.load(); }
    Component.onCompleted: load()

    function value(path) {
        const s = root.view && root.view.settings;
        if (!s) return undefined;
        const [group, key] = path.split(".");
        return s[group] ? s[group][key] : undefined;
    }
    function lockedByEnv(path) {
        return !!(root.view && root.view.sources && root.view.sources[path] === "env");
    }

    readonly property var engines: root.view ? (root.view.engines || []).filter(e => e.available || e.id === value("downloads.engine")).map(e => ({ value: e.id, label: e.name || e.id })) : []
    readonly property var logLevels: root.view ? (root.view.logLevels || []).map(l => ({ value: l, label: l })) : []

    // { categories, rows: { key: [def] } }; def: { path, kind, label, description, … , restart }
    readonly property var layout: root.part === "downloads" ? ({
        categories: [
            { key: "queue", name: t("Queue") },
            { key: "speed", name: t("Speed") },
            { key: "seeding", name: t("Sharing back") },
            { key: "streaming", name: t("Streaming") },
            { key: "connections", name: t("Connections") }
        ],
        rows: {
            queue: [
                { path: "downloads.paused", kind: "switch", label: t("Pause all downloads"), description: t("They wait in the queue; films and shows still play") },
                { path: "downloads.maxActive", kind: "number", min: 1, max: 20, step: 1, label: t("Downloads at once"), description: t("The others wait their turn") },
                { path: "storage.downloadDir", kind: "folder", label: t("Where downloads go"), zero: t("The server's own folder"), restart: true,
                  description: t("What's already downloaded stays where it is") },
                { path: "downloads.engine", kind: "choice", choices: "engines", label: t("Torrent engine"), restart: true,
                  description: t("Downloads, their files and progress carry over") }
            ],
            speed: [
                { path: "downloads.downLimitKBps", kind: "number", min: 0, max: 100000, step: 512, unit: "KB/s", zero: t("No limit"),
                  label: t("Download speed limit"), description: t("Every download together") },
                { path: "downloads.upLimitKBps", kind: "number", min: 0, max: 100000, step: 128, unit: "KB/s", zero: t("No limit"),
                  label: t("Upload speed limit"), description: t("Every download together") },
                { path: "downloads.uploadSlots", kind: "number", min: 0, max: 100, step: 1, zero: t("Never upload"),
                  label: t("Upload slots per download"), description: t("People sent to at once") }
            ],
            seeding: [
                { path: "downloads.seedRatio", kind: "number", min: 0, max: 10, step: 0.1, zero: t("No ratio limit"),
                  label: t("Share back up to"), description: t("A finished download keeps uploading until it sent this many times its size") },
                { path: "downloads.seedMinutes", kind: "number", min: 0, max: 10080, step: 30, unit: "min", zero: t("No time limit"),
                  label: t("Share back for"), description: t("Or this long, whichever comes first") }
            ],
            streaming: [
                { path: "streaming.maxTorrents", kind: "number", min: 1, max: 20, step: 1, label: t("Torrents at once"),
                  description: t("Streams and downloads together: past it, a download nobody watches pauses") },
                { path: "streaming.maxTranscodes", kind: "number", min: 1, max: 8, step: 1, label: t("Sound conversions at once"),
                  description: t("For files whose sound the TV can't play") },
                { path: "streaming.maxLive", kind: "number", min: 1, max: 8, step: 1, label: t("Live channels at once") },
                { path: "streaming.idleTimeoutMinutes", kind: "number", min: 1, max: 120, step: 1, unit: "min",
                  label: t("Let go of a silent device after"), description: t("A device gone quiet this long loses its streams") }
            ],
            connections: [
                { path: "downloads.portForwarding", kind: "switch", restart: true, label: t("Open the port on the router"),
                  description: t("More people to download from (UPnP), when the router allows it") },
                { path: "downloads.peerPort", kind: "text", digits: true, restart: true, label: t("Port for other BitTorrent clients"),
                  description: t("Taken: another free one is used") }
            ]
        }
    }) : ({
        categories: [
            { key: "general", name: t("General") },
            { key: "network", name: t("Network") },
            { key: "sharing", name: t("Sharing") },
            { key: "information", name: t("Information") },
            { key: "security", name: t("Security") }
        ],
        rows: {
            general: [
                { path: "general.serverName", kind: "text", label: t("Server name"), description: t("What phones and other screens call it") },
                { path: "general.logLevel", kind: "choice", choices: "logLevels", label: t("Log detail"), description: t("Debug logs every request; info is enough day to day") }
            ],
            network: [
                { path: "network.lanSharing", kind: "switch", restart: true, label: t("Share on the home network"),
                  description: t("Phones and other screens can use it (each one pairs first). Off: this console only") },
                { path: "network.discovery", kind: "switch", label: t("Let devices find it"),
                  description: t("Apps list it without typing an address") },
                { path: "network.hostname", kind: "text", label: t("Name on the network"),
                  description: t("Typed in a browser or in Playpex TV instead of an address") }
            ],
            sharing: [
                { path: "dlna.enabled", kind: "switch", label: t("DLNA"), description: t("Smart TVs and players on the network see the library") },
                { path: "cast.enabled", kind: "switch", label: t("Let phones cast to Playpex screens") },
                { path: "cast.youtube", kind: "switch", label: t("Show Playpex screens in YouTube's Cast list"),
                  description: t("YouTube's own casting: an update of theirs can break it for a while") }
            ],
            information: [
                { path: "metadata.language", kind: "text", label: t("Language of titles and overviews"), description: t("A language code: en-US, fr, pt-BR, ja") },
                { path: "metadata.region", kind: "text", label: t("Region"), zero: t("TMDB's default"), description: t("A country code: what \"now playing\" means (US, FR, GB)") },
                { path: "providers.tmdbApiKey", kind: "text", secret: true, label: t("Your own TMDB key"), zero: t("Playpex's own key"),
                  description: t("themoviedb.org, Settings, API") },
                { path: "providers.openSubtitlesApiKey", kind: "text", secret: true, label: t("OpenSubtitles key"), description: t("opensubtitles.com, Consumers") },
                { path: "providers.wyzieApiKey", kind: "text", secret: true, label: t("Wyzie Subs key"), description: t("store.wyzie.io") }
            ],
            security: [
                { path: "security.requirePairingOnLoopback", kind: "switch", label: t("Pair apps on this console too"),
                  description: t("Off: apps on this machine are trusted without pairing") },
                { path: "security.pairingRequestMinutes", kind: "number", min: 1, max: 60, step: 1, unit: "min", restart: true,
                  label: t("Pairing codes last") }
            ]
        }
    })
    readonly property var categories: layout.categories

    readonly property string status: {
        if (!root.allowed) return t("The server keeps these to itself");
        if (!root.view) return t("Server not answering");
        if (root.part === "downloads") {
            if (value("downloads.paused")) return t("Paused");
            return t("%1 at once").replace("%1", value("downloads.maxActive"))
                + (value("downloads.downLimitKBps") > 0 ? ", " + t("limited") : "");
        }
        return (value("general.serverName") || "") + (value("network.lanSharing") ? ", " + t("on the home network") : ", " + t("this console only"));
    }

    function text(def) {
        const v = value(def.path);
        if (def.kind === "switch") return "";
        if (def.secret) return v ? t("Set") : (def.zero || t("Not set"));
        if (def.kind === "choice") {
            const c = (root[def.choices] || []).find(c => c.value === v);
            return c ? c.label : (v ?? "");
        }
        if (def.kind === "number") {
            if (Number(v) === 0 && def.zero) return def.zero;
            const n = def.step < 1 ? Number(v).toFixed(1) : String(v);
            return n + (def.unit ? " " + def.unit : "");
        }
        if (v === "" || v === null || v === undefined) return def.zero || t("Empty");
        return String(v);
    }

    function rows(key) {
        if (!root.allowed) return [{ kind: "note", label: t("The server keeps these to itself"),
            description: t("Its Settings on Playpex Console is off: turn it on in the dashboard, Settings, Security") }];
        if (!root.view) return [{ kind: "note", label: t("The Playpex server isn't answering"),
            description: t("It starts with this console: give it a moment") }];
        const list = (root.layout.rows[key] || root.layout.rows[root.categories[0].key]).map(def => {
            const locked = root.lockedByEnv(def.path);
            const desc = locked ? t("Set by the server's environment: it wins over this") : (def.description || "");
            const r = { kind: "server", def: def, label: def.label, description: desc,
                stepper: def.kind === "number" || def.kind === "choice" };
            if (def.kind === "switch") r.on = !!value(def.path);
            else r.value = root.text(def);
            return r;
        });
        if (root.part === "server" && key === "general") {
            list.push({ kind: "restart", label: t("Restart the server"),
                description: root.pending.length ? t("To apply what's waiting for it: %1").replace("%1", root.pending.length) : t("Streams and downloads pick up again on their own") });
        }
        return list;
    }

    function save(def, v) {
        const [group, key] = def.path.split(".");
        const body = {};
        body[group] = {};
        body[group][key] = v;
        PlaypexClient.put("/admin/settings", body).then(r => {
            if (r && r.settings) root.view = r.settings;
            const later = (r && r.restartRequired) || [];
            if (later.length) {
                root.pending = root.pending.concat(later.filter(k => root.pending.indexOf(k) < 0));
                root.message(t("Saved: the server applies it when it restarts (Playpex server, General)"));
            } else if (r && r.lockedByEnv && r.lockedByEnv.length) {
                root.message(t("Saved, but the server's environment still sets it"));
            }
            root.load();
        }).catch(e => root.failed((e && e.body && e.body.errors && e.body.errors[0]) || t("The server didn't take that")));
    }

    function activate(r) {
        if (r.kind === "restart") {
            root.message(t("Restarting the server…"));
            PlaypexClient.post("/admin/restart").then(() => {
                root.pending = [];
                reload.start();
            }).catch(() => root.failed(t("The server didn't restart")));
            return true;
        }
        if (r.kind !== "server") return false;
        const def = r.def;
        if (def.kind === "switch") { root.save(def, !r.on); return true; }
        if (def.kind === "number" || def.kind === "choice") return root.step(r, 1);
        if (def.kind === "folder" && root.pickFolder) {
            root.pickFolder({ title: def.label, folder: value(def.path) || "" }, chosen => { if (chosen) root.save(def, chosen); });
            return true;
        }
        if (def.kind === "text" && root.askText) {
            root.askText({ title: def.label, password: !!def.secret, value: def.secret ? "" : String(value(def.path) ?? "") }, typed => {
                if (typed === null || typed === undefined) return;
                if (def.digits) {
                    const n = parseInt(typed, 10);
                    if (!(n >= 1024 && n <= 65535)) { root.failed(t("A port is a number from 1024 to 65535")); return; }
                    root.save(def, n);
                } else root.save(def, typed);
            });
            return true;
        }
        return false;
    }
    // after a restart: read it again once it's back
    Timer { id: reload; interval: 2500; onTriggered: { root.load(); root.message(root.t("The server restarted")); } }

    function step(r, d) {
        if (r.kind !== "server") return false;
        const def = r.def, v = value(def.path);
        if (def.kind === "number") {
            const n = Math.max(def.min, Math.min(def.max, Math.round((Number(v || 0) + d * def.step) * 10) / 10));
            if (n === Number(v)) return false;
            root.save(def, n);
            return true;
        }
        if (def.kind === "choice") {
            const c = root[def.choices] || [];
            if (c.length < 2) return false;
            const i = Math.max(0, c.findIndex(x => x.value === v));
            root.save(def, c[(i + d + c.length) % c.length].value);
            return true;
        }
        return false;
    }
    function extra(r) {
        // X on a text or folder: back to its default
        if (r.kind !== "server" || (r.def.kind !== "text" && r.def.kind !== "folder") || r.def.digits) return false;
        root.save(r.def, "");
        return true;
    }
    function aLabel(r) {
        if (r.kind === "restart") return t("Restart");
        if (r.kind !== "server") return "";
        const k = r.def.kind;
        return k === "switch" ? (r.on ? t("Turn off") : t("Turn on")) : k === "folder" ? t("Choose a folder")
            : k === "text" ? t("Type it") : t("Change");
    }
    function xLabel(r) {
        return r.kind === "server" && (r.def.kind === "text" || r.def.kind === "folder") && !r.def.digits ? t("Default") : "";
    }
}
