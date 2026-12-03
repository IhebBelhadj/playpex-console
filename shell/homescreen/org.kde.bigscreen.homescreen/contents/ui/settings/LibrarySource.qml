// Settings › Library: the folders the Playpex server finds films and shows in
// (/admin/library). Each folder: what it holds (Left / Right: films, shows,
// both, other videos), A scans it again, X takes it out of the library
// (nothing on disk is touched; the downloads folder stays). "Add a folder"
// chooses one in Files; "Scan everything" looks through them all.
// While a scan runs the rows follow it.
// The same source shape as NetworkSource.

import QtQuick
import "../playpex"

Item {
    id: root

    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }
    property var askText: null
    property var pickFolder: null
    signal message(string text)
    // the same, for what went wrong (a red dot before it)
    signal failed(string text)

    readonly property var categories: [{ key: "folders", name: t("Folders") }]

    // { folders, scan, matchers }
    property var view: null
    property bool allowed: true
    property bool open: false

    function load() {
        PlaypexClient.get("/admin/library").then(r => { root.view = r; root.allowed = true; })
            .catch(e => { root.view = null; root.allowed = !(e && (e.status === 401 || e.status === 403)); });
    }
    function shown(key) { root.open = true; root.load(); }
    function hidden() { root.open = false; }
    Component.onCompleted: load()

    readonly property bool scanning: !!root.view && root.view.folders.some(f => f.scanning || f.queued)
    // following a scan while it's on screen
    Timer { interval: 2000; repeat: true; running: root.open && root.scanning; onTriggered: root.load() }

    readonly property var kinds: [
        { value: "mixed", label: t("Films and shows") },
        { value: "movies", label: t("Films") },
        { value: "shows", label: t("Shows") },
        { value: "other", label: t("Other videos") }
    ]
    function kindName(k) { return (kinds.find(x => x.value === k) || { label: k }).label; }

    readonly property string status: {
        if (!root.allowed) return t("The server keeps it to itself");
        if (!root.view) return t("Server not answering");
        const n = root.view.folders.reduce((a, f) => a + f.counts.ok, 0);
        return root.scanning ? t("Looking through the folders…")
            : t("%1 videos in %2 folders").replace("%1", n).replace("%2", root.view.folders.length);
    }

    function base(path) { return String(path).replace(/\/+$/, "").split("/").pop() || path; }

    function rows(key) {
        if (!root.allowed) return [{ kind: "note", label: t("The server keeps it to itself"),
            description: t("Its Settings on Playpex Console is off: turn it on in the dashboard, Settings, Security") }];
        if (!root.view) return [{ kind: "note", label: t("The Playpex server isn't answering") }];
        const list = root.view.folders.map(f => {
            const st = f.scanning ? t("Looking through it…") : f.queued ? t("Waiting to be looked through")
                : f.status === "missing" ? t("Can't be reached (a drive unplugged?)")
                : f.status && f.status.indexOf("error") === 0 ? f.status.slice(7)
                : t("%1 videos").replace("%1", f.counts.ok) + (f.counts.unmatched ? ", " + t("%1 not recognised").replace("%1", f.counts.unmatched) : "");
            return { kind: "folder", folder: f, label: f.builtin ? t("Downloads") : root.base(f.path),
                description: f.path + "  " + st, value: root.kindName(f.kind), stepper: !f.builtin,
                error: f.status === "missing" || (f.status || "").indexOf("error") === 0 };
        });
        return list.concat([
            { kind: "add", label: t("Add a folder"), description: t("A folder of films or shows on this console or a drive") },
            { kind: "scanAll", label: t("Scan everything"), description: root.scanning ? t("Looking through the folders…") : t("New files show up in the library") }
        ]);
    }

    function activate(r) {
        if (r.kind === "add" && root.pickFolder) {
            root.pickFolder({ title: t("Add a folder"), folder: "" }, path => {
                if (!path) return;
                PlaypexClient.post("/admin/library/folders", { path: path, kind: "mixed" }).then(() => {
                    root.message(t("Added: looking through it"));
                    root.load();
                }).catch(e => root.failed(e && e.status === 409 ? t("It's in the library already, or inside a folder that is")
                                                                 : t("That isn't a folder the server can read")));
            });
            return true;
        }
        if (r.kind === "scanAll" || r.kind === "folder") {
            const body = r.kind === "folder" ? { folderId: r.folder.id } : {};
            PlaypexClient.post("/admin/library/scan", body).then(() => { root.message(t("Looking through it…")); root.load(); })
                .catch(() => root.failed(t("The server didn't take that")));
            return true;
        }
        return false;
    }
    function step(r, d) {
        if (r.kind !== "folder" || r.folder.builtin) return false;
        const i = Math.max(0, kinds.findIndex(k => k.value === r.folder.kind));
        const next = kinds[(i + d + kinds.length) % kinds.length].value;
        PlaypexClient.patch("/admin/library/folders/" + r.folder.id, { kind: next }).then(() => root.load())
            .catch(() => root.failed(t("The server didn't take that")));
        return true;
    }
    function extra(r) {
        if (r.kind !== "folder" || r.folder.builtin) return false;
        PlaypexClient.del("/admin/library/folders/" + r.folder.id).then(() => {
            root.message(t("Taken out of the library: nothing on disk was touched"));
            root.load();
        }).catch(() => root.failed(t("The server didn't take that")));
        return true;
    }
    function aLabel(r) {
        return r.kind === "folder" ? t("Scan it") : r.kind === "add" ? t("Choose a folder") : r.kind === "scanAll" ? t("Scan") : "";
    }
    function xLabel(r) {
        return r.kind === "folder" && !r.folder.builtin ? t("Take out") : "";
    }
}
