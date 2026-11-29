// The keyboard's bridge to Playpex.Gamepad (shell/gamepad): Y, L3 and R3,
// which Plasma Bigscreen's input handler doesn't send as keys. Loaded by
// PsKeyboard while it is open; when the module isn't installed this file
// fails to load and the keyboard does without (its on-screen keys).
import QtQuick
import Playpex.Gamepad

QtObject {
    id: root

    signal button(string name)

    property Connections forward: Connections {
        target: Gamepad
        function onPressed(name) { root.button(name); }
    }

    // one hold per open keyboard: closing one doesn't switch the buttons off
    // for another still open
    Component.onCompleted: Gamepad.acquire()
    Component.onDestruction: Gamepad.release()
}
