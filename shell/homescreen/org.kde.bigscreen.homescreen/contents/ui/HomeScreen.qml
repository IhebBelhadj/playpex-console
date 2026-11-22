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

import "ps" as Ps
import "profiles" as Profiles
import "downloads" as Downloads
import "watch" as Watch
import "playpex"
import "../art/index.js" as Art

Item {
    id: root

    // read by main.qml: whether Back still has a step to take inside the home
    // (the profile picker takes Back itself)
    readonly property bool canGoBack: home.canGoBack || picker.active || downloads.active || titleSheet.active || watchSearch.active
    readonly property bool overlaid: picker.active || downloads.active || titleSheet.active || watchSearch.active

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
        root.claimController(false);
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
                    if (picker.active) {
                        picker.forceActiveFocus();
                    } else if (titleSheet.active) {
                        titleSheet.forceActiveFocus();
                    } else if (watchSearch.active) {
                        watchSearch.forceActiveFocus();
                    } else if (downloads.active) {
                        downloads.forceActiveFocus();
                    } else {
                        home.forceActiveFocus();
                    }
                    controllerClaim.restart();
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
    // A game left running keeps the controller: Bigscreen then ignores it
    // ("input suppression"), so back on the home the controller did nothing.
    // While the home is on screen it ignores that suppression, as KDE's home
    // overlay does; launching or switching to an app gives the controller back.
    property bool holdingController: false

    function claimController(claim) {
        if (claim === root.holdingController) {
            return;
        }
        root.holdingController = claim;
        if (claim) {
            ControllerHandler.ControllerHandlerStatus.beginIgnoreSuppression();
        } else {
            ControllerHandler.ControllerHandlerStatus.endIgnoreSuppression();
        }
    }

    // a moment after the home gets the focus back: the overlay, closing, ends
    // its own claim first
    Timer {
        id: controllerClaim
        interval: 400
        onTriggered: {
            if (root.Window.activeFocusItem !== null) {
                root.holdingController = false;     // claim again, even if the overlay ended it
                root.claimController(true);
            }
        }
    }

    Component.onDestruction: root.claimController(false)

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

    Component.onCompleted: {
        rebuild.start();
        picker.open();
    }

    // Games, Watch or Apps. Watch's one app is Media Manager (Playpex TV,
    // as the console names it); players and the rest are Apps
    function categoryOf(storageId, categories) {
        if (storageId === root.playpexId) {
            return "watch";
        }
        const c = categories || [];
        return c.indexOf("Game") >= 0 ? "games" : "apps";
    }

    function entry(o, favourite) {
        const e = {
            id: o.storageId,
            name: o.storageId === root.playpexId ? i18n("Media Manager") : o.name,
            icon: o.icon,
            comment: o.storageId === root.playpexId ? i18n("Films and shows from your Playpex server") : o.comment,
            category: root.categoryOf(o.storageId, o.categories),
            running: root.taskIndex(o.storageId) >= 0,
            favourite: favourite
        };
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
        everything.sort((a, b) => a.name.localeCompare(b.name));

        const seen = {};
        const rows = { games: [], watch: [], apps: [] };
        const add = (e) => { seen[e.id] = true; rows[e.category].push(e); };
        for (let i = 0; i < favourites.count; ++i) {
            const o = favourites.objectAt(i);
            if (o && o.storageId && !seen[o.storageId] && byId[o.storageId]) {
                add(root.entry(byId[o.storageId], true));
            }
        }
        for (let i = 0; i < recent.count; ++i) {
            const o = recent.objectAt(i);
            const id = o ? o.storageId : "";
            if (!id || seen[id] || !byId[id] || Plasmoid.applicationListModel.isApplicationBlocklisted(id)) {
                continue;
            }
            add(root.entry(byId[id], false));
        }
        for (const e of everything) {
            if (!seen[e.id] && rows[e.category].length < 8) {
                add(e);
            }
        }

        // the apps with art (the games, Media Manager) lead, in art/index.js's order
        const rank = (e) => {
            const i = Art.ids.indexOf(root.bareId(e.id));
            return i < 0 ? Art.ids.length : i;
        };
        for (const key in rows) {
            rows[key].sort((a, b) => rank(a) - rank(b));   // stable: the rest keep their order
        }

        root.libraryApps = everything;
        root.rows = rows;
    }

    function launch(storageId) {
        root.claimController(false);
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
    Ps.PsHome {
        id: home
        anchors.fill: parent
        focus: true
        rows: root.rows
        library: root.libraryApps
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
        // both: the keys reach the home, the shell's handler catches Back
        // on the window (back() ignores the second call of a press)
        handleBackKeys: true

        onLaunchRequested: (id) => root.launch(id)
        onCloseRequested: (id) => root.close(id)
        onSearchRequested: Plasmoid.openSearch()
        onSettingsRequested: Plasmoid.openSettings()

        profileName: PlaypexClient.profile ? PlaypexClient.profile.name : ""
        profileAvatar: PlaypexClient.profile ? PlaypexClient.profile.avatar : ""
        onProfileRequested: picker.open()

        downloadCount: PlaypexClient.downloading.length
        downloadProgress: PlaypexClient.downloadingProgress
        onDownloadsRequested: downloads.open()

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
        onDone: home.forceActiveFocus()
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
        onDone: (profile) => home.forceActiveFocus()
        // Back is the picker's own while it shows, by its keys (the shell's
        // and the home's Back handlers stand aside: canGoBack above): it goes
        // back to the home only when a profile is already signed in
    }
}
