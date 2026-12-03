// SPDX-FileCopyrightText: 2026 Devin Lin <devin@kde.org>
// SPDX-License-Identifier: GPL-2.0-or-later
//
// Playpex: what the Super / Home button opens, over anything running. The
// window is KDE's (a full-screen, see-through layer over everything); what it
// shows is ps/PsControlCenter.qml, a console-style quick menu along the
// bottom, the game still in view: Home and the running apps as cards, then
// the quick controls. KDE's sidebar
// (HomeOverlaySidebar, MainColumn, TasksView) is no longer used.

import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager
import org.kde.bigscreen as Bigscreen
import org.kde.bigscreen.shell as BigscreenShell
import org.kde.bigscreen.controllerhandler as ControllerHandler
import org.kde.plasma.workspace.keyboardlayout as Keyboards
import org.kde.private.biglauncher
import org.kde.layershell as LayerShell
import org.kde.plasma.private.volume as Volume

import "../ps" as Ps
import "../playpex"
import "../notify"
import "cards.js" as Cards

Window {
    id: window

    LayerShell.Window.scope: "overlay"
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight | LayerShell.Window.AnchorBottom
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.exclusionZone: -1

    signal minimizeAllTasksRequested()
    // the screen's brightness (the home's), 0..1, -1 when there is none
    property real brightness: -1
    signal brightnessChangeRequested(real value)
    signal searchRequested()
    signal settingsRequested()
    signal switchProfileRequested()
    signal downloadsRequested()

    property bool _pendingScreenshot: false
    signal screenshotTaken()

    flags: Qt.FramelessWindowHint
    color: "transparent"

    function openTasks() {
        // the running apps are the control center's cards
        showOverlay();
    }

    // The window in front when the overlay opened (its process id), and the
    // one to put in front once it has gone. KWin doesn't always give the
    // keyboard back to the game when the overlay closes: the home behind it
    // can keep it, and with it the controller (main.qml gives the controller
    // to whatever window is active). So the overlay hands it back itself,
    // after it has gone (before, KWin would give it to the overlay again).
    property int returnPid: 0
    property int activateOnClose: 0

    function showOverlay() {
        Bigscreen.NavigationRumble.playConfirmRumble();
        window.returnPid = tasksModel.activeTask.valid
            ? Number(tasksModel.data(tasksModel.activeTask, TaskManager.AbstractTasksModel.AppPid) || 0) : 0;
        window.activateOnClose = 0;
        window.showFullScreen();
    }

    function hideOverlay() {
        Bigscreen.NavigationRumble.playCancelRumble();
        center.close();
        closeTimer.restart();
    }

    // closed by B, Home or the like: back to the window it opened over
    function dismiss() {
        window.activateOnClose = window.returnPid;
        window.hideOverlay();
    }

    function activatePid(pid) {
        for (let i = 0; i < tasks.count; ++i) {
            const t = tasks.objectAt(i);
            if (t && t.pid === pid) {
                tasksModel.requestActivate(tasksModel.makeModelIndex(i));
                return;
            }
        }
    }

    // the panel slides away, then the window goes, then the window to go
    // back to comes in front
    Timer {
        id: closeTimer
        interval: 300
        onTriggered: {
            window.close();
            if (window.activateOnClose > 0) {
                const pid = window.activateOnClose;
                window.activateOnClose = 0;
                window.activatePid(pid);
            }
        }
    }

    onVisibleChanged: {
        // (the controller works here even while a game holds it: main.qml
        // lifts the suppression while the overlay or the home has the focus)
        if (visible) {
            window.updateCards();
            center.open();
        } else {
            if (_pendingScreenshot) {
                _pendingScreenshot = false;
                screenshotTimer.start();
            }
        }
    }

    onActiveChanged: {
        if (!active && visible) {
            window.hideOverlay();
        }
    }

    // B steps back inside the menu first (options, tray, controls: back to
    // the cards; adjusting: done); only from the cards does it close
    Bigscreen.BackHandler.onActivated: {
        if (!center.back()) window.dismiss();
    }

    Connections {
        target: Shortcuts
        function onToggleHomeOverlay() {
            if (window.visible) {
                window.dismiss();
            } else {
                window.showOverlay();
            }
        }
    }

    Timer {
        id: screenshotTimer
        interval: 500
        onTriggered: {
            Bigscreen.Global.takeScreenshot();
            shotSaid.restart();
        }
    }

    // said once the picture is surely taken, so the card isn't in it
    Timer {
        id: shotSaid
        interval: 1200
        onTriggered: window.screenshotTaken()
    }

    // ── the running apps ──
    TaskManager.TasksModel {
        id: tasksModel
        filterByVirtualDesktop: false
        filterByActivity: false
        filterNotMaximized: false
        filterByScreen: false
        // minimised apps are "hidden" too: listed (the keyboard is left out by
        // Cards.skip)
        filterHidden: false
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    Instantiator {
        id: tasks
        model: tasksModel
        delegate: QtObject {
            required property var model
            required property int index
            readonly property string appId: model.AppId ?? ""
            readonly property int pid: model.AppPid ?? 0
            readonly property string name: model.AppName ?? model.display ?? ""
            readonly property var icon: model.decoration
        }
        onObjectAdded: window.updateCards()
        onObjectRemoved: window.updateCards()
    }

    property var cards: []
    // the home's games and apps, and the game a process runs for
    // (main.qml's gameSlugOf): a card shows what the home shows
    property var entries: []
    property var slugOf: null
    property var slugs: ({})
    onEntriesChanged: updateCards()

    function updateCards() {
        // Home: a plain house, not any app's logo
        const list = [{
            key: "home",
            name: i18n("Home"),
            icon: "go-home-symbolic",
            running: false
        }];
        for (let i = 0; i < tasks.count; ++i) {
            const t = tasks.objectAt(i);
            if (!t || Cards.skip(t)) {
                continue;
            }
            if (t.pid > 0 && !(t.pid in window.slugs) && window.slugOf) {
                const pid = t.pid;
                window.slugOf(pid, slug => {
                    window.slugs[pid] = slug;
                    if (slug) window.updateCards();
                });
            }
            const card = Cards.cardFor({ appId: t.appId, name: t.name, pid: t.pid }, window.entries, window.slugs[t.pid] || "");
            list.push({ key: "task:" + i, name: card.name, icon: "", running: true,
                        poster: card.poster, glyph: card.glyph });
        }
        window.cards = list;
    }

    // ── the quick controls ──
    readonly property bool controllerShown: ControllerHandler.ControllerHandlerStatus.sdlControllerConnected
        && ControllerHandler.ControllerHandlerStatus.enabled
        && ControllerHandler.ControllerHandlerStatus.gameControllerEnabled
    readonly property bool keyboardOn: Keyboards.KWinVirtualKeyboard.mode === Keyboards.KWinVirtualKeyboard.AnyInput

    readonly property var controls: [
        // the profile on the console: Switch profile (Playpex's profiles)
        { key: "profile", name: PlaypexClient.profile ? i18n("%1 · Switch profile", PlaypexClient.profile.name) : i18n("Choose a profile"),
          avatar: PlaypexClient.profile ? PlaypexClient.profile.avatar : "", icon: "system-switch-user-symbolic" },
        // the recent notifications (notify/), with how many are unread
        { key: "notifications", name: i18n("Notifications"), icon: "notifications-symbolic" },
        { key: "search", name: i18n("Search"), icon: "system-search-symbolic" },
        { key: "controller", name: i18n("Controller"), icon: "input-gamepad-symbolic",
          on: !ControllerHandler.ControllerHandlerStatus.inputManuallySuppressed, hidden: !window.controllerShown },
        { key: "keyboard", name: i18n("Keyboard"), icon: "input-keyboard-virtual-symbolic",
          on: window.keyboardOn, hidden: !Keyboards.KWinVirtualKeyboard.available },
        { key: "sound", name: i18n("Audio output"), icon: "audio-speakers-symbolic" },
        { key: "wifi", name: i18n("Wi-Fi"), icon: "network-wireless-symbolic" },
        { key: "edit", name: i18n("Edit home"), icon: "bookmarks-symbolic" },
        { key: "settings", name: i18n("Settings"), icon: "settings-configure-symbolic" },
        { key: "screenshot", name: i18n("Screenshot"), icon: "view-fullscreen-symbolic" },
        { key: "power", name: Bigscreen.Global.launchReason === "swap" ? i18n("Leave") : i18n("Power"),
          icon: Bigscreen.Global.launchReason === "swap" ? "window-close-symbolic" : "system-shutdown-symbolic" }
    ]

    function control(key) {
        switch (key) {
        case "profile":
            window.hideOverlay();
            window.switchProfileRequested();
            break;
        case "search":
            window.searchRequested();
            window.hideOverlay();
            break;
        case "controller":
            // KDE's "Key capture": off leaves the controller to the app only
            ControllerHandler.ControllerHandlerStatus.inputSuppressed = !ControllerHandler.ControllerHandlerStatus.inputManuallySuppressed;
            break;
        case "keyboard":
            Keyboards.KWinVirtualKeyboard.mode = window.keyboardOn
                ? Keyboards.KWinVirtualKeyboard.Never : Keyboards.KWinVirtualKeyboard.AnyInput;
            break;
        case "sound":
            Plasmoid.openSettings("kcm_mediacenter_audiodevice");
            window.hideOverlay();
            break;
        case "wifi":
            Plasmoid.openSettings("kcm_mediacenter_wifi");
            window.hideOverlay();
            break;
        case "edit":
            // KDE's favourites editor (main.qml's favsManagerWindowView): pin, unpin, reorder
            window.hideOverlay();
            if (typeof favsManagerWindowView !== "undefined") {
                favsManagerWindowView.showOverlay();
            }
            break;
        case "settings":
            window.settingsRequested();
            window.hideOverlay();
            break;
        case "screenshot":
            window._pendingScreenshot = true;
            window.dismiss();
            break;
        case "power":
            window.hideOverlay();
            if (Bigscreen.Global.launchReason === "swap") {
                Bigscreen.Global.swapSession();
            } else {
                Bigscreen.Global.promptLogoutGreeter("promptAll");
            }
            break;
        }
    }

    // ── the tray's sound card: the default output ──
    readonly property var sink: Volume.PreferredDevice.sink
    readonly property bool hasOutput: !!sink && sink.name !== "auto_null"

    function setVolume(v) {
        if (!window.hasOutput) {
            return;
        }
        if (v > 0 && sink.muted) {
            sink.muted = false;
        }
        sink.volume = Math.round(v * Volume.PulseAudio.NormalVolume);
    }

    function card(key) {
        if (key === "home") {
            window.minimizeAllTasksRequested();
            window.hideOverlay();
            return;
        }
        // the app chosen comes in front once the overlay has gone
        const t = tasks.objectAt(parseInt(key.slice(5)));
        window.activateOnClose = t ? t.pid : 0;
        if (!t || t.pid <= 0) tasksModel.requestActivate(tasksModel.makeModelIndex(parseInt(key.slice(5))));
        window.hideOverlay();
    }

    Ps.PsControlCenter {
        id: center
        anchors.fill: parent
        focus: true
        cards: window.cards
        controls: window.controls
        soundsEnabled: BigscreenShell.Settings.navigationSoundEnabled
        translate: (s) => i18n(s)

        onCardActivated: (key) => window.card(key)
        onCardCloseRequested: (key) => {
            tasksModel.requestClose(tasksModel.makeModelIndex(parseInt(key.slice(5))));
        }
        volume: window.hasOutput ? window.sink.volume / Volume.PulseAudio.NormalVolume : -1
        muted: window.hasOutput && window.sink.muted
        onVolumeRequested: (v) => window.setVolume(v)
        brightness: window.brightness
        onBrightnessRequested: (v) => window.brightnessChangeRequested(v)
        onControlActivated: (key) => window.control(key)

        // the recent notifications: read once they're opened; one chosen does
        // what it's about (main.qml: a download's opens Downloads)
        notifications: Notify.history
        unread: Notify.unread
        onNotificationsOpened: Notify.markAllRead()
        onNotificationsCleared: Notify.clear()
        onNotificationActivated: (n) => {
            window.hideOverlay();
            Notify.activate(n);
        }

        // the Downloads card: the first one running, and how far they all are
        readonly property var firstDownload: PlaypexClient.downloading.find(d => d.state === "downloading")
            || PlaypexClient.downloading[0] || null
        downloadCount: PlaypexClient.downloading.length
        downloadProgress: PlaypexClient.downloadingProgress
        downloadTitle: PlaypexClient.downloadTitle(firstDownload)
        downloadStatus: {
            const n = PlaypexClient.downloading.length;
            const speed = PlaypexClient.downloadSpeed;
            const parts = [];
            if (n > 1) parts.push(i18n("and %1 more", n - 1));
            if (speed > 0) parts.push((speed >= 1048576 ? (speed / 1048576).toFixed(1) + " MB/s" : Math.round(speed / 1024) + " KB/s"));
            return parts.join("  ·  ");
        }
        onDownloadsRequested: {
            window.hideOverlay();
            window.downloadsRequested();
        }
        onCloseRequested: window.dismiss()
    }
}
