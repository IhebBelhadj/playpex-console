// Search in Watch (plan P4): Playpex's on-screen keys on the left, films and
// shows on the right as you type (the server's /catalog/search). A on a
// result opens its page (`titleRequested`); Right from the keys' last
// column, or Down past them, goes to the results; Left from the first
// column of results back to the keys. A real keyboard types straight in.
//
//   open()   empty, the keys focused
//   done()   Back: it closed

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"
import "../playpex"
import "../ps" as Ps

FocusScope {
    id: root

    property bool soundsEnabled: true
    property bool active: false
    property var translate: function (s) { return s; }

    signal done()
    signal titleRequested(var title)

    readonly property real u: height / 1080
    readonly property real side: 120 * u

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    property string query: ""
    property var results: []
    property bool searching: false
    property int request: 0
    // in the keys (0) or the results (1)
    property int zone: 0
    property int keyIndex: 0
    property int resultIndex: 0

    readonly property var keys: "ABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890".split("")
    readonly property var wide: ["space", "del", "clear"]
    readonly property int columns: 6
    readonly property int gridRows: Math.ceil(keys.length / columns)
    readonly property int resultColumns: 5

    function open() {
        root.query = "";
        root.results = [];
        root.zone = 0;
        root.keyIndex = 0;
        root.resultIndex = 0;
        root.active = true;
        main.forceActiveFocus();
    }
    function close() {
        root.active = false;
        root.done();
    }

    onQueryChanged: typing.restart()
    Timer {
        id: typing
        interval: 350
        onTriggered: {
            const q = root.query.trim();
            const r = ++root.request;
            if (q.length < 2) {
                root.results = [];
                root.searching = false;
                return;
            }
            root.searching = true;
            PlaypexClient.search(q).then(list => {
                if (r !== root.request) return;
                root.results = list.filter(t => !!t.posterPath).slice(0, 30);
                root.resultIndex = 0;
                root.searching = false;
            }).catch(() => {
                if (r === root.request) root.searching = false;
            });
        }
    }

    function type(k) {
        if (k === "space") {
            if (root.query && !root.query.endsWith(" ")) root.query += " ";
        } else if (k === "del") {
            root.query = root.query.slice(0, -1);
        } else if (k === "clear") {
            root.query = "";
        } else if (root.query.length < 60) {
            root.query += root.query.length === 0 ? k : k.toLowerCase();
        }
    }

    // keys: 0..35 the grid, 36..38 the wide row
    function keyRow(i) { return i < keys.length ? Math.floor(i / columns) : gridRows; }
    function keyCol(i) { return i < keys.length ? i % columns : i - keys.length; }
    function moveKey(dx, dy) {
        const r = keyRow(keyIndex), c = keyCol(keyIndex);
        if (dy !== 0) {
            const nr = r + dy;
            if (nr < 0) { sounds.play(sounds.edge); return; }
            if (nr > gridRows) {
                if (root.results.length > 0) { toResults(); } else sounds.play(sounds.edge);
                return;
            }
            sounds.play(sounds.move);
            if (nr === gridRows) keyIndex = keys.length + Math.min(wide.length - 1, Math.floor(c * wide.length / columns));
            else if (r === gridRows) keyIndex = nr * columns + Math.min(columns - 1, Math.round(c * columns / wide.length + 0.5));
            else keyIndex = nr * columns + c;
            return;
        }
        const width = r === gridRows ? wide.length : columns;
        const nc = c + dx;
        if (nc < 0) { sounds.play(sounds.edge); return; }
        if (nc >= width) {
            if (root.results.length > 0) toResults(); else sounds.play(sounds.edge);
            return;
        }
        sounds.play(sounds.move);
        keyIndex = r === gridRows ? keys.length + nc : r * columns + nc;
    }
    function toResults() {
        sounds.play(sounds.row);
        root.zone = 1;
        root.resultIndex = Math.min(root.resultIndex, root.results.length - 1);
    }
    function moveResult(dx, dy) {
        const i = root.resultIndex, c = i % resultColumns;
        if (dx < 0 && c === 0) {
            sounds.play(sounds.row);
            root.zone = 0;
            return;
        }
        const n = i + dx + dy * resultColumns;
        if (n < 0 || n >= root.results.length || (dx > 0 && c === resultColumns - 1)) {
            sounds.play(sounds.edge);
            return;
        }
        sounds.play(sounds.move);
        root.resultIndex = n;
    }

    // what the controller's buttons do now (HomeScreen's HintBar)
    readonly property var hints: root.zone === 0 ? [
        { button: "A", label: root.translate("Type") },
        { button: "B", label: root.translate("Back") },
        { button: "X", label: root.query.length ? root.translate("Delete") : "" },
        { button: "home", label: root.translate("Menu") }
    ] : [
        { button: "A", label: root.translate("Details") },
        { button: "B", label: root.translate("Keys") },
        { button: "home", label: root.translate("Menu") }
    ]

    property double lastBack: 0
    function back() {
        const now = Date.now();
        if (now - lastBack < 300) return true;
        lastBack = now;
        sounds.play(sounds.back);
        if (root.zone === 1) root.zone = 0;
        else root.close();
        return true;
    }

    FocusScope {
        id: main
        anchors.fill: parent
        focus: true
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back || event.key === Qt.Key_Cancel) {
                root.back();
            } else if (event.key === Qt.Key_Left) {
                root.zone === 0 ? root.moveKey(-1, 0) : root.moveResult(-1, 0);
            } else if (event.key === Qt.Key_Right) {
                root.zone === 0 ? root.moveKey(1, 0) : root.moveResult(1, 0);
            } else if (event.key === Qt.Key_Up) {
                if (root.zone === 0) root.moveKey(0, -1);
                else if (root.resultIndex < root.resultColumns) sounds.play(sounds.edge);
                else root.moveResult(0, -1);
            } else if (event.key === Qt.Key_Down) {
                root.zone === 0 ? root.moveKey(0, 1) : root.moveResult(0, 1);
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Select) {
                if (event.isAutoRepeat) { event.accepted = true; return; }
                if (root.zone === 0) {
                    sounds.play(sounds.select);
                    root.type(root.keyIndex < root.keys.length ? root.keys[root.keyIndex] : root.wide[root.keyIndex - root.keys.length]);
                } else {
                    const t = root.results[root.resultIndex];
                    if (t) {
                        sounds.play(sounds.select);
                        root.titleRequested(t);
                    }
                }
            } else if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Menu) {
                root.type("del");
            } else if (event.text.length === 1 && /[\p{L}\p{N} '\-&.:]/u.test(event.text)) {
                if (root.query.length < 60) root.query += event.text;
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
    }

    // ── the keys ──
    Column {
        id: keyPanel
        x: root.side
        y: 150 * root.u
        spacing: 28 * root.u

        Text {
            text: root.translate("Search")
            color: PlaypexTheme.white
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(64 * root.u)
            font.letterSpacing: -0.035 * Math.round(64 * root.u)
        }

        // what's typed, underlined, with a caret
        Item {
            width: keyGrid.width
            height: 64 * root.u
            Text {
                id: typed
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.query.length ? root.query : root.translate("Films, shows")
                color: root.query.length ? PlaypexTheme.colorText : PlaypexTheme.colorTextDim
                elide: Text.ElideLeft
                font.family: PlaypexTheme.fontBold
                font.weight: PlaypexTheme.fontBoldWeight
                font.pixelSize: Math.round(36 * root.u)
            }
            Rectangle {
                x: root.query.length ? Math.min(typed.contentWidth, typed.width) + 4 * root.u : 0
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(2, 3 * root.u)
                height: 40 * root.u
                color: PlaypexTheme.colorProgress
                visible: root.zone === 0
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: root.active
                    NumberAnimation { to: 0; duration: 500 }
                    NumberAnimation { to: 1; duration: 500 }
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: Math.max(1, root.u)
                color: PlaypexTheme.colorLineStrong
            }
        }

        Grid {
            id: keyGrid
            columns: root.columns
            spacing: 8 * root.u
            Repeater {
                model: root.keys
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool focused: root.activeFocus && root.zone === 0 && root.keyIndex === index
                    width: 72 * root.u
                    height: 64 * root.u
                    radius: PlaypexTheme.radiusS
                    color: focused ? PlaypexTheme.colorFocus : PlaypexTheme.surfaceControl
                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        color: parent.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorText
                        font.family: PlaypexTheme.fontBold
                        font.weight: PlaypexTheme.fontBoldWeight
                        font.pixelSize: Math.round(26 * root.u)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.zone = 0; root.keyIndex = index; root.type(modelData); }
                    }
                }
            }
        }
        Row {
            spacing: 8 * root.u
            Repeater {
                model: root.wide
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool focused: root.activeFocus && root.zone === 0 && root.keyIndex === root.keys.length + index
                    width: (keyGrid.width - 16 * root.u) / 3
                    height: 64 * root.u
                    radius: PlaypexTheme.radiusS
                    color: focused ? PlaypexTheme.colorFocus : PlaypexTheme.surfaceControl
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 30 * root.u
                        height: width
                        visible: modelData !== "clear"
                        source: Qt.resolvedUrl(modelData === "space" ? "../../icons/spacebar.svg" : "../../icons/keyboardDelete.svg")
                        isMask: true
                        color: parent.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorText
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: modelData === "clear"
                        text: root.translate("Clear").toUpperCase()
                        color: parent.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorText
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: Math.round(20 * root.u)
                        font.letterSpacing: 2 * root.u
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.zone = 0; root.keyIndex = root.keys.length + index; root.type(modelData); }
                    }
                }
            }
        }
    }

    // ── the results ──
    Item {
        id: resultsArea
        x: keyPanel.x + keyGrid.width + 110 * root.u
        y: 150 * root.u
        width: root.width - x - root.side * 0.6
        height: root.height - y
        clip: true

        Text {
            visible: root.results.length === 0
            y: 110 * root.u
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.searching ? root.translate("Searching…")
                : root.query.trim().length < 2 ? root.translate("Type a film or a show")
                : root.translate("Nothing found for “%1”").arg(root.query.trim())
            color: PlaypexTheme.colorTextMuted
            font.family: PlaypexTheme.fontBook
            font.pixelSize: Math.round(28 * root.u)
        }

        readonly property real cardW: 180 * root.u
        readonly property real cardH: 270 * root.u
        readonly property real gapX: (width - root.resultColumns * cardW) / Math.max(1, root.resultColumns - 1)
        readonly property real pitchY: cardH + 70 * root.u

        Item {
            id: grid
            y: 30 * root.u - Math.max(0, Math.floor(root.resultIndex / root.resultColumns) - 1) * resultsArea.pitchY
            Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Repeater {
                model: root.results
                Item {
                    required property var modelData
                    required property int index
                    x: (index % root.resultColumns) * (resultsArea.cardW + resultsArea.gapX)
                    y: Math.floor(index / root.resultColumns) * resultsArea.pitchY
                    width: resultsArea.cardW
                    height: resultsArea.pitchY
                    WatchCard {
                        u: root.u
                        image: PlaypexClient.tmdb(parent.modelData.posterPath, "poster", 200 * root.u)
                        title: parent.modelData.title
                        focused: root.activeFocus && root.zone === 1 && root.resultIndex === parent.index
                        dimmed: root.zone !== 1
                        onClicked: root.titleRequested(parent.modelData)
                    }
                    Text {
                        y: resultsArea.cardH + 14 * root.u
                        width: parent.width
                        text: parent.modelData.title + (parent.modelData.year ? "  ·  " + parent.modelData.year : "")
                        elide: Text.ElideRight
                        color: PlaypexTheme.colorTextMuted
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: Math.round(19 * root.u)
                    }
                }
            }
        }
    }
}
