// Files: the console's file explorer, at ten feet. One component for every
// place that needs a file or a folder, and an app of Apps on its own.
//
//   browse()                                   Files, the app: A opens a file
//   pickFile({ title, filters, folder }, cb)   cb(path) once chosen, or cb("")
//   pickFolder({ title, folder }, cb)          cb(path) once chosen, or cb("")
//
// Left, the places (Home, Downloads, the disks under /mnt and /run/media,
// the whole machine); the folder's contents, folders first; on the right
// what's focused (a picture shows itself). Right / A open a folder, B goes
// back up, X (Space on a keyboard) opens the options (hidden files, the
// order, choose this folder).

import QtQuick
import QtCore
import Qt.labs.folderlistmodel
import "../theme"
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
    Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }
    function t(s) { return root.translate(s); }

    // "browse", "file" or "folder"
    property string mode: "browse"
    property string title: ""
    property var filters: []
    property var callback: null
    // a .playpex-theme opened here is installed, not opened: HomeScreen hands
    // the installer (playpex-themes install): installTheme(path, (reply) => ...)
    property var installTheme: null
    // a short word after something done here ("Mine installed"), for a while
    property string message: ""
    Timer { id: messageTimer; interval: 4000; onTriggered: root.message = "" }
    onMessageChanged: if (message) messageTimer.restart()
    property string pendingTheme: ""

    readonly property string home: String(StandardPaths.writableLocation(StandardPaths.HomeLocation)).replace(/^file:\/\//, "")

    function show(folder) {
        root.active = true;
        root.zone = 1;
        go(folder || root.home, false);
        main.forceActiveFocus();
    }
    function browse() {
        root.mode = "browse";
        root.title = t("Files");
        root.filters = [];
        root.callback = null;
        show(root.folder || root.home);
    }
    function pickFile(options, cb) {
        root.mode = "file";
        root.title = options.title || t("Choose a file");
        root.filters = options.filters || [];
        root.callback = cb;
        show(options.folder);
    }
    function pickFolder(options, cb) {
        root.mode = "folder";
        root.title = options.title || t("Choose a folder");
        root.filters = [];
        root.callback = cb;
        show(options.folder);
    }
    function finish(path) {
        const cb = root.callback;
        root.callback = null;
        root.active = false;
        root.done();
        if (cb) cb(path || "");
    }
    function close() { finish(""); }

    // ── where it is ──
    property string folder: ""
    property var history: []        // the folders it came from, for B
    function go(path, remember) {
        path = String(path).replace(/^file:\/\//, "").replace(/\/+$/, "") || "/";
        if (remember && root.folder) root.history = root.history.concat([root.folder]);
        root.folder = path;
        root.index = 0;
    }
    function up() {
        if (root.folder === "/") return false;
        const parent = root.folder.slice(0, root.folder.lastIndexOf("/")) || "/";
        const came = root.folder;
        go(parent, false);
        // the focus on the folder it came out of
        Qt.callLater(() => {
            for (let i = 0; i < model.count; ++i) {
                if (model.get(i, "filePath") === came) { root.index = i; break; }
            }
        });
        return true;
    }

    FolderListModel {
        id: model
        folder: root.folder ? "file://" + root.folder : ""
        showDirsFirst: true
        showDotAndDotDot: false
        showHidden: root.showHidden
        showFiles: root.mode !== "folder"
        nameFilters: root.filters
        sortField: root.sortByDate ? FolderListModel.Time : FolderListModel.Name
        sortReversed: root.sortByDate
        caseSensitive: false
        onStatusChanged: if (status === FolderListModel.Ready) root.index = Math.min(root.index, Math.max(0, count - 1))
    }
    property bool showHidden: false
    property bool sortByDate: false

    // the places: home, downloads, the disks (each folder under /mnt and
    // /run/media/<user>), the whole machine
    FolderListModel { id: mnt; folder: "file:///mnt"; showFiles: false; showHidden: false }
    FolderListModel { id: media; folder: "file:///run/media/" + root.home.split("/").pop(); showFiles: false }
    readonly property var places: {
        const p = [
            { label: t("Home"), path: root.home, icon: "home" },
            { label: t("Downloads"), path: root.home + "/Downloads", icon: "drive" }
        ];
        for (let i = 0; i < mnt.count; ++i) p.push({ label: mnt.get(i, "fileName"), path: mnt.get(i, "filePath"), icon: "drive" });
        for (let i = 0; i < media.count; ++i) p.push({ label: media.get(i, "fileName"), path: media.get(i, "filePath"), icon: "drive" });
        p.push({ label: t("This computer"), path: "/", icon: "folder" });
        return p;
    }

    // ── the focus: the places (0), the folder (1) ──
    property int zone: 1
    property int placeIndex: 0
    property int index: 0
    readonly property bool focusedIsDir: model.count > 0 && model.get(index, "fileIsDir") === true
    readonly property string focusedPath: model.count > 0 ? (model.get(index, "filePath") || "") : ""
    readonly property string focusedName: model.count > 0 ? (model.get(index, "fileName") || "") : ""

    function isImage(name) { return /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(name || ""); }
    function bytes(n) {
        if (n == null) return "";
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (n >= 1024 && i < units.length - 1) { n /= 1024; i++; }
        return (n >= 100 || i === 0 ? Math.round(n) : n.toFixed(1)) + " " + units[i];
    }

    function activate() {
        if (zone === 0) {
            const p = places[placeIndex];
            if (p) { sounds.play(sounds.select); go(p.path, true); zone = 1; }
            return;
        }
        if (model.count === 0) return;
        if (focusedIsDir) {
            sounds.play(sounds.select);
            go(focusedPath, true);
        } else if (mode === "file") {
            sounds.play(sounds.select);
            finish(focusedPath);
        } else if (mode === "browse" && /\.playpex-theme$/i.test(focusedPath) && root.installTheme) {
            // a theme: asked first, then installed for this console's user
            sounds.play(sounds.select);
            root.pendingTheme = focusedPath;
            const name = focusedName.replace(/\.playpex-theme$/i, "");
            menu.open(list.currentItem || header, [
                { key: "install", label: t("Install the theme %1").replace("%1", name), icon: "check" },
                { key: "keep", label: t("Cancel"), icon: "trash" }
            ]);
        } else if (mode === "browse") {
            sounds.play(sounds.launch);
            Qt.openUrlExternally("file://" + focusedPath);
        }
    }
    function options() {
        const o = [];
        if (mode === "folder") o.push({ key: "choose", label: t("Choose this folder"), icon: "check" });
        if (root.folder !== "/") o.push({ key: "up", label: t("Up a folder"), icon: "up" });
        o.push({ key: "hidden", label: showHidden ? t("Hide hidden files") : t("Show hidden files"), icon: "file" });
        o.push({ key: "sort", label: sortByDate ? t("Sort by name") : t("Newest first"), icon: "restart" });
        if (mode !== "browse") o.push({ key: "cancel", label: t("Cancel"), icon: "trash" });
        menu.open(zone === 1 && list.currentItem ? list.currentItem : header, o);
    }

    readonly property var hints: menu.shown ? menu.hints : zone === 0 ? [
        { button: "A", label: t("Open") },
        { button: "B", label: mode === "browse" ? t("Back") : t("Cancel") }
    ] : [
        { button: "A", label: model.count === 0 ? "" : focusedIsDir ? t("Open")
            : mode === "file" ? t("Choose") : mode === "browse" ? t("Open") : "" },
        { button: "B", label: history.length ? t("Back") : mode === "browse" ? t("Close") : t("Cancel") },
        { button: "X", label: mode === "folder" ? t("Choose this folder") : t("Options") }
    ]

    property double lastBack: 0
    function back() {
        const now = Date.now();
        if (now - lastBack < 300) return;
        lastBack = now;
        sounds.play(sounds.back);
        if (zone === 0) { zone = 1; return; }
        if (history.length) {
            const prev = history[history.length - 1];
            history = history.slice(0, -1);
            go(prev, false);
        } else {
            close();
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
                event.accepted = true;
            } else if (InputMode.isX(k)) {
                if (root.mode === "folder") { sounds.play(sounds.select); root.finish(root.folder); }
                else root.options();
                event.accepted = true;
            }
        }
        Keys.onUpPressed: step(-1)
        Keys.onDownPressed: step(1)
        Keys.onLeftPressed: {
            if (root.zone === 1) { sounds.play(sounds.row); root.zone = 0; }
            else sounds.play(sounds.edge);
        }
        Keys.onRightPressed: {
            if (root.zone === 0) { sounds.play(sounds.row); root.zone = 1; }
            else if (root.focusedIsDir) root.activate();
            else sounds.play(sounds.edge);
        }
        Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }
        Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }
        function step(d) {
            if (root.zone === 0) {
                const i = root.placeIndex + d;
                if (i < 0 || i >= root.places.length) { sounds.play(sounds.edge); return; }
                sounds.play(sounds.move);
                root.placeIndex = i;
            } else {
                const i = root.index + d;
                if (i < 0 || i >= model.count) { sounds.play(sounds.edge); return; }
                sounds.play(sounds.move);
                root.index = i;
            }
        }
    }

    // ── the ground ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.ink
        MouseArea { anchors.fill: parent }
    }

    // ── the header: what it's for, where it is ──
    Column {
        id: header
        x: root.side
        y: 52 * root.u
        width: parent.width - root.side * 2
        spacing: 10 * root.u
        Text {
            text: root.title
            color: PlaypexTheme.white
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(56 * root.u)
            font.letterSpacing: -0.03 * Math.round(56 * root.u)
        }
        // the path: the folders it's in, the last one white
        Row {
            spacing: 10 * root.u
            Repeater {
                model: {
                    const parts = root.folder.split("/").filter(Boolean);
                    return parts.length > 6 ? ["…"].concat(parts.slice(-6)) : (parts.length ? parts : ["/"]);
                }
                Row {
                    required property string modelData
                    required property int index
                    spacing: 10 * root.u
                    Text {
                        visible: index > 0
                        text: "›"
                        color: Qt.rgba(1, 1, 1, 0.35)
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: Math.round(24 * root.u)
                    }
                    Text {
                        text: modelData
                        color: index === root.folder.split("/").filter(Boolean).slice(-6).length - 1 || modelData === "/" ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.55)
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: Math.round(24 * root.u)
                    }
                }
            }
        }
    }

    // ── the places ──
    Column {
        id: placesColumn
        x: root.side
        y: 220 * root.u
        width: 330 * root.u
        spacing: 6 * root.u
        Repeater {
            model: root.places
            Rectangle {
                id: place
                required property var modelData
                required property int index
                readonly property bool focused: root.zone === 0 && root.placeIndex === index && main.activeFocus && !menu.shown
                readonly property bool here: root.folder === modelData.path
                width: placesColumn.width
                height: 62 * root.u
                radius: height / 2
                color: focused ? PlaypexTheme.white : here ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                Image {
                    x: 22 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26 * root.u
                    height: width
                    sourceSize.width: 64
                    source: Qt.resolvedUrl("../../icons/ui/" + place.modelData.icon + (place.focused ? "-ink" : "") + ".svg")
                    opacity: place.focused ? 1 : 0.8
                }
                Text {
                    x: 64 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 20 * root.u
                    elide: Text.ElideRight
                    text: place.modelData.label
                    color: place.focused ? PlaypexTheme.ink : PlaypexTheme.white
                    font.family: ConsoleTheme.displayFont
                    font.weight: Font.Medium
                    font.variableAxes: ({ "wght": 500 })
                    font.pixelSize: Math.round(25 * root.u)
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { main.forceActiveFocus(); root.zone = 0; root.placeIndex = place.index; root.activate(); }
                }
            }
        }
    }

    // ── the folder ──
    ListView {
        id: list
        x: placesColumn.x + placesColumn.width + 56 * root.u
        y: 220 * root.u
        width: preview.x - x - 48 * root.u
        height: parent.height - y - 120 * root.u
        clip: true
        spacing: 6 * root.u
        model: model
        currentIndex: root.index
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: 0
        preferredHighlightEnd: height - 80 * root.u
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            id: entry
            required property int index
            required property string fileName
            required property string filePath
            required property bool fileIsDir
            required property var fileSize
            readonly property bool focused: root.zone === 1 && root.index === index && main.activeFocus && !menu.shown
            width: list.width
            height: 68 * root.u
            radius: height / 2
            color: focused ? PlaypexTheme.white : "transparent"
            Image {
                x: 24 * root.u
                anchors.verticalCenter: parent.verticalCenter
                width: 28 * root.u
                height: width
                sourceSize.width: 64
                source: Qt.resolvedUrl("../../icons/ui/" + (entry.fileIsDir ? "folder" : root.isImage(entry.fileName) ? "image" : "file")
                    + (entry.focused ? "-ink" : "") + ".svg")
                opacity: entry.focused || entry.fileIsDir ? 1 : 0.7
            }
            Text {
                x: 72 * root.u
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - 160 * root.u
                elide: Text.ElideMiddle
                text: entry.fileName
                color: entry.focused ? PlaypexTheme.ink : PlaypexTheme.white
                font.family: PlaypexTheme.fontBook
                font.pixelSize: Math.round(24 * root.u)
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 28 * root.u
                anchors.verticalCenter: parent.verticalCenter
                visible: !entry.fileIsDir
                text: root.bytes(entry.fileSize)
                color: entry.focused ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(1, 1, 1, 0.45)
                font.family: PlaypexTheme.fontBook
                font.pixelSize: Math.round(21 * root.u)
                font.features: { "tnum": 1 }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    main.forceActiveFocus();
                    const again = root.zone === 1 && root.index === entry.index;
                    root.zone = 1;
                    root.index = entry.index;
                    if (again || entry.fileIsDir) root.activate();
                }
            }
        }
    }
    Text {
        visible: model.status === FolderListModel.Ready && model.count === 0
        x: list.x + 24 * root.u
        y: list.y + 10 * root.u
        width: list.width - 48 * root.u
        wrapMode: Text.WordWrap
        text: root.mode === "folder" ? t("No folders in here. Press X to choose this one.")
            : root.filters.length ? t("Nothing here to choose: no folders, and no files of the right kind")
            : t("This folder is empty")
        color: PlaypexTheme.colorTextSecondary
        font.family: PlaypexTheme.fontBook
        font.pixelSize: Math.round(24 * root.u)
    }

    // ── what's focused ──
    Item {
        id: preview
        x: parent.width - root.side - width
        y: 220 * root.u
        width: 440 * root.u
        height: parent.height - y - 120 * root.u
        Rectangle {
            id: frame
            width: parent.width
            height: width * 0.75
            radius: 26 * root.u
            color: Qt.rgba(1, 1, 1, 0.05)
            clip: true
            Image {
                anchors.fill: parent
                visible: root.isImage(root.focusedName) && root.zone === 1
                source: visible ? "file://" + root.focusedPath : ""
                sourceSize.width: 880
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            Image {
                anchors.centerIn: parent
                visible: !(root.isImage(root.focusedName) && root.zone === 1)
                width: 96 * root.u
                height: width
                sourceSize.width: 192
                opacity: 0.5
                source: Qt.resolvedUrl("../../icons/ui/" + (root.zone === 0 || root.focusedIsDir ? "folder" : "file") + ".svg")
            }
        }
        Text {
            anchors.top: frame.bottom
            anchors.topMargin: 20 * root.u
            width: parent.width
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 3
            elide: Text.ElideRight
            text: root.zone === 0 ? (root.places[root.placeIndex] || {}).path || "" : root.focusedName
            color: PlaypexTheme.white
            font.family: ConsoleTheme.displayFont
            font.weight: Font.Medium
            font.variableAxes: ({ "wght": 500 })
            font.pixelSize: Math.round(25 * root.u)
        }
    }

    Ps.PsContextMenu {
        id: menu
        u: root.u
        sounds: sounds
        onChosen: (key) => {
            if (key === "choose") root.finish(root.folder);
            else if (key === "up") root.up();
            else if (key === "hidden") root.showHidden = !root.showHidden;
            else if (key === "sort") root.sortByDate = !root.sortByDate;
            else if (key === "cancel") root.close();
            else if (key === "install") {
                const path = root.pendingTheme;
                root.message = t("Installing…");
                root.installTheme(path, (r) => {
                    root.message = r && r.ok ? t("%1 installed").replace("%1", r.name)
                                             : t("Not installed: %1").replace("%1", r && r.reason ? r.reason : t("the file couldn't be read"));
                });
            }
        }
    }

    // ── what was just done (a theme installed) ──
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 120 * root.u
        visible: opacity > 0
        opacity: root.message ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        width: note.implicitWidth + 64 * root.u
        height: 64 * root.u
        radius: height / 2
        color: Qt.rgba(0.11, 0.11, 0.11, 0.94)
        border.width: Math.max(1, root.u)
        border.color: Qt.rgba(1, 1, 1, 0.12)
        Text {
            id: note
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: root.message
            color: PlaypexTheme.white
            font.family: ConsoleTheme.displayFont
            font.pixelSize: Math.round(26 * root.u)
        }
    }
}
