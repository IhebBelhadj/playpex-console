// The focused title, told at the top left of Watch while the focus is in the
// rows, as Playpex TV's title info (px-title-info): its name large, what it
// is, its genres, its story. A new title rises in; its details, arriving
// later for the same title, just fill in.
import QtQuick
import "../theme"
import "header.js" as Header

Item {
    id: header

    property real u: 1
    property var translate: function (s) { return s; }
    property var entry: null        // WatchView's entry
    property var details: null      // {overview, genres, runtime} for it, or null
    readonly property bool accent: !!entry && entry.progress >= 0

    function ms(d) { return PlaypexTheme.reduceMotion ? 0 : d; }

    width: 1100 * u
    height: words.height

    readonly property string shownKey: entry ? entry.key : ""
    onShownKeyChanged: if (shownKey) change.restart()
    ParallelAnimation {
        id: change
        NumberAnimation { target: words; property: "opacity"; from: 0; to: 1; duration: header.ms(320); easing.type: Easing.OutCubic }
        NumberAnimation { target: words; property: "y"; from: 14 * header.u; to: 0; duration: header.ms(380); easing.type: Easing.OutCubic }
    }

    Column {
        id: words
        width: parent.width

        // one line: a long name gets smaller (down to 48u), then is cut
        Text {
            id: titleAt72
            visible: false
            text: title.text
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(72 * header.u)
            font.letterSpacing: -0.035 * Math.round(72 * header.u)
        }
        Text {
            id: title
            objectName: "headerTitle"
            // floored, with a little room: glyphs don't scale exactly
            readonly property real size: Math.floor(Math.max(48 * header.u,
                Math.min(72 * header.u, 0.98 * 72 * header.u * width / Math.max(1, titleAt72.implicitWidth))))
            width: parent.width
            text: header.entry ? header.entry.title || "" : ""
            color: PlaypexTheme.white
            elide: Text.ElideRight
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: size
            font.letterSpacing: -0.035 * size
        }
        Item { width: 1; height: 16 * header.u; visible: meta.visible }
        Text {
            id: meta
            objectName: "headerMeta"
            visible: text.length > 0
            width: parent.width
            text: Header.metaLine(header.entry, header.details, header.translate)
            color: header.accent ? ConsoleTheme.accent : PlaypexTheme.colorTextMuted
            elide: Text.ElideRight
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: Math.round(24 * header.u)
            font.features: { "tnum": 1 }
        }
        Item { width: 1; height: 6 * header.u; visible: genres.visible }
        Text {
            id: genres
            objectName: "headerGenres"
            visible: text.length > 0
            width: parent.width
            text: Header.genreLine(header.details)
            color: PlaypexTheme.colorTextMuted
            elide: Text.ElideRight
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: Math.round(22 * header.u)
        }
        Item { width: 1; height: 22 * header.u; visible: story.visible }
        Text {
            id: story
            objectName: "headerStory"
            visible: text.length > 0
            width: Math.min(parent.width, 820 * header.u)
            text: Header.story(header.entry, header.details)
            color: PlaypexTheme.colorTextSecondary
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
            lineHeight: 1.25
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: Math.round(24 * header.u)
        }
    }
}
