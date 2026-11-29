// What the person is using: the hint bars draw that device's buttons.
//
//   "controller"  A, B, X, LB RB (the input handler's buttons)
//   "keyboard"    Enter, Esc, Space (X), Tab
//   "mouse"       a click for A; the keyboard's keys for the rest
//
// The controller's buttons reach the shell as key presses (the input handler
// sends them through the remote-desktop portal), so a key alone can't say
// which it was. The rule: the mouse moving or pressing is the mouse; a key only
// a controller sends (X's Menu, Select's Back…) is the controller; a key no
// controller sends (letters, Space, Backspace…) is the keyboard; the keys both
// send (arrows, Enter, Esc, Tab) keep whichever was in use.
//
// main.qml sets `controllerConnected`. Each of the shell's windows reports:
// its InputWatcher (ps/InputWatcher.qml) the pointer, its root every key
// (Keys.onShortcutOverride, which every key passes through on the way to the
// focused item, whoever handles it): InputMode.key(event.key).

pragma Singleton
import QtQuick

QtObject {
    id: mode

    property string current: "controller"
    property bool controllerConnected: true

    readonly property bool controller: current === "controller"
    readonly property bool mouse: current === "mouse"

    // the last pointer position and when the pointer last did something
    // (items moving under a still pointer send hover events too: only a real
    // move counts)
    property point lastPointer: Qt.point(-1, -1)
    property double lastPointerTime: 0

    function pointer(p) {
        const first = lastPointer.x < 0;
        if (!first && Math.abs(p.x - lastPointer.x) + Math.abs(p.y - lastPointer.y) < 4) {
            return;
        }
        lastPointer = p;
        if (!first) pressed();
    }
    function pressed() {
        lastPointerTime = Date.now();
        current = "mouse";
    }
    // X: the controller's Menu key; a keyboard has none (or few do), its X is Space.
    // The input handler sends X as Linux's KEY_MENU, which the keyboard layout
    // reads as XF86MenuKB: Qt's Key_MenuKB, not Key_Menu (a keyboard's menu
    // key, KEY_COMPOSE). Both count.
    function isX(k) {
        return k === Qt.Key_MenuKB || k === Qt.Key_Menu || k === Qt.Key_Space;
    }

    // the keys sent only by a controller (the input handler's sdlcontroller.cpp:
    // X, Select / LT, RT, B's Cancel), and the ones both send (the d-pad, A,
    // B's Escape, LB / RB): those keep the device in use. Anything else is a
    // keyboard's.
    readonly property var controllerOnlyKeys: [Qt.Key_MenuKB, Qt.Key_Menu, Qt.Key_Back, Qt.Key_Forward, Qt.Key_Cancel]
    readonly property var sharedKeys: [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Escape, Qt.Key_Tab, Qt.Key_Backtab,
        Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R]
    // the keys device last used (what a shared key means after the mouse)
    property string lastKeys: "controller"
    function key(k) {
        let next;
        if (controllerOnlyKeys.indexOf(k) >= 0) next = "controller";
        else if (sharedKeys.indexOf(k) >= 0) next = current === "mouse" ? lastKeys : current;
        else next = "keyboard";
        if (next === "controller" && !controllerConnected) next = "keyboard";
        lastKeys = next;
        current = next;
    }
    onControllerConnectedChanged: {
        if (!controllerConnected && current === "controller") current = lastKeys = "keyboard";
        else if (controllerConnected) current = lastKeys = "controller";    // one just came: it's in hand
    }
}
