// What a title is, on one line (header.js metaParts): its year and kind,
// its score, its runtime. An IMDb score is drawn as Playpex TV's px-score
// draws it: the IMDb logo, then the rating; TMDB's as "★ 7.8".
import QtQuick
import "../theme"
import "header.js" as Header

Row {
    id: meta

    property real u: 1
    property var parts: []
    property color color: PlaypexTheme.colorTextMuted
    property real pixelSize: Math.round(22 * u)
    // the line as text (the IMDb logo read as "IMDb")
    readonly property string text: parts.map(Header.partText).join("  ·  ")
    // the logo, found by the one who names it (WatchHeader: headerImdb)
    property string logoName: ""

    visible: parts.length > 0
    spacing: 0

    Repeater {
        model: meta.parts
        Row {
            required property var modelData
            required property int index
            spacing: 0
            Text {
                visible: index > 0
                text: "  ·  "
                color: meta.color
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: meta.pixelSize
            }
            Image {
                objectName: modelData.source === "imdb" ? meta.logoName : ""
                visible: modelData.source === "imdb"
                anchors.verticalCenter: parent.verticalCenter
                // px-score: the logo, a little under the text's height, then a gap
                height: Math.round(meta.pixelSize * 0.95)
                width: Math.round(height * 575 / 289.83)
                sourceSize: Qt.size(width * 2, height * 2)
                source: visible ? Qt.resolvedUrl("../../icons/imdb.svg") : ""
                smooth: true
            }
            Item { visible: modelData.source === "imdb"; width: Math.round(meta.pixelSize * 0.4); height: 1 }
            Text {
                text: modelData.source === "tmdb" ? "★ " + modelData.text : modelData.text
                color: meta.color
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: meta.pixelSize
                font.features: { "tnum": 1 }
            }
        }
    }
}
