// Watch's spotlight, in the TV home layout: a few titles, one at a time, on a
// large rounded banner: the backdrop, a dark ramp from the left, the name,
// what it is (its score as the header's: IMDb's once known), its story told
// short, and the page dots. It turns the page by itself
// (`interval`, while `running`); Left / Right turn it (WatchView); A opens it.

import QtQuick
import "cover.js" as Cover
import "header.js" as Header
import "../theme"

Item {
    id: spot

    property real u: 1
    property var items: []              // WatchView's entries
    property int page: 0
    property bool focused: false
    property bool running: false
    property int interval: 8000
    property var translate: function (s) { return s; }
    property var ratings: ({})          // WatchView's IMDb ratings, by title (header.js key)

    signal activated(var entry)

    readonly property var current: items[page] || null
    // what the words show: the page's title, once the old words have gone
    property var shown: null
    onCurrentChanged: if (!current || (shown && shown.key === current.key)) shown = current
    readonly property real radius: 24 * u
    function ms(d) { return PlaypexTheme.reduceMotion ? 0 : d; }

    visible: items.length > 0

    // the page follows its title when the list changes
    property string pageKey: ""
    function setPage(i) {
        page = i;
        pageKey = items[i] ? items[i].key : "";
    }
    onItemsChanged: {
        const k = items.findIndex(e => e.key === pageKey);
        setPage(k >= 0 ? k : 0);
    }
    function next() {
        if (items.length > 0) setPage((page + 1) % items.length);
        restartTimer();
    }
    function previous() {
        if (items.length > 0) setPage((page - 1 + items.length) % items.length);
        restartTimer();
    }
    function restartTimer() {
        if (turn.running) turn.restart();
    }
    function activate() {
        if (current) spot.activated(current);
    }

    Timer {
        id: turn
        interval: spot.interval
        repeat: true
        running: spot.running && spot.items.length > 1
        onTriggered: spot.next()
    }

    // ── the backdrop: two layers, the new one fading in over the old ──
    property int front: 0
    readonly property url wanted: current && current.backdrop ? current.backdrop : ""
    onWantedChanged: {
        // a turn while the last one fades: that one finishes at once
        if (fadeIn.running) {
            fadeIn.stop();
            fadeIn.target.opacity = 1;
        }
        const back = front === 0 ? layerB : layerA;
        back.source = wanted;
        back.opacity = 0;
        back.z = 1;
        (front === 0 ? layerA : layerB).z = 0;
        fadeIn.target = back;
        fadeIn.restart();
        front = front === 0 ? 1 : 0;
    }
    NumberAnimation { id: fadeIn; property: "opacity"; to: 1; duration: spot.ms(600); easing.type: Easing.InOutCubic }

    Rectangle {
        anchors.fill: parent
        radius: spot.radius
        color: PlaypexTheme.surfaceTile
    }

    component Layer: Item {
        id: layer
        property url source: ""
        anchors.fill: parent
        Image {
            id: img
            anchors.fill: parent
            source: layer.source
            visible: false
            asynchronous: true
            cache: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 1280
        }
        ShaderEffect {
            anchors.fill: parent
            visible: img.status === Image.Ready
            property variant source: img
            property real radius: spot.radius
            property size size: Qt.size(width, height)
            property real saturation: 1
            // the part of the picture that covers the frame (no stretching)
            property vector4d crop: Cover.vec(img.implicitWidth, img.implicitHeight, width, height, 0.3)
            objectName: "layerEffect"
            fragmentShader: Qt.resolvedUrl("../../shaders/card.frag.qsb")
        }
    }
    Layer { id: layerA; objectName: "layerA" }
    Layer { id: layerB; objectName: "layerB"; opacity: 0 }

    // the dark ramp the words stand on
    Rectangle {
        anchors.fill: parent
        radius: spot.radius
        z: 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.85) }
            GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.5) }
            GradientStop { position: 0.75; color: "transparent" }
        }
    }

    // ── the words ──
    Column {
        id: words
        z: 3
        x: 64 * spot.u
        width: Math.min(spot.width - 128 * spot.u, 900 * spot.u)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 64 * spot.u - words.lift
        spacing: 12 * spot.u
        property real lift: 0

        Text {
            objectName: "spotlightTitle"
            width: parent.width
            text: spot.shown ? spot.shown.title : ""
            color: PlaypexTheme.white
            elide: Text.ElideRight
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(56 * spot.u)
            font.letterSpacing: -0.03 * Math.round(56 * spot.u)
        }
        WatchMeta {
            objectName: "spotlightMeta"
            logoName: "spotlightImdb"
            u: spot.u
            parts: Header.metaParts(spot.shown, null, spot.translate, spot.shown ? spot.ratings[Header.key(spot.shown)] || null : null)
            pixelSize: Math.round(22 * spot.u)
        }
        Text {
            objectName: "spotlightStory"
            width: Math.min(parent.width, 780 * spot.u)
            visible: text.length > 0
            text: Header.shortStory(spot.shown ? spot.shown.overview || "" : "", Header.STORY_CHARS)
            color: PlaypexTheme.colorTextSecondary
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 1.2
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: Math.round(22 * spot.u)
        }
        Item { width: 1; height: 12 * spot.u }
        // the page dots
        Row {
            spacing: 8 * spot.u
            visible: spot.items.length > 1
            Repeater {
                model: spot.items.length
                Rectangle {
                    required property int index
                    width: (index === spot.page ? 28 : 10) * spot.u
                    height: 10 * spot.u
                    radius: height / 2
                    color: PlaypexTheme.white
                    opacity: index === spot.page ? 1 : 0.4
                    Behavior on width { NumberAnimation { duration: spot.ms(250); easing.type: Easing.OutCubic } }
                }
            }
        }
    }
    // a new page: the words out quickly, in rising
    onPageKeyChanged: {
        if (!shown || PlaypexTheme.reduceMotion) {
            shown = current;
            return;
        }
        wordsSwap.restart();
    }
    SequentialAnimation {
        id: wordsSwap
        NumberAnimation { target: words; property: "opacity"; to: 0; duration: spot.ms(150) }
        ScriptAction { script: spot.shown = spot.current }
        PropertyAction { target: words; property: "lift"; value: 12 * spot.u }
        ParallelAnimation {
            NumberAnimation { target: words; property: "opacity"; to: 1; duration: spot.ms(300); easing.type: Easing.OutCubic }
            NumberAnimation { target: words; property: "lift"; to: 0; duration: spot.ms(300); easing.type: Easing.OutCubic }
        }
    }

    // the focus: a white ring just outside
    Rectangle {
        anchors.fill: parent
        anchors.margins: -8 * spot.u
        radius: spot.radius + 8 * spot.u
        z: 4
        color: "transparent"
        border.width: 4 * spot.u
        border.color: PlaypexTheme.white
        visible: spot.focused
    }

    MouseArea {
        anchors.fill: parent
        z: 5
        onClicked: spot.activate()
    }
}
