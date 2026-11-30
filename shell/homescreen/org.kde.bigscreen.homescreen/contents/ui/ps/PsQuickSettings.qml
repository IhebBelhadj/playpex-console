// Quick settings: a row of frosted tiles above the tabs (Up from the tabs;
// PsHome pulls the home down under it). Volume, the sound output, the
// screen's brightness, Wi-Fi, Bluetooth, Power. While the tabs have the
// focus they stay out of sight: a small glass tab hangs from the top edge
// instead (an arrow up, and the sound, Wi-Fi and Bluetooth at a glance).
//
// Left / right move between the tiles. A on Volume or Brightness: left and
// right then change it (A or B when done; X mutes the volume). A on Sound
// output or Power: a menu of the choices. A on Wi-Fi or Bluetooth: its settings.
// B or Down: back to the tabs (B through the home's Back). Only the look and the keys live here: the
// home's owner (HomeScreen) gives the values and does the changes.

import QtQuick
import "../theme"

FocusScope {
    id: root

    property real u: 1
    property var sounds: null
    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }

    // the frosted glass (PsHome's shared copy of its backdrop)
    property var glassSource: null
    property Item glassBehind: null
    // 0 hidden … 1 shown (PsHome animates it)
    property real reveal: 0
    // 0 … 1: the tab at the top edge saying they're there (the tabs have the
    // focus: Up opens them)
    property real peek: 0

    // the values: -1 when there's none to change
    property real volume: -1
    property bool muted: false
    // [{ id, name, current }]
    property var outputs: []
    property real brightness: -1
    // the network in use ("" when none)
    property string network: ""
    // Bluetooth: an adapter there, on, and what's connected (names)
    property bool bluetoothAvailable: false
    property bool bluetoothOn: false
    property var bluetoothDevices: []

    signal volumeRequested(real value)
    signal muteRequested(bool muted)
    signal outputRequested(string id)
    signal brightnessRequested(real value)
    signal networkRequested()
    signal bluetoothRequested()
    // "sleep", "restart", "off"
    signal powerRequested(string action)
    signal closed()

    property int index: 0
    // left and right change the value of the focused tile (Volume, Brightness)
    property bool adjusting: false

    readonly property var currentOutput: outputs.find(o => o.current) || null
    readonly property var tiles: [
        { key: "volume", icon: root.muted || root.volume === 0 ? "volume-muted" : "volume", title: t("Volume"),
          level: root.volume < 0 ? -1 : root.muted ? 0 : root.volume,
          value: root.volume < 0 ? t("No sound output") : root.muted ? t("Muted") : "" },
        { key: "output", icon: "speaker", title: t("Sound output"), level: -1,
          value: root.currentOutput ? root.currentOutput.name : t("None") },
        { key: "brightness", icon: "brightness", title: t("Brightness"), level: root.brightness,
          value: root.brightness < 0 ? t("Not on this screen") : "" },
        { key: "wifi", icon: "wifi", title: t("Wi-Fi"), level: -1,
          value: root.network || t("Not connected") },
        { key: "bluetooth", icon: "bluetooth", title: t("Bluetooth"), level: -1,
          value: !root.bluetoothAvailable ? t("Not on this console")
               : !root.bluetoothOn ? t("Off")
               : root.bluetoothDevices.length === 1 ? root.bluetoothDevices[0]
               : root.bluetoothDevices.length > 1 ? t("%1 connected").replace("%1", root.bluetoothDevices.length)
               : t("On") },
        { key: "power", icon: "power", title: t("Power"), level: -1, value: t("Sleep, restart, turn off") }
    ]
    readonly property var current: tiles[index]

    readonly property var hints: menu.shown ? menu.hints
        : adjusting ? [{ button: "← →", label: current.key === "volume" ? t("Volume") : t("Brightness") },
                       { button: "A", label: t("Done") }]
                      .concat(current.key === "volume" ? [{ button: "X", label: root.muted ? t("Unmute") : t("Mute") }] : [])
        : [{ button: "A", label: current.key === "volume" || current.key === "brightness" ? t("Change")
                                : current.key === "wifi" ? t("Wi-Fi settings")
                                : current.key === "bluetooth" ? t("Bluetooth settings") : t("Choose") },
           { button: "B", label: t("Back") }]

    function play(s) { if (root.sounds && s) root.sounds.play(s); }

    function open() {
        root.adjusting = false;
        root.forceActiveFocus();
    }
    // one step back: the adjusting, else the whole (the home's Back calls it)
    function back() {
        play(root.sounds && root.sounds.back);
        if (root.adjusting) root.adjusting = false;
        else root.closed();
    }
    readonly property bool menuShown: menu.shown
    function closeMenu() { play(root.sounds && root.sounds.back); menu.close(); }
    function close() {
        root.adjusting = false;
        play(root.sounds && root.sounds.back);
        root.closed();
    }

    function move(d) {
        const i = root.index + d;
        if (i < 0 || i >= root.tiles.length) { play(root.sounds && root.sounds.edge); return; }
        play(root.sounds && root.sounds.move);
        root.index = i;
    }
    function step(d) {
        const k = root.current.key;
        const from = k === "volume" ? (root.muted ? 0 : root.volume) : root.brightness;
        const v = Math.max(0, Math.min(1, Math.round(from * 20 + d) / 20));
        if (v === from) { play(root.sounds && root.sounds.edge); return; }
        play(root.sounds && root.sounds.move);
        if (k === "volume") root.volumeRequested(v);
        else root.brightnessRequested(v);
    }
    function choose() {
        const k = root.current.key;
        if (k === "volume" || k === "brightness") {
            if (root.current.level < 0) { play(root.sounds && root.sounds.edge); return; }
            play(root.sounds && root.sounds.select);
            root.adjusting = !root.adjusting;
        } else if (k === "output") {
            if (root.outputs.length === 0) { play(root.sounds && root.sounds.edge); return; }
            menu.open(tileRepeater.itemAt(root.index),
                      root.outputs.map(o => ({ key: "out:" + o.id, label: o.name, icon: o.current ? "check" : "" })),
                      root.currentOutput ? "out:" + root.currentOutput.id : "");
        } else if (k === "wifi") {
            play(root.sounds && root.sounds.select);
            root.networkRequested();
        } else if (k === "bluetooth") {
            play(root.sounds && root.sounds.select);
            root.bluetoothRequested();
        } else if (k === "power") {
            menu.open(tileRepeater.itemAt(root.index), [
                { key: "power:sleep", label: t("Sleep"), icon: "pause" },
                { key: "power:restart", label: t("Restart"), icon: "restart" },
                { key: "power:off", label: t("Turn off"), icon: "sys-power" }
            ]);
        }
    }

    Keys.onLeftPressed: adjusting ? step(-1) : move(-1)
    Keys.onRightPressed: adjusting ? step(1) : move(1)
    Keys.onUpPressed: play(root.sounds && root.sounds.edge)
    Keys.onDownPressed: adjusting ? (root.adjusting = false) : close()
    Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) choose(); }
    Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) choose(); }
    Keys.onPressed: (event) => {
        const k = event.key;
        // Back is the home's (PsHome.stepBack → back()): one press, one step
        if (InputMode.isX(k) && root.current.key === "volume" && root.volume >= 0) {
            play(root.sounds && root.sounds.select);
            root.muteRequested(!root.muted);
            event.accepted = true;
        }
    }
    onActiveFocusChanged: if (!activeFocus && !menu.shown) root.adjusting = false

    Row {
        id: row
        x: 120 * root.u
        // hidden above; shown at 88
        y: (-150 + 238 * root.reveal) * root.u
        spacing: 26 * root.u
        opacity: root.reveal
        visible: root.reveal > 0.001
        // the tiles share the width between the margins, 312 at most
        readonly property real tileWidth: Math.min(312 * root.u,
            (root.width - 240 * root.u - spacing * (root.tiles.length - 1)) / root.tiles.length)

        Repeater {
            id: tileRepeater
            model: root.tiles

            Item {
                id: tile
                required property var modelData
                required property int index
                readonly property bool focused: index === root.index && root.activeFocus
                readonly property bool live: modelData.level >= 0 || (modelData.key !== "volume" && modelData.key !== "brightness")
                readonly property color fg: focused ? PlaypexTheme.ink : PlaypexTheme.white
                width: Math.round(row.tileWidth)
                height: Math.round(184 * root.u)
                scale: focused ? 1.03 : 1
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                GlassPane {
                    anchors.fill: parent
                    radius: 26 * root.u
                    source: root.glassSource
                    behind: root.glassBehind
                    remap: root.reveal + tile.x
                    opacity: tile.focused ? 0 : 1
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 26 * root.u
                    color: PlaypexTheme.white
                    opacity: tile.focused ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }
                // adjusting: a ring round it
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -9 * root.u
                    radius: 34 * root.u
                    color: "transparent"
                    border.width: Math.max(2, Math.round(4 * root.u))
                    border.color: PlaypexTheme.white
                    opacity: tile.focused && root.adjusting ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }

                Item {
                    anchors.fill: parent
                    opacity: tile.live ? 1 : 0.5

                    Image {
                        x: 26 * root.u
                        y: 24 * root.u
                        width: 36 * root.u
                        height: width
                        sourceSize.width: 96
                        sourceSize.height: 96
                        source: Themes.iconFrom(Qt.resolvedUrl("../../icons/ui/"), "sys-" + tile.modelData.icon + (tile.focused ? "-ink" : ""))
                    }
                    Text {
                        x: 26 * root.u
                        y: 82 * root.u
                        width: parent.width - 52 * root.u
                        text: tile.modelData.title
                        elide: Text.ElideRight
                        color: tile.fg
                        font.family: ConsoleTheme.displayFont
                        font.weight: Font.DemiBold
                        font.variableAxes: ({ "wght": 600 })
                        font.pixelSize: Math.round(27 * root.u)
                    }
                    // a level: a bar and its number
                    Item {
                        visible: tile.modelData.level >= 0 && tile.modelData.value === ""
                        x: 26 * root.u
                        y: 136 * root.u
                        width: parent.width - 52 * root.u
                        height: 26 * root.u
                        Rectangle {
                            id: track
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 60 * root.u
                            height: (root.adjusting && tile.focused ? 12 : 8) * root.u
                            radius: height / 2
                            color: tile.focused ? Qt.rgba(0.078, 0.078, 0.078, 0.14) : Qt.rgba(1, 1, 1, 0.22)
                            Behavior on height { NumberAnimation { duration: 160 } }
                            Rectangle {
                                width: Math.max(parent.height, parent.width * Math.max(0, tile.modelData.level))
                                height: parent.height
                                radius: height / 2
                                color: tile.fg
                                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            }
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: Math.round(Math.max(0, tile.modelData.level) * 100)
                            color: tile.fg
                            font.family: ConsoleTheme.displayFont
                            font.weight: Font.DemiBold
                            font.variableAxes: ({ "wght": 600 })
                            font.pixelSize: Math.round(26 * root.u)
                            font.features: ({ "tnum": 1 })
                        }
                    }
                    // otherwise a word on it
                    Text {
                        visible: !(tile.modelData.level >= 0 && tile.modelData.value === "")
                        x: 26 * root.u
                        y: 134 * root.u
                        width: parent.width - 52 * root.u
                        text: tile.modelData.value
                        elide: Text.ElideRight
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: Math.round(18 * root.u)
                        color: tile.focused ? Qt.rgba(0.078, 0.078, 0.078, 0.62) : Qt.rgba(1, 1, 1, 0.72)
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: Math.round(22 * root.u)
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.forceActiveFocus();
                        root.index = tile.index;
                        root.choose();
                    }
                }
            }
        }
    }

    // ── folded: a tab hanging from the top edge, the way up ──
    // An arrow, then the sound, Wi-Fi and Bluetooth as they are (dimmed when
    // off): a glance at the state, and the tiles' place, without the tiles.
    Item {
        id: notch
        visible: root.peek > 0.001
        anchors.horizontalCenter: parent.horizontalCenter
        width: notchRow.width + 48 * root.u
        height: 50 * root.u
        // it comes down from above the edge, and goes back up as they open
        y: -(height + 6 * root.u) * (1 - root.peek)
        opacity: Math.min(1, root.peek * 1.6)

        // only its lower corners round: the pane runs on above the edge
        GlassPane {
            x: 0
            y: -radius
            width: parent.width
            height: parent.height + radius
            radius: 24 * root.u
            source: root.glassSource
            behind: root.glassBehind
            remap: root.peek
            edge: 0.22
        }

        Row {
            id: notchRow
            anchors.centerIn: parent
            spacing: 18 * root.u

            Image {
                id: arrow
                anchors.verticalCenter: parent.verticalCenter
                width: 20 * root.u
                height: width
                sourceSize.width: 64
                sourceSize.height: 64
                source: Themes.iconFrom(Qt.resolvedUrl("../../icons/ui/"), "up")
                transform: Translate { id: arrowLift }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(1, Math.round(root.u))
                height: 20 * root.u
                color: Qt.rgba(1, 1, 1, 0.22)
            }
            Repeater {
                model: [
                    { icon: root.muted || root.volume === 0 ? "volume-muted" : "volume", on: root.volume >= 0 },
                    { icon: "wifi", on: root.network !== "" },
                    { icon: "bluetooth", on: root.bluetoothOn, hidden: !root.bluetoothAvailable }
                ]
                Image {
                    required property var modelData
                    visible: !modelData.hidden
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22 * root.u
                    height: width
                    sourceSize.width: 64
                    sourceSize.height: 64
                    opacity: modelData.on ? 0.92 : 0.38
                    source: Themes.iconFrom(Qt.resolvedUrl("../../icons/ui/"), "sys-" + modelData.icon)
                }
            }
        }

        // once it's down: the arrow lifts twice, pointing the way
        SequentialAnimation {
            id: arrowNudge
            PauseAnimation { duration: 360 }
            SequentialAnimation {
                loops: 2
                NumberAnimation { target: arrowLift; property: "y"; to: -6 * root.u; duration: 190; easing.type: Easing.OutQuad }
                NumberAnimation { target: arrowLift; property: "y"; to: 0; duration: 280; easing.type: Easing.OutBounce }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.forceActiveFocus()
        }
    }
    property bool peeking: false
    onPeekingChanged: {
        if (peeking && !PlaypexTheme.reduceMotion) arrowNudge.restart();
        else { arrowNudge.stop(); arrowLift.y = 0; }
    }

    // the choices of Sound output and Power
    PsContextMenu {
        id: menu
        u: root.u
        sounds: root.sounds
        translate: root.translate
        // focus back on the tiles (a scope's forceActiveFocus would give it
        // to the menu again)
        onClosed: { menu.focus = false; root.forceActiveFocus(); }
        onChosen: (key) => {
            if (key.indexOf("out:") === 0) root.outputRequested(key.slice(4));
            else if (key.indexOf("power:") === 0) root.powerRequested(key.slice(6));
        }
    }
}
