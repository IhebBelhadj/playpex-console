// The console's own frame, on top of Playpex's look (PlaypexTheme, generated
// from Playpex's tokens): the display face, the brand mark, the avatars and
// the console's motion. Colours and type for Playpex content come from
// PlaypexTheme; what is only the console's lives here.

pragma Singleton
import QtQuick

QtObject {
    // the theme's colours (docs/themes.md): its accent stands in for Playpex's
    // amber everywhere outside ui/theme/; its glass tints the frosted panes
    readonly property color accent: Themes.current.colors.accent
    readonly property color glassTint: Themes.current.colors.glass

    id: theme

    // the display face: Jost, as on playpex.pages.dev. A variable font: Qt
    // ignores font.weight for it, so each Jost text also sets
    // font.variableAxes: ({ "wght": <weight> })
    readonly property FontLoader jost: FontLoader { source: Qt.resolvedUrl("../../fonts/Jost.woff2") }
    readonly property string displayFont: jost.name

    // Playpex's mark (its gold "play" fold), without the name
    readonly property url mark: Qt.resolvedUrl("../../brand/mark.svg")
    // the same in ink, for white grounds (the hint bar's Home button)
    readonly property url markInk: Qt.resolvedUrl("../../brand/mark-ink.svg")
    // Media Manager's own mark (its white clapperboard, icons/ui/sys-media)
    readonly property url mediaManagerMark: Qt.resolvedUrl("../../icons/ui/sys-media.svg")

    // a profile's picture: Playpex's avatar ids (avatar-01 … avatar-12)
    function avatar(id) {
        const known = /^avatar-(0[1-9]|1[0-2])$/.test(id || "");
        return Qt.resolvedUrl("../../avatars/" + (known ? id : "avatar-01") + ".svg");
    }

    // each avatar's own colour (its picture's ground): the light behind
    // "Choose a profile" takes the focused one's
    readonly property var avatarColors: ({
        "avatar-01": "#2D7FF9", "avatar-02": "#F5C518", "avatar-03": "#E5383B", "avatar-04": "#2BB673",
        "avatar-05": "#8E5CF7", "avatar-06": "#F57C00", "avatar-07": "#14B8A6", "avatar-08": "#EC4899",
        "avatar-09": "#64748B", "avatar-10": "#84CC16", "avatar-11": "#4F46E5", "avatar-12": "#C2410C"
    })
    function avatarColor(id) {
        return avatarColors[id] || avatarColors["avatar-01"];
    }

    // Playpex's moving backdrop (apps/tv/src/app/app.component.ts): each new
    // image zooms slowly, the one before it fades out on top
    readonly property real backdropZoom: 1.13
    readonly property int backdropZoomDuration: 20000
    readonly property int backdropFadeDuration: 1000
}
