// Add a game (Games): a program on this console, as a game of the home.
//
//   start()        the file explorer first (the game's program), then the form
//   edit(slug)     a game added before: its form, Save and Remove
//   look(app)      any app or game of the home (its entry): how it looks, its
//                  name, cover, background and logo; Save, Original look,
//                  Remove from the home
//
// Each picture opens a gallery (ArtGallery): the Steam match's covers,
// backgrounds and logos (playpex-games options), a picture from Files, none.
//
// The form: its name (found from the program's path, then matched on the
// Steam store: the match brings the art, and the Steam app id for
// achievements later), which game it is (the matches, or a new search),
// the program, what runs it (Linux, a Proton build, Wine), launch options
// (Steam's way: VAR=1 gamescope -f -- %command% -dx11), and its pictures
// (Steam's, or one chosen with the file explorer). Behind it, its art.
// playpex-games (GameHelper) does the work.

import QtQuick
import "../theme"
import "../profiles" as Profiles
import "../keyboard" as Kb
import "../ps" as Ps

FocusScope {
    id: root

    property bool soundsEnabled: true
    property bool active: false
    property var translate: function (s) { return s; }
    // the file explorer (HomeScreen's Files)
    property var files: null
    // the profile on the console (a look is its own), and every profile (Who it's for)
    property string profileId: ""
    property var profiles: []
    property alias helperProgram: helper.program

    // added or changed (its app id: playpex-custom-<slug>.desktop), removed;
    // an app to take off the home (look(): Remove from the home)
    signal saved(string appId)
    signal removed(string appId)
    signal hideRequested(string appId)
    signal done()

    readonly property real u: height / 1080
    readonly property real side: 120 * u
    function t(s) { return root.translate(s); }

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }
    GameHelper { id: helper }

    // ── the game being made ──
    property string slug: ""          // "": a new one
    property string name: ""
    property string exe: ""
    property string compat: ""
    property string options: ""
    property var appid: null
    property string steamName: ""
    // chosen: a URL, a file, "none" (the logo); "": Steam's, or as it is
    property var art: ({ poster: "", backdrop: "", logo: "" })
    // "add", "edit" (a game added here), "look" (any app: `app`, its entry)
    property string mode: "add"
    property var app: null
    // the pictures to choose from (playpex-games options, for the match)
    property var gallery: ({ poster: [], backdrop: [], logo: [] })
    onAppidChanged: loadGallery()
    // the pictures for the match (by its Steam id), else for the name
    // (SteamGridDB finds games that aren't on Steam)
    function loadGallery() {
        root.gallery = { poster: [], backdrop: [], logo: [] };
        const want = root.appid, name = root.name;
        if (!want && !name) return;
        helper.call(["options", want ? String(want) : "-", name], r => {
            if (root.appid === want && !r.error) root.gallery = r;
        });
    }
    property var matches: []
    property var compats: []
    // who it's for: [] everyone, else these profiles' ids
    property var forProfiles: []
    // started by play-game (the console's first games): no program, layer, options here
    property var launcher: null
    property string status: ""        // what it's doing, or what went wrong

    readonly property string steamArt: "https://cdn.cloudflare.steamstatic.com/steam/apps/"
    function picture(kind) {
        const a = art[kind];
        if (a === "none") return "";
        if (a) return /^https?:/.test(a) ? a : "file://" + a;
        if (mode === "look") return app && app[kind] && !(kind === "logo" && app.noLogo) ? String(app[kind]) : "";
        if (slug && !appidChanged) return !root.folder ? "" : "file://" + root.folder + "/" + (kind === "poster" ? "poster.jpg" : kind === "backdrop" ? "backdrop.jpg" : "logo.png");
        if (!appid) return "";
        return steamArt + appid + "/" + (kind === "poster" ? "library_600x900_2x.jpg" : kind === "backdrop" ? "library_hero.jpg" : "logo.png");
    }
    property string folder: ""
    property var savedAppid: null
    readonly property bool appidChanged: appid !== savedAppid

    function reset() {
        root.slug = ""; root.name = ""; root.exe = ""; root.options = ""; root.appid = null; root.savedAppid = null;
        root.steamName = ""; root.art = { poster: "", backdrop: "", logo: "" }; root.matches = []; root.status = "";
        root.folder = ""; root.index = 0; root.buttonIndex = 0; root.mode = "add"; root.app = null;
        root.forProfiles = []; root.launcher = null; root.saving = false;
    }
    function loadCompats(then) {
        helper.call(["compat"], v => {
            root.compats = Array.isArray(v) ? v : [{ id: "native", label: t("Linux") }];
            if (then) then();
        });
    }

    function start() {
        reset();
        root.mode = "add";
        root.active = true;
        main.forceActiveFocus();
        loadCompats();
        chooseProgram(true);
    }
    function edit(gameSlug) {
        reset();
        root.mode = "edit";
        root.slug = gameSlug;
        root.folder = (root.files ? root.files.home : "") + "/.local/share/playpex-console/games/" + gameSlug;
        root.active = true;
        main.forceActiveFocus();
        root.status = t("Reading it…");
        loadCompats(() => helper.call(["show", gameSlug], g => {
            root.status = g.error ? g.error : "";
            if (g.error) return;
            root.name = g.name; root.exe = g.exe; root.compat = g.compat || "native"; root.options = g.options || "";
            root.appid = g.appid || null; root.savedAppid = root.appid; root.steamName = g.steamName || "";
            root.forProfiles = g.profiles || []; root.launcher = g.launch || null;
            root.folder = (root.files ? root.files.home : "") + "/.local/share/playpex-console/games/" + gameSlug;
        }));
    }
    // how an app or a game looks (its entry of the home); its pictures from
    // the Steam store when it's there
    function look(entry) {
        reset();
        root.mode = "look";
        root.app = entry;
        root.name = entry.name || "";
        root.active = true;
        main.forceActiveFocus();
        search(entry.steamName || entry.name || "", true, true);
    }
    function close() {
        root.active = false;
        root.done();
    }

    // the program: chosen with Files; a new game is named and matched from it
    function chooseProgram(first) {
        if (!root.files) return;
        root.files.pickFile({
            title: t("Choose the game's program"),
            filters: ["*.exe", "*.EXE", "*.sh", "*.x86_64", "*.x86", "*.AppImage", "*.bat"],
            folder: root.exe ? root.exe.slice(0, root.exe.lastIndexOf("/")) : ""
        }, path => {
            main.forceActiveFocus();
            if (!path) {
                if (first) close();
                return;
            }
            root.exe = path;
            if (!root.compat || first) root.compat = /\.(exe|bat)$/i.test(path) ? (root.compats.find(c => c.id.indexOf("proton:") === 0) || { id: "native" }).id : "native";
            if (first) {
                root.status = t("Finding the game…");
                helper.call(["guess", path], g => {
                    root.name = g.name || "";
                    root.search(root.name, true);
                });
            }
        });
    }

    // the Steam store's matches for some words; `pick`: take the right one
    // (`strict`: only one named so, else none)
    function search(words, pick, strict) {
        root.status = t("Looking on the Steam store…");
        helper.call(["search", words], r => {
            root.matches = r.items || [];
            root.status = r.error ? t("The Steam store didn't answer: the game can be added without its art") : "";
            if (!pick || root.matches.length === 0) {
                if (!root.appid) loadGallery();
                return;
            }
            const norm = s => String(s).toLowerCase().replace(/[^a-z0-9]+/g, "");
            const want = norm(words);
            const m = root.matches.find(x => norm(x.name) === want)
                || root.matches.find(x => norm(x.name).indexOf(want) === 0 || want.indexOf(norm(x.name)) === 0)
                || (strict ? null : root.matches[0]);
            root.match(m);
            if (!m) loadGallery();
        });
    }
    function match(m) {
        if (!m) {
            root.appid = null;
            root.steamName = "";
            return;
        }
        root.appid = m.appid;
        root.steamName = m.name;
        if (root.mode !== "look") root.name = m.name;
    }

    // one save at a time: a second press while it saves (the art downloading)
    // would add the game twice
    property bool saving: false
    function save() {
        if (root.saving) return;
        if (root.mode === "look") {
            sounds.play(sounds.select);
            root.status = t("Saving…");
            const spec = {};
            if (root.name !== root.app.name) spec.name = root.name;
            for (const k of ["poster", "backdrop", "logo"]) if (root.art[k]) spec[k] = root.art[k];
            root.saving = true;
            helper.call(["art-set", root.app.id, helper.b64(spec), root.profileId], r => {
                root.saving = false;
                root.status = "";
                root.saved(root.app.id);
                close();
            });
            return;
        }
        if (!root.name || !root.exe) {
            root.status = t("A game needs a name and a program");
            return;
        }
        sounds.play(sounds.select);
        root.status = t("Adding it…");
        const spec = { name: root.name, exe: root.exe, compat: root.compat, options: root.options,
            appid: root.appid, steamName: root.steamName, art: root.art, profiles: root.forProfiles };
        const args = root.slug ? ["update", root.slug, helper.b64(spec)] : ["add", helper.b64(spec)];
        root.saving = true;
        helper.call(args, r => {
            root.saving = false;
            if (r.error) {
                root.status = r.error;
                return;
            }
            root.status = "";
            root.saved(r.id);
            close();
        });
    }
    function remove() {
        helper.call(["remove", root.slug], r => {
            root.removed("playpex-custom-" + root.slug + ".desktop");
            close();
        });
    }

    // ── the rows ──
    readonly property string compatLabel: (compats.find(c => c.id === compat) || { label: compat || t("Linux") }).label
    function artLabel(kind) {
        const a = root.art[kind];
        if (a === "none") return t("None: its name instead");
        if (a) {
            const o = (root.gallery[kind] || []).find(x => x.url === a);
            return o ? o.label : a.split("/").pop();
        }
        if (root.mode === "look") return t("As it is");
        return root.slug && !root.appidChanged ? t("As it is") : root.appid ? t("From Steam") : t("None");
    }
    function whoLabel() {
        if (root.forProfiles.length === 0) return t("Everyone on this console");
        const names = root.forProfiles.map(id => (root.profiles.find(p => p.id === id) || {}).name).filter(Boolean);
        return t("Only") + " " + (names.join(", ") || t("one profile"));
    }
    readonly property var rows: root.mode === "look" ? [
        { key: "name", label: t("Name"), value: root.name || t("Not named") },
        { key: "match", label: t("Pictures from"), value: root.appid ? root.steamName + "  (" + t("Steam") + ")" : t("Not found on Steam: choose pictures from Files") },
        { key: "poster", label: t("Cover"), value: root.artLabel("poster") },
        { key: "backdrop", label: t("Background"), value: root.artLabel("backdrop") },
        { key: "logo", label: t("Logo"), value: root.artLabel("logo") }
    ] : [
        { key: "name", label: t("Name"), value: root.name || t("Not named yet") },
        { key: "match", label: t("Which game it is"), value: root.appid ? root.steamName + "  (" + t("Steam") + ")" : t("Not matched: no art, no achievements") },
        { key: "who", label: t("Who it's for"), value: root.whoLabel() }
    ].concat(root.launcher ? [
        { key: "launch", label: t("Started by"), value: root.launcher.join(" ") + "  (" + t("its own settings") + ")" }
    ] : [
        { key: "exe", label: t("Program"), value: root.exe },
        { key: "compat", label: t("Run with"), value: root.compatLabel },
        { key: "options", label: t("Launch options"), value: root.options || t("None") }
    ]).concat(root.mode === "edit" ? [] : [
        // a new game's pictures; once added, they are in how it looks
        { key: "poster", label: t("Cover"), value: root.artLabel("poster") },
        { key: "backdrop", label: t("Background"), value: root.artLabel("backdrop") },
        { key: "logo", label: t("Logo"), value: root.artLabel("logo") }
    ])
    readonly property var buttons: root.mode === "look"
        ? [{ key: "save", label: t("Save") }, { key: "original", label: t("Original look") }, { key: "hide", label: t("Remove from the home") }]
        : root.slug
        ? [{ key: "save", label: t("Save") }, { key: "look", label: t("Change how it looks") }, { key: "remove", label: t("Remove from Games") }]
        : [{ key: "save", label: t("Add to Games") }]
    // the focus: a row (0 … rows.length - 1), then the buttons
    property int index: 0
    property int buttonIndex: 0
    readonly property bool atButtons: index >= rows.length

    function activate() {
        if (atButtons) {
            const b = buttons[buttonIndex];
            if (b.key === "save") save();
            else if (b.key === "look") {
                // the game's pictures: its look, the same game
                sounds.play(sounds.select);
                look({ id: "playpex-custom-" + root.slug + ".desktop", name: root.name, steamName: root.steamName });
            } else if (b.key === "original") {
                sounds.play(sounds.select);
                helper.call(["art-clear", root.app.id], () => { root.saved(root.app.id); close(); });
            } else {
                menu.purpose = b.key;
                menu.open(buttonRow, [{ key: "yes", label: b.key === "hide" ? t("Remove it from the home") : t("Remove it (its files stay)"), icon: "trash" },
                    { key: "no", label: t("Keep it"), icon: "check" }]);
            }
            return;
        }
        const r = rows[index];
        sounds.play(sounds.select);
        if (r.key === "name") askText("name", t("The game's name"), root.name, 80);
        else if (r.key === "options") askText("options", t("Launch options, as on Steam: VAR=1 %command% -args"), root.options, 400);
        else if (r.key === "exe") chooseProgram(false);
        else if (r.key === "launch") sounds.play(sounds.edge);
        else if (r.key === "who") {
            menu.purpose = "who";
            const mine = root.profiles.find(p => p.id === root.profileId);
            menu.open(rowList.itemAt(index) || rowsColumn, [{ key: "", label: t("Everyone on this console"), icon: root.forProfiles.length === 0 ? "check" : "gamepad" }]
                .concat(root.profiles.map(p => ({ key: p.id, label: t("Only") + " " + p.name, icon: root.forProfiles.length === 1 && root.forProfiles[0] === p.id ? "check" : "gamepad" }))),
                root.forProfiles[0] || "");
        }
        else if (r.key === "match") {
            matchView.index = 0;
            matchView.visible = true;
            matchView.forceActiveFocus();
        } else if (r.key === "compat") {
            menu.purpose = "compat";
            menu.open(rowList.itemAt(index) || rowsColumn, compats.map(c => ({ key: c.id, label: c.label, icon: c.id === root.compat ? "check" : "gamepad" })), root.compat);
        } else {
            // a picture: the gallery
            const kind = r.key;
            artGallery.withKey = !!root.gallery.sgdb;
            artGallery.open(kind, root.gallery[kind] || [], root.art[kind], choice => {
                main.forceActiveFocus();
                if (!choice) return;
                const set = v => { const a = Object.assign({}, root.art); a[kind] = v; root.art = a; };
                if (choice.url) set(choice.url);
                else if (choice.none) set("none");
                else if (choice.file && root.files) {
                    root.files.pickFile({ title: t("Choose a picture"), filters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG"] }, path => {
                        main.forceActiveFocus();
                        if (path) set(path);
                    });
                }
            });
        }
    }
    function askText(key, title, value, max) {
        keyboard.key = key;
        keyboard.title = title;
        keyboard.value = value || "";
        keyboard.maxLength = max;
        keyboard.capitalizeWords = key === "name";
        // a name gets capitals; a search is words; launch options are typed as is
        keyboard.kind = key === "name" ? "name" : key === "search" ? "search" : "address";
        keyboard.visible = true;
        keyboard.forceActiveFocus();
    }

    readonly property var hints: menu.shown ? menu.hints
        : keyboard.visible ? []
        : artGallery.visible ? artGallery.hints
        : matchView.visible ? [{ button: "A", label: t("Choose") }, { button: "B", label: t("Back") }]
        : [{ button: "A", label: atButtons ? buttons[buttonIndex].label : t("Change") }, { button: "B", label: t("Cancel") }]

    FocusScope {
        id: main
        anchors.fill: parent
        focus: true
        Keys.onPressed: (event) => {
            const k = event.key;
            if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace || k === Qt.Key_Cancel) {
                sounds.play(sounds.back);
                root.close();
                event.accepted = true;
            }
        }
        Keys.onUpPressed: {
            if (root.index > 0) { sounds.play(sounds.move); root.index = Math.min(root.index, root.rows.length) - 1; }
            else sounds.play(sounds.edge);
        }
        Keys.onDownPressed: {
            if (root.index < root.rows.length) { sounds.play(sounds.move); root.index++; root.buttonIndex = 0; }
            else sounds.play(sounds.edge);
        }
        Keys.onLeftPressed: {
            if (root.atButtons && root.buttonIndex > 0) { sounds.play(sounds.move); root.buttonIndex--; }
            else sounds.play(sounds.edge);
        }
        Keys.onRightPressed: {
            if (root.atButtons && root.buttonIndex < root.buttons.length - 1) { sounds.play(sounds.move); root.buttonIndex++; }
            else sounds.play(sounds.edge);
        }
        Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }
        Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }
    }

    // ── the ground: the game's own background, fading into ink ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.ink
        MouseArea { anchors.fill: parent }
    }
    Image {
        id: backdrop
        anchors.right: parent.right
        width: parent.width * 0.72
        height: parent.height * 0.62
        source: root.active ? root.picture("backdrop") : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 0.55 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }
    Rectangle {
        anchors.fill: backdrop
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: PlaypexTheme.ink }
            GradientStop { position: 0.5; color: Qt.alpha(PlaypexTheme.ink, 0.4) }
            GradientStop { position: 1; color: Qt.alpha(PlaypexTheme.ink, 0) }
        }
    }
    Rectangle {
        anchors.fill: backdrop
        gradient: Gradient {
            GradientStop { position: 0.4; color: Qt.alpha(PlaypexTheme.ink, 0) }
            GradientStop { position: 1; color: PlaypexTheme.ink }
        }
    }

    // ── the heading ──
    Text {
        id: heading
        x: root.side
        y: 52 * root.u
        text: root.mode === "look" ? t("Edit how it looks") : root.slug ? t("Edit the game") : t("Add a game")
        color: PlaypexTheme.white
        font.family: ConsoleTheme.displayFont
        font.weight: Font.ExtraBold
        font.variableAxes: ({ "wght": 800 })
        font.pixelSize: Math.round(56 * root.u)
        font.letterSpacing: -0.03 * Math.round(56 * root.u)
    }
    Text {
        anchors.left: heading.right
        anchors.leftMargin: 36 * root.u
        anchors.verticalCenter: heading.verticalCenter
        anchors.verticalCenterOffset: 4 * root.u
        visible: root.status.length > 0
        text: root.status
        color: ConsoleTheme.accent
        font.family: PlaypexTheme.fontBook
        font.pixelSize: Math.round(24 * root.u)
    }

    // ── the cover and the logo, on the left ──
    Rectangle {
        id: coverFrame
        x: root.side
        y: 180 * root.u
        width: 420 * root.u
        height: width
        radius: 30 * root.u
        color: Qt.rgba(1, 1, 1, 0.06)
        clip: true
        Image {
            anchors.fill: parent
            source: root.active ? root.picture("poster") : ""
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: Image.AlignTop
            asynchronous: true
        }
        Image {
            anchors.centerIn: parent
            visible: !root.picture("poster")
            width: 96 * root.u
            height: width
            sourceSize.width: 192
            opacity: 0.4
            source: Qt.resolvedUrl("../../icons/ui/gamepad.svg")
        }
    }
    Image {
        x: root.side
        anchors.top: coverFrame.bottom
        anchors.topMargin: 36 * root.u
        width: coverFrame.width
        height: 150 * root.u
        source: root.active ? root.picture("logo") : ""
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        asynchronous: true
    }

    // ── the rows ──
    Column {
        id: rowsColumn
        x: coverFrame.x + coverFrame.width + 72 * root.u
        y: 180 * root.u
        width: parent.width - x - root.side
        spacing: 8 * root.u
        Repeater {
            id: rowList
            model: root.rows
            Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool focused: root.index === index && main.activeFocus
                width: rowsColumn.width
                height: 78 * root.u
                radius: height / 2
                color: focused ? PlaypexTheme.white : Qt.rgba(0.08, 0.08, 0.08, 0.6)
                Behavior on color { ColorAnimation { duration: 130 } }
                Text {
                    x: 34 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 300 * root.u
                    text: row.modelData.label
                    color: row.focused ? Qt.rgba(0, 0, 0, 0.6) : Qt.rgba(1, 1, 1, 0.6)
                    font.family: PlaypexTheme.fontBook
                    font.pixelSize: Math.round(23 * root.u)
                }
                Text {
                    x: 340 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 34 * root.u
                    elide: row.modelData.key === "exe" ? Text.ElideLeft : Text.ElideRight
                    text: row.modelData.value
                    color: row.focused ? PlaypexTheme.ink : PlaypexTheme.white
                    font.family: ConsoleTheme.displayFont
                    font.weight: Font.Medium
                    font.variableAxes: ({ "wght": 500 })
                    font.pixelSize: Math.round(25 * root.u)
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { main.forceActiveFocus(); root.index = row.index; root.activate(); }
                }
            }
        }
        Item { width: 1; height: 22 * root.u }
        Row {
            id: buttonRow
            spacing: 22 * root.u
            Repeater {
                model: root.buttons
                Ps.PsPill {
                    required property var modelData
                    required property int index
                    u: root.u
                    large: index === 0
                    text: modelData.label
                    icon: modelData.key === "save" ? "check" : modelData.key === "original" ? "restart" : modelData.key === "look" ? "edit" : "trash"
                    focused: root.atButtons && root.buttonIndex === index && main.activeFocus
                    onClicked: { main.forceActiveFocus(); root.index = root.rows.length; root.buttonIndex = index; root.activate(); }
                }
            }
        }
    }

    // ── which game it is: the Steam store's matches ──
    FocusScope {
        id: matchView
        anchors.fill: parent
        visible: false
        z: 20
        property int index: 0
        // the matches, then Search again and Not on Steam
        readonly property int count: root.matches.length + 2
        function choose() {
            sounds.play(sounds.select);
            if (index < root.matches.length) root.match(root.matches[index]);
            else if (index === root.matches.length) { root.askText("search", t("Search the Steam store"), root.name, 80); return; }
            else root.match(null);
            visible = false;
            main.forceActiveFocus();
        }
        Keys.onUpPressed: { if (index > 0) { sounds.play(sounds.move); index--; } else sounds.play(sounds.edge); }
        Keys.onDownPressed: { if (index < count - 1) { sounds.play(sounds.move); index++; } else sounds.play(sounds.edge); }
        Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) choose(); }
        Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) choose(); }
        Keys.onPressed: (event) => {
            const k = event.key;
            if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace || k === Qt.Key_Cancel) {
                sounds.play(sounds.back);
                visible = false;
                main.forceActiveFocus();
                event.accepted = true;
            }
        }

        Rectangle { anchors.fill: parent; color: Qt.rgba(0.06, 0.06, 0.06, 0.96); MouseArea { anchors.fill: parent } }
        Text {
            x: root.side
            y: 52 * root.u
            text: t("Which game is it?")
            color: PlaypexTheme.white
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(56 * root.u)
        }
        ListView {
            id: matchList
            x: root.side
            y: 170 * root.u
            width: parent.width - root.side * 2
            height: parent.height - y - 110 * root.u
            clip: true
            spacing: 10 * root.u
            model: matchView.count
            currentIndex: matchView.index
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: 0
            preferredHighlightEnd: height - 130 * root.u
            delegate: Rectangle {
                id: m
                required property int index
                readonly property var item: index < root.matches.length ? root.matches[index] : null
                readonly property bool focused: matchView.index === index && matchView.activeFocus
                width: matchList.width
                height: (item ? 112 : 76) * root.u
                radius: item ? 28 * root.u : height / 2
                color: focused ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.06)
                Image {
                    id: capsule
                    visible: !!m.item
                    x: 14 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 180 * root.u
                    height: 84 * root.u
                    source: m.item ? m.item.image : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    layer.enabled: true
                }
                Image {
                    visible: !m.item
                    x: 28 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28 * root.u
                    height: width
                    sourceSize.width: 64
                    source: Qt.resolvedUrl("../../icons/ui/" + (m.index === root.matches.length ? "search" : "trash") + (m.focused ? "-ink" : "") + ".svg")
                }
                Text {
                    x: (m.item ? 222 : 76) * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 40 * root.u
                    elide: Text.ElideRight
                    text: m.item ? m.item.name : m.index === root.matches.length ? t("Search again…") : t("It's not on Steam")
                    color: m.focused ? PlaypexTheme.ink : PlaypexTheme.white
                    font.family: ConsoleTheme.displayFont
                    font.weight: Font.DemiBold
                    font.variableAxes: ({ "wght": 600 })
                    font.pixelSize: Math.round(28 * root.u)
                }
                Image {
                    visible: !!m.item && m.item.appid === root.appid
                    anchors.right: parent.right
                    anchors.rightMargin: 36 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30 * root.u
                    height: width
                    sourceSize.width: 64
                    source: Qt.resolvedUrl("../../icons/ui/check" + (m.focused ? "-ink" : "") + ".svg")
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { matchView.index = m.index; matchView.choose(); }
                }
            }
        }
    }

    // compat, pictures, removing
    Ps.PsContextMenu {
        id: menu
        property string purpose: ""
        u: root.u
        sounds: sounds
        onChosen: (key) => {
            if (purpose === "compat") {
                root.compat = key;
            } else if (purpose === "who") {
                root.forProfiles = key ? [key] : [];
            } else if (purpose === "remove") {
                if (key === "yes") root.remove();
            } else if (purpose === "hide") {
                if (key === "yes") { root.hideRequested(root.app.id); close(); }
            }
        }
    }

    ArtGallery {
        id: artGallery
        u: root.u
        sounds: sounds
        translate: root.translate
    }

    // the name, the launch options, a search
    Kb.PsKeyboard {
        id: keyboard
        property string key: ""
        anchors.fill: parent
        visible: false
        z: 30
        sounds: sounds
        doneLabel: root.t("Done")
        onDone: (value) => {
            visible = false;
            if (key === "search") {
                matchView.visible = false;
                main.forceActiveFocus();
                root.search(value, true);
                return;
            }
            main.forceActiveFocus();
            if (key === "name") root.name = value.trim();
            else if (key === "options") root.options = value.trim();
        }
        onCancelled: {
            visible = false;
            if (matchView.visible) matchView.forceActiveFocus();
            else main.forceActiveFocus();
        }
    }
}
