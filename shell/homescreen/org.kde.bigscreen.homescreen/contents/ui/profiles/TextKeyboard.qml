// Playpex's on-screen keyboard (apps/tv/src/app/text-keyboard), for the
// console: a full-screen panel with a title, the text, A–Z and 0–9 in rows
// of nine, then Space, Delete, Clear and Done. Arrows move, A types, B
// (Back, Escape) cancels; a real keyboard types straight into it.
// `password`: what a Wi-Fi password needs: small letters, capitals and
// symbols (the first wide key changes between them), hidden as dots until
// Show, and kept as typed (no capitals added, spaces kept).

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"

FocusScope {
    id: root

    property string title: ""
    property string placeholder: ""
    property string value: ""
    property int maxLength: 30
    // on-screen keys are capitals: capitalise word starts (names)
    property bool capitalizeWords: true
    property string doneLabel: "Done"
    property var sounds: null
    property bool password: false
    // the password's keys: 0 small letters, 1 capitals, 2 symbols
    property int keyLayer: 0
    property bool reveal: false
    onVisibleChanged: if (visible) { keyLayer = 0; reveal = false; fRow = 0; fCol = 0; }

    signal done(string value)
    signal cancelled()

    readonly property var layers: [
        "abcdefghijklmnopqrstuvwxyz1234567890",
        "ABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890",
        "!@#$%^&*()-_=+[]{};:'\",.<>/?\\|`~§°€£"
    ]
    readonly property var keys: (root.password ? layers[root.keyLayer] : "ABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890").split("")
    readonly property var wide: root.password ? ["layer", "space", "del", "show", "done"] : ["space", "del", "clear", "done"]
    readonly property var layerNames: ["ABC", "#+=", "abc"]
    readonly property int columns: 9
    readonly property int gridRows: Math.ceil(keys.length / columns)
    // where the focus is: a grid key (row < gridRows) or a wide key
    property int fRow: 0
    property int fCol: 0

    function play(effect) {
        if (root.sounds) root.sounds.play(effect);
    }

    function type(text) {
        if (root.value.length >= root.maxLength) {
            return;
        }
        if (root.password) {
            root.value += text;
            return;
        }
        if (text === " " && (!root.value || root.value.endsWith(" "))) {
            return;
        }
        const wordStart = !root.value || root.value.endsWith(" ");
        if (text.length === 1 && /[A-Z]/.test(text)) {
            text = root.capitalizeWords && wordStart ? text : text.toLowerCase();
        }
        root.value += text;
    }

    function press(key) {
        switch (key) {
        case "space": type(" "); break;
        case "del": root.value = root.value.slice(0, -1); break;
        case "clear": root.value = ""; break;
        case "layer": root.keyLayer = (root.keyLayer + 1) % root.layers.length; break;
        case "show": root.reveal = !root.reveal; break;
        case "done": root.done(root.password ? root.value : root.value.trim()); break;
        default: type(key);
        }
    }

    function focusedKey() {
        return fRow < gridRows ? keys[fRow * columns + fCol] : wide[fCol];
    }

    function move(dx, dy) {
        let r = fRow, c = fCol;
        if (dy !== 0) {
            if (r < gridRows && r + dy === gridRows) {
                c = Math.min(wide.length - 1, Math.floor(c * wide.length / columns));
            } else if (r === gridRows && dy < 0) {
                c = Math.min(columns - 1, Math.round(c * columns / wide.length + 1));
            }
            r += dy;
        } else {
            c += dx;
        }
        const width = r < gridRows ? Math.min(columns, keys.length - r * columns) : wide.length;
        if (r < 0 || r > gridRows || c < 0 || c >= width) {
            play(sounds && sounds.edge);
            return;
        }
        play(sounds && sounds.move);
        fRow = r;
        fCol = c;
    }

    Keys.onLeftPressed: move(-1, 0)
    Keys.onRightPressed: move(1, 0)
    Keys.onUpPressed: move(0, -1)
    Keys.onDownPressed: move(0, 1)
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
            play(sounds && sounds.back);
            root.cancelled();
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Select) {
            if (!event.isAutoRepeat) {
                play(sounds && sounds.select);
                press(focusedKey());
            }
        } else if (event.key === Qt.Key_Backspace) {
            press("del");
        } else if (root.password && event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
            if (root.value.length < root.maxLength) root.value += event.text;
        } else if (event.text.length === 1 && /[\p{L}\p{N} '\-&.]/u.test(event.text)) {
            // a real keyboard: as typed, no capitalising
            if (root.value.length < root.maxLength) root.value += event.text;
        } else {
            return;
        }
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.scrimPanel
    }

    Column {
        anchors.centerIn: parent

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.title
            color: PlaypexTheme.colorText
            font.family: PlaypexTheme.fontBold
            font.weight: PlaypexTheme.fontBoldWeight
            font.pixelSize: PlaypexTheme.textTitle
        }
        Item { width: 1; height: PlaypexTheme.dp(26) }

        // the text, underlined, with a blinking caret
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(PlaypexTheme.dp(520), Math.min(PlaypexTheme.dp(640), shown.implicitWidth + PlaypexTheme.dp(46)))
            height: shown.implicitHeight + PlaypexTheme.dp(28)

            Row {
                anchors.centerIn: parent
                Text {
                    id: shown
                    text: !root.value ? root.placeholder
                        : root.password && !root.reveal ? "\u2022".repeat(root.value.length) : root.value
                    color: root.value ? PlaypexTheme.colorText : PlaypexTheme.colorTextFaint
                    font.family: PlaypexTheme.fontBook
                    font.weight: PlaypexTheme.fontBookWeight
                    font.pixelSize: PlaypexTheme.textTitle
                }
                Rectangle {
                    id: caret
                    anchors.verticalCenter: parent.verticalCenter
                    width: PlaypexTheme.dp(2)
                    height: PlaypexTheme.dp(30)
                    color: PlaypexTheme.white
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        PropertyAction { value: 1 }
                        PauseAnimation { duration: 500 }
                        PropertyAction { value: 0 }
                        PauseAnimation { duration: 500 }
                    }
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: PlaypexTheme.dp(2)
                color: PlaypexTheme.white
            }
        }
        Item { width: 1; height: PlaypexTheme.dp(26) }

        Grid {
            id: grid
            anchors.horizontalCenter: parent.horizontalCenter
            columns: root.columns
            spacing: PlaypexTheme.dp(8)

            Repeater {
                model: root.keys
                Key {
                    required property string modelData
                    required property int index
                    width: PlaypexTheme.dp(62)
                    label: modelData
                    focused: root.activeFocus && root.fRow * root.columns + root.fCol === index && root.fRow < root.gridRows
                    onClicked: root.press(modelData)
                }
            }
        }
        Item { width: 1; height: PlaypexTheme.dp(8) }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: PlaypexTheme.dp(8)

            Repeater {
                model: root.wide
                Key {
                    required property string modelData
                    required property int index
                    width: (grid.width - PlaypexTheme.dp(8) * (root.wide.length - 1)) / root.wide.length
                    primary: modelData === "done"
                    label: modelData === "clear" ? "Clear" : modelData === "done" ? root.doneLabel
                        : modelData === "layer" ? root.layerNames[root.keyLayer]
                        : modelData === "show" ? (root.reveal ? "Hide" : "Show") : ""
                    icon: modelData === "space" ? "spacebar" : modelData === "del" ? "keyboardDelete" : ""
                    focused: root.activeFocus && root.fRow === root.gridRows && root.fCol === index
                    onClicked: root.press(modelData)
                }
            }
        }
    }

    component Key: Rectangle {
        id: key
        property string label: ""
        property string icon: ""
        property bool primary: false
        property bool focused: false
        signal clicked()
        height: PlaypexTheme.dp(54)
        radius: PlaypexTheme.radiusS
        color: focused ? PlaypexTheme.colorFocus : primary ? PlaypexTheme.surface3 : PlaypexTheme.surface1
        scale: focused ? PlaypexTheme.zoomKey : 1
        z: focused ? 1 : 0
        Behavior on scale { NumberAnimation { duration: PlaypexTheme.durQuick } }
        Behavior on color { ColorAnimation { duration: PlaypexTheme.durQuick } }

        Text {
            anchors.centerIn: parent
            visible: key.icon === ""
            text: key.label
            color: key.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSoft
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: PlaypexTheme.textBody
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            visible: key.icon !== ""
            height: PlaypexTheme.dp(22)
            width: height * 2
            source: key.icon ? Qt.resolvedUrl("../../icons/" + key.icon + ".svg") : ""
            isMask: true
            color: key.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSoft
        }
        MouseArea {
            anchors.fill: parent
            onClicked: key.clicked()
        }
    }
}
