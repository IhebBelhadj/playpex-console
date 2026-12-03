// Settings (plan P6): the console's own, from the couch. Every section down
// a rail on the left, each with how it is now under its name (the Wi-Fi in
// use, what Bluetooth has connected, the volume…); the chosen one's page
// beside it, following the rail as it moves. A (or Right) goes into the page;
// a section in several parts shows them as tabs over its rows (Up from the
// first row, then Left / Right). B steps back: the rows, the rail, closed.
//
//   This console    Network (NetworkSource), Bluetooth (BluetoothSource),
//                   Display and sound (DeviceSource)
//   Playpex         Library (LibrarySource), Playpex player (PlayerSource),
//                   Plugins (on / off, and each one's options as its manifest
//                   declares them), Downloads and Playpex server (ServerSource:
//                   the server's own settings, as its dashboard has them)
//   You and it      Games (SteamGridDB's key), Profiles, System
//
// The Playpex server runs on this console (a system service, from boot); its
// settings are the admin's, and the console on this machine acts as its admin
// (security.consoleAdmin, on by default on Playpex Console).
//
//   open()     shows it          done()     Back on the rail: it closed
//   profilesRequested()          "Choose a profile"
//   systemSettingsRequested(kcm) one of Bigscreen's settings pages ("": all)

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"
import "../playpex"
import "../keyboard" as Kb
import "../ps" as Ps
import "../games" as GamesUi
import "../notify" as NotifyUi

FocusScope {
    id: root

    property bool soundsEnabled: true
    property bool active: false
    property var translate: function (s) { return s; }

    signal done()
    signal profilesRequested()
    signal systemSettingsRequested(string kcm)
    // X then Remove in the theme gallery: HomeScreen asks playpex-themes
    signal themeRemoveRequested(string id)
    // HomeScreen's quickSys: the sound and the brightness (Display and sound)
    property var system: null
    // the file explorer (HomeScreen's Files): pickFolder({ title, folder }, cb)
    property var files: null

    readonly property real u: height / 1080
    readonly property real side: 120 * u

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    // ── the sources of the native sections ──
    NetworkSource { id: network; translate: root.translate; askText: root.askText; onMessage: (m) => root.message = m; onFailed: (m) => root.fail(m) }
    BluetoothSource { id: bluetooth; translate: root.translate; askText: root.askText; onMessage: (m) => root.message = m; onFailed: (m) => root.fail(m) }
    DeviceSource {
        id: device
        translate: root.translate
        system: root.system
        onMessage: (m) => root.message = m
        onPageRequested: (kcm) => root.systemSettingsRequested(kcm)
        onGalleryRequested: gallery.open()
    }
    PlayerSource { id: player; translate: root.translate; askText: root.askText; onMessage: (m) => root.message = m; onFailed: (m) => root.fail(m) }
    LibrarySource { id: library; translate: root.translate; pickFolder: root.pickFolder; onMessage: (m) => root.message = m; onFailed: (m) => root.fail(m) }
    ServerSource { id: downloads; part: "downloads"; translate: root.translate; askText: root.askText; pickFolder: root.pickFolder; onMessage: (m) => root.message = m; onFailed: (m) => root.fail(m) }
    ServerSource { id: server; part: "server"; translate: root.translate; askText: root.askText; pickFolder: root.pickFolder; onMessage: (m) => root.message = m; onFailed: (m) => root.fail(m) }

    // Files' folder chooser, the focus back here after it
    function pickFolder(opts, cb) {
        if (!root.files) { root.message = root.translate("Files isn't there to choose a folder"); return; }
        root.files.pickFolder(opts, chosen => { main.forceActiveFocus(); cb(chosen); });
    }

    // the rail, in three groups: this console, Playpex, you and the system
    readonly property var sections: [
        { key: "network", name: translate("Network"), icon: "wifi", source: network, group: 0 },
        { key: "bluetooth", name: translate("Bluetooth"), icon: "bluetooth", source: bluetooth, group: 0 },
        { key: "device", name: translate("Display and sound"), icon: "display", source: device, group: 0 },
        { key: "library", name: translate("Library"), icon: "library", source: library, group: 1 },
        { key: "player", name: translate("Playpex player"), icon: "player", source: player, group: 1 },
        { key: "plugins", name: translate("Plugins"), icon: "plugins", source: null, group: 1 },
        { key: "downloads", name: translate("Downloads"), icon: "downloads", source: downloads, group: 1 },
        { key: "server", name: translate("Playpex server"), icon: "media", source: server, group: 1 },
        { key: "games", name: translate("Games"), icon: "gamepad", source: null, group: 2 },
        { key: "profiles", name: translate("Profiles"), icon: "profile", source: null, group: 2 },
        { key: "system", name: translate("System"), icon: "system", source: null, group: 2 }
    ]
    // what each section says under its name: how it is now
    function statusOf(key) {
        if (key === "library") return library.status;
        if (key === "downloads") return downloads.status;
        if (key === "server") return server.status;
        if (key === "network") return network.status;
        if (key === "bluetooth") return bluetooth.status;
        if (key === "device") return device.status;
        if (key === "player") return player.status;
        if (key === "plugins") return !root.allowed ? translate("The server keeps them to itself")
            : root.plugins.length === 0 ? translate("None installed")
            : translate("%1 of %2 on").replace("%1", root.plugins.filter(p => p.enabled).length).replace("%2", root.plugins.length);
        if (key === "games") return root.sgdbSet ? translate("SteamGridDB pictures on") : translate("Steam's pictures only");
        if (key === "profiles") return PlaypexClient.profile ? translate("%1 on the console").replace("%1", PlaypexClient.profile.name)
            : translate("Nobody chosen");
        const srv = PlaypexClient.server;
        return srv ? srv.name + " " + (srv.version || "") : translate("Server not answering");
    }

    property int sectionIndex: 0
    readonly property string section: sections[sectionIndex].key
    readonly property var source: sections[sectionIndex].source
    readonly property var categories: source ? source.categories : [{ key: section, name: sections[sectionIndex].name }]
    property int categoryIndex: 0
    readonly property string category: categories[Math.min(categoryIndex, categories.length - 1)].key
    // 0 the rail, 1 the tabs (a section in parts), 2 the rows
    property int zone: 0
    property int rowIndex: 0
    // a plugin's options open over the plugins (its id), or ""
    property string pluginId: ""

    // what the server answered
    property bool allowed: true
    property var plugins: []
    property var serverSettings: null
    property var pluginSettings: null
    // what a press answered: shown at the bottom (notify/ActionToast.qml)
    property string message: ""
    property bool messageIsError: false
    // said, then let go: the same words again are said again
    onMessageChanged: {
        if (!root.message) return;
        toast.show(root.message, root.messageIsError);
        root.messageIsError = false;
        root.message = "";
    }
    function fail(text) {
        root.message = "";
        root.messageIsError = true;
        root.message = text;
    }

    function open() {
        root.active = true;
        root.zone = 0;
        root.load();
        player.load();
        root.selectSection(0);
        main.forceActiveFocus();
    }
    function close() {
        root.leaveSection();
        root.active = false;
        root.done();
    }

    // the rail's choice: its page shows beside it, on its first part
    function selectSection(i) {
        root.leaveSection();
        root.sectionIndex = i;
        root.categoryIndex = 0;
        root.rowIndex = 0;
        root.pluginId = "";
        root.message = "";
        if (root.source) root.source.shown(root.category);
    }
    function leaveSection() {
        if (root.source && root.source.hidden) root.source.hidden();
    }
    function showCategory(i) {
        root.categoryIndex = i;
        root.rowIndex = 0;
        root.message = "";
        if (root.source) root.source.shown(root.category);
    }

    // text from the on-screen keys, for a source (a Wi-Fi password)
    property var askCallback: null
    function askText(opts, cb) {
        keyboard.def = null;
        keyboard.purpose = "ask";
        keyboard.password = !!opts.password;
        keyboard.title = opts.title || "";
        keyboard.value = opts.value || "";
        keyboard.maxLength = opts.password ? 63 : 200;
        keyboard.capitalizeWords = false;
        root.askCallback = cb;
        keyboard.visible = true;
        keyboard.forceActiveFocus();
    }

    // Games: SteamGridDB's key (playpex-games), the games' TMDB
    GamesUi.GameHelper { id: gameHelper }
    property bool sgdbSet: false
    // "settings" (typed or pasted here), "build" (this build's, PLAYPEX_STEAMGRIDDB_KEY)
    property string sgdbSource: ""
    function setSgdbKey(key) {
        root.message = root.translate("Checking the key with SteamGridDB…");
        gameHelper.call(["sgdb-key", "set", key], r => {
            root.message = r.error ? root.translate(r.error) : root.translate("Saved: games get SteamGridDB's covers, banners and logos");
            if (r.ok) { root.sgdbSet = true; root.sgdbSource = "settings"; }
        });
    }
    TextEdit { id: clipboard; visible: false }

    function load() {
        root.message = "";
        gameHelper.call(["sgdb-key"], r => { root.sgdbSet = !!r.set; root.sgdbSource = r.source || ""; });
        PlaypexClient.get("/admin/plugins").then(r => {
            root.allowed = true;
            root.plugins = (r.plugins || []).filter(p => p.origin !== "dev" || p.enabled);
        }).catch(e => {
            root.allowed = e.status !== 401;
            root.plugins = [];
        });
        PlaypexClient.get("/admin/settings").then(r => root.serverSettings = r).catch(() => root.serverSettings = null);
    }
    function loadPlugin(id) {
        root.pluginSettings = null;
        PlaypexClient.get("/admin/plugins/" + id + "/settings").then(r => {
            if (root.pluginId === id) root.pluginSettings = r;
        }).catch(() => root.fail(root.translate("This plugin's options couldn't be read")));
    }

    // ── the rows of what's shown ──

    function serverValue(path) {
        const s = root.serverSettings && (root.serverSettings.settings || root.serverSettings);
        if (!s) return undefined;
        const [group, key] = path.split(".");
        return s[group] ? s[group][key] : undefined;
    }

    readonly property var rows: root.source ? root.source.rows(root.category) : root.legacyRows
    readonly property var legacyRows: {
        if (root.source) return [];
        if (root.section === "plugins") {
            if (!root.allowed) return [{ kind: "note", label: root.translate("The server keeps its plugins to itself"),
                description: root.translate("Its Settings on Playpex Console is off: turn it on in the dashboard, Settings, Security") }];
            if (root.pluginId) {
                const ps = root.pluginSettings;
                if (!ps) return [{ kind: "note", label: root.translate("Reading its options…") }];
                const defs = (ps.definitions || []).filter(d => d.scope === "server" && d.type !== "list" && root.shownDef(d, ps.server));
                if (defs.length === 0) return [{ kind: "note", label: root.translate("This plugin has no options here") }];
                return defs.map(d => ({ kind: "option", def: d, label: d.label, description: d.description || "",
                    value: root.optionText(d, ps), on: d.type === "switch" ? !!ps.server[d.key] : undefined }));
            }
            if (root.plugins.length === 0) return [{ kind: "note", label: root.translate("No plugins on this server"),
                description: root.translate("Plugins are installed from the dashboard (Plugins), on a phone or a computer") }];
            return root.plugins.map(p => ({ kind: "plugin", plugin: p, label: p.name,
                description: p.state === "failed" ? (p.error || root.translate("It failed to start")) : (p.description || ""),
                on: !!p.enabled, error: p.state === "failed" }));
        }
        if (root.section === "games") {
            return [
                { kind: "sgdb", label: root.translate("Game pictures from SteamGridDB"),
                  description: root.translate("Covers, banners and logos for every game, as TMDB is for films and shows. A free key: steamgriddb.com, Preferences, API."),
                  value: root.sgdbSource === "build" ? root.translate("This build's key") : root.sgdbSet ? root.translate("Key saved") : root.translate("Type the key") },
                { kind: "sgdbPaste", label: root.translate("Paste the key"), description: root.translate("Copied on this console, or shared from a phone (KDE Connect)") }
            ].concat(root.sgdbSource === "settings" ? [{ kind: "sgdbClear", label: root.translate("Remove the key"), description: root.translate("Steam's pictures only") }] : []);
        }
        if (root.section === "profiles") {
            const list = PlaypexClient.profiles.map(p => ({ kind: "profile", profile: p, label: p.name,
                description: p.isKid ? root.translate("Kids profile") : p.hasPin ? root.translate("Locked with a PIN") : "",
                value: PlaypexClient.profile && PlaypexClient.profile.id === p.id ? root.translate("On this console now") : "" }));
            return list.concat([{ kind: "profiles", label: root.translate("Choose or add a profile"), description: "" }]);
        }
        const srv = PlaypexClient.server;
        return [
            { kind: "info", label: root.translate("Playpex server"), value: srv ? (srv.name + "  " + (srv.version || "")) : root.translate("Not answering") },
            { kind: "info", label: root.translate("Dashboard"), description: root.translate("On a phone or a computer, for what isn't here"),
              value: srv && srv.host ? "http://" + srv.host + ":" + (PlaypexClient.baseUrl.split(":").pop() || "28470")
                                     : root.translate("This server's address, port ") + (PlaypexClient.baseUrl.split(":").pop() || "28470") },
            { kind: "system", kcm: "kcm_mediacenter_bigscreen_settings", label: root.translate("This console"), description: root.translate("Its name, the time, power, sounds") },
            { kind: "system", label: root.translate("Everything else"), description: root.translate("Bigscreen's settings: language, accessibility, about") }
        ];
    }

    function shownDef(d, values) {
        if (!d.visibleIf) return true;
        return values[d.visibleIf.key] === d.visibleIf.equals;
    }
    function optionText(d, ps) {
        const v = ps.server[d.key];
        if (d.type === "secret") return ps.secrets && ps.secrets[d.key] ? root.translate("Set") : root.translate("Not set");
        if (d.type === "action") return "";
        if (d.type === "choice") {
            const o = (d.options || []).find(o => o.value === v);
            return o ? o.label : (v ?? "");
        }
        if (d.type === "slider" || d.type === "number") return v == null ? "" : String(v) + (d.unit ? " " + d.unit : "");
        if (d.type === "text" || d.type === "url") return v ? String(v) : root.translate("Empty");
        return "";
    }

    readonly property var row: rows[Math.min(rowIndex, rows.length - 1)] || null

    // ── what A, Left / Right, X do on a row ──

    function setServer(path, value) {
        const [group, key] = path.split(".");
        const body = {};
        body[group] = {};
        body[group][key] = value;
        PlaypexClient.put("/admin/settings", body).then(() => root.load())
            .catch(() => root.fail(root.translate("The server didn't take that")));
    }
    function setOption(d, value) {
        const values = {};
        values[d.key] = value;
        PlaypexClient.put("/admin/plugins/" + root.pluginId + "/settings", { values: values }).then(() => root.loadPlugin(root.pluginId))
            .catch(e => root.fail((e.body && e.body.errors && e.body.errors[0] && e.body.errors[0].message) || root.translate("The plugin didn't take that")));
    }
    function step(r, d) {
        if (!r) return false;
        if (root.source) return root.source.step(r, d);
        if (r.kind === "number") {
            const v = Math.max(r.min, Math.min(r.max, Number(root.serverValue(r.path) || 0) + d));
            root.setServer(r.path, v);
            return true;
        }
        if (r.kind === "option") {
            const def = r.def, ps = root.pluginSettings, v = ps.server[def.key];
            if (def.type === "choice") {
                const opts = def.options || [];
                const i = Math.max(0, opts.findIndex(o => o.value === v));
                const n = opts[(i + d + opts.length) % opts.length];
                if (n) root.setOption(def, n.value);
                return true;
            }
            if (def.type === "slider" || def.type === "number") {
                const s = def.step || 1;
                let n = Number(v || 0) + d * s;
                if (def.min !== undefined) n = Math.max(def.min, n);
                if (def.max !== undefined) n = Math.min(def.max, n);
                root.setOption(def, def.integer ? Math.round(n) : n);
                return true;
            }
        }
        return false;
    }
    function activate(r) {
        if (!r) return;
        if (root.source) {
            if (root.source.activate(r)) sounds.play(sounds.select);
            else sounds.play(sounds.edge);
            return;
        }
        if (r.kind === "plugin") {
            const on = !r.on;
            PlaypexClient.patch("/admin/plugins/" + r.plugin.id, { enabled: on }).then(() => root.load())
                .catch(() => root.fail(root.translate("The server didn't take that")));
        } else if (r.kind === "switch") {
            root.setServer(r.path, !r.on);
        } else if (r.kind === "option") {
            const def = r.def;
            if (def.type === "switch") root.setOption(def, !r.on);
            else if (def.type === "choice" || def.type === "slider" || def.type === "number") root.step(r, 1);
            else if (def.type === "action") {
                PlaypexClient.post("/admin/plugins/" + root.pluginId + "/settings/" + def.key + "/run")
                    .then(res => root.message = (res && res.message) || root.translate("Done"))
                    .catch(() => root.fail(root.translate("That didn't work")));
            } else if (def.type === "text" || def.type === "url" || def.type === "secret") {
                keyboard.purpose = "";
                keyboard.def = def;
                keyboard.title = def.label;
                keyboard.value = def.type === "secret" ? "" : String(root.pluginSettings.server[def.key] || "");
                keyboard.maxLength = 200;
                keyboard.capitalizeWords = false;
                keyboard.visible = true;
                keyboard.forceActiveFocus();
            }
        } else if (r.kind === "folder" && root.files) {
            const path = r.path;
            root.files.pickFolder({ title: r.label, folder: root.serverValue(path) || "" }, chosen => {
                main.forceActiveFocus();
                if (!chosen) return;
                root.setServer(path, chosen);
                root.message = root.translate("Saved: the server uses it after its next restart");
            });
        } else if (r.kind === "sgdb") {
            keyboard.def = null;
            keyboard.purpose = "sgdb";
            keyboard.title = r.label;
            keyboard.value = "";
            keyboard.maxLength = 32;
            keyboard.capitalizeWords = false;
            keyboard.visible = true;
            keyboard.forceActiveFocus();
        } else if (r.kind === "sgdbPaste") {
            clipboard.text = "";
            clipboard.paste();
            if (clipboard.text.trim()) root.setSgdbKey(clipboard.text.trim());
            else root.message = root.translate("The clipboard is empty: copy the key first");
        } else if (r.kind === "sgdbClear") {
            gameHelper.call(["sgdb-key", "clear"], () => { root.message = root.translate("Removed"); root.load(); });
        } else if (r.kind === "profile" || r.kind === "profiles") {
            root.profilesRequested();
        } else if (r.kind === "system") {
            root.systemSettingsRequested(r.kcm || "");
        } else {
            sounds.play(sounds.edge);
            return;
        }
        sounds.play(sounds.select);
    }

    // what the controller's buttons do now (HomeScreen's HintBar)
    readonly property var hints: {
        const r = root.row;
        if (root.zone === 0) return [{ button: "A", label: root.translate("Open") }, { button: "B", label: root.translate("Close") }];
        if (root.zone === 1) return [{ button: "A", label: root.translate("Open") }, { button: "B", label: root.translate("Back") }];
        let a = "";
        let x = "";
        if (false) a = "";
        else if (root.source && r) { a = root.source.aLabel(r); x = root.source.xLabel(r); }
        else if (r && r.kind === "plugin") a = r.on ? root.translate("Turn off") : root.translate("Turn on");
        else if (r && (r.kind === "switch" || (r.kind === "option" && r.def.type === "switch"))) a = r.on ? root.translate("Turn off") : root.translate("Turn on");
        else if (r && r.kind === "option" && r.def.type === "action") a = r.label;
        else if (r && r.kind === "option") a = root.translate("Change");
        else if (r && (r.kind === "profile" || r.kind === "profiles" || r.kind === "system")) a = root.translate("Open");
        else if (r && r.kind === "folder") a = root.translate("Choose a folder");
        else if (r && r.kind === "sgdb") a = root.translate("Type it");
        else if (r && r.kind === "sgdbPaste") a = root.translate("Paste");
        else if (r && r.kind === "sgdbClear") a = root.translate("Remove");
        const h = [];
        if (a) h.push({ button: "A", label: a });
        h.push({ button: "B", label: root.translate("Back") });
        if (r && r.kind === "plugin") x = root.translate("Options");
        if (x) h.push({ button: "X", label: x });
        return h;
    }

    property double lastBack: 0
    function back() {
        const now = Date.now();
        if (now - lastBack < 300) return;
        lastBack = now;
        sounds.play(sounds.back);
        if (root.pluginId) {
            const id = root.pluginId;
            root.pluginId = "";
            root.rowIndex = Math.max(0, root.plugins.findIndex(p => p.id === id));
        } else if (root.zone > 0) {
            root.zone = 0;
            root.message = "";
        } else {
            root.close();
        }
    }

    FocusScope {
        id: main
        anchors.fill: parent
        focus: true
        Keys.onPressed: (event) => {
            const k = event.key;
            const ok = k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Select;
            const tabbed = root.categories.length > 1 && !root.pluginId;
            if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace || k === Qt.Key_Cancel) {
                root.back();
            } else if (root.zone === 0) {
                // the rail: Up / Down choose, A or Right go in
                if (k === Qt.Key_Up || k === Qt.Key_Down) {
                    const i = root.sectionIndex + (k === Qt.Key_Up ? -1 : 1);
                    if (i < 0 || i >= root.sections.length) sounds.play(sounds.edge);
                    else { sounds.play(sounds.move); root.selectSection(i); }
                } else if (ok || k === Qt.Key_Right) {
                    if (event.isAutoRepeat && ok) { event.accepted = true; return; }
                    sounds.play(sounds.row);
                    root.zone = 2;
                } else if (k === Qt.Key_Left) {
                    sounds.play(sounds.edge);
                } else return;
            } else if (root.zone === 1) {
                // the tabs
                if (k === Qt.Key_Left || k === Qt.Key_Right) {
                    const i = root.categoryIndex + (k === Qt.Key_Left ? -1 : 1);
                    if (i < 0) { sounds.play(sounds.row); root.zone = 0; }
                    else if (i >= root.categories.length) sounds.play(sounds.edge);
                    else { sounds.play(sounds.move); root.showCategory(i); }
                } else if (k === Qt.Key_Down || ok) {
                    sounds.play(sounds.row);
                    root.zone = 2;
                } else if (k === Qt.Key_Up) {
                    sounds.play(sounds.edge);
                } else return;
            } else if (k === Qt.Key_Up || k === Qt.Key_Down) {
                const i = root.rowIndex + (k === Qt.Key_Up ? -1 : 1);
                if (i < 0 && tabbed) { sounds.play(sounds.row); root.zone = 1; }
                else if (i < 0 || i >= root.rows.length) sounds.play(sounds.edge);
                else { sounds.play(sounds.move); root.rowIndex = i; }
            } else if (k === Qt.Key_Right) {
                if (root.step(root.row, 1)) sounds.play(sounds.move);
                else sounds.play(sounds.edge);
            } else if (k === Qt.Key_Left) {
                if (root.step(root.row, -1)) sounds.play(sounds.move);
                else if (!root.pluginId) { sounds.play(sounds.row); root.zone = 0; }
                else sounds.play(sounds.edge);
            } else if (ok) {
                if (event.isAutoRepeat) { event.accepted = true; return; }
                root.activate(root.row);
            } else if (InputMode.isX(k)) {
                const r = root.row;
                if (r && root.source) {
                    if (root.source.extra(r)) sounds.play(sounds.select); else sounds.play(sounds.edge);
                } else if (r && r.kind === "plugin") {
                    sounds.play(sounds.select);
                    root.pluginId = r.plugin.id;
                    root.rowIndex = 0;
                    root.loadPlugin(r.plugin.id);
                } else sounds.play(sounds.edge);
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    // keep the focused row in range as a source's rows change (a network gone)
    onRowsChanged: if (rowIndex >= rows.length) rowIndex = Math.max(0, rows.length - 1)

    // ── the ground ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
    }

    // ── the rail: every section, how each is now ──
    Text {
        id: title
        x: root.side
        y: 52 * root.u
        text: root.translate("Settings")
        color: PlaypexTheme.white
        font.family: ConsoleTheme.displayFont
        font.weight: Font.ExtraBold
        font.variableAxes: ({ "wght": 800 })
        font.pixelSize: Math.round(52 * root.u)
        font.letterSpacing: -0.035 * Math.round(52 * root.u)
    }

    Item {
        id: rail
        readonly property real itemH: 74 * root.u
        readonly property real gap: 4 * root.u
        readonly property real groupGap: 22 * root.u
        x: root.side - 14 * root.u
        y: 142 * root.u
        width: 452 * root.u
        height: root.height - y - 110 * root.u
        clip: true

        // where the chosen one sits; the list moves so it stays in view
        function entryY(i) {
            return i * (itemH + gap) + root.sections[i].group * groupGap;
        }
        readonly property real contentH: entryY(root.sections.length - 1) + itemH
        readonly property real offset: Math.max(0, Math.min(contentH - height,
            entryY(root.sectionIndex) + itemH / 2 - height / 2))

        Item {
            y: -rail.offset
            width: parent.width
            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            Repeater {
                model: root.sections
                Rectangle {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool chosen: index === root.sectionIndex
                    readonly property bool focused: chosen && root.zone === 0 && root.activeFocus
                    y: rail.entryY(index)
                    width: rail.width
                    height: rail.itemH
                    radius: 18 * root.u
                    color: focused ? PlaypexTheme.white : chosen ? PlaypexTheme.surface1 : "transparent"
                    Behavior on color { ColorAnimation { duration: 140 } }

                    Image {
                        x: 18 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30 * root.u
                        height: width
                        sourceSize.width: 96
                        sourceSize.height: 96
                        opacity: entry.chosen ? 1 : 0.62
                        source: Qt.resolvedUrl("../../icons/ui/sys-" + entry.modelData.icon + (entry.focused ? "-ink" : "") + ".svg")
                    }
                    Column {
                        x: 66 * root.u
                        width: parent.width - x - 18 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2 * root.u
                        Text {
                            width: parent.width
                            text: entry.modelData.name
                            elide: Text.ElideRight
                            color: entry.focused ? PlaypexTheme.ink : entry.chosen ? PlaypexTheme.white : PlaypexTheme.colorTextSecondary
                            font.family: PlaypexTheme.fontBold
                            font.weight: PlaypexTheme.fontBoldWeight
                            font.pixelSize: Math.round(24 * root.u)
                        }
                        Text {
                            width: parent.width
                            text: root.statusOf(entry.modelData.key)
                            elide: Text.ElideRight
                            color: entry.focused ? PlaypexTheme.colorOnFocusMuted : PlaypexTheme.colorTextMuted
                            font.family: PlaypexTheme.fontBook
                            font.pixelSize: Math.round(19 * root.u)
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.zone = 0; root.selectSection(entry.index); }
                    }
                }
            }
        }
    }

    // the rail's edge: what's the page's begins past it
    Rectangle {
        x: rail.x + rail.width + 40 * root.u
        y: rail.y
        width: Math.max(1, Math.round(root.u))
        height: rail.height
        color: Qt.rgba(1, 1, 1, 0.07)
    }

    // ── the rows ──
    Item {
        id: panel
        x: rail.x + rail.width + 90 * root.u
        y: 52 * root.u
        width: root.width - x - root.side
        height: root.height - y - 110 * root.u

        // the section's name, large; under it its parts as tabs (or the plugin open)
        Text {
            id: heading
            text: root.pluginId ? (root.plugins.find(p => p.id === root.pluginId) || {}).name || "" : root.sections[root.sectionIndex].name
            color: PlaypexTheme.colorText
            font.family: ConsoleTheme.displayFont
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": 600 })
            font.pixelSize: Math.round(40 * root.u)
            height: 62 * root.u
            verticalAlignment: Text.AlignVCenter
        }
        Row {
            id: tabs
            y: heading.height + 12 * root.u
            height: visible ? 56 * root.u : 0
            spacing: 10 * root.u
            visible: root.categories.length > 1 && !root.pluginId
            Repeater {
                model: tabs.visible ? root.categories : []
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool chosen: index === root.categoryIndex
                    readonly property bool focused: chosen && root.zone === 1 && root.activeFocus
                    width: tabLabel.implicitWidth + 44 * root.u
                    height: 52 * root.u
                    radius: height / 2
                    color: focused ? PlaypexTheme.white : chosen ? PlaypexTheme.surface2 : "transparent"
                    border.width: chosen ? 0 : Math.max(1, Math.round(root.u))
                    border.color: Qt.rgba(1, 1, 1, 0.14)
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Text {
                        id: tabLabel
                        anchors.centerIn: parent
                        text: modelData.name
                        color: parent.focused ? PlaypexTheme.ink : parent.chosen ? PlaypexTheme.white : PlaypexTheme.colorTextSecondary
                        font.family: PlaypexTheme.fontBold
                        font.weight: PlaypexTheme.fontBoldWeight
                        font.pixelSize: Math.round(21 * root.u)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.zone = 1; root.showCategory(index); }
                    }
                }
            }
        }

        Item {
            y: heading.height + (tabs.visible ? tabs.height + 34 * root.u : 22 * root.u)
            width: parent.width
            height: parent.height - y
            clip: true

            Column {
                id: rowList
                width: parent.width
                spacing: 10 * root.u
                y: -Math.max(0, root.rowIndex - 5) * (104 * root.u)
                Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                Repeater {
                    model: root.rows
                    Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool focused: root.zone === 2 && index === root.rowIndex && root.activeFocus
                        width: rowList.width
                        height: 94 * root.u
                        radius: PlaypexTheme.radiusM
                        color: focused ? PlaypexTheme.colorFocus : modelData.kind === "note" ? "transparent" : PlaypexTheme.surfaceCard
                        Behavior on color { ColorAnimation { duration: 160 } }

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 32 * root.u
                            anchors.right: valueBox.left
                            anchors.rightMargin: 24 * root.u
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4 * root.u
                            Text {
                                width: parent.width
                                text: modelData.label
                                elide: Text.ElideRight
                                color: parent.parent.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorText
                                font.family: PlaypexTheme.fontBold
                                font.weight: PlaypexTheme.fontBoldWeight
                                font.pixelSize: Math.round(26 * root.u)
                            }
                            Text {
                                width: parent.width
                                visible: text.length > 0
                                text: modelData.description || ""
                                elide: Text.ElideRight
                                color: modelData.error ? PlaypexTheme.colorError
                                    : parent.parent.focused ? PlaypexTheme.colorOnFocusMuted : PlaypexTheme.colorTextMuted
                                font.family: PlaypexTheme.fontBook
                                font.weight: PlaypexTheme.fontBookWeight
                                font.pixelSize: Math.round(20 * root.u)
                            }
                        }

                        // the value: a switch, words, or ‹ value › for what Left / Right change
                        Row {
                            id: valueBox
                            anchors.right: parent.right
                            anchors.rightMargin: 32 * root.u
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 14 * root.u
                            readonly property bool stepper: modelData.kind === "number" || modelData.stepper === true
                                || (modelData.kind === "option" && ["choice", "slider", "number"].indexOf(modelData.def.type) >= 0)
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: valueBox.stepper && parent.parent.focused
                                text: "‹"
                                color: PlaypexTheme.colorOnFocusMuted
                                font.pixelSize: Math.round(30 * root.u)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: text.length > 0 && modelData.on === undefined
                                // values can come from outside (a theme's name): never rich text
                                textFormat: Text.PlainText
                                text: modelData.value || ""
                                color: parent.parent.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSecondary
                                font.family: PlaypexTheme.fontBook
                                font.pixelSize: Math.round(24 * root.u)
                                font.features: { "tnum": 1 }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: valueBox.stepper && parent.parent.focused
                                text: "›"
                                color: PlaypexTheme.colorOnFocusMuted
                                font.pixelSize: Math.round(30 * root.u)
                            }
                            // a Wi-Fi network's signal: four bars
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: modelData.bars !== undefined
                                spacing: 4 * root.u
                                readonly property int lit: modelData.bars > 75 ? 4 : modelData.bars > 50 ? 3 : modelData.bars > 25 ? 2 : 1
                                Repeater {
                                    model: 4
                                    Rectangle {
                                        required property int index
                                        anchors.bottom: parent.bottom
                                        width: 6 * root.u
                                        height: (8 + index * 6) * root.u
                                        radius: 2 * root.u
                                        color: valueBox.parent.focused ? PlaypexTheme.ink : PlaypexTheme.white
                                        opacity: index < parent.lit ? 1 : 0.22
                                    }
                                }
                            }
                            // on / off: Playpex's amber when on
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: modelData.on !== undefined
                                width: 64 * root.u
                                height: 36 * root.u
                                radius: height / 2
                                color: modelData.on ? ConsoleTheme.accent : (parent.parent.focused ? PlaypexTheme.colorOnFocusTrack : PlaypexTheme.surface2)
                                Behavior on color { ColorAnimation { duration: 160 } }
                                Rectangle {
                                    width: 28 * root.u
                                    height: width
                                    radius: width / 2
                                    y: 4 * root.u
                                    x: modelData.on ? parent.width - width - 4 * root.u : 4 * root.u
                                    color: modelData.on ? PlaypexTheme.ink : PlaypexTheme.white
                                    Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                root.zone = 2;
                                if (root.rowIndex === index) root.activate(modelData);
                                else root.rowIndex = index;
                            }
                        }
                    }
                }
            }
        }
    }

    // text, a URL, a secret: Playpex's on-screen keys
    Kb.PsKeyboard {
        id: keyboard
        property var def: null
        property string purpose: ""
        anchors.fill: parent
        visible: false
        z: 10
        sounds: sounds
        doneLabel: root.translate("Save")
        onDone: (value) => {
            visible = false;
            main.forceActiveFocus();
            password = false;
            if (purpose === "ask") { purpose = ""; const cb = root.askCallback; root.askCallback = null; if (cb) cb(value); }
            else if (purpose === "sgdb") { purpose = ""; root.setSgdbKey(value); }
            else if (def) root.setOption(def, value);
        }
        onCancelled: {
            password = false;
            purpose = "";
            root.askCallback = null;
            visible = false;
            main.forceActiveFocus();
        }
    }

    // ── Settings › Display › Theme: the gallery, over everything here ──
    ThemeGallery {
        id: gallery
        anchors.fill: parent
        z: 10
        themes: Themes.available
        currentId: Themes.current.id
        soundsEnabled: root.soundsEnabled
        translate: root.translate
        onApplied: (id) => Themes.choose(id)
        onRemoveRequested: (id) => root.themeRemoveRequested(id)
        onClosed: main.forceActiveFocus()
    }

    NotifyUi.ActionToast {
        id: toast
        anchors.fill: parent
        z: 50
    }
}
