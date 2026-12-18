// Playpex home: the library. On the left, the categories (with how many
// apps each holds); on the right, the chosen category's apps A to Z in a
// grid of tiles. Up / Down on the left changes the category, Right goes into
// the grid, Left from the grid's first column comes back; OK opens; Back
// closes (the home asks back()).

import QtQuick
import "glyphs.js" as Glyphs
import "../theme"
import org.kde.kirigami as Kirigami

FocusScope {
    id: root

    property var apps: []               // {id, name, icon, category, running, poster?}
    property real u: 1
    property PsSounds sounds
    property var translate: function (s) { return s; }
    property string displayFont: ConsoleTheme.displayFont
    readonly property bool open: state === "open"

    // "all" or a category key
    property string filter: "all"
    readonly property var filters: [
        { key: "all", name: translate("Everything") },
        { key: "games", name: translate("Games") },
        { key: "watch", name: translate("Watch") },
        { key: "apps", name: translate("Apps") }
    ]
    readonly property var shown: filter === "all" ? apps : apps.filter(a => a.category === filter)

    signal launchRequested(string id)
    // X on an app: its More (the home's menu: add it to its row, its look)
    signal optionsRequested(var app, Item item)

    function show(category) {
        root.filter = category || "all";
        grid.currentIndex = 0;
        root.state = "open";
        if (shown.length > 0) {
            grid.forceActiveFocus();
        } else {
            rail.forceActiveFocus();
        }
    }

    function hide() {
        root.state = "";
    }

    // where the focused app's tile is, for the launch screen to grow from
    function currentRect(target) {
        const cell = grid.currentItem;
        const tile = cell ? cell.tileItem : null;
        return tile ? tile.mapToItem(target, 0, 0, tile.width, tile.height) : null;
    }

    function count(key) {
        return key === "all" ? apps.length : apps.filter(a => a.category === key).length;
    }

    visible: opacity > 0
    opacity: 0
    states: State {
        name: "open"
        PropertyChanges { target: root; opacity: 1 }
        PropertyChanges { target: sheet; y: 0 }
    }
    transitions: Transition {
        NumberAnimation { properties: "opacity,y"; duration: 320; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.055, 0.055, 0.06, 0.97)
    }

    Item {
        id: sheet
        width: parent.width
        height: parent.height
        y: 40 * root.u

        // ── left: the title and the categories ──
        Text {
            id: title
            x: 120 * root.u
            y: 96 * root.u
            text: root.translate("Library")
            color: PlaypexTheme.white
            font.family: root.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(64 * root.u)
            font.letterSpacing: -0.035 * Math.round(64 * root.u)
        }

        FocusScope {
            id: rail
            x: 120 * root.u
            y: title.y + title.height + 48 * root.u
            width: 380 * root.u
            height: railColumn.height

            readonly property int index: root.filters.findIndex(f => f.key === root.filter)

            function step(d) {
                const i = index + d;
                if (i < 0 || i >= root.filters.length) {
                    root.sounds.play(root.sounds.edge);
                    return;
                }
                root.sounds.play(root.sounds.move);
                root.filter = root.filters[i].key;
                grid.currentIndex = 0;
            }

            function enterGrid() {
                if (root.shown.length > 0) {
                    root.sounds.play(root.sounds.row);
                    grid.forceActiveFocus();
                } else {
                    root.sounds.play(root.sounds.edge);
                }
            }

            Keys.onUpPressed: step(-1)
            Keys.onDownPressed: step(1)
            Keys.onRightPressed: enterGrid()
            Keys.onReturnPressed: enterGrid()
            Keys.onLeftPressed: root.sounds.play(root.sounds.edge)

            Column {
                id: railColumn
                width: parent.width
                spacing: 6 * root.u

                Repeater {
                    model: root.filters

                    Item {
                        id: entry
                        required property var modelData
                        readonly property bool selected: modelData.key === root.filter
                        width: railColumn.width
                        height: 64 * root.u

                        // focus: a white bar beside the chosen category while the list has the focus
                        Rectangle {
                            x: -26 * root.u
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(2, Math.round(4 * root.u))
                            height: 34 * root.u
                            radius: width / 2
                            color: PlaypexTheme.white
                            visible: entry.selected && rail.activeFocus
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.modelData.name
                            color: PlaypexTheme.white
                            opacity: entry.selected ? 1 : 0.45
                            font.family: root.displayFont
                            font.weight: Font.DemiBold
                            font.variableAxes: ({ "wght": 600 })
                            font.pixelSize: Math.round(34 * root.u)
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.count(entry.modelData.key)
                            color: Qt.rgba(1, 1, 1, entry.selected ? 0.7 : 0.35)
                            font.family: PlaypexTheme.fontBook
                            font.pixelSize: Math.round(24 * root.u)
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                root.filter = entry.modelData.key;
                                grid.currentIndex = 0;
                                rail.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }

        // ── right: the apps ──
        GridView {
            id: grid
            objectName: "libraryGrid"
            readonly property int columns: 5
            x: 600 * root.u
            y: title.y + 6 * root.u
            width: parent.width - x - 110 * root.u
            height: parent.height - y
            clip: true
            cellWidth: Math.floor(width / columns)
            cellHeight: cellWidth * 1.16
            model: root.shown
            keyNavigationEnabled: false
            // the range below scrolls to the highlight, which the view moves
            // only while it follows the current item (no highlight is drawn:
            // the tile shows its focus); with false the grid never scrolled
            highlightFollowsCurrentItem: true
            preferredHighlightBegin: cellHeight * 0.1
            preferredHighlightEnd: height - cellHeight * 1.1
            highlightRangeMode: GridView.ApplyRange
            highlightMoveDuration: 260
            cacheBuffer: cellHeight * 4

            function step(dx, dy) {
                const n = count;
                const col = currentIndex % columns;
                if (dx < 0 && col === 0) {
                    root.sounds.play(root.sounds.row);
                    rail.forceActiveFocus();
                    return;
                }
                let i = currentIndex + dx + dy * columns;
                if (dx !== 0 && (col + dx >= columns || i < 0 || i >= n)) {
                    root.sounds.play(root.sounds.edge);
                    return;
                }
                if (dy !== 0 && (i < 0 || i >= n)) {
                    if (dy > 0 && Math.floor(currentIndex / columns) < Math.floor((n - 1) / columns)) {
                        i = n - 1;          // a shorter last row: its last tile
                    } else {
                        root.sounds.play(root.sounds.edge);
                        return;
                    }
                }
                root.sounds.play(dy !== 0 ? root.sounds.row : root.sounds.move);
                currentIndex = i;
            }

            function launchCurrent(event) {
                if (!event.isAutoRepeat && currentItem) {
                    // the home plays the launch (or switch) sound
                    root.launchRequested(currentItem.appId);
                }
            }

            Keys.onLeftPressed: step(-1, 0)
            Keys.onRightPressed: step(1, 0)
            Keys.onUpPressed: step(0, -1)
            Keys.onDownPressed: step(0, 1)
            Keys.onReturnPressed: (event) => launchCurrent(event)
            Keys.onEnterPressed: (event) => launchCurrent(event)
            Keys.onPressed: (event) => {
                if (InputMode.isX(event.key) && currentItem) {
                    root.optionsRequested(currentItem.modelData, currentItem);
                    event.accepted = true;
                }
            }

            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property string appId: modelData.id
                readonly property bool current: GridView.isCurrentItem && grid.activeFocus
                readonly property Item tileItem: tile
                width: grid.cellWidth
                height: grid.cellHeight

                PsTile {
                    id: tile
                    u: root.u
                    width: grid.cellWidth * 0.7
                    height: width
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: grid.cellHeight * 0.08
                    // an app's line icon on glass, a game's picture (ps/glyphs.js)
                    readonly property var face: Glyphs.face(cell.modelData)
                    iconSource: cell.modelData.icon
                    poster: face.poster
                    glyph: face.glyph
                    running: !!cell.modelData.running
                    current: cell.current
                    scale: cell.current ? 1.08 : 1
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                }

                Text {
                    anchors.top: tile.bottom
                    anchors.topMargin: 22 * root.u
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width * 0.9
                    horizontalAlignment: Text.AlignHCenter
                    text: cell.modelData.name
                    elide: Text.ElideRight
                    color: cell.current ? PlaypexTheme.white : PlaypexTheme.colorTextMuted
                    font.family: PlaypexTheme.fontBook
                    font.pixelSize: Math.round(21 * root.u)
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        grid.forceActiveFocus();
                        if (grid.currentIndex === cell.index) {
                            root.launchRequested(cell.appId);
                        } else {
                            grid.currentIndex = cell.index;
                        }
                    }
                }
            }
        }

        // an empty category says so
        Text {
            visible: root.shown.length === 0
            x: grid.x
            y: grid.y + 20 * root.u
            width: 700 * root.u
            wrapMode: Text.WordWrap
            text: root.translate("Nothing here yet. Apps you install show up in their category.")
            color: PlaypexTheme.colorTextMuted
            font.family: PlaypexTheme.fontBook
            font.pixelSize: Math.round(26 * root.u)
        }
    }
}
