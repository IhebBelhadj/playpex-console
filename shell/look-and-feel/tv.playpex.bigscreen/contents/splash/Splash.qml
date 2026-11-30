/*
    Playpex Console's splash, shown by ksplash while the session starts:
    Playpex's ink, nothing else. ksplash closes as soon as the session is
    ready (a couple of seconds), too soon for the start, so the home plays
    that itself from this same dark: light gathers at a point, the mark
    strikes in, a black hole is born in it
    (homescreen/…/contents/ui/boot/BootSequence.qml).

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

Rectangle {
    id: root
    color: "#141414"            // --px-ink
    anchors.fill: parent

    // ksplash's startup stages (unused: nothing here counts them)
    property int stage
}
