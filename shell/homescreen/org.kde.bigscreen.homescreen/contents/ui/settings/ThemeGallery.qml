// Settings › Display › Theme: the themes as a row of previews (docs/themes.md,
// "A preview gallery"). Each card is the theme's preview.png, else its ground
// with its accent; under it its name and maker, and "Current" on the one in
// use. Left / Right move (as the home's row), A applies, X removes a theme
// the user installed (asked first), B goes back to Settings.
//
//   open()                 shows it, on the current theme
//   applied(id)            A on a card
//   removeRequested(id)    X, then Remove
//   closed()               B

import QtQuick
import "../theme"
import "../ps" as Ps

FocusScope {
    id: root

    property var themes: []
    property string currentId: ""
    property bool soundsEnabled: true
    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }

    signal applied(string id)
    signal removeRequested(string id)
    signal closed()

    property bool active: false
    property int index: 0
    // the "Remove <name>?" question is up; 0 Remove, 1 Cancel (where it starts)
    property bool asking: false
    property int answer: 0

    readonly property var focused: index >= 0 && index < themes.length ? themes[index] : null
    readonly property string focusedId: focused ? focused.id : ""
    readonly property bool removable: !!focused && focused.origin === "user"
    readonly property real u: height / 1080

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    function open() {
        root.asking = false;
        root.index = Math.max(0, root.themes.findIndex(x => x.id === root.currentId));
        root.active = true;
        root.forceActiveFocus();
    }
    function close() {
        root.asking = false;
        root.active = false;
        root.closed();
    }
    // the list changed (a theme removed): stay on a card that's there
    onThemesChanged: if (index >= themes.length) index = Math.max(0, themes.length - 1)

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    Keys.onPressed: (event) => {
        const k = event.key;
        const ok = k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Select;
        const back = k === Qt.Key_Escape || k === Qt.Key_Back || k === Qt.Key_Backspace || k === Qt.Key_Cancel;
        if (root.asking) {
            if (back) { sounds.play(sounds.back); root.asking = false; }
            else if (k === Qt.Key_Left || k === Qt.Key_Right) {
                const a = root.answer + (k === Qt.Key_Left ? -1 : 1);
                if (a < 0 || a > 1) sounds.play(sounds.edge);
                else { sounds.play(sounds.move); root.answer = a; }
            } else if (ok) {
                if (event.isAutoRepeat) { event.accepted = true; return; }
                const id = root.focusedId;
                root.asking = false;
                if (root.answer === 0) { sounds.play(sounds.select); root.removeRequested(id); }
                else sounds.play(sounds.back);
            } else return;
        } else if (back) {
            sounds.play(sounds.back);
            root.close();
        } else if (k === Qt.Key_Left || k === Qt.Key_Right) {
            const i = root.index + (k === Qt.Key_Left ? -1 : 1);
            if (i < 0 || i >= root.themes.length) { sounds.play(sounds.edge); cards.bump(i < 0 ? -1 : 1); }
            else { sounds.play(sounds.move); root.index = i; }
        } else if (ok) {
            if (event.isAutoRepeat) { event.accepted = true; return; }
            if (!root.focused) return;
            sounds.play(sounds.select);
            root.applied(root.focusedId);
        } else if (InputMode.isX(k)) {
            if (!root.removable) { sounds.play(sounds.edge); }
            else { sounds.play(sounds.select); root.answer = 1; root.asking = true; }
        } else {
            return;
        }
        event.accepted = true;
    }

    // ── the ground: Settings stays faintly behind ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
        opacity: 0.94
    }

    Text {
        id: heading
        x: 120 * root.u
        y: 120 * root.u
        text: root.t("Themes")
        color: PlaypexTheme.white
        font.family: PlaypexTheme.fontBold
        font.weight: PlaypexTheme.fontBoldWeight
        font.pixelSize: Math.round(56 * root.u)
    }
    Text {
        anchors.left: heading.left
        anchors.top: heading.bottom
        anchors.topMargin: 12 * root.u
        text: root.t("The home's look, its sounds, its music and its start")
        color: PlaypexTheme.colorTextSecondary
        font.family: PlaypexTheme.fontBook
        font.pixelSize: Math.round(26 * root.u)
    }

    // ── the row: the focused card stays at the left margin, as on the home ──
    Item {
        id: cards
        y: 380 * root.u
        width: root.width
        height: cardH + 140 * root.u

        readonly property real cardW: Math.round(400 * root.u)
        readonly property real cardH: Math.round(225 * root.u)
        readonly property real gap: Math.round(40 * root.u)
        property real nudge: 0
        function bump(dir) { bumpAnim.from = dir * 14 * root.u; bumpAnim.restart(); }
        NumberAnimation { id: bumpAnim; target: cards; property: "nudge"; to: 0; duration: 260; easing.type: Easing.OutBack }

        Item {
            id: strip
            x: 120 * root.u - root.index * (cards.cardW + cards.gap) + cards.nudge
            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            Repeater {
                model: root.themes
                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool isFocused: index === root.index
                    readonly property bool isCurrent: modelData.id === root.currentId
                    x: index * (cards.cardW + cards.gap)
                    width: cards.cardW
                    height: cards.cardH
                    // the ones passed go, as on the home's row
                    opacity: index < root.index ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                    // the picture: the preview, else the theme's ground and accent
                    Item {
                        id: face
                        anchors.fill: parent
                        scale: card.isFocused ? 1.06 : 1
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        opacity: card.isFocused ? 1 : 0.62
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        Rectangle {
                            id: panel
                            anchors.fill: parent
                            radius: 14 * root.u
                            color: card.modelData.colors.ground
                            clip: true
                            border.width: Math.max(1, root.u)
                            border.color: Qt.rgba(1, 1, 1, 0.1)

                            // no preview: a light in the accent, low on the ground
                            Rectangle {
                                visible: !preview.visible
                                width: parent.width * 0.5
                                height: 4 * root.u
                                radius: height / 2
                                x: 28 * root.u
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 28 * root.u
                                color: card.modelData.colors.accent
                            }
                            Rectangle {
                                visible: !preview.visible
                                width: parent.width * 0.22
                                height: 4 * root.u
                                radius: height / 2
                                x: 28 * root.u
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 44 * root.u
                                color: card.modelData.colors.glass
                                opacity: 0.35
                            }
                            Image {
                                id: preview
                                anchors.fill: parent
                                source: card.modelData.preview || ""
                                visible: status === Image.Ready
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: cards.cardW * 1.1
                            }
                        }
                        // the focus: a white ring, as on the home's tiles
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -6 * root.u
                            radius: panel.radius + 6 * root.u
                            color: "transparent"
                            border.width: Math.round(4 * root.u)
                            border.color: PlaypexTheme.white
                            opacity: card.isFocused ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }
                    }

                    Text {
                        id: name
                        objectName: "cardName"
                        // names come from theme files: never rich text
                        textFormat: Text.PlainText
                        anchors.top: parent.bottom
                        anchors.topMargin: 34 * root.u
                        width: parent.width
                        elide: Text.ElideRight
                        text: card.modelData.name
                        color: card.isFocused ? PlaypexTheme.white : PlaypexTheme.colorTextSecondary
                        font.family: PlaypexTheme.fontBold
                        font.weight: PlaypexTheme.fontBoldWeight
                        font.pixelSize: Math.round(30 * root.u)
                    }
                    Text {
                        objectName: "cardAuthor"
                        textFormat: Text.PlainText
                        anchors.top: name.bottom
                        anchors.topMargin: 6 * root.u
                        width: parent.width
                        elide: Text.ElideRight
                        text: card.isCurrent
                            ? (card.modelData.author ? root.t("Current") + ", " + card.modelData.author : root.t("Current"))
                            : card.modelData.author
                        color: card.isCurrent ? ConsoleTheme.accent : PlaypexTheme.colorTextSecondary
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: Math.round(24 * root.u)
                    }
                }
            }
        }
    }

    Ps.HintBar {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        u: root.u
        visible: !root.asking
        hints: {
            const h = [{ button: "A", label: root.t("Use this theme") }];
            if (root.removable) h.push({ button: "X", label: root.t("Remove") });
            h.push({ button: "B", label: root.t("Back") });
            return h;
        }
    }

    // ── "Remove <name>?" ──
    Item {
        anchors.fill: parent
        visible: opacity > 0
        opacity: root.asking ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.6) }
        Column {
            anchors.centerIn: parent
            spacing: 18 * root.u
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                objectName: "askTitle"
                textFormat: Text.PlainText
                text: root.t("Remove %1?").replace("%1", root.focused ? root.focused.name : "")
                color: PlaypexTheme.white
                font.family: PlaypexTheme.fontBold
                font.weight: PlaypexTheme.fontBoldWeight
                font.pixelSize: Math.round(40 * root.u)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.t("It's deleted from this console.")
                color: PlaypexTheme.colorTextSecondary
                font.family: PlaypexTheme.fontBook
                font.pixelSize: Math.round(24 * root.u)
            }
            Item { width: 1; height: 18 * root.u }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 20 * root.u
                Ps.PsPill { u: root.u; text: root.t("Remove"); focused: root.asking && root.answer === 0 }
                Ps.PsPill { u: root.u; text: root.t("Cancel"); focused: root.asking && root.answer === 1 }
            }
        }
    }
}
