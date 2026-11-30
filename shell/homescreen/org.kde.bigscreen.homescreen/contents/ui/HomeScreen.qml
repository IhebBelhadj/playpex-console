// SPDX-FileCopyrightText: 2015 Marco Martin <mart@kde.org>
// SPDX-FileCopyrightText: 2019 Aditya Mehra <aix.m@outlook.com>
// SPDX-FileCopyrightText: 2025 Devin Lin <devin@kde.org>
// SPDX-License-Identifier: GPL-2.0-or-later
//
// Playpex: the home screen is ps/PsHome.qml (a console-style row of apps).
// This file feeds it Plasma's models (favourites, recent apps, every app,
// running windows) and launches / closes what it asks for. KDE's top bar
// (HomeHeader) is gone: the home has its own clock, and search, settings,
// sound, Wi-Fi and power are in the control center (the Super button,
// homeoverlay/HomeOverlayWindow.qml).

import QtQuick
import QtQuick.Window

import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.bigscreen as Bigscreen
import org.kde.bigscreen.shell as BigscreenShell
import org.kde.bigscreen.controllerhandler as ControllerHandler
import org.kde.private.biglauncher
import org.kde.plasma.private.kicker 0.1 as Kicker
import org.kde.taskmanager as TaskManager
import org.kde.plasma.private.volume as Volume
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.private.sessions as Sessions
import org.kde.plasma.plasma5support as P5Support
import org.kde.bluezqt as BluezQt

import "ps" as Ps
import "theme"
import "profiles" as Profiles
import "downloads" as Downloads
import "boot" as Boot
import "settings" as SettingsUi
import "watch" as Watch
import "files" as FilesUi
import "games" as GamesUi
import "playpex"
import "../art/index.js" as Art

Item {
    id: root

    // read by main.qml: whether Back still has a step to take inside the home
    // (the profile picker takes Back itself)
    readonly property bool canGoBack: boot.running || home.canGoBack || picker.active || downloads.active || titleSheet.active || watchSearch.active || settingsScreen.active || files.active || addGame.active
    // the screen's brightness, 0..1 (-1: none to change), for the Home overlay
    readonly property real brightness: quickSys.brightness
    function setBrightness(v) { quickSys.setBrightness(v); }
    readonly property bool overlaid: picker.active || downloads.active || titleSheet.active || watchSearch.active || settingsScreen.active || files.active || addGame.active

    // "Choose a profile": at start, and from the Home overlay
    function openProfiles() {
        picker.open();
    }

    // Downloads: from the home's chip and the Home overlay's card
    function openDownloads() {
        downloads.open();
    }

    // Media Manager (Playpex TV) at a title (a `playpex:` link, apps/tv/electron/intents.js):
    // the running one goes there and comes forward; else it starts there,
    // behind the home's launch screen
    readonly property string playpexId: "playpex-tv.desktop"
    function openPlaypex(link) {
        Qt.openUrlExternally(link);
        const list = Plasmoid.applicationListModel;
        if (list.isApplicationRunning(root.playpexId)) {
            list.maximizeApplication(root.playpexId);
        } else if (titleSheet.active) {
            titleSheet.launching = true;     // its own "Opening Playpex", over the page
        } else {
            const app = root.libraryApps.find(a => a.id === root.playpexId) || { id: root.playpexId, name: i18n("Media Manager"), icon: "playpex-tv" };
            home.showLaunch(app);
        }
    }

    // read by main.qml: blur / darken the wallpaper while the home has no focus
    readonly property bool blurBackground: root.Window.activeFocusItem === null
    readonly property bool darkenBackground: false

    property real zoomScale: 1

    transform: Scale {
        origin.x: root.width / 2
        origin.y: root.height / 2
        xScale: root.zoomScale
        yScale: root.zoomScale
    }

    states: [
        State {
            name: "focused"
            when: root.Window.activeFocusItem !== null
            PropertyChanges { target: root; opacity: 1; zoomScale: 1 }
            StateChangeScript {
                // later: moving the focus here, inside the change, would change
                // what `when` reads while it is being applied (a binding loop)
                script: Qt.callLater(() => {
                    home.closeLaunch();     // back from the app: its launch screen goes
                    PlaypexClient.watchSoon.restart();     // back from Playpex: where you are now
                    if (boot.running) {
                        boot.forceActiveFocus();
                    } else if (files.active) {
                        files.forceActiveFocus();
                    } else if (addGame.active) {
                        addGame.forceActiveFocus();
                    } else if (picker.active) {
                        picker.forceActiveFocus();
                    } else if (settingsScreen.active) {
                        settingsScreen.forceActiveFocus();
                    } else if (titleSheet.active) {
                        titleSheet.forceActiveFocus();
                    } else if (watchSearch.active) {
                        watchSearch.forceActiveFocus();
                    } else if (downloads.active) {
                        downloads.forceActiveFocus();
                    } else {
                        home.forceActiveFocus();
                    }
                })
            }
        },
        State {
            name: "unfocused"
            when: root.Window.activeFocusItem === null
            PropertyChanges { target: root; opacity: 0; zoomScale: 1.1 }
            StateChangeScript {
                // HACK (from KDE's home): xwaylandvideobridge steals Bigscreen's focus
                script: Plasmoid.executeCommand("pkill -f xwaylandvideobridge")
            }
        }
    ]

    transitions: Transition {
        to: "focused"
        ParallelAnimation {
            OpacityAnimator { duration: 300 }
            NumberAnimation { target: root; property: "zoomScale"; duration: 600; easing.type: Easing.OutExpo }
        }
    }

    // ── the controller ──
    // Whether the home has the keys (its window is the active one, not just a
    // focused item in a window behind the game): main.qml gives the controller
    // to the shell while it does (applyControllerFocus, the one place that
    // talks to the input handler about it)
    readonly property bool hasFocus: root.Window.active

    // ── what runs ──
    TaskManager.TasksModel {
        id: tasksModel
        filterByVirtualDesktop: false
        filterByActivity: false
        filterNotMaximized: false
        filterByScreen: false
        filterHidden: true
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    Instantiator {
        id: tasks
        model: tasksModel
        delegate: QtObject {
            required property var model
            readonly property string appId: model.AppId ?? ""
        }
        onObjectAdded: rebuild.restart()
        onObjectRemoved: rebuild.restart()
    }

    function bareId(storageId) {
        return storageId.endsWith(".desktop") ? storageId.slice(0, -8) : storageId;
    }

    function taskIndex(storageId) {
        const bare = root.bareId(storageId);
        for (let i = 0; i < tasks.count; ++i) {
            const t = tasks.objectAt(i);
            if (t && (t.appId === storageId || t.appId === bare)) {
                return i;
            }
        }
        return -1;
    }

    // ── every app, favourites, recent ──
    Instantiator {
        id: allApps
        model: Plasmoid.applicationListModel
        delegate: QtObject {
            required property var model
            readonly property string storageId: model.ApplicationStorageIdRole ?? ""
            readonly property string name: model.ApplicationNameRole ?? ""
            readonly property string icon: model.ApplicationIconRole ?? ""
            readonly property string comment: model.ApplicationCommentRole ?? ""
            readonly property var categories: model.ApplicationCategoriesRole ?? []
        }
        onObjectAdded: rebuild.restart()
        onObjectRemoved: rebuild.restart()
    }

    Instantiator {
        id: favourites
        model: Plasmoid.favsListModel
        delegate: QtObject {
            required property var model
            readonly property string storageId: model.ApplicationStorageIdRole ?? ""
            readonly property string name: model.ApplicationNameRole ?? ""
            readonly property string icon: model.ApplicationIconRole ?? ""
            readonly property string comment: model.ApplicationCommentRole ?? ""
        }
        onObjectAdded: rebuild.restart()
        onObjectRemoved: rebuild.restart()
    }

    Instantiator {
        id: recent
        model: Kicker.RecentUsageModel {
            shownItems: Kicker.RecentUsageModel.OnlyApps
        }
        delegate: QtObject {
            required property var model
            // "applications:org.kde.dolphin.desktop" or the bare storage id
            readonly property string storageId: String(model.favoriteId ?? "").replace(/^applications:/, "")
        }
        onObjectAdded: rebuild.restart()
        onObjectRemoved: rebuild.restart()
    }

    Connections {
        target: Plasmoid.favsListModel
        function onModelReset() { rebuild.restart(); }
        function onRowsMoved() { rebuild.restart(); }
        function onDataChanged() { rebuild.restart(); }
    }

    Connections {
        target: Plasmoid.applicationListModel
        function onBlocklistChanged() { rebuild.restart(); }
    }

    // the rows by category: each the category's favourites in their order,
    // then its recent apps, then (up to 8 tiles) its other apps A to Z
    property var rows: ({ games: [], watch: [], apps: [] })
    property var libraryApps: []

    Timer {
        id: rebuild
        interval: 50
        onTriggered: root.rebuildLists()
    }

    // the boot sequence first (ksplash is gone by now), then "Choose a profile"
    Component.onCompleted: {
        rebuild.start();
        root.loadLooks();
        root.loadGames();
        root.loadThemes();
        boot.start();
    }

    // ── themes (docs/themes.md): listed by playpex-themes, the console's in
    // contents/themes; the chosen one kept in the home's config ──
    GamesUi.GameHelper { id: themeHelper; program: "/usr/local/bin/playpex-themes" }
    function loadThemes() {
        const builtin = String(Qt.resolvedUrl("../themes")).replace(/^file:\/\//, "");
        themeHelper.call(["list", builtin], (reply) => {
            if (reply && !reply.error) Themes.load(reply);
        });
    }
    // the console's choice: the config is the source; a choice made in
    // Settings with nobody signed in is written to it
    Binding { target: Themes; property: "consoleId"; value: Plasmoid.configuration.theme || "eclipse" }
    Binding { target: Themes; property: "musicOn"; value: Plasmoid.configuration.themeMusic }
    Binding { target: Themes; property: "musicVolume"; value: Plasmoid.configuration.themeMusicVolume }
    Connections {
        target: Themes
        function onConsoleIdChanged() {
            if (Plasmoid.configuration.theme !== Themes.consoleId) Plasmoid.configuration.theme = Themes.consoleId;
        }
        function onMusicOnChanged() {
            if (Plasmoid.configuration.themeMusic !== Themes.musicOn) Plasmoid.configuration.themeMusic = Themes.musicOn;
        }
        function onMusicVolumeChanged() {
            if (Plasmoid.configuration.themeMusicVolume !== Themes.musicVolume) Plasmoid.configuration.themeMusicVolume = Themes.musicVolume;
        }
    }
    // the theme's music: on the home and "Choose a profile", never over a
    // game, an app or Playpex TV (the shell's window is then not active), nor
    // over the start animation's own sound
    ThemeMusic {
        source: Themes.current.music || ""
        level: Themes.musicVolume
        playing: Themes.musicOn && root.hasFocus && !boot.running
    }

    // Games or Apps (Watch is the server's rows, no apps). Media Manager
    // (Playpex TV, as the console names it) is an app, the first of Apps
    function categoryOf(storageId, categories) {
        if (storageId === root.playpexId) {
            return "apps";
        }
        const c = categories || [];
        return c.indexOf("Game") >= 0 ? "games" : "apps";
    }

    // the console's own apps: screens of the home, listed in Apps after Media
    // Manager (art in contents/art/<id>/). A starts them here (launch()).
    readonly property var builtins: [
        { id: "playpex-downloads", name: i18n("Downloads"), comment: i18n("Torrents on your Playpex server: what downloads, its files, peers and trackers"), icon: "folder-download" },
        { id: "playpex-files", name: i18n("Files"), comment: i18n("The folders and disks of this console"), icon: "system-file-manager" },
        { id: "playpex-add-game", name: i18n("Add a game"), comment: i18n("A game on this console that isn't here yet: its program, then its name and art"), icon: "list-add", category: "games" }
    ]
    function builtinEntry(b) {
        const dir = Qt.resolvedUrl("../art/" + b.id + "/");
        return root.applyLook({
            id: b.id, name: b.name, icon: b.icon, comment: b.comment, category: b.category || "apps",
            running: false, favourite: false, builtin: true,
            poster: dir + "poster.jpg", card: dir + "card.jpg", backdrop: dir + "backdrop.jpg", logo: dir + "logo.png",
            tint: Art.tints[b.id] || ""
        });
    }
    function openBuiltin(id) {
        if (id === "playpex-downloads") downloads.open();
        else if (id === "playpex-files") files.browse();
        else if (id === "playpex-add-game") addGame.start();
    }

    function entry(o, favourite) {
        return root.applyLook(root.baseEntry(o, favourite));
    }
    function baseEntry(o, favourite) {
        const e = {
            id: o.storageId,
            name: o.storageId === root.playpexId ? i18n("Media Manager") : o.name,
            icon: o.icon,
            comment: o.storageId === root.playpexId ? i18n("Films and shows from your Playpex server") : o.comment,
            category: root.categoryOf(o.storageId, o.categories),
            running: root.taskIndex(o.storageId) >= 0,
            favourite: favourite
        };
        // a game added on the console: its art is beside its icon (the poster)
        const icon = String(o.icon || "");
        if (o.storageId.indexOf("playpex-custom-") === 0 && /\/poster\.jpg$/.test(icon)) {
            const dir = "file://" + icon.slice(0, icon.lastIndexOf("/") + 1);
            e.poster = dir + "poster.jpg";
            e.card = dir + "card.jpg";
            e.backdrop = dir + "backdrop.jpg";
            e.logo = dir + "logo.png";
            e.category = "games";
            return e;
        }
        // the app's own art (contents/art/<id>/), when it has some
        const bare = root.bareId(o.storageId);
        if (Art.ids.indexOf(bare) >= 0) {
            const dir = Qt.resolvedUrl("../art/" + bare + "/");
            e.poster = dir + "poster.jpg";
            e.card = dir + "card.jpg";
            e.backdrop = dir + "backdrop.jpg";
            e.logo = dir + "logo.png";
            e.tint = Art.tints[bare] || "";
        }
        return e;
    }

    // ── what the home shows: Apps' defaults, what was added or taken off,
    // the looks set (Edit how it looks) ──
    //
    // Apps: the console's own (Media Manager, Downloads, Files), then YouTube,
    // a terminal and Chrome (the first of each found), then the ones added
    // by hand (Library › an app › X › Add). Games: the games database's
    // (playpex-games: Add a game adds to it), the ones for this profile, then
    // the ones added by hand from the Library. Taken off (Remove from the
    // home): in none of them, still in the Library.
    readonly property var defaultApps: [
        [root.playpexId], ["playpex-downloads"], ["playpex-files"],
        ["vacuumtube.desktop", "com.github.vacuumtube.desktop", "youtube.desktop"],
        ["org.kde.konsole.desktop", "kitty.desktop", "Alacritty.desktop", "org.wezfurlong.wezterm.desktop", "foot.desktop", "org.gnome.Console.desktop"],
        ["google-chrome.desktop", "com.google.Chrome.desktop", "chromium.desktop", "org.chromium.Chromium.desktop"]
    ]
    readonly property var pinnedApps: Plasmoid.configuration.pinnedApps || []
    readonly property var hiddenApps: Plasmoid.configuration.hiddenApps || []
    // removed just now (its .desktop goes after: the lists catch up then)
    property var removedIds: []
    onPinnedAppsChanged: rebuild.restart()
    onHiddenAppsChanged: rebuild.restart()

    function hideApp(id) {
        Plasmoid.configuration.pinnedApps = root.pinnedApps.filter(x => x !== id);
        if (root.hiddenApps.indexOf(id) < 0) Plasmoid.configuration.hiddenApps = root.hiddenApps.concat([id]);
        rebuild.restart();
    }
    function pinApp(id) {
        Plasmoid.configuration.hiddenApps = root.hiddenApps.filter(x => x !== id);
        const isDefault = root.defaultApps.some(c => c.indexOf(id) >= 0);
        if (!isDefault && root.pinnedApps.indexOf(id) < 0) Plasmoid.configuration.pinnedApps = root.pinnedApps.concat([id]);
        rebuild.restart();
    }

    // the looks set (playpex-games art-list): {"": everyone's, <profile id>: the
    // profile's} of {app id: {name, poster, card, backdrop, logo, noLogo}}
    property var looks: ({})
    readonly property string profileId: PlaypexClient.profile ? PlaypexClient.profile.id : ""
    onProfileIdChanged: { rebuild.restart(); readProfileTheme(); }

    // ── the signed-in profile's theme (docs/themes.md): its Playpex setting
    // client.console.theme; choosing one in Settings writes it there ──
    function readProfileTheme() {
        const id = root.profileId;
        Themes.profileId = "";
        Themes.profileWriter = id ? (theme) => {
            const body = {};
            body["client.console.theme"] = theme;
            PlaypexClient.patch("/profiles/" + encodeURIComponent(id) + "/settings", body)
                .catch(e => console.warn("the profile's theme wasn't saved:", e.message));
        } : null;
        if (!id) return;
        PlaypexClient.get("/settings?profile=" + encodeURIComponent(id)).then(r => {
            if (root.profileId !== id) return;
            const t = r && r.profile ? r.profile["client.console.theme"] : "";
            Themes.profileId = typeof t === "string" ? t : "";
        }).catch(() => {});
    }
    Connections {
        target: PlaypexClient
        function onEvent(topic, data) {
            // another device (or Playpex TV) changed this profile's settings
            if (topic === "settings.changed" && data && data.scope === "profile" && data.ownerId === root.profileId
                && (data.keys || []).indexOf("client.console.theme") >= 0) root.readProfileTheme();
        }
    }

    // the games database (playpex-games list): the Games row, the profile's
    // (a game is everyone's, or some profiles'); placeholders until it's read
    property var gameDb: []
    property bool gamesLoading: true
    function loadGames() {
        gameHelper.call(["list"], v => {
            if (Array.isArray(v)) root.gameDb = v;
            root.gamesLoading = false;
            rebuild.restart();
        });
    }
    function forProfile(g) {
        return !g.profiles || g.profiles.length === 0 || g.profiles.indexOf(root.profileId) >= 0;
    }
    function dbEntry(g) {
        const file = p => p ? "file://" + p : "";
        return root.applyLook({
            id: g.id, name: g.name, comment: g.comment || "", category: "games",
            icon: g.art && g.art.poster ? file(g.art.poster) : "applications-games",
            running: root.taskIndex(g.id) >= 0, favourite: false, db: true, slug: g.slug, profiles: g.profiles || [],
            poster: file(g.art && g.art.poster), card: file(g.art && g.art.card),
            backdrop: file(g.art && g.art.backdrop), logo: file(g.art && g.art.logo), tint: ""
        });
    }
    GamesUi.GameHelper { id: gameHelper }
    function loadLooks() {
        gameHelper.call(["art-list"], v => {
            if (v && !v.error) root.looks = v;
            rebuild.restart();
        });
    }
    function applyLook(e) {
        const mine = (root.looks[root.profileId] || {})[e.id];
        const everyone = (root.looks[""] || {})[e.id];
        const l = mine || everyone ? Object.assign({}, everyone || {}, mine || {}) : null;
        if (!l) return e;
        const file = p => p ? "file://" + p : "";
        if (l.name) e.name = l.name;
        if (l.poster) { e.poster = file(l.poster); e.customLook = true; }
        if (l.card) e.card = file(l.card);
        if (l.backdrop) e.backdrop = file(l.backdrop);
        if (l.logo) e.logo = file(l.logo);
        if (l.noLogo) { e.logo = ""; e.noLogo = true; }
        e.tint = l.poster || l.backdrop ? "" : e.tint;
        return e;
    }

    function rebuildLists() {
        const byId = {};
        const everything = [];
        for (let i = 0; i < allApps.count; ++i) {
            const o = allApps.objectAt(i);
            if (o && o.storageId) {
                byId[o.storageId] = o;
                everything.push(root.entry(o, false));
            }
        }
        for (const b of root.builtins.filter(b => !b.category)) {
            everything.push(root.builtinEntry(b));
        }
        // the database's games as the database has them (others' profiles' left out)
        for (let i = everything.length - 1; i >= 0; --i) {
            if (everything[i].id.indexOf("playpex-custom-") === 0) everything.splice(i, 1);
        }
        for (const g of root.gameDb) {
            if (root.forProfile(g)) everything.push(root.dbEntry(g));
        }
        const entryFor = id => {
            const b = root.builtins.find(x => x.id === id && !x.category);
            return b ? root.builtinEntry(b) : byId[id] ? root.entry(byId[id], false) : null;
        };

        const off = {};
        for (const id of root.hiddenApps.concat(root.removedIds)) off[id] = true;
        const seen = {};
        const rows = { games: [], watch: [], apps: [] };
        const add = (e, only) => {
            if (!e || seen[e.id] || off[e.id] || (only && e.category !== only)) return;
            seen[e.id] = true;
            rows[e.category].push(e);
        };

        // Apps: the defaults
        for (const candidates of root.defaultApps) {
            add(entryFor(candidates.find(id => id.indexOf("playpex-") === 0 && id.indexOf(".desktop") < 0 || byId[id])), "apps");
        }
        // Games: the database's, this profile's, in its order
        for (const g of root.gameDb) {
            if (root.forProfile(g)) add(root.dbEntry(g), "games");
        }
        // then what was added by hand, in its order, to its own row
        for (const id of root.pinnedApps) add(entryFor(id));
        // Add a game: the last game (once the games are read)
        if (!root.gamesLoading) {
            for (const b of root.builtins.filter(b => b.category === "games")) {
                rows.games.push(root.builtinEntry(b));
            }
        }

        root.libraryApps = everything.sort((a, b) => a.name.localeCompare(b.name));
        root.rows = rows;
    }

    function launch(storageId) {
        if (root.builtins.some(b => b.id === storageId)) {
            root.openBuiltin(storageId);
            return;
        }
        const list = Plasmoid.applicationListModel;
        if (list.isApplicationRunning(storageId)) {
            list.maximizeApplication(storageId);
            return;
        }
        // the home's own launch screen is up (PsLaunch), not KDE's
        list.runApplication(storageId);
    }

    function close(storageId) {
        const i = root.taskIndex(storageId);
        if (i >= 0) {
            tasksModel.requestClose(tasksModel.makeModelIndex(i));
        }
    }

    // ── on screen ──
    // the home shows once a profile is chosen: never between the boot sequence
    // and "Choose a profile" (the boot fades out before the picker fades in)
    property bool started: false

    // ── what quick settings show and change: the sound (plasma-pa), the
    // screen's brightness (PowerDevil's, where the screen has one: a laptop
    // panel, or DDC/CI over HDMI), the network in use (nmcli, read as they
    // open), Bluetooth (BluezQt, on PsHome), power (the session) ──
    QtObject {
        id: quickSys
        readonly property var sink: Volume.PreferredDevice.sink
        readonly property bool hasOutput: !!sink && sink.name !== "auto_null"
        function setVolume(v) {
            if (!hasOutput) return;
            if (v > 0 && sink.muted) sink.muted = false;
            sink.volume = Math.round(v * Volume.PulseAudio.NormalVolume);
        }
        // [{ id, name, current }]
        readonly property var outputs: {
            sinkItems.count; quickSys.sink;
            const a = [];
            for (let i = 0; i < sinkItems.count; i++) {
                const o = sinkItems.objectAt(i);
                if (o && o.pulse && o.pulse.name !== "auto_null")
                    a.push({ id: o.pulse.name, name: o.pulse.description || o.pulse.name, current: !!quickSys.sink && o.pulse.name === quickSys.sink.name });
            }
            return a;
        }
        function setOutput(id) {
            for (let i = 0; i < sinkItems.count; i++) {
                const o = sinkItems.objectAt(i);
                if (o && o.pulse && o.pulse.name === id) o.pulse.default = true;
            }
        }
        // the first screen that has a brightness: 0–1, or -1
        readonly property var display: displayItems.count > 0 ? displayItems.objectAt(0) : null
        readonly property real brightness: screenBrightness.isBrightnessAvailable && display && display.max > 0 ? display.value / display.max : -1
        function setBrightness(v) {
            for (let i = 0; i < displayItems.count; i++) {
                const d = displayItems.objectAt(i);
                if (d && d.max > 0) screenBrightness.setBrightness(d.name, Math.round(v * d.max));
            }
        }
        property string network: ""
        function readNetwork() { netTool.connectSource("nmcli -t -f NAME,TYPE connection show --active #" + Date.now()); }
        function power(a) {
            if (a === "sleep") session.suspend();
            else if (a === "restart") session.requestReboot(Sessions.SessionManagement.Skip);
            else if (a === "off") session.requestShutdown(Sessions.SessionManagement.Skip);
        }
    }
    Instantiator {
        id: sinkItems
        model: Volume.SinkModel {}
        delegate: QtObject { readonly property var pulse: model.PulseObject }
    }
    Brightness.ScreenBrightnessControl {
        id: screenBrightness
        isSilent: false
    }
    Instantiator {
        id: displayItems
        model: screenBrightness.displays
        delegate: QtObject {
            readonly property string name: model.displayName
            readonly property int value: model.brightness
            readonly property int max: model.maxBrightness
        }
    }
    Sessions.SessionManagement { id: session }
    P5Support.DataSource {
        id: netTool
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            netTool.disconnectSource(source);
            // NAME:TYPE per line; Wi-Fi first, else a wired one; the loopback isn't a network
            const lines = String(data.stdout || "").trim().split("\n").map(l => l.split(":"))
                .filter(p => p.length >= 2 && p[1] !== "loopback");
            const wifi = lines.find(p => p[1].indexOf("wireless") >= 0);
            const any = wifi || lines.find(p => p[1].indexOf("ethernet") >= 0) || lines[0];
            quickSys.network = !any ? "" : wifi ? any[0].replace(/\\:/g, ":") : i18n("Wired: %1", any[0].replace(/\\:/g, ":"));
        }
    }

    Ps.PsHome {
        id: home
        anchors.fill: parent
        opacity: root.started ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        focus: true
        rows: root.rows
        library: root.libraryApps
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
        // both: the keys reach the home, the shell's handler catches Back
        // on the window (back() ignores the second call of a press)
        handleBackKeys: true

        onLaunchRequested: (id) => root.launch(id)
        onEditGameRequested: (id) => addGame.edit(id.replace(/^playpex-custom-/, "").replace(/\.desktop$/, ""))
        onLookRequested: (app) => addGame.look(app)
        onHideRequested: (id) => root.hideApp(id)
        onPinRequested: (id) => root.pinApp(id)
        hiddenApps: root.hiddenApps
        gamesLoading: root.gamesLoading
        onCloseRequested: (id) => root.close(id)
        onSearchRequested: Plasmoid.openSearch()
        onSettingsRequested: settingsScreen.open()

        profileName: PlaypexClient.profile ? PlaypexClient.profile.name : ""
        profileAvatar: PlaypexClient.profile ? PlaypexClient.profile.avatar : ""
        onProfileRequested: picker.open()

        downloadCount: PlaypexClient.downloading.length
        downloadProgress: PlaypexClient.downloadingProgress
        onDownloadsRequested: downloads.open()

        // quick settings (Up from the tabs)
        volume: quickSys.hasOutput ? quickSys.sink.volume / Volume.PulseAudio.NormalVolume : -1
        muted: quickSys.hasOutput && quickSys.sink.muted
        outputs: quickSys.outputs
        brightness: quickSys.brightness
        network: quickSys.network
        bluetoothAvailable: BluezQt.Manager.adapters.length > 0
        bluetoothOn: !!BluezQt.Manager.usableAdapter
        bluetoothDevices: Array.prototype.map.call(BluezQt.Manager.connectedDevices, d => d.name)
        onBluetoothRequested: Plasmoid.openSettings("kcm_mediacenter_bluetooth")
        onVolumeRequested: (v) => quickSys.setVolume(v)
        onMuteRequested: (m) => { if (quickSys.hasOutput) quickSys.sink.muted = m; }
        onOutputRequested: (id) => quickSys.setOutput(id)
        onBrightnessRequested: (v) => quickSys.setBrightness(v)
        onNetworkRequested: Plasmoid.openSettings("kcm_mediacenter_wifi")
        onPowerRequested: (a) => quickSys.power(a)
        onQuickOpenChanged: if (quickOpen) quickSys.readNetwork()

        onTitleRequested: (t) => titleSheet.open(t)
        onWatchSearchRequested: watchSearch.open()

        // Back steps back inside the home first, then Bigscreen's overlay
        Bigscreen.BackHandler.enabled: home.canGoBack && !root.overlaid
        Bigscreen.BackHandler.onActivated: home.back()

    }

    // ── Downloads: over the home (Back, its own keys, returns to it) ──
    Downloads.DownloadsScreen {
        id: downloads
        anchors.fill: parent
        z: active ? 5 : 0          // over Watch's pages when the overlay opens it
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
        onDone: home.forceActiveFocus()
    }

    // ── Settings (plan P6), over the home ──
    SettingsUi.SettingsScreen {
        id: settingsScreen
        anchors.fill: parent
        z: active ? 4 : 0
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
        onDone: home.forceActiveFocus()
        // a theme copied in since: listed when Settings opens
        onActiveChanged: if (active) root.loadThemes()
        onProfilesRequested: picker.open()
        onThemeRemoveRequested: (id) => themeHelper.call(["remove", id], () => root.loadThemes())
        onSystemSettingsRequested: (kcm) => kcm ? Plasmoid.openSettings(kcm) : Plasmoid.openSettings()
        system: quickSys
        files: files
    }

    // ── Add a game, Edit (a game added on the console) ──
    GamesUi.AddGame {
        id: addGame
        anchors.fill: parent
        z: active ? 6 : 0
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
        files: files
        profileId: root.profileId
        profiles: PlaypexClient.profiles
        onDone: Qt.callLater(() => { if (!files.active) home.forceActiveFocus(); })
        // the new game's .desktop, a new look: the lists read them again
        onSaved: (id) => {
            root.removedIds = root.removedIds.filter(x => x !== id);
            root.loadGames();
            if (root.hiddenApps.indexOf(id) >= 0) Plasmoid.configuration.hiddenApps = root.hiddenApps.filter(x => x !== id);
            root.loadLooks();
        }
        // gone from the home at once (its .desktop goes after)
        onRemoved: (id) => {
            root.removedIds = root.removedIds.concat([id]);
            root.loadGames();
            Plasmoid.configuration.pinnedApps = root.pinnedApps.filter(x => x !== id);
            root.loadLooks();
        }
        onHideRequested: (id) => root.hideApp(id)
    }

    // ── Files: the file explorer, an app of Apps and the picker of every
    // screen that needs a file or a folder (over them all) ──
    FilesUi.FileExplorer {
        id: files
        anchors.fill: parent
        z: active ? 8 : 0
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
        // a .playpex-theme: installed for the TV user, then the list read again
        installTheme: (path, done) => themeHelper.call(["install", path], (reply) => {
            if (reply && reply.ok) root.loadThemes();
            done(reply);
        })
        // back to what had the focus (a picker's screen), else the home
        onDone: Qt.callLater(() => {
            if (settingsScreen.active) settingsScreen.forceActiveFocus();
            else if (addGame.active) addGame.forceActiveFocus();
            else if (downloads.active) downloads.forceActiveFocus();
            else home.forceActiveFocus();
        })
    }

    // ── Watch: Search, a title's page (over the search when it opened it) ──
    Watch.WatchSearch {
        id: watchSearch
        anchors.fill: parent
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
        onTitleRequested: (t) => titleSheet.open(t)
        onDone: home.forceActiveFocus()
    }
    Watch.TitleSheet {
        id: titleSheet
        anchors.fill: parent
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
        onPlaypexRequested: (link) => root.openPlaypex(link)
        onDone: watchSearch.active ? watchSearch.forceActiveFocus() : home.forceActiveFocus()
    }

    // a download started (a magnet opened anywhere) or finished
    Downloads.DownloadToast {
        id: toast
        anchors.fill: parent
        z: 10
    }
    Connections {
        target: PlaypexClient
        function onDownloadAdded(d) {
            if (d.intent === "download") {
                toast.show(i18n("Downloading %1", PlaypexClient.downloadTitle(d)), false);
            }
        }
        function onDownloadFinished(d) {
            if (d.intent === "download") {
                toast.show(i18n("%1 finished downloading", PlaypexClient.downloadTitle(d)), true);
            }
        }
    }

    // ── "Choose a profile": over the home, at start and when asked ──
    Profiles.ProfilePicker {
        id: picker
        anchors.fill: parent
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        // however it closes (a profile chosen, Back, no server), the home then shows
        onActiveChanged: if (!active && !boot.running) root.started = true
        onDone: (profile) => {
            root.started = true;
            settingsScreen.active ? settingsScreen.forceActiveFocus() : home.forceActiveFocus();
        }
        // Back is the picker's own while it shows, by its keys (the shell's
        // and the home's Back handlers stand aside: canGoBack above): it goes
        // back to the home only when a profile is already signed in
    }

    // ── the boot sequence, over everything, once at the session's start ──
    Boot.BootSequence {
        id: boot
        z: 100
        soundEnabled: BigscreenShell.Settings.navigationSoundEnabled
        onFinished: picker.open()
    }

    // ── what the controller's buttons do, bottom right, on every screen of
    // the home (not over "Choose a profile" nor the boot sequence) ──
    // mouse or keys: the hints follow (theme/InputMode.qml). Every key passes
    // through here first (the shortcut check), whoever handles it
    Ps.InputWatcher {}
    Keys.onShortcutOverride: (event) => {
        InputMode.key(event.key);
        event.accepted = false;
    }

    Ps.HintBar {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        z: 50
        u: root.height / 1080
        visible: !boot.running && !picker.active
        hints: files.active ? files.hints
            : addGame.active ? addGame.hints
            : settingsScreen.active ? settingsScreen.hints
            : titleSheet.active ? titleSheet.hints
            : watchSearch.active ? watchSearch.hints
            : downloads.active ? downloads.hints
            : home.hints
    }
}
