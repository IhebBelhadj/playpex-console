// SPDX-License-Identifier: GPL-3.0-only
// The input method's window: the console's keyboard docked at the foot of the
// screen, shown while an app's field has focus and the keyboard is open.
// Installed beside the home's keyboard/ and theme/ (shell/install.sh).
import QtQuick
import QtQuick.Window
import Playpex.Ime
import "../keyboard" as Kb

Window {
    id: window
    width: Screen.width
    height: Math.max(1, Math.ceil(ime.panelHeight))
    color: "transparent"
    visible: ImeBridge.active && ime.shown

    Kb.ImeKeyboard {
        id: ime
        anchors.fill: parent
        bridge: ImeBridge
        Component.onCompleted: ImeBridge.handler = ime
    }
}
