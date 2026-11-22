// Downloads: the console's torrent client, an app of Apps (as Media Manager),
// for the Playpex server's torrents. The dashboard's Downloads page
// (apps/dashboard/src/pages/downloads.tsx) at ten feet:
//
//   left, the filters (All, Downloading, Seeding, Completed, Paused, In line,
//   Errors, with their counts), Add a link, Pause all / Resume all
//   the list: each download's name, state, sizes, speeds, time left, peers,
//   and its progress; X (Space on a keyboard) opens its options (pause or
//   resume, force, the queue, check, announce, remove), A its details
//   the details, over the list: the numbers, then Files (A: download it or
//   skip it), Peers and Trackers (LB / RB, Tab on a keyboard, switch)
//
// Live through PlaypexClient (the server's download.* events, a poll while
// it shows). Peers, trackers and some actions are the admin's: the console
// is one when the dashboard's "Settings on Playpex Console" is on.
//
//   open()     shows it          done()     Back: it closed

import QtQuick
import "../theme"
import "../playpex"
import "../profiles" as Profiles
import "../ps" as Ps

FocusScope {
    id: root

    property bool soundsEnabled: true
    property bool active: false
    property var translate: function (s) { return s; }

    signal done()

    readonly property real u: height / 1080
    readonly property real side: 120 * u

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    function t(s) { return root.translate(s); }

    function open() {
        root.active = true;
        root.zone = rowsModel.length > 0 ? 1 : 0;
        root.detail = null;
        PlaypexClient.downloadsWatched = true;
        PlaypexClient.refreshDownloads().catch(() => {});
        main.forceActiveFocus();
    }
    function close() {
        root.active = false;
        root.detail = null;
        PlaypexClient.downloadsWatched = false;
        root.done();
    }

    // ── what shows: the filter, the list ──
    readonly property var filters: [
        { key: "all", label: "All", states: null },
        { key: "downloading", label: "Downloading", states: ["downloading", "checking"] },
        { key: "seeding", label: "Seeding", states: ["seeding"] },
        { key: "completed", label: "Completed", states: ["completed"] },
        { key: "paused", label: "Paused", states: ["paused"] },
        { key: "queued", label: "In line", states: ["queued"] },
        { key: "error", label: "Errors", states: ["error"] }
    ]
    property int filterIndex: 0
    function inFilter(d, f) {
        return !f.states || f.states.indexOf(d.state) >= 0;
    }
    function countOf(f) {
        return PlaypexClient.downloads.filter(d => inFilter(d, f)).length;
    }
    // running first, then in line by position, then the rest by when added
    readonly property var rowsModel: {
        const f = filters[filterIndex];
        const order = { downloading: 0, checking: 0, queued: 1, paused: 2, error: 2, seeding: 3, completed: 4 };
        return PlaypexClient.downloads.filter(d => inFilter(d, f)).sort((a, b) =>
            (order[a.state] - order[b.state])
            || (a.state === "queued" ? (a.queuePosition || 0) - (b.queuePosition || 0) : 0)
            || (b.addedAt || "").localeCompare(a.addedAt || ""));
    }
    property int rowIndex: 0
    // the focus keeps its download when the list moves
    property string focusedHash: ""
    readonly property var current: rowsModel[Math.min(rowIndex, rowsModel.length - 1)] || null
    onCurrentChanged: if (current) focusedHash = current.infoHash
    onRowsModelChanged: {
        const i = rowsModel.findIndex(d => d.infoHash === focusedHash);
        rowIndex = i >= 0 ? i : Math.min(rowIndex, Math.max(0, rowsModel.length - 1));
    }

    readonly property real totalDown: PlaypexClient.downloads.reduce((s, d) => s + (d.downloadSpeed || 0), 0)
    readonly property real totalUp: PlaypexClient.downloads.reduce((s, d) => s + (d.uploadSpeed || 0), 0)
    readonly property bool anyRunning: PlaypexClient.downloads.some(d => canPause(d))

    // ── the words for numbers ──
    function bytes(n) {
        if (n == null) return "";
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (n >= 1024 && i < units.length - 1) { n /= 1024; i++; }
        return (n >= 100 || i === 0 ? Math.round(n) : n.toFixed(1)) + " " + units[i];
    }
    function speed(n) { return n > 0 ? bytes(n) + "/s" : "0 B/s"; }
    function timeLeft(s) {
        if (s == null || s < 0) return "";
        if (s < 60) return t("under a minute left");
        const m = Math.round(s / 60);
        if (m < 60) return m + " min " + t("left");
        const h = Math.floor(m / 60);
        return h >= 48 ? Math.round(h / 24) + " " + t("days left") : h + " h " + (m % 60) + " min " + t("left");
    }
    function stateLabel(d) {
        switch (d.state) {
        case "downloading": return d.forced ? t("Downloading, forced") : t("Downloading");
        case "checking": return t("Checking the files");
        case "queued": return d.queuePosition ? t("In line, number") + " " + d.queuePosition : t("In line");
        case "paused": return t("Paused");
        case "error": return t("Stopped by an error");
        case "seeding": return t("Seeding");
        case "completed": return t("Completed");
        }
        return d.state;
    }
    function line(d) {
        const parts = [stateLabel(d)];
        if (d.sizeBytes) {
            parts.push(d.progress >= 1 ? bytes(d.sizeBytes) : bytes(Math.min(d.doneBytes, d.sizeBytes)) + " " + t("of") + " " + bytes(d.sizeBytes));
        }
        if (d.state === "downloading") {
            parts.push("↓ " + speed(d.downloadSpeed));
            if (d.eta != null) parts.push(timeLeft(d.eta));
        }
        if (d.state === "downloading" || d.state === "seeding") {
            if (d.uploadSpeed > 0) parts.push("↑ " + speed(d.uploadSpeed));
            parts.push((d.seeds || 0) + " " + t("seeds") + ", " + (d.peers || 0) + " " + t("peers"));
        }
        if (d.state === "error" && d.error) parts.push(d.error);
        return parts.join("   ");
    }
    function progressOf(d) {
        return !d ? 0 : d.state === "checking" && d.checking != null ? d.checking : Math.max(0, Math.min(1, d.progress || 0));
    }
    function canPause(d) { return !!d && (d.state === "downloading" || d.state === "checking" || d.state === "queued" || d.state === "seeding"); }
    function canStart(d) { return !!d && (d.state === "paused" || d.state === "error" || (d.state === "completed" && d.progress < 1)); }

    // ── actions ──
    function report(p) {
        p.catch(e => root.notice(e && e.status === 401
            ? t("Turn on Settings on Playpex Console in the dashboard to do this here")
            : t("The server didn't do it") + (e && e.body && e.body.message ? ": " + e.body.message : "")));
    }
    property string noticeText: ""
    function notice(text) {
        root.noticeText = text;
        noticeTimer.restart();
    }
    Timer { id: noticeTimer; interval: 4500; onTriggered: root.noticeText = "" }

    function optionsFor(d) {
        if (!d) return [];
        const o = [];
        if (canPause(d)) o.push({ key: "pause", label: t("Pause"), icon: "pause" });
        if (canStart(d)) o.push({ key: "start", label: t("Resume"), icon: "play" });
        if (d.forced) o.push({ key: "unforce", label: t("Stop forcing"), icon: "play" });
        else if (!(d.state === "completed" && d.progress >= 1)) o.push({ key: "force", label: t("Force start"), icon: "play" });
        if (d.state === "queued" && d.queuePosition > 1) {
            o.push({ key: "front", label: t("Move to the front"), icon: "up" });
            o.push({ key: "up", label: t("Move up"), icon: "up" });
        }
        if (d.state === "queued") o.push({ key: "down", label: t("Move down"), icon: "up" });
        if (!root.detail) o.push({ key: "details", label: t("Details"), icon: "file" });
        if (d.state !== "paused" && d.state !== "error") {
            o.push({ key: "recheck", label: t("Check the files again"), icon: "restart" });
            o.push({ key: "reannounce", label: t("Ask the trackers again"), icon: "magnet" });
        }
        o.push({ key: "remove", label: t("Remove, keep the files"), icon: "trash" });
        o.push({ key: "delete", label: t("Remove and delete the files"), icon: "trash" });
        return o;
    }
    function act(key, d) {
        if (!d) return;
        const h = d.infoHash;
        switch (key) {
        case "pause": report(PlaypexClient.pauseDownload(h)); break;
        case "start": report(PlaypexClient.startDownload(h)); break;
        case "force": report(PlaypexClient.changeDownload(h, { force: true })); break;
        case "unforce": report(PlaypexClient.changeDownload(h, { force: false })); break;
        case "front": report(PlaypexClient.changeDownload(h, { queuePosition: 1 })); break;
        case "up": report(PlaypexClient.changeDownload(h, { queuePosition: d.queuePosition - 1 })); break;
        case "down": report(PlaypexClient.changeDownload(h, { queuePosition: d.queuePosition + 1 })); break;
        case "recheck": report(PlaypexClient.recheckDownload(h)); break;
        case "reannounce": report(PlaypexClient.reannounceDownload(h)); root.notice(t("Asked the trackers again")); break;
        case "details": openDetail(d); break;
        case "remove":
        case "delete":
            report(PlaypexClient.removeDownload(h, key === "delete"));
            if (root.detail && root.detail.infoHash === h) closeDetail();
            break;
        }
    }
    function allRun(on) {
        for (const d of PlaypexClient.downloads) {
            if (on && canStart(d)) report(PlaypexClient.startDownload(d.infoHash));
            if (!on && canPause(d)) report(PlaypexClient.pauseDownload(d.infoHash));
        }
    }

    // a link: from the clipboard, or typed (a 40-character info hash types well)
    function addLink(link) {
        link = (link || "").trim();
        if (!/^magnet:|^[0-9a-fA-F]{40}$|^[A-Za-z2-7]{32}$|^https?:\/\//.test(link)) {
            root.notice(t("That isn't a magnet link, an info hash or a .torrent address"));
            return;
        }
        PlaypexClient.addDownload(link).then(d => {
            if (d && d.infoHash) PlaypexClient.merge(d);
            root.notice(t("Added"));
            root.filterIndex = 0;
            root.focusedHash = d && d.infoHash ? d.infoHash : root.focusedHash;
        }).catch(e => root.notice(t("The server couldn't add it") + (e && e.body && e.body.message ? ": " + e.body.message : "")));
    }
    TextEdit { id: clipboard; visible: false }
    function pasteLink() {
        clipboard.text = "";
        clipboard.paste();
        if (!clipboard.text) root.notice(t("The clipboard is empty: copy a magnet link first"));
        else addLink(clipboard.text);
    }

    // ── the focus: the filters (0), the list (1), the details (2) ──
    property int zone: 0
    // the filter rail: the filters, then Add a link and Pause all
    readonly property int railCount: filters.length + 2
    property int railIndex: 0

    function railActivate() {
        if (railIndex < filters.length) {
            sounds.play(sounds.select);
            filterIndex = railIndex;
            if (rowsModel.length > 0) zone = 1;
        } else if (railIndex === filters.length) {
            menu.purpose = "add";
            menu.open(railItems.itemAt(railIndex), [
                { key: "paste", label: t("Paste a magnet link"), icon: "magnet" },
                { key: "type", label: t("Type an info hash"), icon: "edit" }
            ]);
        } else {
            sounds.play(sounds.select);
            allRun(!anyRunning);
        }
    }

    // the details of one download
    property var detail: null
    property int tab: 0          // General, Files, Peers, Trackers
    readonly property var tabs: [t("General"), t("Files"), t("Peers"), t("Trackers")]
    property var files: null
    property var peers: null
    property var trackers: null
    property string tabNote: ""
    property int itemIndex: 0
    readonly property var live: detail ? PlaypexClient.downloads.find(d => d.infoHash === detail.infoHash) || detail : null

    function openDetail(d) {
        sounds.play(sounds.select);
        root.files = root.peers = root.trackers = null;
        root.detail = d;
        root.tab = 0;
        root.itemIndex = 0;
        root.zone = 2;
        loadTab();
    }
    function closeDetail() {
        root.detail = null;
        root.zone = 1;
    }
    function loadTab() {
        if (!detail) return;
        const h = detail.infoHash;
        root.tabNote = "";
        const denied = e => e && e.status === 401
            ? t("Turn on Settings on Playpex Console in the dashboard to see this")
            : e && e.status === 501 ? t("The server's torrent engine doesn't tell this") : t("The server didn't answer");
        const mine = () => root.detail && root.detail.infoHash === h;
        if (tab === 1) PlaypexClient.downloadDetail(h).then(x => { if (mine()) root.files = x.files; }).catch(e => root.tabNote = denied(e));
        if (tab === 2) PlaypexClient.downloadPeers(h).then(x => { if (mine()) root.peers = x.peers; }).catch(e => root.tabNote = denied(e));
        if (tab === 3) PlaypexClient.downloadTrackers(h).then(x => { if (mine()) root.trackers = x.trackers; }).catch(e => root.tabNote = denied(e));
    }
    // the open tab follows the download while it shows
    Timer {
        interval: 3000
        repeat: true
        running: root.active && root.detail !== null && root.tab >= 2
        onTriggered: root.loadTab()
    }
    readonly property var tabItems: tab === 1 ? (files || []) : tab === 2 ? (peers || []) : tab === 3 ? (trackers || []) : []
    onTabItemsChanged: itemIndex = Math.min(itemIndex, Math.max(0, tabItems.length - 1))
    function toggleFile(f) {
        if (!files) return;
        const paths = files.filter(x => x === f ? !x.selected : x.selected).map(x => x.path);
        if (paths.length === 0) {
            root.notice(t("A download needs one file at least"));
            return;
        }
        const h = detail.infoHash;
        const before = files;
        root.files = files.map(x => x === f ? Object.assign({}, x, { selected: !x.selected }) : x);
        PlaypexClient.setDownloadFiles(h, paths.length === files.length ? null : paths)
            .catch(e => { root.files = before; root.report(Promise.reject(e)); });
    }

    // what the buttons do now (HomeScreen's HintBar)
    readonly property var hints: menu.shown ? menu.hints
        : keyboard.visible ? []
        : zone === 0 ? [
            { button: "A", label: railIndex < filters.length ? t("Show") : railIndex === filters.length ? t("Add a link") : anyRunning ? t("Pause all") : t("Resume all") },
            { button: "B", label: t("Back") }
        ] : zone === 1 ? [
            { button: "A", label: current ? t("Details") : "" },
            { button: "X", label: current ? t("Options") : "" },
            { button: "B", label: t("Back") }
        ] : [
            { button: "A", label: tab === 1 && tabItems.length ? (tabItems[itemIndex] && tabItems[itemIndex].selected ? t("Skip this file") : t("Download this file")) : "" },
            { button: "X", label: t("Options") },
            { button: "LB RB", label: t("Switch tab") },
            { button: "B", label: t("Back") }
        ]

    property double lastBack: 0
    function back() {
        const now = Date.now();
        if (now - lastBack < 300) return true;
        lastBack = now;
        sounds.play(sounds.back);
        if (zone === 2) closeDetail();
        else if (zone === 1) zone = 0;
        else close();
        return true;
    }

    FocusScope {
        id: main
        anchors.fill: parent
        focus: true

        Keys.onPressed: (event) => {
            const k = event.key;
            if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace || k === Qt.Key_Cancel) {
                root.back();
                event.accepted = true;
            } else if (InputMode.isX(k)) {
                const d = root.zone === 2 ? root.live : root.zone === 1 ? root.current : null;
                if (d) {
                    menu.purpose = "options";
                    menu.target = d;
                    menu.open(root.zone === 2 ? detailTitle : (list.currentItem || list), root.optionsFor(d));
                }
                event.accepted = true;
            } else if (root.zone === 2 && (k === Qt.Key_Tab || k === Qt.Key_Backtab)) {
                const next = root.tab + (k === Qt.Key_Tab ? 1 : -1);
                if (next >= 0 && next < root.tabs.length) {
                    sounds.play(sounds.move);
                    root.tab = next;
                    root.itemIndex = 0;
                    root.loadTab();
                } else {
                    sounds.play(sounds.edge);
                }
                event.accepted = true;
            }
        }
        Keys.onLeftPressed: {
            if (root.zone === 1) { sounds.play(sounds.row); root.zone = 0; root.railIndex = root.filterIndex; }
            else sounds.play(sounds.edge);
        }
        Keys.onRightPressed: {
            if (root.zone === 0 && root.rowsModel.length > 0) { sounds.play(sounds.row); root.zone = 1; }
            else sounds.play(sounds.edge);
        }
        Keys.onUpPressed: step(-1)
        Keys.onDownPressed: step(1)
        function step(d) {
            if (root.zone === 0) {
                const i = root.railIndex + d;
                if (i < 0 || i >= root.railCount) { sounds.play(sounds.edge); return; }
                sounds.play(sounds.move);
                root.railIndex = i;
                if (i < root.filters.length) root.filterIndex = i;
            } else if (root.zone === 1) {
                const i = root.rowIndex + d;
                if (i < 0 || i >= root.rowsModel.length) { sounds.play(sounds.edge); return; }
                sounds.play(sounds.move);
                root.rowIndex = i;
            } else {
                const i = root.itemIndex + d;
                if (i < 0 || i >= root.tabItems.length) { sounds.play(sounds.edge); return; }
                sounds.play(sounds.move);
                root.itemIndex = i;
            }
        }
        Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) activate(); }
        Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) activate(); }
        function activate() {
            if (root.zone === 0) root.railActivate();
            else if (root.zone === 1) { if (root.current) root.openDetail(root.current); }
            else if (root.tab === 1 && root.tabItems[root.itemIndex]) { sounds.play(sounds.select); root.toggleFile(root.tabItems[root.itemIndex]); }
        }
    }

    // ── the ground ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.ink
        MouseArea { anchors.fill: parent }
    }
    // ── the header: the name, the totals, the time ──
    Text {
        id: heading
        x: root.side
        y: 52 * root.u
        text: t("Downloads")
        color: PlaypexTheme.white
        font.family: ConsoleTheme.displayFont
        font.weight: Font.ExtraBold
        font.variableAxes: ({ "wght": 800 })
        font.pixelSize: Math.round(60 * root.u)
        font.letterSpacing: -0.03 * Math.round(60 * root.u)
    }
    Row {
        anchors.left: heading.right
        anchors.leftMargin: 44 * root.u
        anchors.verticalCenter: heading.verticalCenter
        anchors.verticalCenterOffset: 4 * root.u
        spacing: 36 * root.u
        Text {
            text: "↓ " + root.speed(root.totalDown)
            color: root.totalDown > 0 ? PlaypexTheme.amber : PlaypexTheme.colorTextMuted
            font.family: ConsoleTheme.displayFont
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": 600 })
            font.pixelSize: Math.round(28 * root.u)
            font.features: { "tnum": 1 }
        }
        Text {
            text: "↑ " + root.speed(root.totalUp)
            color: PlaypexTheme.colorTextMuted
            font.family: ConsoleTheme.displayFont
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": 600 })
            font.pixelSize: Math.round(28 * root.u)
            font.features: { "tnum": 1 }
        }
    }
    Text {
        id: clock
        anchors.right: parent.right
        anchors.rightMargin: root.side
        y: 64 * root.u
        color: Qt.rgba(1, 1, 1, 0.85)
        font.family: ConsoleTheme.displayFont
        font.weight: Font.DemiBold
        font.variableAxes: ({ "wght": 600 })
        font.pixelSize: Math.round(32 * root.u)
        function tick() { text = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat)); }
        Component.onCompleted: tick()
        Timer { interval: 10000; running: root.active; repeat: true; onTriggered: clock.tick() }
    }

    // ── the rail: the filters, Add a link, Pause all ──
    Column {
        id: rail
        x: root.side
        y: 190 * root.u
        width: 330 * root.u
        spacing: 6 * root.u
        opacity: root.zone === 2 ? 0.35 : 1
        Behavior on opacity { NumberAnimation { duration: 200 } }

        Repeater {
            id: railItems
            model: root.railCount
            Item {
                id: railItem
                required property int index
                readonly property bool isFilter: index < root.filters.length
                readonly property bool focused: root.zone === 0 && root.railIndex === index && main.activeFocus
                readonly property bool chosen: isFilter && root.filterIndex === index
                width: rail.width
                height: (isFilter ? 62 : 70) * root.u + (index === root.filters.length ? 28 * root.u : 0)

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: (railItem.isFilter ? 62 : 64) * root.u
                    radius: height / 2
                    color: railItem.focused ? PlaypexTheme.white
                        : railItem.chosen ? Qt.rgba(1, 1, 1, 0.14)
                        : !railItem.isFilter ? Qt.rgba(1, 1, 1, 0.07) : "transparent"
                    Behavior on color { ColorAnimation { duration: 140 } }

                    Image {
                        x: 24 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !railItem.isFilter
                        width: 26 * root.u
                        height: width
                        sourceSize.width: 64
                        sourceSize.height: 64
                        source: railItem.isFilter ? ""
                            : Qt.resolvedUrl("../../icons/ui/" + (railItem.index === root.filters.length ? "plus" : root.anyRunning ? "pause" : "play")
                                + (railItem.focused ? "-ink" : "") + ".svg")
                    }
                    Text {
                        x: (railItem.isFilter ? 26 : 66) * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        text: railItem.isFilter ? t(root.filters[railItem.index].label)
                            : railItem.index === root.filters.length ? t("Add a link")
                            : root.anyRunning ? t("Pause all") : t("Resume all")
                        color: railItem.focused ? PlaypexTheme.ink : railItem.chosen || !railItem.isFilter ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.66)
                        font.family: ConsoleTheme.displayFont
                        font.weight: railItem.chosen ? Font.DemiBold : Font.Medium
                        font.variableAxes: ({ "wght": railItem.chosen ? 600 : 500 })
                        font.pixelSize: Math.round(26 * root.u)
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 26 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        visible: railItem.isFilter
                        text: railItem.isFilter ? root.countOf(root.filters[railItem.index]) : ""
                        color: railItem.focused ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(1, 1, 1, 0.45)
                        font.family: ConsoleTheme.displayFont
                        font.weight: Font.Medium
                        font.variableAxes: ({ "wght": 500 })
                        font.pixelSize: Math.round(24 * root.u)
                        font.features: { "tnum": 1 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            main.forceActiveFocus();
                            root.zone = 0;
                            root.railIndex = railItem.index;
                            if (railItem.isFilter) root.filterIndex = railItem.index;
                            root.railActivate();
                        }
                    }
                }
            }
        }
    }

    // ── the list ──
    ListView {
        id: list
        x: rail.x + rail.width + 64 * root.u
        y: 190 * root.u
        width: parent.width - x - root.side
        height: parent.height - y - 120 * root.u
        clip: true
        spacing: 14 * root.u
        model: root.rowsModel
        currentIndex: root.rowIndex
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: 0
        preferredHighlightEnd: height - 130 * root.u
        boundsBehavior: Flickable.StopAtBounds
        opacity: root.zone === 2 ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 200 } }

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool focused: root.zone === 1 && root.rowIndex === index && main.activeFocus
            readonly property var d: modelData
            width: list.width
            height: 122 * root.u
            radius: 26 * root.u
            color: focused ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.06)
            Behavior on color { ColorAnimation { duration: 140 } }

            Text {
                x: 32 * root.u
                y: 20 * root.u
                width: parent.width - 220 * root.u
                text: PlaypexClient.downloadTitle(row.d)
                elide: Text.ElideRight
                color: row.focused ? PlaypexTheme.ink : PlaypexTheme.white
                font.family: ConsoleTheme.displayFont
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600 })
                font.pixelSize: Math.round(28 * root.u)
            }
            Text {
                x: 32 * root.u
                y: 62 * root.u
                width: parent.width - 220 * root.u
                text: root.line(row.d)
                elide: Text.ElideRight
                color: row.focused ? Qt.rgba(0, 0, 0, 0.62) : row.d.state === "error" ? PlaypexTheme.redLight : Qt.rgba(1, 1, 1, 0.62)
                font.family: PlaypexTheme.fontBook
                font.pixelSize: Math.round(21 * root.u)
                font.features: { "tnum": 1 }
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 32 * root.u
                y: 22 * root.u
                text: Math.floor(root.progressOf(row.d) * 100) + "%"
                color: row.focused ? PlaypexTheme.ink : root.progressOf(row.d) >= 1 ? Qt.rgba(1, 1, 1, 0.5) : PlaypexTheme.white
                font.family: ConsoleTheme.displayFont
                font.weight: Font.ExtraBold
                font.variableAxes: ({ "wght": 800 })
                font.pixelSize: Math.round(40 * root.u)
                font.features: { "tnum": 1 }
            }
            // the progress, along the bottom
            Rectangle {
                x: 32 * root.u
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16 * root.u
                width: parent.width - 64 * root.u
                height: Math.max(3, Math.round(5 * root.u))
                radius: height / 2
                color: row.focused ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.14)
                Rectangle {
                    width: parent.width * root.progressOf(row.d)
                    height: parent.height
                    radius: height / 2
                    color: row.d.state === "error" ? PlaypexTheme.red
                        : row.d.state === "paused" ? (row.focused ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(1, 1, 1, 0.4))
                        : row.d.state === "seeding" || row.d.state === "completed" ? PlaypexTheme.mint : PlaypexTheme.amber
                    Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    main.forceActiveFocus();
                    if (root.zone === 1 && root.rowIndex === row.index) root.openDetail(row.d);
                    root.zone = 1;
                    root.rowIndex = row.index;
                }
            }
        }
    }

    // empty: where downloads come from
    Column {
        visible: root.rowsModel.length === 0 && root.zone !== 2
        x: list.x
        y: 210 * root.u
        width: list.width
        spacing: 14 * root.u
        Text {
            text: root.filterIndex === 0 ? t("Nothing downloading") : t("None here")
            color: PlaypexTheme.white
            font.family: ConsoleTheme.displayFont
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": 600 })
            font.pixelSize: Math.round(36 * root.u)
        }
        Text {
            width: Math.min(parent.width, 900 * root.u)
            wrapMode: Text.WordWrap
            text: !PlaypexClient.online ? t("The Playpex server isn't answering.")
                : root.filterIndex === 0 ? t("Add a magnet link from the left, or download a film or a show in Media Manager.")
                : t("Choose another filter on the left.")
            color: PlaypexTheme.colorTextSecondary
            font.family: PlaypexTheme.fontBook
            font.pixelSize: Math.round(24 * root.u)
        }
    }

    // ── the details of one download, over the list ──
    Item {
        id: detailView
        x: list.x
        y: 176 * root.u
        width: list.width
        height: parent.height - y - 110 * root.u
        visible: opacity > 0
        opacity: root.zone === 2 && root.live ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        readonly property var d: root.live

        Text {
            id: detailTitle
            width: parent.width
            text: detailView.d ? PlaypexClient.downloadTitle(detailView.d) : ""
            elide: Text.ElideRight
            color: PlaypexTheme.white
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(44 * root.u)
            font.letterSpacing: -0.02 * Math.round(44 * root.u)
        }
        Text {
            id: detailLine
            anchors.top: detailTitle.bottom
            anchors.topMargin: 8 * root.u
            width: parent.width
            text: detailView.d ? root.line(detailView.d) : ""
            elide: Text.ElideRight
            color: PlaypexTheme.colorTextSecondary
            font.family: PlaypexTheme.fontBook
            font.pixelSize: Math.round(22 * root.u)
            font.features: { "tnum": 1 }
        }
        Rectangle {
            id: detailBar
            anchors.top: detailLine.bottom
            anchors.topMargin: 18 * root.u
            width: parent.width
            height: Math.max(4, Math.round(6 * root.u))
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.14)
            Rectangle {
                width: parent.width * root.progressOf(detailView.d)
                height: parent.height
                radius: height / 2
                color: detailView.d && (detailView.d.state === "seeding" || detailView.d.state === "completed") ? PlaypexTheme.mint : PlaypexTheme.amber
            }
        }

        // the tabs
        Row {
            id: tabRow
            anchors.top: detailBar.bottom
            anchors.topMargin: 30 * root.u
            spacing: 8 * root.u
            Repeater {
                model: root.tabs
                Rectangle {
                    id: tabPill
                    required property string modelData
                    required property int index
                    readonly property bool chosen: root.tab === index
                    width: tabLabel.implicitWidth + 48 * root.u
                    height: 52 * root.u
                    radius: height / 2
                    color: chosen ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.08)
                    Text {
                        id: tabLabel
                        anchors.centerIn: parent
                        text: tabPill.modelData
                        color: tabPill.chosen ? PlaypexTheme.ink : PlaypexTheme.white
                        font.family: ConsoleTheme.displayFont
                        font.weight: Font.DemiBold
                        font.variableAxes: ({ "wght": 600 })
                        font.pixelSize: Math.round(23 * root.u)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.tab = tabPill.index; root.itemIndex = 0; root.loadTab(); }
                    }
                }
            }
        }

        // General: the numbers, two columns
        Grid {
            visible: root.tab === 0 && !!detailView.d
            anchors.top: tabRow.bottom
            anchors.topMargin: 36 * root.u
            columns: 2
            columnSpacing: 80 * root.u
            rowSpacing: 22 * root.u
            Repeater {
                model: {
                    const d = detailView.d;
                    if (!d) return [];
                    const when = s => s ? new Date(s).toLocaleString(Qt.locale(), Locale.ShortFormat) : "";
                    return [
                        [t("Size"), root.bytes(d.sizeBytes)],
                        [t("Done"), root.bytes(d.doneBytes)],
                        [t("Downloading at"), root.speed(d.downloadSpeed)],
                        [t("Uploading at"), root.speed(d.uploadSpeed)],
                        [t("Uploaded"), root.bytes(d.uploadedBytes)],
                        [t("Ratio"), d.ratio != null ? d.ratio.toFixed(2) : ""],
                        [t("Seeds and peers"), (d.seeds || 0) + " / " + (d.peers || 0)],
                        [t("Time left"), d.state === "downloading" ? root.timeLeft(d.eta) : ""],
                        [t("Files"), d.fileCount != null ? (d.selectedFiles != null ? d.selectedFiles + " " + t("of") + " " : "") + d.fileCount : ""],
                        [t("Label"), d.label || ""],
                        [t("Added"), when(d.addedAt)],
                        [t("Completed"), when(d.completedAt)],
                        [t("Saved in"), d.savePath || ""],
                        [t("Info hash"), d.infoHash]
                    ].filter(p => p[1] !== "");
                }
                Column {
                    required property var modelData
                    width: (detailView.width - 80 * root.u) / 2
                    spacing: 4 * root.u
                    Text {
                        text: modelData[0]
                        color: Qt.rgba(1, 1, 1, 0.5)
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: Math.round(19 * root.u)
                    }
                    Text {
                        width: parent.width
                        text: modelData[1]
                        elide: Text.ElideMiddle
                        color: PlaypexTheme.white
                        font.family: ConsoleTheme.displayFont
                        font.weight: Font.Medium
                        font.variableAxes: ({ "wght": 500 })
                        font.pixelSize: Math.round(25 * root.u)
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }

        // Files, Peers, Trackers: a list
        ListView {
            id: itemList
            visible: root.tab > 0
            anchors.top: tabRow.bottom
            anchors.topMargin: 28 * root.u
            anchors.bottom: parent.bottom
            width: parent.width
            clip: true
            spacing: 8 * root.u
            model: root.tabItems
            currentIndex: root.itemIndex
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: 0
            preferredHighlightEnd: height - 90 * root.u
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: item
                required property var modelData
                required property int index
                readonly property bool focused: root.zone === 2 && root.itemIndex === index && main.activeFocus
                width: itemList.width
                height: 76 * root.u
                radius: height / 2
                color: focused ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.05)

                // Files: a tick when it downloads
                Rectangle {
                    visible: root.tab === 1
                    x: 22 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34 * root.u
                    height: width
                    radius: width / 2
                    color: item.modelData.selected ? (item.focused ? PlaypexTheme.ink : PlaypexTheme.white) : "transparent"
                    border.width: item.modelData.selected ? 0 : Math.max(2, Math.round(2 * root.u))
                    border.color: item.focused ? Qt.rgba(0, 0, 0, 0.4) : Qt.rgba(1, 1, 1, 0.45)
                    Image {
                        anchors.centerIn: parent
                        visible: !!item.modelData.selected
                        width: 22 * root.u
                        height: width
                        sourceSize.width: 48
                        source: Qt.resolvedUrl("../../icons/ui/check" + (item.focused ? "" : "-ink") + ".svg")
                    }
                }
                Text {
                    x: (root.tab === 1 ? 76 : 30) * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.6 - x
                    elide: Text.ElideMiddle
                    text: root.tab === 1 ? item.modelData.path
                        : root.tab === 2 ? item.modelData.address + (item.modelData.client ? "   " + item.modelData.client : "")
                        : item.modelData.url || ""
                    color: item.focused ? PlaypexTheme.ink : PlaypexTheme.white
                    font.family: PlaypexTheme.fontBook
                    font.pixelSize: Math.round(22 * root.u)
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 30 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.38
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideLeft
                    text: {
                        const m = item.modelData;
                        if (root.tab === 1) {
                            const done = m.doneBytes != null && m.size > 0 ? Math.floor(m.doneBytes / m.size * 100) + "%   " : "";
                            return done + root.bytes(m.size);
                        }
                        if (root.tab === 2) {
                            return (m.progress != null ? Math.round(m.progress * 100) + "%   " : "")
                                + "↓ " + root.speed(m.downloadSpeed) + "   ↑ " + root.speed(m.uploadSpeed);
                        }
                        const status = ({ working: t("Working"), updating: t("Updating"), error: t("Error"),
                            "not-contacted": t("Not contacted"), unknown: "", stopped: t("Stopped") })[m.status] || "";
                        return [status, m.seeds != null ? m.seeds + " " + t("seeds") : "", m.peers != null ? m.peers + " " + t("peers") : ""]
                            .filter(Boolean).join("   ");
                    }
                    color: item.focused ? Qt.rgba(0, 0, 0, 0.6) : Qt.rgba(1, 1, 1, 0.6)
                    font.family: PlaypexTheme.fontBook
                    font.pixelSize: Math.round(21 * root.u)
                    font.features: { "tnum": 1 }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        main.forceActiveFocus();
                        root.itemIndex = item.index;
                        if (root.tab === 1) root.toggleFile(item.modelData);
                    }
                }
            }
        }
        Text {
            visible: root.tab > 0 && (root.tabNote.length > 0 || root.tabItems.length === 0)
            anchors.top: tabRow.bottom
            anchors.topMargin: 40 * root.u
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.tabNote || (root.tab === 1 ? (root.files === null ? t("The files show once the torrent's details have come") : "")
                : root.tab === 2 ? t("No peers connected") : t("No trackers"))
            color: PlaypexTheme.colorTextSecondary
            font.family: PlaypexTheme.fontBook
            font.pixelSize: Math.round(24 * root.u)
        }
    }

    // a word on what happened (bottom left)
    Text {
        x: root.side
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 52 * root.u
        width: parent.width / 2
        wrapMode: Text.WordWrap
        visible: opacity > 0
        opacity: root.noticeText ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        text: root.noticeText
        color: PlaypexTheme.white
        font.family: PlaypexTheme.fontBook
        font.pixelSize: Math.round(23 * root.u)
    }

    // the options of a download, the ways to add a link
    Ps.PsContextMenu {
        id: menu
        property string purpose: ""
        property var target: null
        u: root.u
        sounds: sounds
        onChosen: (key) => {
            if (purpose === "add") {
                if (key === "paste") root.pasteLink();
                else {
                    keyboard.value = "";
                    keyboard.visible = true;
                    keyboard.forceActiveFocus();
                }
            } else {
                root.act(key, target);
            }
        }
    }

    // typing a link (a real keyboard types into it too)
    Profiles.TextKeyboard {
        id: keyboard
        anchors.fill: parent
        visible: false
        z: 60
        sounds: sounds
        title: root.t("Add a link")
        placeholder: root.t("An info hash, or a magnet link")
        maxLength: 2000
        capitalizeWords: false
        doneLabel: root.t("Add")
        onDone: (value) => {
            visible = false;
            main.forceActiveFocus();
            root.addLink(value);
        }
        onCancelled: {
            visible = false;
            main.forceActiveFocus();
        }
    }
}
