// The console's keyboard typing into another app's field: PsKeyboard docked,
// wired to the input method's bridge (shell/ime: ImeBridge, from Playpex.Ime).
// Every change of the keyboard's text becomes edits for the app (K.edits); the
// app's own text comes back as its surrounding text. While it shows, every key
// of the controller is the keyboard's; closed, they go to the app, except A,
// which opens it again on the field that still has focus.
import QtQuick
import "keys.js" as K
import "ime.js" as Ime

Item {
    id: root

    // the bridge: active, surroundingText, cursor (characters), purpose, hints,
    // hasSurroundingText; commit(text), erase(n), moveCursor(n), submit(); reset()
    property var bridge: null
    property bool shown: false
    readonly property alias keyboard: kb
    // where the keyboard is (the window takes input only there)
    readonly property rect keyboardRect: kb.dockRect

    readonly property int purpose: bridge ? bridge.purpose : 0
    readonly property int hints: bridge ? bridge.hints : 0

    // the keys whose press the keyboard took (their releases are its too)
    property var taken: ({})

    // the app's text, when it says what it is; else an empty field of our own
    function sync() {
        if (bridge && bridge.hasSurroundingText) kb.setText(bridge.surroundingText, bridge.cursor);
        else kb.setText("", 0);
    }
    // a field gets focus, or another one does: keys held in the old one are forgotten
    function begin() {
        taken = {};
        repeater.stop();
        shown = !!(bridge && bridge.active);
        if (shown) sync();
    }

    function imeKeyPressed(k, text, isAutoRepeat) {
        if (!shown) {
            // the repeats of the key that closed it stay with it
            if (isAutoRepeat && taken[k]) return true;
            delete taken[k];
            const a = k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Select;
            if (!a || isAutoRepeat || !bridge || !bridge.active) return false;
            shown = true;
            if (bridge.hasSurroundingText) sync();
            taken[k] = true;
            return true;
        }
        if (isAutoRepeat) {
            // the compositor repeats this key itself: no repeating of our own
            if (repeater.key === k) repeater.stop();
        } else if (repeater.repeatable(k)) {
            repeater.begin(k);
        }
        kb.handleKey(k, text, isAutoRepeat);
        taken[k] = true;
        return true;
    }
    function imeKeyReleased(k, isAutoRepeat) {
        if (!isAutoRepeat && repeater.key === k) repeater.stop();
        if (shown) kb.handleRelease(k, isAutoRepeat);
        const mine = !!taken[k];
        if (!isAutoRepeat) delete taken[k];
        return mine;
    }

    // KWin leaves repeating held keys to the input method for apps that repeat
    // keys themselves (most): B, X, the d-pad and the shoulders repeat here
    Timer {
        id: repeater
        property int key: 0
        readonly property int delay: 400
        readonly property int rate: 50
        function repeatable(k) {
            return [Qt.Key_Escape, Qt.Key_MenuKB, Qt.Key_Backspace, Qt.Key_Left, Qt.Key_Right,
                    Qt.Key_Up, Qt.Key_Down, Qt.Key_Backtab, Qt.Key_Tab].indexOf(k) >= 0;
        }
        function begin(k) { key = k; interval = delay; restart(); }
        repeat: true
        onTriggered: {
            interval = rate;
            if (!root.shown) { stop(); key = 0; return; }
            kb.handleKey(key, "", true);
        }
    }
    onShownChanged: if (!shown) { repeater.stop(); repeater.key = 0; }

    Connections {
        target: root.bridge
        ignoreUnknownSignals: true
        function onActiveChanged() { root.begin(); }
        // the app changed its state (text set by code): not a new field
        function onReset() { if (root.shown) root.sync(); }
        function onSurroundingTextChanged() { root.follow(); }
        function onCursorChanged() { root.follow(); }
    }
    // the app changed its text (its own edits, or ours coming back)
    function follow() {
        if (!bridge || !bridge.hasSurroundingText) return;
        if (bridge.surroundingText !== kb.value || bridge.cursor !== kb.cursor)
            kb.setText(bridge.surroundingText, bridge.cursor);
    }

    PsKeyboard {
        id: kb
        anchors.fill: parent
        docked: true
        visible: root.shown && !!root.bridge && root.bridge.active
        kind: Ime.kindFor(root.purpose, root.hints)
        startPage: Ime.startPageFor(root.purpose)
        doneLabel: Ime.doneLabelFor(root.purpose)
        // the app holds the limit
        maxLength: 100000
        // KWin sends the field's purpose after activating it: nothing typed
        // yet, so it still opens on the right page and capitals
        onStartPageChanged: if (visible && value.length === 0) page = startPage
        onKindChanged: if (visible && value.length === 0) setText("", 0)

        onEdited: (before, after) => {
            const e = K.edits(before, after);
            if (e.erase > 0) root.bridge.erase(e.erase);
            if (e.commit.length > 0) root.bridge.commit(e.commit);
            if (e.move !== 0) root.bridge.moveCursor(e.move);
        }
        onDone: {
            if (!Ime.isMultiline(root.hints)) root.bridge.submit();
            root.shown = false;
        }
        onCancelled: root.shown = false
    }
}
