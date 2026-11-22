// Tells InputMode what this window's pointer does: moving or pressing. Over
// everything, taking nothing: hover is only watched, presses go on to what is
// under them. (Keys: the window's root, Keys.onShortcutOverride.)

import QtQuick
import "../theme"

Item {
    id: watcher
    anchors.fill: parent
    z: 100000

    HoverHandler {
        onPointChanged: InputMode.pointer(point.scenePosition)
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: (mouse) => {
            InputMode.pressed();
            mouse.accepted = false;
        }
        onWheel: (wheel) => {
            InputMode.pressed();
            wheel.accepted = false;
        }
    }
}
