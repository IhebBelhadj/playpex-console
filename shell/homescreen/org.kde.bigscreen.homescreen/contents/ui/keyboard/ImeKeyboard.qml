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
    readonly property real panelHeight: kb.panelHeight

    readonly property int purpose: bridge ? bridge.purpose : 0
    readonly property int hints: bridge ? bridge.hints : 0

    // the keys whose press the keyboard took (their releases are its too)
    property var taken: ({})

    // the app's text, when it says what it is; else an empty field of our own
    function sync() {
        if (bridge && bridge.hasSurroundingText) kb.setText(bridge.surroundingText, bridge.cursor);
        else kb.setText("", 0);
    }
    // a field gets focus, or another one does
    function begin() {
        shown = !!(bridge && bridge.active);
        if (shown) sync();
    }

    function imeKeyPressed(k, text, isAutoRepeat) {
        if (!shown) {
            const a = k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Select;
            if (!a || isAutoRepeat || !bridge || !bridge.active) return false;
            shown = true;
            if (bridge.hasSurroundingText) sync();
            taken[k] = true;
            return true;
        }
        kb.handleKey(k, text, isAutoRepeat);
        taken[k] = true;
        return true;
    }
    function imeKeyReleased(k, isAutoRepeat) {
        if (shown) kb.handleRelease(k, isAutoRepeat);
        const mine = !!taken[k];
        if (!isAutoRepeat) delete taken[k];
        return mine;
    }

    Connections {
        target: root.bridge
        ignoreUnknownSignals: true
        function onActiveChanged() { root.begin(); }
        function onReset() { root.begin(); }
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
