// ps/backdrop.js: the home's backdrop is the focused game's, never while the
// tabs have the focus (moving from tab to tab, the ground rests)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/ps/backdrop.js" as Backdrop

TestCase {
    name: "Backdrop"

    readonly property var game: ({ id: "g", backdrop: "file:///g/backdrop.jpg" })

    function test_focused_game_shows_its_backdrop() {
        compare(Backdrop.sourceFor({ category: "games", current: game, onTabs: false }), "file:///g/backdrop.jpg");
    }

    function test_tabs_focused_rest() {
        compare(Backdrop.sourceFor({ category: "games", current: game, onTabs: true }), "");
        compare(Backdrop.sourceFor({ watching: true, watchBackdrop: "file:///w.jpg", category: "watch", onTabs: true }), "");
    }

    // Watch: the focused title's while in the rows (WatchView.backdrop), else none
    function test_watch_rows_show_their_backdrop() {
        compare(Backdrop.sourceFor({ watching: true, watchBackdrop: "file:///w.jpg", category: "watch", onTabs: false }), "file:///w.jpg");
        compare(Backdrop.sourceFor({ watching: true, watchBackdrop: "", category: "watch", onTabs: false }), "");
    }

    function test_apps_never() {
        compare(Backdrop.sourceFor({ category: "apps", current: game, onTabs: false }), "");
    }

    function test_no_backdrop() {
        compare(Backdrop.sourceFor({ category: "games", current: { id: "x" }, onTabs: false }), "");
        compare(Backdrop.sourceFor({ category: "games", current: null, onTabs: false }), "");
    }

    // the game's colour wash rests on the tabs too
    function test_tint_rests_on_tabs() {
        compare(Backdrop.tintFor({ onTabs: true }, "#3366aa"), "transparent");
        compare(Backdrop.tintFor({ onTabs: false }, "#3366aa"), "#3366aa");
    }
}
