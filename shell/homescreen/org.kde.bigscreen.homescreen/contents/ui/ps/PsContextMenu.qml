// A 10-foot context menu: the actions that don't earn a button of their own
// (a "More" pill opens it), in a dark panel beside the button that opened it.
// Up / Down move, A chooses, B closes; the mouse works too.
//
//   menu.open(button, [{ key, label, icon? }], at?)   at: a key to start on
//   onChosen: (key) => …      onClosed: …
//
// It fills its parent (put it last, over the screen) and takes the focus while
// open, giving it back to what had it when it closes.

import QtQuick
import "../theme"

FocusScope {
    id: root

    property real u: 1
    property var sounds: null
    property var translate: function (s) { return s; }
    property var items: []
    property int index: 0
    readonly property bool shown: state === "open"
    property Item returnFocus: null

    signal chosen(string key)
    signal closed()

    anchors.fill: parent
    visible: opacity > 0
    opacity: 0
    z: 50

    function play(s) { if (root.sounds && s) root.sounds.play(s); }

    function open(button, list, at) {
        root.items = list;
        const i = at ? list.findIndex(x => x.key === at) : -1;
        root.index = Math.max(0, i);
        root.returnFocus = root.Window.activeFocusItem;
        // beside the button: below it, or above when there's no room
        const p = button.mapToItem(root, 0, 0);
        const h = panel.implicitHeight;
        panel.x = Math.max(24 * u, Math.min(p.x, root.width - panel.width - 24 * u));
        const below = p.y + button.height + 18 * u;
        panel.below = below + h < root.height - 40 * u;
        panel.y = panel.below ? below : p.y - h - 18 * u;
        play(root.sounds && root.sounds.open);
        state = "open";
        root.forceActiveFocus();
    }
    function close() {
        if (state !== "open") return;
        state = "";
        if (root.returnFocus) root.returnFocus.forceActiveFocus();
        root.closed();
    }
    function choose() {
        const it = root.items[root.index];
        if (!it) return;
        play(root.sounds && root.sounds.select);
        root.close();
        root.chosen(it.key);
    }

    states: State {
        name: "open"
        PropertyChanges { target: root; opacity: 1 }
        PropertyChanges { target: panel; scale: 1 }
    }
    transitions: Transition {
        NumberAnimation { properties: "opacity,scale"; duration: 180; easing.type: Easing.OutCubic }
    }

    Keys.onUpPressed: {
        if (index > 0) { play(root.sounds && root.sounds.move); index--; } else play(root.sounds && root.sounds.edge);
    }
    Keys.onDownPressed: {
        if (index < items.length - 1) { play(root.sounds && root.sounds.move); index++; } else play(root.sounds && root.sounds.edge);
    }
    Keys.onLeftPressed: play(root.sounds && root.sounds.edge)
    Keys.onRightPressed: play(root.sounds && root.sounds.edge)
    Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) choose(); }
    Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) choose(); }
    Keys.onPressed: (event) => {
        const k = event.key;
        if (k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace || k === Qt.Key_Cancel
                || k === Qt.Key_Menu || k === Qt.Key_Space) {
            play(root.sounds && root.sounds.back);
            close();
            event.accepted = true;
        }
    }

    // what the buttons do while it's open (a screen's HintBar shows these)
    readonly property var hints: [
        { button: "A", label: root.translate("Select") },
        { button: "B", label: root.translate("Close") }
    ]

    // the screen behind, a little darker
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.35)
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Rectangle {
        id: panel
        property bool below: true
        width: Math.max(420 * root.u, list.implicitWidth + 24 * root.u)
        implicitHeight: list.implicitHeight + 24 * root.u
        height: implicitHeight
        radius: 26 * root.u
        color: Qt.rgba(0.11, 0.11, 0.11, 0.97)
        border.width: Math.max(1, Math.round(root.u))
        border.color: Qt.rgba(1, 1, 1, 0.1)
        scale: 0.94
        transformOrigin: below ? Item.TopLeft : Item.BottomLeft
        MouseArea { anchors.fill: parent }

        Column {
            id: list
            x: 12 * root.u
            y: 12 * root.u
            width: panel.width - 24 * root.u
            spacing: 4 * root.u

            Repeater {
                model: root.items
                Rectangle {
                    id: item
                    required property var modelData
                    required property int index
                    readonly property bool focused: index === root.index
                    width: list.width
                    implicitWidth: label.implicitWidth + 120 * root.u
                    height: 68 * root.u
                    radius: height / 2
                    color: focused ? PlaypexTheme.white : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Image {
                        id: glyph
                        x: 24 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!item.modelData.icon
                        width: 28 * root.u
                        height: width
                        sourceSize.width: 64
                        sourceSize.height: 64
                        source: item.modelData.icon
                            ? (String(item.modelData.icon).indexOf(":") >= 0 ? item.modelData.icon
                                : Qt.resolvedUrl("../../icons/ui/" + item.modelData.icon + (item.focused ? "-ink" : "") + ".svg"))
                            : ""
                    }
                    Text {
                        id: label
                        x: 72 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.label
                        color: item.focused ? PlaypexTheme.ink : PlaypexTheme.white
                        font.family: ConsoleTheme.displayFont
                        font.weight: Font.Medium
                        font.variableAxes: ({ "wght": 500 })
                        font.pixelSize: Math.round(26 * root.u)
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.index = item.index
                        onClicked: { root.index = item.index; root.choose(); }
                    }
                }
            }
        }
    }
}
