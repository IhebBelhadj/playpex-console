// What the TV itself tells: the volume as it changes (the level at the top
// right; not while the control center is open, it has its own slider), the
// sound moving to another output, the internet lost and back. main.qml
// calls it from PulseAudio's and NetworkManager's changes.
//
// The internet counts as lost when it was fully there (NetworkManager's
// connectivity Full, 4) and stays below that for `grace`.

import QtQuick

Item {
    id: feed

    property var translate: function (s) { return s; }
    property bool controlCenterOpen: false
    property int grace: 5000

    readonly property int full: 4
    property int reach: -1
    property bool wasFull: false
    property bool lostSaid: false

    function t(s) { return feed.translate(s); }

    function volumeChanged(value, muted) {
        if (feed.controlCenterOpen) return;
        Notify.level(value, muted);
    }

    function outputChanged(description) {
        Notify.post({ key: "output", kind: "info", icon: "sys-speaker", title: t("Sound output"), text: description });
    }

    function connectivityChanged(c) {
        feed.reach = c;
        if (c === feed.full) {
            lost.stop();
            feed.wasFull = true;
            if (feed.lostSaid) {
                feed.lostSaid = false;
                Notify.post({ key: "net", kind: "success", icon: "sys-wifi", title: t("Back online") });
            }
        } else if (feed.wasFull && !lost.running && !feed.lostSaid) {
            lost.interval = feed.grace;
            lost.restart();
        }
    }
    Timer {
        id: lost
        onTriggered: {
            if (feed.reach === feed.full) return;
            feed.lostSaid = true;
            Notify.post({ key: "net", kind: "error", important: true, icon: "sys-wifi", title: feed.t("No internet connection") });
        }
    }

    function reset() {
        lost.stop();
        feed.reach = -1;
        feed.wasFull = false;
        feed.lostSaid = false;
    }
}
