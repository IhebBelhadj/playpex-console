// SPDX-License-Identifier: GPL-3.0-only
// The input method's window: the whole screen, see-through, with the console's
// keyboard docked in it (at the foot, or where the right stick moved it). It
// takes input only on the keyboard (ImeBridge.setInputRegion). Shown while an
// app's field has focus and the keyboard is open.
// Installed beside the home's keyboard/ and theme/ (shell/install.sh).
import QtQuick
import QtQuick.Window
import Playpex.Ime
import "../keyboard" as Kb

Window {
    id: window
    width: Screen.width
    height: Screen.height
    color: "transparent"
    visible: ImeBridge.active && ime.shown

    Kb.ImeKeyboard {
        id: ime
        anchors.fill: parent
        bridge: ImeBridge
        Component.onCompleted: ImeBridge.handler = ime
        onKeyboardRectChanged: window.regions()
    }
    // input only on the keyboard, and KWin blurs the page under it
    function regions() {
        ImeBridge.setInputRegion(window, ime.keyboardRect);
        ImeBridge.setBlurRegion(window, ime.keyboardRect);
    }
    onWidthChanged: regions()
    onHeightChanged: regions()
}
