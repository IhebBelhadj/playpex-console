// SPDX-FileCopyrightText: 2015 Marco Martin <mart@kde.org>
// SPDX-FileCopyrightText: 2019 Aditya Mehra <aix.m@outlook.com>
// SPDX-FileCopyrightText: 2025 Devin Lin <devin@kde.org>
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as P5Support

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kquickcontrolsaddons
import org.kde.private.biglauncher
import org.kde.bigscreen.controllerhandler as ControllerHandler
import org.kde.bigscreen.shell as BigscreenShell
import org.kde.bigscreen as Bigscreen
import org.kde.plasma.private.volume as Volume
import org.kde.plasma.networkmanagement as PlasmaNM

import "launcher"
import "homeoverlay"
import "search" as Search
import "theme"
import "notify"
import org.kde.kirigami as Kirigami

ContainmentItem {
    id: root
    Layout.minimumWidth: Screen.desktopAvailableWidth
    Layout.minimumHeight: Screen.desktopAvailableHeight * 0.6

    property Item wallpaper

    // Playpex's look (theme/PlaypexTheme.qml, generated from Playpex's tokens):
    // its lengths follow this screen, its motion the system's animation speed
    Binding { target: PlaypexTheme; property: "screenWidth"; value: Math.max(root.width, 1) }
    Binding { target: PlaypexTheme; property: "reduceMotion"; value: Kirigami.Units.longDuration < 1 }

    function configureWallpaper() {
        Plasmoid.internalAction("configure").trigger();
    }

    function activateHome() {
        if (homeOverlayWindow.visible) {
            homeOverlayWindow.dismiss();
        } else {
            homeOverlayWindow.showOverlay();
        }
    }

    // Action for when Meta key is pressed
    Plasmoid.onActivated: {
        root.activateHome();
    }

    Connections {
        target: BigLauncherDbusAdapterInterface

        function onActivateWallpaperSelectorRequested() {
            root.configureWallpaper();
        }

        // Sync D-Bus configuration changes to Plasmoid.configuration
        function onUseColoredTilesChanged(coloredTiles) {
            Plasmoid.configuration.coloredTiles = coloredTiles;
        }
        function onUseWallpaperBlurChanged(wallpaperBlur) {
            Plasmoid.configuration.wallpaperBlur = wallpaperBlur;
        }
        function onShowRecentChanged(showRecent) {
            Plasmoid.configuration.showRecent = showRecent;
        }
        function onShowApplicationsChanged(showApplications) {
            Plasmoid.configuration.showApplications = showApplications;
        }
        function onShowGamesChanged(showGames) {
            Plasmoid.configuration.showGames = showGames;
        }
    }

    Connections {
        target: Shortcuts

        // the HomePage key: what a controller's Home button sends when it comes
        // in as a keyboard key (the T-TGP600 does). As on a console, it opens
        // the Home overlay (its Home card goes home), it doesn't go home itself
        function onToggleHomeScreen() {
            root.activateHome();
        }

        function onToggleSearch() {
            if (searchWindow.visible) {
                searchWindow.hideOverlay();
            } else {
                searchWindow.showOverlay();
            }
        }
    }

    Connections {
        target: Plasmoid

        function onOpenTasksRequested() {
            homeOverlayWindow.showOverlay();
            homeOverlayWindow.openTasks();
        }

        function onOpenSearchRequested() {
            searchWindow.showOverlay();
        }

        function onOpenHomeOverlayRequested() {
            homeOverlayWindow.showOverlay();
        }

        function onMinimizeAllTasksRequested() {
            tasksModel.minimizeAllTasks();
        }
    }

    // the hint bars draw the controller's buttons while one is connected
    // (theme/InputMode.qml)
    Binding {
        target: InputMode
        property: "controllerConnected"
        value: ControllerHandler.ControllerHandlerStatus.sdlControllerConnected
            || ControllerHandler.ControllerHandlerStatus.cecControllerConnected
            || !ControllerHandler.ControllerHandlerStatus.serviceAvailable
    }

    Connections {
        target: ControllerHandler.ControllerHandlerStatus

        function onHomeActionRequested() {
            root.activateHome();
        }

        function onSdlControllerAdded(name) {
            systemFeed.controllerAdded(name);
        }

        function onSdlControllerRemoved(name) {
            systemFeed.controllerRemoved(name);
        }

        function onCecControllerAdded(name) {
            systemFeed.remoteAdded(name);
        }

        function onCecControllerRemoved(name) {
            systemFeed.remoteRemoved(name);
        }

        // (who has the controller, a game or the console, is no longer
        // announced: it changed with every switch to and from a game)
    }

    // ── notifications: at the top right, over everything (notify/) ──
    SystemFeed {
        id: systemFeed
        translate: (s) => i18n(s)
    }
    NotifyWindow {
        id: notifyWindow
        soundEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)
    }
    // a notification chosen in the control center's list: what it's about
    Connections {
        target: Notify
        function onActivated(action) {
            if (action === "downloads") {
                tasksModel.minimizeAllTasks();
                homeScreen.openDownloads();
            }
        }
    }
    // apps' notifications (and the phone's, through KDE Connect)
    AppFeed {}
    DeviceFeed {
        id: deviceFeed
        translate: (s) => i18n(s)
        controlCenterOpen: homeOverlayWindow.visible
    }
    // the sound: its volume as it changes, and another output taking it (the
    // first sink, and the values it comes with, say nothing)
    readonly property var notifySink: Volume.PreferredDevice.sink
    property var notifySinkBefore: null
    onNotifySinkChanged: {
        const s = root.notifySink;
        if (s && root.notifySinkBefore && s !== root.notifySinkBefore && s.name !== "auto_null") {
            deviceFeed.outputChanged(s.description || s.name);
        }
        if (s) root.notifySinkBefore = s;
    }
    Connections {
        target: root.notifySink
        function onVolumeChanged() { deviceFeed.volumeChanged(root.notifySink.volume / Volume.PulseAudio.NormalVolume, root.notifySink.muted); }
        function onMutedChanged() { deviceFeed.volumeChanged(root.notifySink.volume / Volume.PulseAudio.NormalVolume, root.notifySink.muted); }
    }
    // the internet
    PlasmaNM.NetworkStatus {
        id: networkStatus
        onConnectivityChanged: deviceFeed.connectivityChanged(networkStatus.connectivity)
        Component.onCompleted: deviceFeed.connectivityChanged(networkStatus.connectivity)
    }
    // Playpex: while a game runs, play-game has the input handler suppress the
    // controller (only Home gets through, to open the overlay). That holds only
    // while the game's own window is active: the Home overlay, the home itself
    // (no app window active) and any other app lift it, so switching away from
    // a running game gives the controller back. Game windows belong to their
    // launcher: playpex-game-<slug> or playpex-custom-<slug>. A Wine or
    // gamescope window often carries its own app id (gow.exe, gamescope), so
    // the window's process is asked too: Plasma starts an app in a systemd
    // unit named after its launcher (app-playpex\x2dgame\x2d<slug>@….service),
    // and everything the game starts stays in it.
    //
    // This is the only place in the shell that asks for it (the home and the
    // overlay used to as well: the input handler keeps one claim per D-Bus
    // client, so one part letting go dropped the others' claim and the
    // controller stopped moving the home). It asks only when that changes.
    property string activeAppId: ""
    property int activePid: 0
    // the active window's process is in a game launcher's unit (its cgroup)
    property bool activeInGameUnit: false
    function updateActiveAppId() {
        const valid = tasksModel.activeTask.valid;
        root.activeAppId = valid ? String(tasksModel.data(tasksModel.activeTask, TaskManager.AbstractTasksModel.AppId) ?? "") : "";
        const pid = valid ? Number(tasksModel.data(tasksModel.activeTask, TaskManager.AbstractTasksModel.AppPid) || 0) : 0;
        if (pid !== root.activePid) {
            root.activePid = pid;
            root.activeInGameUnit = false;
            root.inGameUnit(pid, inGame => { if (root.activePid === pid) root.activeInGameUnit = inGame; });
        }
    }

    // whether a process is in a game launcher's unit: read once per process
    // (/proc/<pid>/cgroup), then remembered, so coming back to a game is
    // known at once
    property var unitCache: ({})
    property var unitWaiting: ({})
    // games play-game has Steam start (Steam's app id: the game's slug): their
    // processes are Steam's children, in its unit, so their SteamAppId tells
    readonly property var steamGames: ({ "444090": "paladins" })
    function inGameUnit(pid, cb) {
        root.gameSlugOf(pid, slug => cb(slug !== ""));
    }
    // the game a process runs for: its launcher unit's slug, or ""
    function gameSlugOf(pid, cb) {
        if (pid <= 0) { cb(""); return; }
        if (pid in root.unitCache) { cb(root.unitCache[pid]); return; }
        // and its SteamAppId: a game Steam starts (steamGames) is in Steam's unit
        const source = "cat /proc/" + pid + "/cgroup; tr '\\0' '\\n' </proc/" + pid + "/environ 2>/dev/null | grep -m1 '^SteamAppId=' #"
                       + Date.now() + "-" + Math.random();
        root.unitWaiting[source] = { pid: pid, cb: cb };
        cgroupTool.connectSource(source);
    }
    P5Support.DataSource {
        id: cgroupTool
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            cgroupTool.disconnectSource(source);
            const w = root.unitWaiting[source];
            delete root.unitWaiting[source];
            if (!w) return;
            const out = String(data.stdout || "");
            // app-playpex-custom-<slug>@….service (systemd escapes - as \x2d)
            const m = out.match(/app-playpex(?:\\x2d|-)(?:game|custom)(?:\\x2d|-)([^@\s/]*?)(?:@[^\s/]*)?\.(?:service|scope)/);
            const steam = m ? null : out.match(/^SteamAppId=(\d+)$/m);
            const slug = m ? m[1].replace(/\\x2d/g, "-") : (steam && root.steamGames[steam[1]]) || "";
            // a process gone answers nothing: not remembered
            if (out) root.unitCache[w.pid] = slug;
            w.cb(slug);
        }
    }
    Connections {
        target: tasksModel
        function onActiveTaskChanged() { root.updateActiveAppId(); }
        function onDataChanged() { root.updateActiveAppId(); }
        function onCountChanged() { root.updateActiveAppId(); }
    }

    // A game's window comes in front when it appears: KWin's focus stealing
    // prevention can leave the home active behind it (the home keeps the
    // keyboard, so the shell the controller, and B goes Back in the home).
    // Not while the overlay is open: the game waits for it to close.
    Instantiator {
        id: windows
        model: tasksModel
        delegate: QtObject {
            required property var model
            required property int index
            readonly property int pid: model.AppPid ?? 0
            readonly property bool minimized: model.IsMinimized ?? false
            readonly property string appId: String(model.AppId ?? "")
            onAppIdChanged: root.updatePadApp()
        }
        onObjectAdded: (index, object) => { newWindows.check(object); root.updatePadApp(); }
        onObjectRemoved: root.updatePadApp()
    }

    // Apps that read the controller themselves, like a game: VacuumTube
    // (YouTube's TV app) polls the pad through /dev/input/js*, so the input
    // handler's own keys came on top of its presses and every press counted
    // twice. The handler's automatic suppression doesn't see it (it watches
    // only the event device it reads). So while such an app has a window,
    // the controller is suppressed as play-game does for a game, and the
    // focus logic below gives it back to the shell when the app isn't active.
    function isPadApp(appId) { return /vacuumtube/i.test(appId); }
    property bool padAppRunning: false
    // the suppression is ours to lift (not play-game's, nor the overlay's toggle)
    property bool padSuppressed: false
    function updatePadApp() {
        let running = false;
        for (let i = 0; i < windows.count; i++) {
            const o = windows.objectAt(i);
            if (o && root.isPadApp(o.appId)) { running = true; break; }
        }
        root.padAppRunning = running;
    }
    onPadAppRunningChanged: applyPadSuppression()
    function applyPadSuppression() {
        const status = ControllerHandler.ControllerHandlerStatus;
        if (root.padAppRunning) {
            if (!status.inputSuppressed) {
                root.padSuppressed = true;
                status.inputSuppressed = true;
            }
        } else if (root.padSuppressed) {
            root.padSuppressed = false;
            // a game still running keeps its suppression
            playGameCheck.connectSource("pgrep -x play-game #" + Date.now());
        }
    }
    P5Support.DataSource {
        id: playGameCheck
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            playGameCheck.disconnectSource(source);
            if (!root.padAppRunning && String(data.stdout || "").trim() === "")
                ControllerHandler.ControllerHandlerStatus.inputSuppressed = false;
        }
    }
    Timer {
        id: newWindows
        // the window maps, then it's asked about
        interval: 700
        property var waiting: []
        function check(object) {
            waiting.push(object);
            restart();
        }
        onTriggered: {
            const list = waiting;
            waiting = [];
            list.forEach(o => {
                if (!o || o.pid <= 0) return;
                root.inGameUnit(o.pid, inGame => {
                    // (the window may have gone meanwhile)
                    if (!inGame || !o || o.minimized || homeOverlayWindow.visible || root.activePid === o.pid) return;
                    tasksModel.requestActivate(tasksModel.makeModelIndex(o.index));
                });
            });
        }
    }
    readonly property bool gameHasFocus: /^playpex-(game|custom)-/.test(root.activeAppId) || root.activeInGameUnit
                                         || root.isPadApp(root.activeAppId)
    readonly property bool shellHasFocus: homeOverlayWindow.visible || homeScreen.hasFocus || !root.gameHasFocus
    onShellHasFocusChanged: applyControllerFocus()
    property bool ignoringSuppression: false
    function applyControllerFocus(again) {
        const want = root.shellHasFocus;
        if (want === root.ignoringSuppression && !again) {
            return;
        }
        if (again && root.ignoringSuppression && want) {
            // the input handler restarted: our claim went with it
            ControllerHandler.ControllerHandlerStatus.beginIgnoreSuppression();
            return;
        }
        root.ignoringSuppression = want;
        if (want) {
            ControllerHandler.ControllerHandlerStatus.beginIgnoreSuppression();
        } else {
            ControllerHandler.ControllerHandlerStatus.endIgnoreSuppression();
        }
    }
    Connections {
        target: ControllerHandler.ControllerHandlerStatus
        function onServiceAvailableChanged() {
            root.applyControllerFocus(true);
            // a restarted handler forgot the suppression
            if (root.padSuppressed && ControllerHandler.ControllerHandlerStatus.serviceAvailable) { root.padSuppressed = false; root.applyPadSuppression(); }
        }
    }

    // Back never opens the Home overlay (Bigscreen's default): the overlay is
    // the Home button's alone, not a place Back leads to. With nothing left
    // to step back from, B does nothing on the home.
    Bigscreen.BackHandler.enabled: false

    Containment.onAppletAdded: (applet, x, y) => {
        addApplet(applet, x, y);
    }

    PowerManagementItem {
        id: pmInhibitItem
        inhibit: BigscreenShell.Settings.pmInhibitionEnabled
    }

    Component.onCompleted: {
        Notify.groupTitle = (group, count) => i18np("%1 download finished", "%1 downloads finished", count);
        root.updateActiveAppId();
        root.ignoringSuppression = !root.shellHasFocus;     // so the first apply asks
        root.applyControllerFocus();
        for (var i in Plasmoid.applets) {
            root.addApplet(Plasmoid.applets[i], -1, -1)
        }
    }

    function addApplet(applet, x, y) {
        print("Applet added: " + applet + " " + applet.title)
        var container = appletContainerComponent.createObject(appletsLayout)

        const appletItem = root.itemFor(applet);
        appletItem.parent = container;
        container.applet = appletItem;
        appletItem.anchors.fill = container;
        appletItem.visible = true;
        appletItem.expanded = false;
    }

    Component {
        id: appletContainerComponent
        Item {
            property Item applet
            visible: applet && applet.status !== PlasmaCore.Types.HiddenStatus && applet.status !== PlasmaCore.Types.PassiveStatus
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
        }
    }

    TaskManager.TasksModel {
        id: tasksModel
        filterByVirtualDesktop: false
        filterByActivity: false
        filterNotMaximized: false
        filterByScreen: false
        filterHidden: true
        groupMode: TaskManager.TasksModel.GroupDisabled

        function minimizeAllTasks() {
            for (var i = 0; i < tasksModel.count; i++) {
                const idx = tasksModel.makeModelIndex(i);
                tasksModel.requestToggleMinimized(idx);
            }
        }
    }

    // Shell windows
    StartupFeedbackWindow {
        id: feedbackWindow
    }

    Search.SearchWindow {
        id: searchWindow
    }

    FavoritesManager {
        id: favsManagerWindowView
    }

    HomeOverlayWindow {
        id: homeOverlayWindow
        entries: (homeScreen.rows.games || []).concat(homeScreen.rows.apps || [])
        slugOf: root.gameSlugOf
        brightness: homeScreen.brightness
        onBrightnessChangeRequested: (v) => homeScreen.setBrightness(v)
        onScreenshotTaken: systemFeed.screenshotTaken()

        onMinimizeAllTasksRequested: tasksModel.minimizeAllTasks()
        onSearchRequested: Plasmoid.openSearch()
        onSettingsRequested: Plasmoid.openSettings()
        // Switch profile: back to the home, "Choose a profile" over it
        onSwitchProfileRequested: {
            tasksModel.minimizeAllTasks();
            homeScreen.openProfiles();
        }
        // the Downloads card: back to the home, Downloads over it
        onDownloadsRequested: {
            tasksModel.minimizeAllTasks();
            homeScreen.openDownloads();
        }
    }

    // Homescreen background - only loaded when wallpaperBlur setting is enabled
    Loader {
        id: wallpaperBlurLoader
        anchors.fill: parent
        active: Plasmoid.configuration.wallpaperBlur

        sourceComponent: Item {
            id: wallpaperBlur
            anchors.fill: parent

            readonly property real downscale: 4

            // Only take samples from wallpaper when we need the blur for performance
            ShaderEffectSource {
                id: controlledWallpaperSource
                width: blur.width
                height: blur.height
                textureSize: Qt.size(width, height)

                sourceItem: Plasmoid.wallpaperGraphicsObject
                live: homeScreen.blurBackground
                hideSource: false
                visible: false
            }

            // Wallpaper blur
            // We attempted to use MultiEffect in the past, but it had very poor performance
            FastBlur {
                id: blur
                radius: 50 / wallpaperBlur.downscale
                cached: true
                source: controlledWallpaperSource
                width: Math.ceil(parent.width / wallpaperBlur.downscale)
                height: Math.ceil(parent.height / wallpaperBlur.downscale)
                transformOrigin: Item.TopLeft
                scale: wallpaperBlur.downscale
                visible: true // Don't load and unload, which is laggy
                opacity: homeScreen.blurBackground ? 1 : 0

                Behavior on opacity { NumberAnimation { duration: 500 } }
            }
        }
    }

    // Background darken scrim
    Rectangle {
        anchors.fill: parent
        opacity: homeScreen.darkenBackground ? 1 : 0.75
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic; } }

        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.45) }
            GradientStop { position: 0.4; color: Qt.rgba(0, 0, 0, 0.55) }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.85) }
        }
    }

    // The homescreen's contents
    HomeScreen {
        id: homeScreen
        anchors.fill: parent
    }
}
