// The console's own frame, on top of Playpex's look (PlaypexTheme, generated
// from Playpex's tokens): the display face, the brand mark, the avatars and
// the console's motion. Colours and type for Playpex content come from
// PlaypexTheme; what is only the console's lives here.

pragma Singleton
import QtQuick

QtObject {
    id: theme

    // the display face: Jost, as on playpex.pages.dev. A variable font: Qt
    // ignores font.weight for it, so each Jost text also sets
    // font.variableAxes: ({ "wght": <weight> })
    readonly property FontLoader jost: FontLoader { source: Qt.resolvedUrl("../../fonts/Jost.woff2") }
    readonly property string displayFont: jost.name

    // Playpex's mark (its gold "play" fold), without the name
    readonly property url mark: Qt.resolvedUrl("../../brand/mark.svg")

    // a profile's picture: Playpex's avatar ids (avatar-01 … avatar-12)
    function avatar(id) {
        const known = /^avatar-(0[1-9]|1[0-2])$/.test(id || "");
        return Qt.resolvedUrl("../../avatars/" + (known ? id : "avatar-01") + ".svg");
    }

    // Playpex's moving backdrop (apps/tv/src/app/app.component.ts): each new
    // image zooms slowly, the one before it fades out on top
    readonly property real backdropZoom: 1.13
    readonly property int backdropZoomDuration: 20000
    readonly property int backdropFadeDuration: 1000
}
