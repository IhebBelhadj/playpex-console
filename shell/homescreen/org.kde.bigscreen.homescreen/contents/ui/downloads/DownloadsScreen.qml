// Downloads: the Playpex server's torrents, the console's torrent client
// (plan P2), in Playpex's look. A list by state (Downloading, Waiting,
// Paused, Done), each with its progress line, size, speed, time left and
// peers; on the focused one, Pause / Resume and Remove (the files kept or
// deleted). Live through PlaypexClient (the server's download.* events).
//
//   open()     shows it, focused on the first download
//   done()     Back: it closed

import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import "../theme"
import "../playpex"
import "../profiles" as Profiles
import "../ps" as Ps

FocusScope {
    id: root

    property bool soundsEnabled: true
    property bool active: false

    signal done()

    readonly property real u: height / 1080
    readonly property real side: 120 * u

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    function open() {
        root.active = true;
        root.confirming = null;
        PlaypexClient.downloadsWatched = true;
        PlaypexClient.refreshDownloads().catch(() => {});
        root.sync();
        list.currentIndex = root.firstRow();
        list.positionViewAtBeginning();
        actionIndex = 0;
        entrance.restart();
        main.forceActiveFocus();
    }

    function close() {
        root.active = false;
        PlaypexClient.downloadsWatched = false;
        root.done();
    }

    // ── the list: headers and downloads, by state ──
    readonly property var groups: [
        { key: "running", title: "Downloading", states: ["downloading", "checking"] },
        { key: "waiting", title: "Waiting", states: ["queued"] },
        { key: "stopped", title: "Paused", states: ["paused", "error"] },
        { key: "done", title: "Done", states: ["completed", "seeding"] }
    ]
    // the downloads by info hash: rows read theirs here, so a progress
    // update changes what they show without rebuilding the list
    readonly property var byHash: {
        const m = {};
        for (const d of PlaypexClient.downloads) {
            m[d.infoHash] = d;
        }
        return m;
    }

    ListModel { id: rows }

    function wanted() {
        const out = [];
        for (const g of root.groups) {
            const inGroup = PlaypexClient.downloads.filter(d => g.states.indexOf(d.state) >= 0);
            if (g.key === "waiting") {
                inGroup.sort((a, b) => (a.queuePosition || 0) - (b.queuePosition || 0));
            }
            if (inGroup.length === 0) {
                continue;
            }
            out.push({ kind: "header", key: "h:" + g.key, title: g.title, count: inGroup.length });
            for (const d of inGroup) {
                out.push({ kind: "row", key: d.infoHash, title: "", count: 0 });
            }
        }
        return out;
    }

    // the list changes shape only when a download is added, removed or
    // changes group; the focus stays on the same download
    function sync() {
        const want = wanted();
        let same = want.length === rows.count;
        for (let i = 0; same && i < want.length; ++i) {
            const r = rows.get(i);
            same = r.key === want[i].key && r.count === want[i].count;
        }
        if (same) {
            return;
        }
        const focusedKey = list.currentIndex >= 0 && list.currentIndex < rows.count ? rows.get(list.currentIndex).key : "";
        rows.clear();
        for (const w of want) {
            rows.append(w);
        }
        let i = want.findIndex(w => w.key === focusedKey);
        list.currentIndex = i >= 0 ? i : root.firstRow();
        root.actionIndex = Math.min(root.actionIndex, root.actions(root.current).length - 1);
    }

    Connections {
        target: PlaypexClient
        function onDownloadsChanged() { root.sync(); }
    }
    Component.onCompleted: sync()

    function firstRow() {
        for (let i = 0; i < rows.count; ++i) {
            if (rows.get(i).kind === "row") {
                return i;
            }
        }
        return -1;
    }

    readonly property var current: list.currentIndex >= 0 && list.currentIndex < rows.count && list.count > 0
        ? root.byHash[rows.get(list.currentIndex).key] || null : null

    // ── what a download says ──
    function bytes(n) {
        if (n == null) {
            return "";
        }
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (n >= 1024 && i < units.length - 1) {
            n /= 1024;
            i++;
        }
        return (n >= 100 || i === 0 ? Math.round(n) : n.toFixed(1)) + " " + units[i];
    }
    function duration(s) {
        if (s == null || s < 0) {
            return "";
        }
        if (s < 60) {
            return "less than a minute left";
        }
        const m = Math.round(s / 60);
        if (m < 60) {
            return m + " min left";
        }
        const h = Math.floor(m / 60);
        return h + " h " + (m % 60) + " min left";
    }
    function status(d) {
        if (!d) {
            return "";
        }
        const parts = [];
        const sized = d.sizeBytes ? root.bytes(Math.min(d.doneBytes, d.sizeBytes)) + " of " + root.bytes(d.sizeBytes) : "";
        switch (d.state) {
        case "downloading":
            if (sized) parts.push(sized);
            if (d.downloadSpeed > 0) parts.push(root.bytes(d.downloadSpeed) + "/s");
            if (d.eta != null) parts.push(root.duration(d.eta));
            parts.push(d.peers === 1 ? "1 peer" : d.peers + " peers");
            break;
        case "checking":
            parts.push("Checking the files" + (d.checking != null ? " · " + Math.round(d.checking * 100) + " %" : ""));
            break;
        case "queued":
            parts.push(d.queuePosition ? "Number " + d.queuePosition + " in line" : "In line");
            if (sized) parts.push(sized);
            break;
        case "paused":
            parts.push("Paused");
            if (sized) parts.push(sized);
            break;
        case "error":
            parts.push("Couldn't download" + (d.error ? ": " + d.error : ""));
            break;
        case "completed":
            parts.push(root.bytes(d.sizeBytes));
            break;
        case "seeding":
            parts.push(root.bytes(d.sizeBytes));
            parts.push("Sharing with " + (d.peers === 1 ? "1 peer" : d.peers + " peers"));
            break;
        }
        if (d.intent === "stream" && d.state !== "completed" && d.state !== "seeding") {
            parts.push("Playing in Playpex");
        }
        return parts.join("  ·  ");
    }
    function finished(d) {
        return d && (d.state === "completed" || d.state === "seeding");
    }

    // ── a download's actions ──
    property int actionIndex: 0
    // what the controller's buttons do now (HomeScreen's HintBar)
    readonly property var hints: [
        { button: "A", label: root.confirming ? "Select" : (root.actions(root.current)[root.actionIndex] || {}).label || "" },
        { button: "B", label: root.confirming ? "Cancel" : "Back" },
        { button: "home", label: "Menu" }
    ]
    function actions(d) {
        if (!d) {
            return [];
        }
        if (finished(d)) {
            return [{ key: "remove", label: "Remove" }];
        }
        if (d.state === "paused" || d.state === "error") {
            return [{ key: "resume", label: "Resume" }, { key: "remove", label: "Remove" }];
        }
        return [{ key: "pause", label: "Pause" }, { key: "remove", label: "Remove" }];
    }
    function act(key) {
        const d = root.current;
        if (!d) {
            return;
        }
        sounds.play(sounds.select);
        if (key === "pause") {
            PlaypexClient.pauseDownload(d.infoHash).catch(() => {});
            root.actionIndex = 0;
        } else if (key === "resume") {
            PlaypexClient.startDownload(d.infoHash).catch(() => {});
            root.actionIndex = 0;
        } else if (key === "remove") {
            root.confirming = d;
            confirm.index = 0;
            confirm.forceActiveFocus();
        }
    }

    function move(d) {
        let i = list.currentIndex + d;
        while (i >= 0 && i < rows.count && rows.get(i).kind !== "row") {
            i += d;
        }
        if (i < 0 || i >= rows.count) {
            sounds.play(sounds.edge);
            return;
        }
        sounds.play(sounds.move);
        list.currentIndex = i;
        root.actionIndex = 0;
    }

    // Back; a press that repeats within 300 ms is one press
    property double lastBack: 0
    function back() {
        const now = Date.now();
        if (now - root.lastBack < 300) {
            return;
        }
        root.lastBack = now;
        sounds.play(sounds.back);
        root.close();
    }

    FocusScope {
        id: main
        anchors.fill: parent
        focus: true
        Keys.onUpPressed: root.move(-1)
        Keys.onDownPressed: root.move(1)
        Keys.onLeftPressed: {
            if (root.actionIndex > 0) {
                sounds.play(sounds.move);
                root.actionIndex--;
            } else {
                sounds.play(sounds.edge);
            }
        }
        Keys.onRightPressed: {
            if (root.actionIndex < root.actions(root.current).length - 1) {
                sounds.play(sounds.move);
                root.actionIndex++;
            } else {
                sounds.play(sounds.edge);
            }
        }
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Select) {
                const a = root.actions(root.current)[root.actionIndex];
                if (!event.isAutoRepeat && a) {
                    root.act(a.key);
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
                root.back();
                event.accepted = true;
            }
        }
    }

    // ── the ground: Playpex's page ground and backdrop gradient ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
    }
    Shape {
        anchors.fill: parent
        opacity: 0.9
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                readonly property real a: (PlaypexTheme.gradientBackdrop.angle - 90) * Math.PI / 180
                x1: root.width / 2 - Math.cos(a) * root.width / 2
                y1: root.height / 2 - Math.sin(a) * root.height / 2
                x2: root.width / 2 + Math.cos(a) * root.width / 2
                y2: root.height / 2 + Math.sin(a) * root.height / 2
                GradientStop { position: PlaypexTheme.gradientBackdrop.stops[0][0]; color: PlaypexTheme.gradientBackdrop.stops[0][1] }
                GradientStop { position: PlaypexTheme.gradientBackdrop.stops[1][0]; color: PlaypexTheme.gradientBackdrop.stops[1][1] }
            }
            startX: 0; startY: 0
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }
        }
    }

    Item {
        id: content
        anchors.fill: parent
        property real fade: 1
        opacity: (root.confirming ? 0.1 : 1) * fade
        transform: Translate { id: rise }

        // ── top: the title and what runs; the clock and the mark ──
        Text {
            id: title
            x: root.side
            y: 64 * root.u
            text: "Downloads"
            color: PlaypexTheme.colorText
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(64 * root.u)
            font.letterSpacing: -0.02 * Math.round(64 * root.u)
        }
        Text {
            id: summary
            x: root.side
            anchors.top: title.bottom
            anchors.topMargin: 6 * root.u
            text: {
                if (!PlaypexClient.online) {
                    return "The Playpex server isn't answering";
                }
                const n = PlaypexClient.downloading.length;
                const parts = [];
                if (n > 0) {
                    parts.push(n === 1 ? "1 download running" : n + " downloads running");
                    if (PlaypexClient.downloadSpeed > 0) parts.push(root.bytes(PlaypexClient.downloadSpeed) + "/s");
                }
                const on = PlaypexClient.downloads.filter(d => root.finished(d)).length;
                if (on > 0) parts.push(on + " on this console");
                return parts.join("  ·  ");
            }
            color: PlaypexTheme.colorTextMuted
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: Math.round(24 * root.u)
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: root.side
            y: 78 * root.u
            spacing: 18 * root.u
            Text {
                id: clock
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(1, 1, 1, 0.85)
                font.family: ConsoleTheme.displayFont
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600 })
                font.pixelSize: Math.round(32 * root.u)
                function tick() { text = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat)); }
                Timer { interval: 10000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: clock.tick() }
            }
            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 28 * root.u
                height: width
                source: ConsoleTheme.mark
                sourceSize.width: Math.ceil(width * 2)
                fillMode: Image.PreserveAspectFit
            }
        }

        // ── nothing here ──
        Column {
            anchors.centerIn: parent
            visible: PlaypexClient.online && rows.count === 0
            spacing: PlaypexTheme.dp(12)
            Kirigami.Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 72 * root.u
                height: width
                source: Qt.resolvedUrl("../../icons/download.svg")
                isMask: true
                color: PlaypexTheme.colorTextDim
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Nothing downloading"
                color: PlaypexTheme.colorText
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: PlaypexTheme.textTitle
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, PlaypexTheme.dp(560))
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Open a magnet link or a .torrent file anywhere on this console and it downloads here, even while you play."
                color: PlaypexTheme.colorTextMuted
                font.family: PlaypexTheme.fontLight
                font.weight: PlaypexTheme.fontLightWeight
                font.pixelSize: PlaypexTheme.textLead
            }
        }

        // ── the list ──
        ListView {
            id: list
            x: root.side
            y: 220 * root.u
            width: parent.width - 2 * root.side
            height: parent.height - y
            clip: true
            model: rows
            currentIndex: -1
            interactive: false
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: 90 * root.u
            preferredHighlightEnd: height - 220 * root.u
            highlightMoveDuration: 260
            bottomMargin: 80 * root.u

            delegate: Loader {
                id: slot
                required property int index
                required property string kind
                required property string key
                required property string title
                required property int count
                width: list.width
                sourceComponent: kind === "header" ? headerItem : rowItem

                Component {
                    id: headerItem
                    Item {
                        width: list.width
                        height: (slot.index === 0 ? 44 : 84) * root.u
                        Text {
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 14 * root.u
                            text: slot.title.toUpperCase() + "   " + slot.count
                            color: PlaypexTheme.colorTextDim
                            font.family: PlaypexTheme.fontBook
                            font.weight: PlaypexTheme.fontBookWeight
                            font.pixelSize: Math.round(18 * root.u)
                            font.letterSpacing: 2 * root.u
                        }
                    }
                }

                Component {
                    id: rowItem
                    DownloadRow {
                        width: list.width
                        u: root.u
                        download: root.byHash[slot.key] || null
                        focused: main.activeFocus && list.currentIndex === slot.index
                        selected: list.currentIndex === slot.index
                        actions: root.actions(download)
                        actionIndex: root.actionIndex
                        title: PlaypexClient.downloadTitle(download)
                        status: root.status(download)
                        onClicked: {
                            list.currentIndex = slot.index;
                            main.forceActiveFocus();
                        }
                        onActionClicked: (i) => {
                            list.currentIndex = slot.index;
                            root.actionIndex = i;
                            main.forceActiveFocus();
                            root.act(actions[i].key);
                        }
                    }
                }
            }
        }
    }

    // ── Remove: keep the files, or delete them ──
    property var confirming: null
    FocusScope {
        id: confirm
        anchors.fill: parent
        visible: root.confirming !== null
        property int index: 0
        readonly property var choices: ["Keep the files", "Delete the files", "Cancel"]

        function choose(i) {
            const d = root.confirming;
            if (i === 2 || !d) {
                sounds.play(sounds.back);
            } else {
                sounds.play(sounds.select);
                PlaypexClient.removeDownload(d.infoHash, i === 1).catch(() => {});
            }
            root.confirming = null;
            root.actionIndex = 0;
            main.forceActiveFocus();
        }

        Keys.onLeftPressed: { if (index > 0) { sounds.play(sounds.move); index--; } else sounds.play(sounds.edge); }
        Keys.onRightPressed: { if (index < 2) { sounds.play(sounds.move); index++; } else sounds.play(sounds.edge); }
        Keys.onUpPressed: sounds.play(sounds.edge)
        Keys.onDownPressed: sounds.play(sounds.edge)
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Select) {
                if (!event.isAutoRepeat) choose(index);
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
                choose(2);
                event.accepted = true;
            }
        }

        Rectangle {
            anchors.fill: parent
            color: PlaypexTheme.scrimPanel
            opacity: 0.6
        }
        Column {
            anchors.centerIn: parent
            spacing: PlaypexTheme.dp(14)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, root.width * 0.6)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                text: "Remove " + PlaypexClient.downloadTitle(root.confirming) + "?"
                color: PlaypexTheme.colorText
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: PlaypexTheme.textTitle
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.finished(root.confirming)
                    ? "Its files can stay on this console, or go with it."
                    : "It stops downloading. What it has so far can stay on this console, or go with it."
                color: PlaypexTheme.colorTextMuted
                font.family: PlaypexTheme.fontLight
                font.weight: PlaypexTheme.fontLightWeight
                font.pixelSize: PlaypexTheme.textLead
            }
            Item { width: 1; height: PlaypexTheme.dp(18) }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: PlaypexTheme.dp(18)
                Repeater {
                    model: confirm.choices
                    Profiles.PxButton {
                        required property string modelData
                        required property int index
                        label: modelData
                        large: true
                        // keeping is the likely one; deleting and cancelling are outlines
                        variant: index === 0 ? "filled" : "outline"
                        focused: confirm.activeFocus && confirm.index === index
                        onClicked: confirm.choose(index)
                    }
                }
            }
        }
    }

    // ── motion: the content rises a little as it fades in ──
    ParallelAnimation {
        id: entrance
        NumberAnimation { target: rise; property: "y"; from: 30 * root.u; to: 0; duration: 600; easing.type: Easing.OutCubic }
        NumberAnimation { target: content; property: "fade"; from: 0; to: 1; duration: 500; easing.type: Easing.OutCubic }
    }
}
