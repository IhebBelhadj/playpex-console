// What the person is using: the hint bars draw that device's buttons.
//
//   "controller"  A, B, X, LB RB (the input handler's buttons)
//   "keyboard"    Enter, Esc, Menu, Tab
//   "mouse"       a click for A; the keyboard's keys for the rest
//
// The controller's buttons reach the shell as key presses (the input handler
// sends them through the remote-desktop portal), so a key alone can't say
// which it was. The rule: the mouse moving or pressing is the mouse; a key is
// the controller while one is connected, else the keyboard; a key no
// controller sends (letters, digits, Space…) is the keyboard.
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
    // the keys a controller sends (the input handler's sdlcontroller.cpp)
    readonly property var controllerKeys: [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Escape, Qt.Key_Cancel, Qt.Key_Menu,
        Qt.Key_Tab, Qt.Key_Backtab, Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_Back,
        Qt.Key_Forward, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R]
    function key(k) {
        current = controllerConnected && controllerKeys.indexOf(k) >= 0 ? "controller" : "keyboard";
    }
    onControllerConnectedChanged: {
        if (!controllerConnected && current === "controller") current = "keyboard";
        else if (controllerConnected && current === "keyboard") current = "controller";
    }
}
