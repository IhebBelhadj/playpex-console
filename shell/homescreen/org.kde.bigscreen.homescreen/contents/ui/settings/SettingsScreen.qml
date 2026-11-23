// Settings (plan P6): the console's own, from the couch. The sections on the
// left, their rows on the right (the focused one a white card, Playpex's
// focus). Plugins: on / off, and each one's options as its manifest declares
// them (switches, choices, numbers, text with the on-screen keys, actions).
// Downloads: the server's few download settings. Profiles: who's on the
// console. Display, sound, controllers, network: Bigscreen's own settings.
//
// Plugins and the server's settings are the admin's: the console uses them
// once the admin turned on "Settings on Playpex Console" in the dashboard
// (security.consoleAdmin); until then the section says where.
//
//   open()     shows it          done()     Back: it closed
//   profilesRequested()          "Choose a profile"
//   systemSettingsRequested()    Bigscreen's settings app

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"
import "../playpex"
import "../profiles" as Profiles
import "../ps" as Ps
import "../games" as GamesUi

FocusScope {
    id: root

    property bool soundsEnabled: true
    property bool active: false
    property var translate: function (s) { return s; }

    signal done()
    signal profilesRequested()
    signal systemSettingsRequested()
    // the file explorer (HomeScreen's Files): pickFolder({ title, folder }, cb)
    property var files: null

    readonly property real u: height / 1080
    readonly property real side: 120 * u

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    readonly property var sections: [
        { key: "plugins", name: translate("Plugins") },
        { key: "downloads", name: translate("Downloads") },
        { key: "profiles", name: translate("Profiles") },
        { key: "games", name: translate("Games") },
        { key: "device", name: translate("Display and sound") },
        { key: "system", name: translate("System") }
    ]
    property int sectionIndex: 0
    readonly property string section: sections[sectionIndex].key
    // 0: the sections, 1: the rows
    property int zone: 0
    property int rowIndex: 0
    // a plugin's options open over the plugins (its id), or ""
    property string pluginId: ""

    // what the server answered
    property bool allowed: true
    property var plugins: []
    property var serverSettings: null
    property var pluginSettings: null
    property string message: ""

    function open() {
        root.active = true;
        root.zone = 0;
        root.sectionIndex = 0;
        root.rowIndex = 0;
        root.pluginId = "";
        root.load();
        main.forceActiveFocus();
    }
    function close() {
        root.active = false;
        root.done();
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
        }).catch(() => root.message = root.translate("This plugin's options couldn't be read"));
    }

    // ── the rows of what's shown ──

    function serverValue(path) {
        const s = root.serverSettings && (root.serverSettings.settings || root.serverSettings);
        if (!s) return undefined;
        const [group, key] = path.split(".");
        return s[group] ? s[group][key] : undefined;
    }

    readonly property var rows: {
        if (root.section === "plugins") {
            if (!root.allowed) return [{ kind: "note", label: root.translate("Turn on Settings on Playpex Console"),
                description: root.translate("In the dashboard (Settings, Security) on this server: then plugins and their options are here too.") }];
            if (root.pluginId) {
                const ps = root.pluginSettings;
                if (!ps) return [{ kind: "note", label: root.translate("Reading its options…") }];
                const defs = (ps.definitions || []).filter(d => d.scope === "server" && d.type !== "list" && root.shownDef(d, ps.server));
                if (defs.length === 0) return [{ kind: "note", label: root.translate("This plugin has no options here") }];
                return defs.map(d => ({ kind: "option", def: d, label: d.label, description: d.description || "",
                    value: root.optionText(d, ps), on: d.type === "switch" ? !!ps.server[d.key] : undefined }));
            }
            if (root.plugins.length === 0) return [{ kind: "note", label: root.translate("No plugins on this server"),
                description: root.translate("Install them from the dashboard on this server.") }];
            return root.plugins.map(p => ({ kind: "plugin", plugin: p, label: p.name,
                description: p.state === "failed" ? (p.error || root.translate("It failed to start")) : (p.description || ""),
                on: !!p.enabled, error: p.state === "failed" }));
        }
        if (root.section === "downloads") {
            if (!root.allowed) return [{ kind: "note", label: root.translate("Turn on Settings on Playpex Console"),
                description: root.translate("In the dashboard (Settings, Security) on this server.") }];
            return [
                { kind: "number", path: "downloads.maxActive", label: root.translate("Downloads at once"), min: 1, max: 10,
                  description: root.translate("The others wait their turn."), value: String(root.serverValue("downloads.maxActive") ?? "…") },
                { kind: "switch", path: "downloads.portForwarding", label: root.translate("Open the port on the router"),
                  description: root.translate("Faster downloads, when the router allows it (UPnP). After a restart of the server."),
                  on: !!root.serverValue("downloads.portForwarding") },
                { kind: "folder", path: "storage.downloadDir", label: root.translate("Where downloads go"),
                  description: root.translate("Choose a folder: the server uses it after its next restart."),
                  value: root.serverValue("storage.downloadDir") || root.translate("The server's own folder") }
            ];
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
        if (root.section === "device") {
            return [
                { kind: "system", label: root.translate("Display"), description: root.translate("Resolution, scale, the picture") },
                { kind: "system", label: root.translate("Sound"), description: root.translate("Where the sound goes, how loud") },
                { kind: "system", label: root.translate("Controllers and remotes"), description: root.translate("Pair a controller, the remote's buttons") },
                { kind: "system", label: root.translate("Network"), description: root.translate("Wi-Fi and the wired network") }
            ];
        }
        const srv = PlaypexClient.server;
        return [
            { kind: "info", label: root.translate("Playpex server"), value: srv ? (srv.name + "  " + (srv.version || "")) : root.translate("Not answering") },
            { kind: "info", label: root.translate("Dashboard"), description: root.translate("On a phone or a computer, for what isn't here"),
              value: srv && srv.host ? "http://" + srv.host + ":" + (PlaypexClient.baseUrl.split(":").pop() || "28470")
                                     : root.translate("This server's address, port ") + (PlaypexClient.baseUrl.split(":").pop() || "28470") },
            { kind: "system", label: root.translate("Everything else"), description: root.translate("Bigscreen's settings: language, time, power, about") }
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
            .catch(() => root.message = root.translate("The server didn't take that"));
    }
    function setOption(d, value) {
        const values = {};
        values[d.key] = value;
        PlaypexClient.put("/admin/plugins/" + root.pluginId + "/settings", { values: values }).then(() => root.loadPlugin(root.pluginId))
            .catch(e => root.message = (e.body && e.body.errors && e.body.errors[0] && e.body.errors[0].message) || root.translate("The plugin didn't take that"));
    }
    function step(r, d) {
        if (!r) return false;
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
        if (r.kind === "plugin") {
            const on = !r.on;
            PlaypexClient.patch("/admin/plugins/" + r.plugin.id, { enabled: on }).then(() => root.load())
                .catch(() => root.message = root.translate("The server didn't take that"));
        } else if (r.kind === "switch") {
            root.setServer(r.path, !r.on);
        } else if (r.kind === "option") {
            const def = r.def;
            if (def.type === "switch") root.setOption(def, !r.on);
            else if (def.type === "choice" || def.type === "slider" || def.type === "number") root.step(r, 1);
            else if (def.type === "action") {
                PlaypexClient.post("/admin/plugins/" + root.pluginId + "/settings/" + def.key + "/run")
                    .then(res => root.message = (res && res.message) || root.translate("Done"))
                    .catch(() => root.message = root.translate("That didn't work"));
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
            root.systemSettingsRequested();
        } else {
            sounds.play(sounds.edge);
            return;
        }
        sounds.play(sounds.select);
    }

    // what the controller's buttons do now (HomeScreen's HintBar)
    readonly property var hints: {
        const r = root.row;
        let a = "";
        if (root.zone === 0) a = root.translate("Open");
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
        if (root.zone === 1 && r && r.kind === "plugin") h.push({ button: "X", label: root.translate("Options") });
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
        } else if (root.zone === 1) {
            root.zone = 0;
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
            if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace || k === Qt.Key_Cancel) {
                root.back();
            } else if (k === Qt.Key_Up || k === Qt.Key_Down) {
                const d = k === Qt.Key_Up ? -1 : 1;
                if (root.zone === 0) {
                    const i = root.sectionIndex + d;
                    if (i < 0 || i >= root.sections.length) sounds.play(sounds.edge);
                    else { sounds.play(sounds.move); root.sectionIndex = i; root.rowIndex = 0; root.pluginId = ""; root.message = ""; }
                } else {
                    const i = root.rowIndex + d;
                    if (i < 0 || i >= root.rows.length) sounds.play(sounds.edge);
                    else { sounds.play(sounds.move); root.rowIndex = i; }
                }
            } else if (k === Qt.Key_Right) {
                if (root.zone === 0) { sounds.play(sounds.row); root.zone = 1; }
                else if (root.step(root.row, 1)) sounds.play(sounds.move);
                else sounds.play(sounds.edge);
            } else if (k === Qt.Key_Left) {
                if (root.zone === 1 && root.step(root.row, -1)) sounds.play(sounds.move);
                else if (root.zone === 1 && !root.pluginId) { sounds.play(sounds.row); root.zone = 0; }
                else sounds.play(sounds.edge);
            } else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Select) {
                if (event.isAutoRepeat) { event.accepted = true; return; }
                if (root.zone === 0) { sounds.play(sounds.row); root.zone = 1; }
                else root.activate(root.row);
            } else if (InputMode.isX(k)) {
                const r = root.row;
                if (root.zone === 1 && r && r.kind === "plugin") {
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

    // ── the ground ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
    }

    // ── the sections ──
    Column {
        x: root.side
        y: 120 * root.u
        spacing: 8 * root.u

        Text {
            text: root.translate("Settings")
            color: PlaypexTheme.white
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(64 * root.u)
            font.letterSpacing: -0.035 * Math.round(64 * root.u)
            bottomPadding: 36 * root.u
        }
        Repeater {
            model: root.sections
            Rectangle {
                required property var modelData
                required property int index
                readonly property bool chosen: index === root.sectionIndex
                readonly property bool focused: chosen && root.zone === 0 && root.activeFocus
                width: 400 * root.u
                height: 72 * root.u
                radius: PlaypexTheme.radiusM
                color: focused ? PlaypexTheme.colorFocus : chosen ? PlaypexTheme.surface1 : "transparent"
                Behavior on color { ColorAnimation { duration: 160 } }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 28 * root.u
                    text: modelData.name
                    color: parent.focused ? PlaypexTheme.colorOnFocus : parent.chosen ? PlaypexTheme.colorText : PlaypexTheme.colorTextMuted
                    font.family: PlaypexTheme.fontBold
                    font.weight: PlaypexTheme.fontBoldWeight
                    font.pixelSize: Math.round(28 * root.u)
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { root.sectionIndex = index; root.zone = 0; root.rowIndex = 0; root.pluginId = ""; }
                }
            }
        }
    }

    // ── the rows ──
    Item {
        id: panel
        x: root.side + 400 * root.u + 100 * root.u
        y: 120 * root.u
        width: root.width - x - root.side
        height: root.height - y - 110 * root.u

        Text {
            id: heading
            text: root.pluginId ? (root.plugins.find(p => p.id === root.pluginId) || {}).name || "" : root.sections[root.sectionIndex].name
            color: PlaypexTheme.colorText
            font.family: PlaypexTheme.fontBold
            font.weight: PlaypexTheme.fontBoldWeight
            font.pixelSize: Math.round(36 * root.u)
            height: 100 * root.u
            verticalAlignment: Text.AlignBottom
            bottomPadding: 28 * root.u
        }
        Text {
            anchors.right: parent.right
            anchors.baseline: heading.baseline
            text: root.message
            color: PlaypexTheme.amber
            font.family: PlaypexTheme.fontBook
            font.pixelSize: Math.round(22 * root.u)
        }

        Item {
            y: heading.height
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
                        readonly property bool focused: root.zone === 1 && index === root.rowIndex && root.activeFocus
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
                            readonly property bool stepper: modelData.kind === "number"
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
                            // on / off: Playpex's amber when on
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: modelData.on !== undefined
                                width: 64 * root.u
                                height: 36 * root.u
                                radius: height / 2
                                color: modelData.on ? PlaypexTheme.amber : (parent.parent.focused ? PlaypexTheme.colorOnFocusTrack : PlaypexTheme.surface2)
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
                                root.zone = 1;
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
    Profiles.TextKeyboard {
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
            if (purpose === "sgdb") { purpose = ""; root.setSgdbKey(value); }
            else if (def) root.setOption(def, value);
        }
        onCancelled: {
            visible = false;
            main.forceActiveFocus();
        }
    }
}
