// Playpex control center: what the controller's Home button opens over
// whatever runs, in the manner of a console's quick menu. The game stays in
// view above; a panel rises along the bottom:
//
//   the focused card's name, with Close beside it for a running app (reached
//   with Up; A on the card itself switches to it). Holding X on a card
//   closes its app too.
//   the cards: Home, then each running app (its poster when it has one)
//   at the right, past the last card, the tray: what you control without
//   leaving the game (Sound now: A, then left and right; a music player later)
//   the quick controls (Search, Controller, Keyboard, Sound, Wi-Fi, Edit
//   home, Settings, Screenshot, Power), reached with Down; the time at the right
//
// It opens on the app you came from, so A takes you straight back. B or Home
// closes it. The hint bar (top right of the panel) says what the buttons do.
//
// It knows nothing of Plasma: HomeOverlayWindow.qml feeds it `cards` and
// `controls` and carries out what it asks for.

import QtQuick
import "../theme"
import "../profiles" as Profiles
import "../notify" as NotifyUi
import org.kde.kirigami as Kirigami

FocusScope {
    id: root

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    // {key, name, icon, poster? (square art), running?}; Home first
    property var cards: []
    // {key, name, icon, on?: bool (a switch), hidden?: bool}
    property var controls: []
    property bool soundsEnabled: true
    property var translate: function (s) { return s; }
    // the sound card in the tray: 0–1 (1 = 100%), below 0 when there is no output
    property real volume: -1
    // the screen's brightness, 0..1 (-1: this screen has none to change)
    property real brightness: -1
    property bool muted: false
    // the Downloads card (in the tray, left of Sound, while something downloads)
    property int downloadCount: 0
    property string downloadTitle: ""
    property string downloadStatus: ""
    property real downloadProgress: 0

    signal cardActivated(string key)
    signal cardCloseRequested(string key)
    signal controlActivated(string key)
    signal closeRequested()
    signal volumeRequested(real volume)
    signal brightnessRequested(real value)
    signal downloadsRequested()

    // the recent notifications (notify/Notify.qml's history), newest first,
    // and how many are unread: the Notifications control opens them, at the
    // top right where they came in
    property var notifications: []
    property int unread: 0
    signal notificationActivated(var n)
    signal notificationsCleared()
    signal notificationsOpened()
    property bool listOpen: false
    function openNotifications() {
        root.listOpen = true;
        notifList.index = 0;
        notifList.forceActiveFocus();
        root.notificationsOpened();
    }
    function closeNotifications() {
        root.listOpen = false;
        controlRow.forceActiveFocus();
    }

    readonly property real u: height / 1080
    readonly property real side: 120 * u
    readonly property var shownControls: controls.filter(c => !c.hidden)
    readonly property bool shown: state === "open"
    readonly property var currentCard: cards[Math.min(cardRow.index, cards.length - 1)]

    readonly property color ink: PlaypexTheme.ink
    readonly property color amber: ConsoleTheme.accent
    readonly property color dim: Qt.rgba(1, 1, 1, 0.58)

    // going to a card (an app, or Home): its sound, the card grows as the
    // panel sinks (the window hides the menu once it is asked)
    property string leavingKey: ""
    function go(key) {
        sounds.play(sounds.swap);
        root.leavingKey = key;
        root.cardActivated(key);
    }

    function open() {
        root.leavingKey = "";
        sounds.play(sounds.open);
        cardRow.index = cards.length > 1 ? 1 : 0;    // the app you came from, else Home
        controlRow.index = 0;
        options.index = 0;
        root.listOpen = false;
        state = "open";
        cardRow.forceActiveFocus();
    }

    function close() {
        tray.adjusting = false;
        cardRow.holdProgress = 0;
        state = "";
    }

    // closes the focused card's app (Close, or X held on the card)
    function closeCurrent() {
        if (!currentCard || !currentCard.running) {
            return;
        }
        sounds.play(sounds.back);
        root.cardCloseRequested(currentCard.key);
        cardRow.forceActiveFocus();
    }

    // the tray card in focus, by name (what it changes)
    readonly property string trayTitle: tray.current === "downloads" ? translate("Downloads")
        : tray.current === "brightness" ? translate("Brightness") : translate("Sound")
    readonly property string trayThing: tray.current === "brightness" ? "brightness" : "volume"

    // what the controller's buttons do here
    readonly property var hints: {
        const h = [];
        const t = translate;
        if (root.listOpen) {
            const n = root.notifications[notifList.index];
            if (n && n.action) h.push({ button: "A", label: t("Open") });
            if (root.notifications.length) h.push({ button: "X", label: t("Clear all") });
            h.push({ button: "B", label: t("Back") });
        } else if (tray.activeFocus) {
            h.push({ button: "A", label: tray.onDownloads ? t("Open downloads") : tray.adjusting ? t("Done")
                : root.trayThing === "brightness" ? t("Change brightness") : t("Change volume") });
            h.push({ button: "B", label: tray.adjusting ? t("Done") : t("Back") });
        } else if (options.activeFocus) {
            if (options.items.length) h.push({ button: "A", label: t("Close app") });
            h.push({ button: "B", label: t("Back") });
        } else if (controlRow.activeFocus) {
            h.push({ button: "A", label: t("Select") });
            h.push({ button: "B", label: t("Back") });
        } else if (currentCard) {
            h.push({ button: "A", label: currentCard.key === "home" ? t("Go home") : t("Switch to") });
            if (currentCard.running) h.push({ button: "X", label: t("Hold to close"), hold: true });
            h.push({ button: "B", label: t("Back") });
        }
        return h;
    }

    // mouse or keys: the hints follow (theme/InputMode.qml)
    InputWatcher {}
    Keys.onShortcutOverride: (event) => {
        InputMode.key(event.key);
        event.accepted = false;
    }

    PsSounds {
        id: sounds
        enabled: root.soundsEnabled
    }

    // one motion: the panel rises as the scrim comes in
    opacity: 0
    states: State {
        name: "open"
        PropertyChanges { target: root; opacity: 1 }
        PropertyChanges { target: panel; rise: 0 }
    }
    transitions: Transition {
        NumberAnimation { properties: "opacity,rise"; duration: 240; easing.type: Easing.OutCubic }
    }

    // B: a step back inside the menu (done adjusting; from the tray, the
    // options or the controls, back to the cards); true when it took one.
    // On the cards there is none: the menu closes. The overlay's window-wide
    // Back handler asks this first (it sees B before any item here).
    function back() {
        if (root.listOpen) {
            sounds.play(sounds.back);
            root.closeNotifications();
            return true;
        }
        if (tray.adjusting) {
            sounds.play(sounds.back);
            tray.adjusting = false;
            return true;
        }
        if (tray.activeFocus || options.activeFocus || controlRow.activeFocus) {
            sounds.play(sounds.back);
            cardRow.forceActiveFocus();
            return true;
        }
        return false;
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Meta || event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R) {
            sounds.play(sounds.back);
            root.closeRequested();
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back || event.key === Qt.Key_Backspace || event.key === Qt.Key_Cancel) {
            if (!root.back()) {
                sounds.play(sounds.back);
                root.closeRequested();
            }
            event.accepted = true;
        }
    }

    // ── the game, dimmed: still there, just behind the menu ──
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.22) }
            GradientStop { position: 0.5; color: Qt.rgba(0, 0, 0, 0.42) }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.6) }
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    // ── the panel ──
    Item {
        id: panel
        width: root.width
        height: 500 * root.u
        property real rise: 40 * root.u
        y: root.height - height + rise

        // ink, coming in softly at the top edge
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(PlaypexTheme.ink, 0) }
                GradientStop { position: 0.13; color: Qt.alpha(PlaypexTheme.ink, 0.92) }
                GradientStop { position: 1; color: Qt.alpha(PlaypexTheme.ink, 0.97) }
            }
        }
        MouseArea { anchors.fill: parent }    // clicks on the panel stay on it

        // ── the focused card's name, and its options ──
        Row {
            id: header
            x: root.side
            y: 36 * root.u
            height: 56 * root.u
            spacing: 36 * root.u

            // a new name comes in with a short fade and slide, the way the focus went
            transform: Translate { id: headerShift }
            ParallelAnimation {
                id: headerSwap
                NumberAnimation { target: header; property: "opacity"; from: 0.2; to: 1; duration: 220; easing.type: Easing.OutCubic }
                NumberAnimation { target: headerShift; property: "x"; from: 10 * root.u; to: 0; duration: 280; easing.type: Easing.OutQuint }
            }

            Text {
                id: cardName
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, root.width * 0.45)
                text: tray.activeFocus ? root.trayTitle : root.currentCard ? root.currentCard.name : ""
                onTextChanged: headerSwap.restart()
                elide: Text.ElideRight
                color: PlaypexTheme.white
                font.family: ConsoleTheme.displayFont
                font.weight: Font.ExtraBold
                font.variableAxes: ({ "wght": 800 })
                font.pixelSize: Math.round(42 * root.u)
                font.letterSpacing: -0.025 * Math.round(42 * root.u)
            }

            // in the tray, what the buttons do instead of options
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: tray.activeFocus && !tray.onDownloads
                text: root.trayThing === "brightness"
                    ? (tray.adjusting ? root.translate("Left and right change the brightness. Press A when you're done.")
                                      : root.translate("Press A to change the brightness"))
                    : (tray.adjusting ? root.translate("Left and right change the volume. Press A when you're done.")
                                      : root.translate("Press A to change the volume"))
                color: root.dim
                font.family: PlaypexTheme.fontBook
                font.pixelSize: Math.round(22 * root.u)
            }

            FocusScope {
                id: options
                visible: !tray.activeFocus
                anchors.verticalCenter: parent.verticalCenter
                width: optionRow.width
                height: 48 * root.u

                property int index: 0
                readonly property var items: root.currentCard && root.currentCard.running
                    ? [{ key: "close", name: root.translate("Close") }] : []

                function activate() {
                    const item = items[index];
                    if (!item || !root.currentCard) {
                        return;
                    }
                    if (item.key === "close") {
                        root.closeCurrent();
                    }
                }

                Keys.onLeftPressed: { if (index > 0) { sounds.play(sounds.move); index--; } else sounds.play(sounds.edge); }
                Keys.onRightPressed: { if (index < items.length - 1) { sounds.play(sounds.move); index++; } else sounds.play(sounds.edge); }
                Keys.onUpPressed: sounds.play(sounds.edge)
                Keys.onDownPressed: { sounds.play(sounds.row); cardRow.forceActiveFocus(); }
                Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) activate(); }

                Row {
                    id: optionRow
                    spacing: 14 * root.u

                    Repeater {
                        model: options.items

                        Rectangle {
                            id: option
                            required property var modelData
                            required property int index
                            readonly property bool focused: options.activeFocus && options.index === index
                            width: optionLabel.implicitWidth + 48 * root.u
                            height: 48 * root.u
                            radius: height / 2
                            color: focused ? PlaypexTheme.white : "transparent"
                            border.width: focused ? 0 : Math.max(1, Math.round(1.5 * root.u))
                            border.color: Qt.rgba(1, 1, 1, 0.28)
                            Behavior on color { ColorAnimation { duration: 140 } }
                            Text {
                                id: optionLabel
                                anchors.centerIn: parent
                                text: option.modelData.name
                                color: option.focused ? root.ink : PlaypexTheme.white
                                font.family: PlaypexTheme.fontBook
                                font.weight: Font.Medium
                                font.pixelSize: Math.round(21 * root.u)
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { options.index = option.index; options.activate(); }
                            }
                        }
                    }
                }
            }
        }

        // ── the hints, right of the name ──
        HintBar {
            anchors.right: parent.right
            y: header.y + header.height / 2 - height / 2 - 8 * root.u
            width: parent.width / 2
            u: root.u
            ground: false
            hints: root.hints
            holdProgress: cardRow.holdProgress
        }

        // ── Home and the running apps ──
        FocusScope {
            id: cardRow
            x: root.side
            y: 116 * root.u
            width: tray.x - x - 40 * root.u
            height: 180 * root.u

            property int index: 0

            function step(d) {
                const i = index + d;
                if (i >= root.cards.length && tray.visible) {
                    // past the last app: the tray
                    sounds.play(sounds.move);
                    tray.index = 0;
                    tray.forceActiveFocus();
                    return;
                }
                if (i < 0 || i >= root.cards.length) {
                    sounds.play(sounds.edge);
                    return;
                }
                sounds.play(sounds.move);
                index = i;
                options.index = 0;
            }

            Keys.onLeftPressed: step(-1)
            Keys.onRightPressed: step(1)
            Keys.onUpPressed: {
                if (options.items.length) {
                    sounds.play(sounds.row);
                    options.forceActiveFocus();
                } else {
                    sounds.play(sounds.edge);
                }
            }
            Keys.onDownPressed: { sounds.play(sounds.row); controlRow.forceActiveFocus(); }
            Keys.onReturnPressed: (event) => {
                if (!event.isAutoRepeat && root.currentCard) {
                    root.go(root.currentCard.key);
                }
            }

            // X held (the Menu key) on a running app's card closes it: the
            // card shrinks and a ring fills round X in the hints as you hold
            property real holdProgress: 0
            NumberAnimation {
                id: holdAnim
                target: cardRow
                property: "holdProgress"
                to: 1
                duration: 700
                onFinished: {
                    if (cardRow.holdProgress >= 1) {
                        cardRow.holdProgress = 0;
                        root.closeCurrent();
                    }
                }
            }
            NumberAnimation { id: holdRelease; target: cardRow; property: "holdProgress"; to: 0; duration: 160 }
            Keys.onPressed: (event) => {
                if (!InputMode.isX(event.key)) return;
                event.accepted = true;
                if (event.isAutoRepeat || !root.currentCard || !root.currentCard.running) return;
                holdRelease.stop();
                holdAnim.restart();
            }
            Keys.onReleased: (event) => {
                if (!InputMode.isX(event.key) || event.isAutoRepeat) return;
                event.accepted = true;
                if (holdAnim.running) {
                    holdAnim.stop();
                    holdRelease.restart();
                }
            }
            onActiveFocusChanged: if (!activeFocus) { holdAnim.stop(); holdProgress = 0; }

            Row {
                height: parent.height
                spacing: 22 * root.u

                Repeater {
                    model: root.cards

                    Item {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property bool selected: index === cardRow.index
                        readonly property bool focused: selected && cardRow.activeFocus
                        width: (selected ? 180 : 136) * root.u
                        height: width
                        y: cardRow.height - height      // bottoms on one line
                        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                        PsTile {
                            anchors.fill: parent
                            u: root.u
                            iconSource: card.modelData.icon || ""
                            poster: card.modelData.poster || ""
                            glyph: card.modelData.glyph || ""
                            mono: card.modelData.key === "home"
                            tint: "#3a3a3e"
                            current: card.focused
                            opacity: card.selected ? 1 : 0.55
                            scale: root.leavingKey === card.modelData.key ? 1.14 : card.selected ? 1 - 0.12 * cardRow.holdProgress : 1
                            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: 180 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                cardRow.index = card.index;
                                cardRow.forceActiveFocus();
                                root.go(card.modelData.key);
                            }
                        }
                    }
                }
            }
        }

        // ── the tray, at the right: what runs while you're elsewhere ──
        // Downloads (while something downloads), Sound; a music player joins
        // them later.
        FocusScope {
            id: tray
            visible: slots.length > 0
            anchors.right: parent.right
            anchors.rightMargin: root.side
            y: cardRow.y
            width: trayRow.width
            height: cardRow.height

            readonly property bool hasSound: root.volume >= 0
            readonly property bool hasDownloads: root.downloadCount > 0
            readonly property bool hasBrightness: root.brightness >= 0
            // the cards shown, in order
            readonly property var slots: (hasDownloads ? ["downloads"] : [])
                .concat(hasSound ? ["sound"] : []).concat(hasBrightness ? ["brightness"] : [])
            property int index: 0
            readonly property string current: slots[Math.min(index, slots.length - 1)] || ""
            // the card in focus stays in focus when another one comes or goes
            // (a download ending while the sound is being changed)
            property string held: ""
            onCurrentChanged: if (current !== held && held !== "" && slots.indexOf(held) < 0) adjusting = false
            onSlotsChanged: {
                const i = slots.indexOf(held);
                if (i >= 0) index = i;
                else adjusting = false;
            }
            onIndexChanged: held = slots[Math.min(index, slots.length - 1)] || ""
            readonly property bool onDownloads: current === "downloads"
            // three cards: narrower, so the apps keep their room
            readonly property real cardWidth: (slots.length > 2 ? 340 : 420) * root.u

            // A on Sound or Brightness: left and right then change it
            property bool adjusting: false
            readonly property real step: 0.05

            function nudge(d) {
                if (current === "brightness") {
                    // never below 5%: a black screen can't be seen to be undone
                    const b = Math.max(0.05, Math.min(1, Math.round(root.brightness / step + d) * step));
                    if (Math.abs(b - root.brightness) < 0.001) {
                        sounds.play(sounds.edge);
                        return;
                    }
                    sounds.play(sounds.move);
                    root.brightnessRequested(b);
                    return;
                }
                const v = Math.max(0, Math.min(1, Math.round((root.muted ? 0 : root.volume) / step + d) * step));
                if (v === root.volume && !root.muted) {
                    sounds.play(sounds.edge);
                    return;
                }
                sounds.play(sounds.move);
                root.volumeRequested(v);
            }

            onActiveFocusChanged: if (!activeFocus) adjusting = false

            Keys.onLeftPressed: {
                if (adjusting) {
                    nudge(-1);
                } else if (index > 0) {
                    sounds.play(sounds.move);
                    index = index - 1;
                } else {
                    sounds.play(sounds.move);
                    cardRow.forceActiveFocus();
                }
            }
            Keys.onRightPressed: {
                if (adjusting) {
                    nudge(1);
                } else if (index < slots.length - 1) {
                    sounds.play(sounds.move);
                    index = index + 1;
                } else {
                    sounds.play(sounds.edge);
                }
            }
            Keys.onUpPressed: sounds.play(sounds.edge)
            Keys.onDownPressed: {
                if (adjusting) {
                    sounds.play(sounds.edge);
                } else {
                    sounds.play(sounds.row);
                    controlRow.forceActiveFocus();
                }
            }
            Keys.onReturnPressed: (event) => {
                if (event.isAutoRepeat) {
                    return;
                }
                sounds.play(sounds.select);
                if (onDownloads) {
                    root.downloadsRequested();
                } else {
                    adjusting = !adjusting;
                }
            }
            // B while adjusting: done, the menu stays
            Keys.onPressed: (event) => {
                if (adjusting && (event.key === Qt.Key_Escape || event.key === Qt.Key_Back
                        || event.key === Qt.Key_Backspace || event.key === Qt.Key_Cancel)) {
                    sounds.play(sounds.back);
                    adjusting = false;
                    event.accepted = true;
                }
            }

            Row {
                id: trayRow
                height: parent.height
                spacing: 22 * root.u

            // ── Downloads: the first one running, and how far it all is ──
            Rectangle {
                id: downloadsCard
                visible: tray.hasDownloads
                readonly property bool focused: tray.activeFocus && tray.onDownloads
                width: tray.cardWidth
                height: parent.height
                radius: 25 * root.u
                color: focused ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                border.width: focused ? Math.max(2, Math.round(3 * root.u)) : Math.max(1, Math.round(root.u))
                border.color: focused ? PlaypexTheme.white : PlaypexTheme.surface1
                Behavior on color { ColorAnimation { duration: 160 } }

                MouseArea {
                    anchors.fill: parent
                    onClicked: { tray.index = 0; tray.forceActiveFocus(); root.downloadsRequested(); }
                }

                Kirigami.Icon {
                    x: 32 * root.u
                    y: 30 * root.u
                    width: 36 * root.u
                    height: width
                    isMask: true
                    color: PlaypexTheme.white
                    source: Themes.iconFrom(Qt.resolvedUrl("../../icons/"), "download")
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 32 * root.u
                    y: 16 * root.u
                    text: Math.floor(root.downloadProgress * 100) + "%"
                    color: PlaypexTheme.white
                    font.family: ConsoleTheme.displayFont
                    font.weight: Font.ExtraBold
                    font.variableAxes: ({ "wght": 800 })
                    font.pixelSize: Math.round(64 * root.u)
                    font.letterSpacing: -0.03 * Math.round(64 * root.u)
                    font.features: { "tnum": 1 }
                }
                Column {
                    x: 32 * root.u
                    width: parent.width - 64 * root.u
                    y: parent.height - height - 50 * root.u
                    spacing: 2 * root.u
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.downloadTitle
                        color: PlaypexTheme.white
                        font.family: PlaypexTheme.fontBold
                        font.weight: PlaypexTheme.fontBoldWeight
                        font.pixelSize: Math.round(22 * root.u)
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.downloadStatus
                        color: root.dim
                        font.family: PlaypexTheme.fontBook
                        font.weight: PlaypexTheme.fontBookWeight
                        font.pixelSize: Math.round(18 * root.u)
                        font.features: { "tnum": 1 }
                    }
                }
                Item {
                    x: 32 * root.u
                    width: parent.width - 64 * root.u
                    height: 6 * root.u
                    y: parent.height - height - 31 * root.u
                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: Qt.rgba(1, 1, 1, 0.16)
                    }
                    Rectangle {
                        width: Math.max(height, parent.width * root.downloadProgress)
                        height: parent.height
                        radius: height / 2
                        color: ConsoleTheme.accent
                        Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                    }
                }
            }

            Rectangle {
                id: soundCard
                visible: tray.hasSound
                readonly property bool focused: tray.activeFocus && tray.current === "sound"
                readonly property real level: root.muted ? 0 : Math.max(0, Math.min(1, root.volume))
                width: tray.cardWidth
                height: parent.height
                radius: 25 * root.u
                color: focused ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                border.width: focused ? Math.max(2, Math.round(3 * root.u)) : Math.max(1, Math.round(root.u))
                border.color: focused ? PlaypexTheme.white : PlaypexTheme.surface1
                Behavior on color { ColorAnimation { duration: 160 } }

                MouseArea {
                    anchors.fill: parent
                    onClicked: { tray.index = tray.slots.indexOf("sound"); tray.forceActiveFocus(); }
                }

                Kirigami.Icon {
                    x: 32 * root.u
                    y: 30 * root.u
                    width: 36 * root.u
                    height: width
                    isMask: true
                    color: PlaypexTheme.white
                    source: soundCard.level === 0 ? "audio-volume-muted-symbolic"
                        : soundCard.level < 0.34 ? "audio-volume-low-symbolic"
                        : soundCard.level < 0.67 ? "audio-volume-medium-symbolic"
                        : "audio-volume-high-symbolic"
                }

                // the level, large: what you are changing
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 32 * root.u
                    y: 16 * root.u
                    text: Math.round(soundCard.level * 100)
                    color: PlaypexTheme.white
                    font.family: ConsoleTheme.displayFont
                    font.weight: Font.ExtraBold
                    font.variableAxes: ({ "wght": 800 })
                    font.pixelSize: Math.round(64 * root.u)
                    font.letterSpacing: -0.03 * Math.round(64 * root.u)
                    font.features: { "tnum": 1 }
                }

                // the bar: thicker, with a knob, while it is being changed
                Item {
                    id: bar
                    x: 32 * root.u
                    width: parent.width - 64 * root.u
                    height: 24 * root.u
                    y: parent.height - height - 34 * root.u
                    property real thickness: (tray.adjusting && soundCard.focused ? 10 : 6) * root.u
                    Behavior on thickness { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: bar.thickness
                        radius: height / 2
                        color: Qt.rgba(1, 1, 1, 0.16)
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(height, parent.width * soundCard.level)
                        height: bar.thickness
                        radius: height / 2
                        color: PlaypexTheme.white
                        visible: soundCard.level > 0
                        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        visible: tray.adjusting && soundCard.focused
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width * soundCard.level - width / 2
                        width: 24 * root.u
                        height: width
                        radius: width / 2
                        color: PlaypexTheme.white
                        border.width: Math.max(2, Math.round(3 * root.u))
                        border.color: root.ink
                        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }
                }
            }

            // ── Brightness: the screen's, like the sound ──
            Rectangle {
                id: brightnessCard
                visible: tray.hasBrightness
                readonly property bool focused: tray.activeFocus && tray.current === "brightness"
                readonly property real level: Math.max(0, Math.min(1, root.brightness))
                width: tray.cardWidth
                height: parent.height
                radius: 25 * root.u
                color: focused ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                border.width: focused ? Math.max(2, Math.round(3 * root.u)) : Math.max(1, Math.round(root.u))
                border.color: focused ? PlaypexTheme.white : PlaypexTheme.surface1
                Behavior on color { ColorAnimation { duration: 160 } }

                MouseArea {
                    anchors.fill: parent
                    onClicked: { tray.index = tray.slots.indexOf("brightness"); tray.forceActiveFocus(); }
                }

                Image {
                    x: 32 * root.u
                    y: 30 * root.u
                    width: 36 * root.u
                    height: width
                    sourceSize.width: width
                    sourceSize.height: height
                    source: Themes.iconFrom(Qt.resolvedUrl("../../icons/ui/"), "sys-brightness")
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 32 * root.u
                    y: 16 * root.u
                    text: Math.round(brightnessCard.level * 100)
                    color: PlaypexTheme.white
                    font.family: ConsoleTheme.displayFont
                    font.weight: Font.ExtraBold
                    font.variableAxes: ({ "wght": 800 })
                    font.pixelSize: Math.round(64 * root.u)
                    font.letterSpacing: -0.03 * Math.round(64 * root.u)
                    font.features: { "tnum": 1 }
                }

                Item {
                    id: brightBar
                    x: 32 * root.u
                    width: parent.width - 64 * root.u
                    height: 24 * root.u
                    y: parent.height - height - 34 * root.u
                    property real thickness: (tray.adjusting && brightnessCard.focused ? 10 : 6) * root.u
                    Behavior on thickness { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: brightBar.thickness
                        radius: height / 2
                        color: Qt.rgba(1, 1, 1, 0.16)
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(height, parent.width * brightnessCard.level)
                        height: brightBar.thickness
                        radius: height / 2
                        color: PlaypexTheme.white
                        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        visible: tray.adjusting && brightnessCard.focused
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width * brightnessCard.level - width / 2
                        width: 24 * root.u
                        height: width
                        radius: width / 2
                        color: PlaypexTheme.white
                        border.width: Math.max(2, Math.round(3 * root.u))
                        border.color: root.ink
                        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }
                }
            }
            }
        }

        // the line between "where to go" and "what to change"
        Rectangle {
            x: root.side
            y: 322 * root.u
            width: root.width - 2 * root.side
            height: Math.max(1, Math.round(root.u))
            color: Qt.rgba(1, 1, 1, 0.1)
        }

        // ── the quick controls ──
        FocusScope {
            id: controlRow
            x: root.side
            y: 346 * root.u
            width: controlsLayout.width
            height: 100 * root.u

            property int index: 0
            readonly property var current: root.shownControls[Math.min(index, root.shownControls.length - 1)]

            function step(d) {
                const i = index + d;
                if (i < 0 || i >= root.shownControls.length) {
                    sounds.play(sounds.edge);
                    return;
                }
                sounds.play(sounds.move);
                index = i;
            }

            Keys.onLeftPressed: step(-1)
            Keys.onRightPressed: step(1)
            Keys.onUpPressed: { sounds.play(sounds.row); cardRow.forceActiveFocus(); }
            Keys.onDownPressed: sounds.play(sounds.edge)
            Keys.onReturnPressed: (event) => {
                if (!event.isAutoRepeat && current) {
                    sounds.play(sounds.select);
                    if (current.key === "notifications") root.openNotifications();
                    else root.controlActivated(current.key);
                }
            }

            Row {
                id: controlsLayout
                spacing: 18 * root.u

                Repeater {
                    model: root.shownControls

                    Item {
                        id: control
                        required property var modelData
                        required property int index
                        readonly property bool focused: index === controlRow.index && controlRow.activeFocus
                        readonly property bool isSwitch: modelData.on !== undefined
                        width: 64 * root.u
                        height: controlRow.height

                        Rectangle {
                            id: disc
                            width: parent.width
                            height: width
                            radius: width / 2
                            color: control.focused ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.09)
                            scale: control.focused ? 1.08 : 1
                            Behavior on color { ColorAnimation { duration: 140 } }
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                visible: !control.modelData.avatar
                                width: 28 * root.u
                                height: width
                                // a theme's icons/ctl-<key>.svg, else the system's icon
                                source: Themes.icon("ctl-" + control.modelData.key, control.modelData.icon || "")
                                isMask: true
                                color: control.focused ? root.ink : PlaypexTheme.white
                            }
                            // the profile: its picture in the disc (white around it when focused)
                            Profiles.ProfileAvatar {
                                anchors.fill: parent
                                anchors.margins: control.focused ? 4 * root.u : 0
                                visible: !!control.modelData.avatar
                                avatar: control.modelData.avatar || ""
                                radius: width / 2
                            }
                            // Notifications: how many are unread
                            Loader {
                                active: control.modelData.key === "notifications"
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: -6 * root.u
                                sourceComponent: Rectangle {
                                    objectName: "notifBadge"
                                    visible: root.unread > 0
                                    width: Math.max(28 * root.u, badgeText.implicitWidth + 14 * root.u)
                                    height: 28 * root.u
                                    radius: height / 2
                                    color: root.amber
                                    border.width: Math.max(1, Math.round(2.5 * root.u))
                                    border.color: root.ink
                                    Text {
                                        id: badgeText
                                        objectName: "notifBadgeText"
                                        anchors.centerIn: parent
                                        text: root.unread > 99 ? "99+" : String(root.unread)
                                        color: root.ink
                                        font.family: PlaypexTheme.fontBold
                                        font.weight: PlaypexTheme.fontBoldWeight
                                        font.pixelSize: Math.round(18 * root.u)
                                    }
                                }
                            }
                            // a switch that is on: amber means "on"
                            Rectangle {
                                visible: control.isSwitch && control.modelData.on
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: -2 * root.u
                                width: 14 * root.u
                                height: width
                                radius: width / 2
                                color: root.amber
                                border.width: Math.max(1, Math.round(2.5 * root.u))
                                border.color: root.ink
                            }
                        }
                        // only the focused control is named: the row stays a row of shapes
                        Text {
                            visible: control.focused
                            anchors.top: disc.bottom
                            anchors.topMargin: 12 * root.u
                            x: 0
                            text: control.isSwitch
                                ? control.modelData.name + " " + (control.modelData.on ? root.translate("on") : root.translate("off"))
                                : control.modelData.name
                            color: PlaypexTheme.white
                            font.family: PlaypexTheme.fontBook
                            font.weight: Font.Medium
                            font.pixelSize: Math.round(19 * root.u)
                        }
                        MouseArea {
                            anchors.fill: disc
                            onClicked: {
                                controlRow.index = control.index;
                                controlRow.forceActiveFocus();
                                if (control.modelData.key === "notifications") root.openNotifications();
                                else root.controlActivated(control.modelData.key);
                            }
                        }
                    }
                }
            }
        }

        // ── the time, at the far end of the controls ──
        Text {
            id: clock
            anchors.right: parent.right
            anchors.rightMargin: root.side
            y: controlRow.y + (64 * root.u - height) / 2
            color: PlaypexTheme.white
            font.family: PlaypexTheme.fontBook
            font.weight: Font.Medium
            font.pixelSize: Math.round(30 * root.u)
            function tick() {
                clock.text = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat));
            }
            Component.onCompleted: tick()
            Timer { interval: 10000; running: root.shown; repeat: true; triggeredOnStart: true; onTriggered: clock.tick() }
        }
    }

    // ── the recent notifications: at the top right, above the panel ──
    FocusScope {
        id: notifList
        objectName: "notifList"
        visible: root.listOpen
        x: root.width - root.side * 0.6 - 560 * root.u
        y: 56 * root.u
        width: 560 * root.u
        height: panel.y - y - 24 * root.u

        property int index: 0

        Keys.onUpPressed: {
            if (index > 0) { sounds.play(sounds.move); index--; } else sounds.play(sounds.edge);
        }
        Keys.onDownPressed: {
            if (index < root.notifications.length - 1) { sounds.play(sounds.move); index++; } else sounds.play(sounds.edge);
        }
        Keys.onLeftPressed: sounds.play(sounds.edge)
        Keys.onRightPressed: sounds.play(sounds.edge)
        // A: what it's about (a download's: Downloads); one with nothing to
        // open stays where it is
        function activate() {
            const n = root.notifications[index];
            if (!n || !n.action) {
                sounds.play(sounds.edge);
                return;
            }
            sounds.play(sounds.select);
            root.notificationActivated(n);
        }
        Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) activate(); }
        Keys.onPressed: (event) => {
            if ((InputMode.isX(event.key) || event.key === Qt.Key_X) && !event.isAutoRepeat && root.notifications.length) {
                sounds.play(sounds.back);
                root.notificationsCleared();
                notifList.index = 0;
                event.accepted = true;
            }
        }

        // as many as fit above the panel; the rest scroll, the focused one
        // always in view (the ring sits 7u outside its card: room kept for it)
        ListView {
            id: view
            objectName: "notifView"
            anchors.fill: parent
            anchors.margins: -8 * root.u
            topMargin: 8 * root.u
            bottomMargin: 8 * root.u
            clip: true
            interactive: false
            spacing: 12 * root.u
            model: root.notifications
            currentIndex: notifList.index
            highlightFollowsCurrentItem: false
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            Behavior on contentY { enabled: !PlaypexTheme.reduceMotion; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            delegate: Item {
                required property var modelData
                required property int index
                readonly property bool focused: index === notifList.index && notifList.activeFocus
                width: view.width
                height: entry.height
                NotifyUi.NotifyBanner {
                    id: entry
                    x: 8 * root.u
                    u: root.u
                    still: true
                    notification: parent.modelData
                    opacity: parent.focused ? 1 : 0.72
                }
                // the focus: a white ring just outside the card
                Rectangle {
                    visible: parent.focused
                    anchors.fill: entry
                    anchors.margins: -7 * root.u
                    radius: 18 * root.u + 7 * root.u
                    color: "transparent"
                    border.width: 3 * root.u
                    border.color: PlaypexTheme.white
                }
                MouseArea {
                    anchors.fill: entry
                    onClicked: { notifList.index = parent.index; notifList.activate(); }
                }
            }
        }

        // nothing yet
        Rectangle {
            objectName: "notifEmpty"
            visible: root.notifications.length === 0
            width: parent.width
            height: 112 * root.u
            radius: 18 * root.u
            color: PlaypexTheme.surfacePaneSolid
            border.width: Math.max(1, Math.round(root.u))
            border.color: PlaypexTheme.colorLine
            Text {
                anchors.centerIn: parent
                text: root.translate("No notifications")
                color: PlaypexTheme.colorTextMuted
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(24 * root.u)
            }
        }
    }
}
