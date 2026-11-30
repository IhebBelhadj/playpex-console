// The console's on-screen keyboard, driven like the PlayStation's
// (docs/work-plan.md §5; plan docs/superpowers/plans/2026-11-29-ps-keyboard.md).
// A full-screen panel: the title, the text with its cursor, word
// suggestions, QWERTY keys with Delete / Done / Shift at the ends of the
// rows, and &123 · Space (· Show) below.
//
// The input handler's keys: arrows move over the keys; A (Return) types
// (held 500 ms on a letter: its accents); B (Escape) deletes, or cancels
// when the text is empty; X (Menu KB) deletes; LB / RB (Shift+Tab / Tab) move
// the cursor (by word with shift on); LT or Select (Back) is shift, twice
// quickly caps lock; RT (Forward) is Done. Y (space), L3 (page) and R3
// (suggestions) come from Playpex.Gamepad (GamepadExtras.qml) when it is
// installed; without it the on-screen keys do all of it. A real keyboard
// types straight in.
//
// Same API as the old TextKeyboard: title, placeholder, value, maxLength,
// capitalizeWords, doneLabel, sounds, password, done(value), cancelled();
// plus `kind`: text | name | search | address | password (unset: password,
// else name with capitalizeWords, else address).
import QtQuick
import "../theme"
import "keys.js" as K

FocusScope {
    id: root

    property string title: ""
    property string placeholder: ""
    property string value: ""
    property int maxLength: 30
    property bool capitalizeWords: true
    property string doneLabel: "Done"
    property var sounds: null
    property bool password: false
    property string kind: ""
    // the words typed before and the word list (one history for every keyboard)
    property var suggestions: SharedSuggestions
    // Playpex.Gamepad's buttons (Y, L3, R3), through GamepadExtras.qml while
    // the keyboard is open; null when the module isn't installed
    property url extrasSource: Qt.resolvedUrl("GamepadExtras.qml")
    property var extras: extrasLoader.item
    // their hints show only when they work
    property bool gamepadExtras: !!extras

    // docked at the bottom, with what is behind it visible (the system
    // keyboard in apps: keyboard/ImeKeyboard.qml); the home's fields cover the screen
    property bool docked: false
    // the page it opens on (1: digits first, for numbers)
    property int startPage: 0
    readonly property real dockMargin: PlaypexTheme.dp(16)
    readonly property real dockPadding: PlaypexTheme.dp(12)
    // docked: where the right stick has moved it from its place at the foot
    property point dockOffset: Qt.point(0, 0)
    // docked: the keyboard's rectangle (the input method takes input only there)
    readonly property rect dockRect: Qt.rect(dockedSurface.x, dockedSurface.y, dockedSurface.width, dockedSurface.height)

    // moves the docked keyboard, kept on the screen
    function nudge(dx, dy) {
        const w = dockedSurface.width, h = dockedSurface.height;
        const maxX = Math.max(0, Math.floor((width - w) / 2));
        const x = Math.max(-maxX, Math.min(maxX, dockOffset.x + dx));
        const y = Math.max(-(height - h - dockMargin), Math.min(dockMargin, dockOffset.y + dy));
        dockOffset = Qt.point(x, y);
    }

    signal done(string value)
    // every change of the text or the cursor, as {text, cursor} before and after
    // (not on reset() or setText(): those come from outside)
    signal edited(var before, var after)
    signal cancelled()

    // no kind: as the old keyboard (capitals for names, none otherwise)
    readonly property string effectiveKind: kind !== "" ? kind
        : password ? "password" : capitalizeWords ? "name" : "address"

    // the text: { text, cursor, shift, maxLength } (keys.js)
    property var st: ({ text: "", cursor: 0, shift: 0, maxLength: 30 })
    readonly property int cursor: st.cursor
    readonly property int shift: st.shift
    property int page: 0
    property bool reveal: false
    property bool accentsOpen: false
    property var accentList: []
    property int accentIndex: 0
    // focus: a row of keys (0…), or -1 the suggestions row
    property int fRow: 0
    property int fCol: 0
    property int keyRow: 0
    property int keyCol: 0
    property double lastShiftAt: 0
    property bool syncing: false

    // the focused key shows: with focus in the home, always when docked (the
    // input method's window never gets the compositor's keyboard focus)
    readonly property bool lit: activeFocus || (docked && visible)
    readonly property real unit: PlaypexTheme.dp(docked ? 56 : 80)
    // the text's size (docked: smaller, the app above shows it too)
    readonly property real textSize: PlaypexTheme.dp(docked ? 34 : 44)
    readonly property real gap: PlaypexTheme.dp(docked ? 6 : 8)

    // docked over an app there are none (the app shows its own completions)
    readonly property var suggestionWords: suggestions && !docked
        ? suggestions.forPrefix(K.currentWord(st).word, effectiveKind) : []

    // the rows of keys: { id, label, w (in units), primary?, icon?, lamp? }
    readonly property var rows: {
        const letters = K.layout(effectiveKind, page);
        const upper = st.shift > 0;
        const out = letters.map(r => r.map(ch => ({ id: ch, label: upper ? ch.toUpperCase() : ch, w: 1 })));
        // each key a button does carries that button's name
        out[0].push({ id: "del", label: "Delete", badge: "X", w: 2 });
        out[1].push({ id: "done", label: doneLabel, badge: "RT", primary: true, w: 2 });
        out[2].push({ id: "shift", label: st.shift === 2 ? "Caps" : "Shift", badge: "LT", lamp: st.shift, w: 2 });
        // .com is wider than one letter
        if (out.length === 4) out[3] = out[3].map(k => k.id === ".com" ? Object.assign({}, k, { w: 2 }) : k);
        // the bottom row fills the width (12 units): Space takes what is left
        const showKey = effectiveKind === "password";
        const bottom = [
            { id: "page", label: page === 0 ? "&123" : page === 1 ? "#+=" : "ABC", badge: gamepadExtras ? "L3" : "", w: 2 },
            { id: "space", label: "Space", badge: gamepadExtras ? "Y" : "", w: showKey ? 8 : 10 }
        ];
        if (showKey) bottom.push({ id: "show", label: reveal ? "Hide" : "Show", w: 2 });
        out.push(bottom);
        return out;
    }

    function motion(ms) { return PlaypexTheme.reduceMotion ? 0 : ms; }
    function play(effect) { if (root.sounds && effect) root.sounds.play(effect); }

    function reset() {
        syncing = true;
        // a value longer than maxLength is kept as it is: only growing is blocked
        const text = String(value);
        const start = { text: text, cursor: text.length, shift: 0, maxLength: maxLength };
        start.shift = K.startShift(effectiveKind, start);
        st = start;
        syncing = false;
        page = startPage;
        reveal = false;
        accentsOpen = false;
        fRow = 0;
        fCol = 0;
    }

    function apply(next) {
        if (next.shift === 0) next.shift = K.startShift(effectiveKind, next);
        const before = { text: st.text, cursor: st.cursor };
        syncing = true;
        st = next;
        value = next.text;
        syncing = false;
        if (before.text !== next.text || before.cursor !== next.cursor)
            edited(before, { text: next.text, cursor: next.cursor });
    }

    // the text and cursor as the app has them: no edited(), focus and page kept
    function setText(text, cursor) {
        const t = String(text);
        const next = Object.assign({}, st, { text: t, cursor: Math.max(0, Math.min(t.length, cursor)) });
        next.shift = K.startShift(effectiveKind, next);
        syncing = true;
        st = next;
        value = t;
        syncing = false;
    }

    onValueChanged: if (!syncing && value !== st.text) reset()
    onVisibleChanged: {
        if (!visible) return;
        reset();
        if (docked && !PlaypexTheme.reduceMotion) dockRise.restart();
    }
    Component.onCompleted: reset()
    onSuggestionWordsChanged: if (fRow === -1 && suggestionWords.length === 0) { fRow = keyRow; fCol = keyCol; }

    // ── what the keys do ──
    function type(text) {
        const next = K.insert(st, text);
        if (next.text === st.text) { play(sounds && sounds.edge); return; }
        play(sounds && sounds.select);
        apply(next);
    }
    function backspace() {
        if (st.cursor === 0) { play(sounds && sounds.edge); return; }
        play(sounds && sounds.back);
        apply(K.backspace(st));
    }
    function space() { type(" "); }
    function togglePage() {
        page = page === 0 ? 1 : 0;
        clampFocus();
        play(sounds && sounds.swap);
    }
    function cycleShift() {
        const now = Date.now();
        const next = Object.assign({}, st, { shift: K.nextShift(st.shift, now - lastShiftAt) });
        lastShiftAt = now;
        syncing = true;
        st = next;
        syncing = false;
        play(sounds && sounds.move);
    }
    function moveCursor(delta) {
        const next = K.moveCursor(st, delta, st.shift > 0);
        if (next.cursor === st.cursor) { play(sounds && sounds.edge); return; }
        const before = { text: st.text, cursor: st.cursor };
        syncing = true;
        st = next;
        syncing = false;
        play(sounds && sounds.move);
        edited(before, { text: next.text, cursor: next.cursor });
    }
    function finish() {
        const text = effectiveKind === "password" ? st.text : st.text.trim();
        if (suggestions) suggestions.record(text, effectiveKind);
        play(sounds && sounds.select);
        root.done(text);
    }
    function cancel() {
        play(sounds && sounds.back);
        root.cancelled();
    }
    function focusSuggestions() {
        if (fRow === -1) { fRow = keyRow; fCol = keyCol; play(sounds && sounds.move); return; }
        if (suggestionWords.length === 0) { play(sounds && sounds.edge); return; }
        keyRow = fRow;
        keyCol = fCol;
        fRow = -1;
        fCol = 0;
        play(sounds && sounds.move);
    }

    function pressKey(key) {
        switch (key.id) {
        case "del": backspace(); break;
        case "done": finish(); break;
        case "shift": cycleShift(); break;
        case "page": page = (page + 1) % 3; clampFocus(); play(sounds && sounds.swap); break;
        case "space": space(); break;
        case "show": reveal = !reveal; play(sounds && sounds.move); break;
        default: type(key.id);
        }
    }

    function pickSuggestion() {
        const word = suggestionWords[fCol];
        if (!word) return;
        play(sounds && sounds.select);
        apply(K.applySuggestion(st, word));
        fRow = keyRow;
        fCol = keyCol;
    }

    // ── focus ──
    function focusedKey() {
        return fRow >= 0 && rows[fRow] ? rows[fRow][fCol] : null;
    }
    function focusedId() {
        if (fRow === -1) return "suggestion:" + (suggestionWords[fCol] || "");
        const key = focusedKey();
        return key ? key.id : "";
    }
    function focusKey(id) {
        for (let r = 0; r < rows.length; r++) {
            for (let c = 0; c < rows[r].length; c++) {
                if (rows[r][c].id === id) { fRow = r; fCol = c; return true; }
            }
        }
        return false;
    }
    function clampFocus() {
        if (fRow >= rows.length) fRow = rows.length - 1;
        if (fRow >= 0 && fCol >= rows[fRow].length) fCol = rows[fRow].length - 1;
    }
    // x of a key's centre, in units (gaps ignored: rows share the unit grid)
    function centreOf(row, col) {
        let x = 0;
        for (let c = 0; c < col; c++) x += rows[row][c].w;
        return x + rows[row][col].w / 2;
    }
    function nearestIn(row, centre) {
        let x = 0, best = 0, bestDistance = 1e9;
        for (let c = 0; c < rows[row].length; c++) {
            const mid = x + rows[row][c].w / 2;
            if (Math.abs(mid - centre) < bestDistance) { bestDistance = Math.abs(mid - centre); best = c; }
            x += rows[row][c].w;
        }
        return best;
    }
    function move(dx, dy) {
        if (fRow === -1) {
            if (dy > 0) { fRow = keyRow; fCol = keyCol; play(sounds && sounds.move); return; }
            if (dy < 0) { play(sounds && sounds.edge); return; }
            const c = fCol + dx;
            if (c < 0 || c >= suggestionWords.length) { play(sounds && sounds.edge); return; }
            fCol = c;
            play(sounds && sounds.move);
            return;
        }
        if (dx !== 0) {
            const c = fCol + dx;
            if (c < 0 || c >= rows[fRow].length) { play(sounds && sounds.edge); return; }
            fCol = c;
            play(sounds && sounds.move);
            return;
        }
        const r = fRow + dy;
        if (r < 0) {
            if (suggestionWords.length > 0) focusSuggestions();
            else play(sounds && sounds.edge);
            return;
        }
        if (r >= rows.length) { play(sounds && sounds.edge); return; }
        fCol = nearestIn(r, centreOf(fRow, fCol));
        fRow = r;
        play(sounds && sounds.move);
    }

    Loader {
        id: extrasLoader
        active: root.visible
        source: root.extrasSource
    }
    Connections {
        target: root.extras
        ignoreUnknownSignals: true
        function onButton(name) {
            if (!root.visible || !root.lit) return;
            if (name === "y") root.space();
            else if (name === "leftstick") root.togglePage();
            else if (name === "rightstick") root.focusSuggestions();
        }
    }

    // docked: the right stick moves the keyboard, to see what is under it
    Timer {
        interval: 16
        repeat: true
        running: root.docked && root.visible && !!root.extras && !!root.extras.rightStick
                 && (root.extras.rightStick.x !== 0 || root.extras.rightStick.y !== 0)
        onTriggered: {
            const speed = PlaypexTheme.dp(22);
            root.nudge(root.extras.rightStick.x * speed, root.extras.rightStick.y * speed);
        }
    }

    // ── keys ──
    Timer {
        id: holdTimer
        interval: 500
        onTriggered: {
            const key = root.focusedKey();
            const letter = key ? (root.st.shift > 0 ? key.id.toUpperCase() : key.id) : "";
            root.accentList = K.accentsFor(letter);
            root.accentIndex = 0;
            root.accentsOpen = root.accentList.length > 0;
            root.play(root.sounds && root.sounds.open);
        }
    }

    function isLetterKey(key) {
        return key && key.id.length === 1 && K.accentsFor(key.id).length > 0;
    }

    Keys.onPressed: (event) => { event.accepted = handleKey(event.key, event.text, event.isAutoRepeat); }

    // a key press (Keys.onPressed; tests call it to send repeats): true when handled
    function handleKey(k, text, isAutoRepeat) {
        if (accentsOpen) {
            if (k === Qt.Key_Left || k === Qt.Key_Right) {
                const i = accentIndex + (k === Qt.Key_Left ? -1 : 1);
                if (i >= 0 && i < accentList.length) { accentIndex = i; play(sounds && sounds.move); }
                else play(sounds && sounds.edge);
            } else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && !isAutoRepeat) {
                const accent = accentList[accentIndex];
                accentsOpen = false;
                apply(K.insert(Object.assign({}, st, { shift: 0 }), accent));
                play(sounds && sounds.select);
            } else if (k === Qt.Key_Escape || k === Qt.Key_Back) {
                accentsOpen = false;
                play(sounds && sounds.back);
            }
            return true;
        }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Select) {
            if (isAutoRepeat) return true;
            if (fRow === -1) { pickSuggestion(); return true; }
            const key = focusedKey();
            if (isLetterKey(key)) {
                holdTimer.restart();      // typed on release, or accents when held
            } else if (key) {
                keyRepeater.bump(fRow, fCol);
                pressKey(key);
            }
        } else if (k === Qt.Key_Left || k === Qt.Key_Right) {
            if (InputMode.current === "keyboard") moveCursor(k === Qt.Key_Left ? -1 : 1);
            else move(k === Qt.Key_Left ? -1 : 1, 0);
        } else if (k === Qt.Key_Up || k === Qt.Key_Down) {
            move(0, k === Qt.Key_Up ? -1 : 1);
        } else if (k === Qt.Key_Escape) {
            // B held clears the text; only a fresh press on an empty text
            // cancels (repeats would carry on into the screen behind)
            if (st.text.length > 0) backspace();
            else if (!isAutoRepeat) cancel();
        } else if (k === Qt.Key_MenuKB || k === Qt.Key_Backspace) {
            backspace();
        } else if (k === Qt.Key_Backtab) {
            moveCursor(-1);
        } else if (k === Qt.Key_Tab) {
            moveCursor(1);
        } else if (k === Qt.Key_Back) {
            cycleShift();
        } else if (k === Qt.Key_Forward) {
            finish();
        } else if (text.length === 1 && text.charCodeAt(0) >= 32) {
            // a real keyboard: as typed
            apply(K.insert(Object.assign({}, st, { shift: 0 }), text));
            play(sounds && sounds.select);
        } else {
            return false;
        }
        return true;
    }
    Keys.onReleased: (event) => { event.accepted = handleRelease(event.key, event.isAutoRepeat); }

    // a key release: A let go before the hold types the letter; true when handled
    function handleRelease(k, isAutoRepeat) {
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && !isAutoRepeat && holdTimer.running) {
            holdTimer.stop();
            const key = focusedKey();
            if (key) {
                keyRepeater.bump(fRow, fCol);
                pressKey(key);
            }
            return true;
        }
        return false;
    }

    // ── what it looks like ──
    // the keyboard covers the screen it types for: what is behind would show
    // through its wide grid and muddle the keys
    Rectangle {
        visible: !root.docked
        anchors.fill: parent
        color: PlaypexTheme.ink
        opacity: 0.97
    }

    // docked: its own surface at the foot of the screen, rising into place
    Rectangle {
        id: dockedSurface
        visible: root.docked
        width: panel.width + root.dockPadding * 2
        height: panel.height + root.dockPadding * 2
        x: Math.round((parent.width - width) / 2 + root.dockOffset.x)
        y: parent.height - height - root.dockMargin + root.dockOffset.y + rise
        // smoked glass: the app shows through; the keys are etched into it
        radius: PlaypexTheme.radiusL + root.dockPadding
        color: Qt.rgba(0.08, 0.08, 0.08, 0.45)
        border.width: PlaypexTheme.dp(1)
        border.color: Qt.rgba(1, 1, 1, 0.12)
        property real rise: 0
        NumberAnimation on rise {
            id: dockRise
            running: false
            from: PlaypexTheme.dp(16); to: 0
            duration: 160; easing.type: Easing.OutCubic
        }
    }

    // anchored at a fixed place: suggestions, pages and kinds never move it
    Column {
        id: panel
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: root.docked ? root.dockOffset.x : 0
        y: root.docked ? dockedSurface.y + root.dockPadding : Math.round(parent.height * 0.16)
        spacing: root.docked ? 0 : PlaypexTheme.dp(28)

        Text {
            visible: !root.docked
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.title
            color: PlaypexTheme.colorText
            font.family: PlaypexTheme.fontBold
            font.weight: PlaypexTheme.fontBoldWeight
            font.pixelSize: PlaypexTheme.textTitle
        }

        // the text: the largest thing here, with an amber cursor where it is
        Item {
            id: field
            objectName: "field"
            // docked, the app's own field shows the text
            visible: !root.docked
            anchors.horizontalCenter: parent.horizontalCenter
            width: keys.width
            height: PlaypexTheme.dp(root.docked ? 56 : 76)

            readonly property string shown: root.effectiveKind === "password" && !root.reveal
                ? "●".repeat(root.st.text.length) : root.st.text

            Row {
                anchors.left: parent.left
                anchors.leftMargin: PlaypexTheme.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    id: before
                    text: field.shown.slice(0, root.st.cursor)
                    color: PlaypexTheme.colorText
                    font.family: PlaypexTheme.fontBook
                    font.pixelSize: root.textSize
                }
                Rectangle {
                    id: caret
                    anchors.verticalCenter: parent.verticalCenter
                    width: PlaypexTheme.dp(3)
                    height: root.textSize + PlaypexTheme.dp(2)
                    color: ConsoleTheme.accent
                    SequentialAnimation on opacity {
                        running: !PlaypexTheme.reduceMotion
                        loops: Animation.Infinite
                        PropertyAction { value: 1 }
                        PauseAnimation { duration: 600 }
                        NumberAnimation { to: 0.15; duration: 200 }
                        PauseAnimation { duration: 300 }
                        NumberAnimation { to: 1; duration: 200 }
                    }
                }
                Text {
                    text: field.shown.slice(root.st.cursor)
                    color: PlaypexTheme.colorText
                    font.family: PlaypexTheme.fontBook
                    font.pixelSize: root.textSize
                }
            }
            Text {
                visible: root.st.text.length === 0
                anchors.left: parent.left
                anchors.leftMargin: PlaypexTheme.dp(8) + caret.width + PlaypexTheme.dp(6)
                anchors.verticalCenter: parent.verticalCenter
                text: root.placeholder
                color: PlaypexTheme.colorTextFaint
                font.family: PlaypexTheme.fontBook
                font.pixelSize: root.textSize
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: PlaypexTheme.dp(2)
                color: PlaypexTheme.surface3
            }
        }

        // word suggestions, in a slot of their own (kept when empty: nothing
        // jumps), aligned with the keys; hidden under the accents strip
        Item {
            visible: !root.docked
            width: keys.width
            height: PlaypexTheme.dp(56)
            anchors.horizontalCenter: parent.horizontalCenter
        Row {
            id: suggestionRow
            height: parent.height
            spacing: root.gap
            opacity: root.suggestionWords.length > 0 && !root.accentsOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: root.motion(140) } }
            Repeater {
                model: root.suggestionWords
                KeyCap {
                    required property string modelData
                    required property int index
                    height: PlaypexTheme.dp(root.docked ? 48 : 56)
                    width: Math.max(root.unit * 2, contentWidth + PlaypexTheme.dp(40))
                    label: modelData
                    badge: index === 0 && root.gamepadExtras ? "R3" : ""
                    focused: root.lit && root.fRow === -1 && root.fCol === index
                    Text { id: chipText; visible: false; text: modelData; font.pixelSize: PlaypexTheme.dp(26); font.family: PlaypexTheme.fontBook }
                }
            }
        }
        }

        // the keys
        Item {
            id: keys
            width: root.unit * 12 + root.gap * 11
            height: root.rows.length * (root.unit + root.gap) - root.gap
            anchors.horizontalCenter: parent.horizontalCenter

            // a page switch: the keys slide in from the side they come from
            property real slide: 0
            Connections {
                target: root
                function onPageChanged() {
                    if (PlaypexTheme.reduceMotion) return;
                    pageIn.restart();
                }
            }
            NumberAnimation { id: pageIn; target: keys; property: "slide"; from: PlaypexTheme.dp(14); to: 0; duration: 180; easing.type: Easing.OutCubic }

            Repeater {
                id: keyRepeater
                model: root.rows

                function bump(r, c) {
                    const rowItem = itemAt(r);
                    if (rowItem) rowItem.bump(c);
                }

                Item {
                    id: rowItem
                    required property var modelData
                    required property int index
                    readonly property int rowIndex: index
                    y: index * (root.unit + root.gap)
                    x: keys.slide
                    width: keys.width
                    height: root.unit

                    function bump(c) {
                        const cap = capRepeater.itemAt(c);
                        if (cap) cap.bump();
                    }

                    Repeater {
                        id: capRepeater
                        model: rowItem.modelData
                        KeyCap {
                            required property var modelData
                            required property int index
                            x: {
                                let units = 0;
                                for (let c = 0; c < index; c++) units += rowItem.modelData[c].w;
                                return units * (root.unit + root.gap);
                            }
                            width: modelData.w * root.unit + (modelData.w - 1) * root.gap
                            height: root.unit
                            label: modelData.label
                            icon: modelData.icon || ""
                            primary: !!modelData.primary
                            lamp: modelData.lamp || 0
                            badge: modelData.badge || ""
                            glass: root.docked
                            textSize: modelData.w > 1 ? PlaypexTheme.dp(24) : PlaypexTheme.dp(30)
                            readonly property bool here: root.lit && root.fRow === rowItem.rowIndex && root.fCol === index
                            focused: here && !root.accentsOpen
                            held: here && root.accentsOpen
                        }
                    }
                }
            }

            AccentStrip {
                id: strip
                open: root.accentsOpen
                accents: root.accentList
                index: root.accentIndex
                unit: root.unit
                gap: root.gap
                y: root.fRow > 0 ? (root.fRow * (root.unit + root.gap)) - height - root.gap : -height - root.gap
                x: {
                    if (root.fRow < 0) return 0;
                    let units = 0;
                    for (let c = 0; c < root.fCol; c++) units += root.rows[root.fRow][c].w;
                    const keyX = units * (root.unit + root.gap);
                    return Math.max(0, Math.min(keys.width - width, keyX - (width - root.unit) / 2));
                }
                z: 10
            }
        }

        // what the buttons without a key do here (the others are named on
        // their keys); docked, there is no legend at all
        Row {
            objectName: "legend"
            visible: !root.docked
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: PlaypexTheme.dp(32)
            Repeater {
                model: [
                    { button: "A", label: "Type" },
                    { button: "B", label: root.st.text.length ? "Delete" : "Cancel" },
                    { button: "LB RB", label: "Cursor" }
                ]
                Row {
                    required property var modelData
                    spacing: PlaypexTheme.dp(10)
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        height: PlaypexTheme.dp(34)
                        width: Math.max(height, badge.implicitWidth + PlaypexTheme.dp(16))
                        radius: height / 2
                        color: "transparent"
                        border.width: PlaypexTheme.dp(2)
                        border.color: PlaypexTheme.colorTextSoft
                        Text {
                            id: badge
                            anchors.centerIn: parent
                            text: modelData.button
                            color: PlaypexTheme.colorTextSoft
                            font.family: PlaypexTheme.fontBold
                            font.weight: PlaypexTheme.fontBoldWeight
                            font.pixelSize: PlaypexTheme.dp(18)
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: PlaypexTheme.colorTextSoft
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: PlaypexTheme.textBody
                    }
                }
            }
        }
    }
}
