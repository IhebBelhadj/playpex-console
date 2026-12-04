// The focused title, told at the top left of Watch while the focus is in the
// rows, as Playpex TV's title info (px-title-info): its name large, what it
// is (with its IMDb rating, as Playpex TV draws it), its genres, its story
// told short. A new title rises in; its details and rating, arriving later
// for the same title, just fill in.
import QtQuick
import "../theme"
import "header.js" as Header

Item {
    id: header

    property real u: 1
    property var translate: function (s) { return s; }
    property var entry: null        // WatchView's entry
    property var details: null      // {overview, genres, runtime, imdbId} for it, or null
    property var imdb: null         // {rating} for it, or null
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

        // one line: a long name gets smaller (60u down to 40u), then is cut
        Text {
            id: titleAtMax
            visible: false
            text: title.text
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: Math.round(60 * header.u)
            font.letterSpacing: -0.03 * Math.round(60 * header.u)
        }
        Text {
            id: title
            objectName: "headerTitle"
            // floored, with a little room: glyphs don't scale exactly
            readonly property real size: Math.floor(Math.max(40 * header.u,
                Math.min(60 * header.u, 0.98 * 60 * header.u * width / Math.max(1, titleAtMax.implicitWidth))))
            width: parent.width
            text: header.entry ? header.entry.title || "" : ""
            color: PlaypexTheme.white
            elide: Text.ElideRight
            font.family: ConsoleTheme.displayFont
            font.weight: Font.ExtraBold
            font.variableAxes: ({ "wght": 800 })
            font.pixelSize: size
            font.letterSpacing: -0.03 * size
        }
        Item { width: 1; height: 12 * header.u; visible: meta.visible }
        WatchMeta {
            id: meta
            objectName: "headerMeta"
            logoName: "headerImdb"
            u: header.u
            parts: Header.metaParts(header.entry, header.details, header.translate, header.imdb)
            color: header.accent ? ConsoleTheme.accent : PlaypexTheme.colorTextMuted
            pixelSize: Math.round(22 * header.u)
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
            font.pixelSize: Math.round(20 * header.u)
        }
        Item { width: 1; height: 18 * header.u; visible: story.visible }
        Text {
            id: story
            objectName: "headerStory"
            visible: text.length > 0
            // about 70 characters a line: the story's cap in two lines
            width: Math.min(parent.width, 780 * header.u)
            text: Header.shortStory(Header.story(header.entry, header.details), Header.STORY_CHARS)
            color: PlaypexTheme.colorTextSecondary
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
            lineHeight: 1.3
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: Math.round(22 * header.u)
        }
    }
}
