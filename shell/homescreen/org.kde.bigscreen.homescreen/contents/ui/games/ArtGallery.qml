// A gallery of pictures to choose from: a game's covers, backgrounds or
// logos (playpex-games options), then "Choose a picture…" (Files) and, for a
// logo, "No logo". Arrows move in the grid, A chooses, B goes back.
//
//   gallery.open("poster" | "backdrop" | "logo", options, current, cb)
//   cb({ url }) | cb({ file: true }) | cb({ none: true }) | cb(null)

import QtQuick
import "../theme"
import "../ps" as Ps

FocusScope {
    id: root

    property real u: 1
    property var sounds: null
    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }

    property string kind: "poster"
    property var options: []
    property string current: ""
    // SteamGridDB's key is set (else a word on where to set it)
    property bool withKey: true
    property var callback: null
    property int index: 0

    anchors.fill: parent
    visible: false
    z: 25

    // the choices: the pictures, then Choose a picture…, then (a logo) none
    readonly property var items: options.map(o => ({ url: o.url, thumb: o.thumb || o.url, label: o.label || "" }))
        .concat([{ file: true, label: t("Choose a picture…") }])
        .concat(kind === "logo" ? [{ none: true, label: t("No logo: the name instead") }] : [])
    readonly property real cellW: (kind === "poster" ? 300 : kind === "logo" ? 420 : 500) * u
    readonly property real cellH: (kind === "poster" ? 300 : kind === "logo" ? 200 : 281) * u
    readonly property int columns: Math.max(1, Math.floor((width - 240 * u + 28 * u) / (cellW + 28 * u)))

    function play(s) { if (root.sounds && s) root.sounds.play(s); }
    function open(k, opts, cur, cb) {
        root.kind = k;
        root.options = opts || [];
        root.current = cur || "";
        root.callback = cb;
        const i = root.options.findIndex(o => o.url === cur);
        root.index = Math.max(0, i);
        root.visible = true;
        play(root.sounds && root.sounds.open);
        root.forceActiveFocus();
    }
    function finish(choice) {
        root.visible = false;
        const cb = root.callback;
        root.callback = null;
        if (cb) cb(choice);
    }
    function move(d) {
        const i = root.index + d;
        if (i < 0 || i >= root.items.length) { play(root.sounds && root.sounds.edge); return; }
        play(root.sounds && root.sounds.move);
        root.index = i;
    }

    Keys.onLeftPressed: move(-1)
    Keys.onRightPressed: move(1)
    Keys.onUpPressed: move(-root.columns)
    // down a row, or to the last one when the row below is shorter
    Keys.onDownPressed: move(Math.min(root.columns, root.items.length - 1 - root.index) || 1)
    Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) choose(); }
    Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) choose(); }
    Keys.onPressed: (event) => {
        const k = event.key;
        if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace || k === Qt.Key_Cancel) {
            play(root.sounds && root.sounds.back);
            finish(null);
            event.accepted = true;
        }
    }
    function choose() {
        const it = root.items[root.index];
        if (!it) return;
        play(root.sounds && root.sounds.select);
        finish(it.file ? { file: true } : it.none ? { none: true } : { url: it.url });
    }

    readonly property var hints: [{ button: "A", label: t("Choose") }, { button: "B", label: t("Back") }]

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.06, 0.06, 0.06, 0.97)
        MouseArea { anchors.fill: parent }
    }
    Text {
        x: 120 * root.u
        y: 52 * root.u
        text: root.kind === "poster" ? t("Choose a cover") : root.kind === "logo" ? t("Choose a logo") : t("Choose a background")
        color: PlaypexTheme.white
        font.family: ConsoleTheme.displayFont
        font.weight: Font.ExtraBold
        font.variableAxes: ({ "wght": 800 })
        font.pixelSize: Math.round(56 * root.u)
        font.letterSpacing: -0.03 * Math.round(56 * root.u)
    }
    Text {
        x: 120 * root.u
        y: 130 * root.u
        visible: root.options.length === 0 || !root.withKey
        text: root.options.length === 0 && root.withKey ? t("No pictures found for it: choose one from this console's files.")
            : t("Many more covers, banners and logos with a SteamGridDB key: Settings › Games.")
        color: PlaypexTheme.colorTextSecondary
        font.family: PlaypexTheme.fontBook
        font.pixelSize: Math.round(24 * root.u)
    }

    GridView {
        id: grid
        x: 120 * root.u
        y: 180 * root.u
        width: parent.width - 240 * root.u + 28 * root.u
        height: parent.height - y - 110 * root.u
        cellWidth: root.cellW + 28 * root.u
        cellHeight: root.cellH + 70 * root.u
        clip: true
        model: root.items
        currentIndex: root.index
        highlightRangeMode: GridView.ApplyRange
        preferredHighlightBegin: 20 * root.u
        preferredHighlightEnd: height - cellHeight
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool focused: root.index === index && root.activeFocus
            readonly property bool chosen: !!modelData.url && modelData.url === root.current
            width: root.cellW
            height: root.cellH + 56 * root.u

            Rectangle {
                id: frame
                width: root.cellW
                height: root.cellH
                radius: 22 * root.u
                color: root.kind === "logo" ? "#2a2622" : Qt.rgba(1, 1, 1, 0.06)
                clip: true
                scale: cell.focused ? 1.04 : 1
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Image {
                    anchors.fill: parent
                    anchors.margins: root.kind === "logo" ? 24 * root.u : 0
                    visible: !!cell.modelData.thumb
                    source: cell.modelData.thumb || ""
                    sourceSize.width: 640
                    fillMode: root.kind === "logo" ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                    verticalAlignment: root.kind === "poster" ? Image.AlignTop : Image.AlignVCenter
                    asynchronous: true
                }
                Image {
                    anchors.centerIn: parent
                    visible: !cell.modelData.thumb
                    width: 64 * root.u
                    height: width
                    sourceSize.width: 128
                    opacity: 0.6
                    source: Qt.resolvedUrl("../../icons/ui/" + (cell.modelData.file ? "image" : "trash") + ".svg")
                }
                // focused: a white ring; the one in use: a tick
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.width: cell.focused ? Math.max(3, Math.round(5 * root.u)) : 0
                    border.color: PlaypexTheme.white
                }
                Rectangle {
                    visible: cell.chosen
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 14 * root.u
                    width: 40 * root.u
                    height: width
                    radius: width / 2
                    color: PlaypexTheme.white
                    Image {
                        anchors.centerIn: parent
                        width: 26 * root.u
                        height: width
                        sourceSize.width: 64
                        source: Qt.resolvedUrl("../../icons/ui/check-ink.svg")
                    }
                }
            }
            Text {
                anchors.top: frame.bottom
                anchors.topMargin: 12 * root.u
                width: root.cellW
                elide: Text.ElideRight
                text: cell.modelData.label
                color: cell.focused ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.6)
                font.family: PlaypexTheme.fontBook
                font.pixelSize: Math.round(21 * root.u)
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { root.index = cell.index; root.choose(); }
            }
        }
    }
}
