// The glass's view of what's behind it, for every pane (ps/GlassPane): the
// home sets one small copy of its backdrop (`source`), what it shows
// (`behind`) and itself (`scope`). Panes inside `scope` frost that copy;
// panes elsewhere (screens over the home) are smoked glass.
pragma Singleton
import QtQuick

QtObject {
    property var source: null
    property Item behind: null
    property Item scope: null
}
