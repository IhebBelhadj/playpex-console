// What the console itself reports: a controller or a remote connected or
// gone, a screenshot taken. main.qml calls it from the controller service's
// signals. The controllers already there when the session starts are
// reported in its first seconds: those say nothing.

import QtQuick

QtObject {
    id: feed

    property var translate: function (s) { return s; }
    property bool started: false

    readonly property Timer settle: Timer { interval: 3000; running: true; onTriggered: feed.started = true }

    function controllerAdded(name) {
        if (!started) return;
        Notify.post({ key: "pad:" + name, kind: "info", icon: "sys-gamepad", title: translate("Controller connected"), text: name });
    }
    function controllerRemoved(name) {
        Notify.post({ key: "pad:" + name, kind: "error", important: true, icon: "sys-gamepad", title: translate("Controller disconnected"), text: name });
    }
    function remoteAdded(name) {
        if (!started) return;
        Notify.post({ key: "remote:" + name, kind: "info", icon: "sys-player", title: translate("Remote connected"), text: name });
    }
    function remoteRemoved(name) {
        Notify.post({ key: "remote:" + name, kind: "error", important: true, icon: "sys-player", title: translate("Remote disconnected"), text: name });
    }
    function screenshotTaken() {
        Notify.post({ key: "shot", kind: "success", icon: "sys-image", title: translate("Screenshot taken") });
    }
}
