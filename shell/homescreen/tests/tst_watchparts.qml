// watch/WatchSpotlight.qml, WatchChips.qml, WatchTile.qml: the pieces of
// Watch as a TV home (plan Task 3)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch" as WatchUi

Item {
    id: stage
    width: 960
    height: 540

    function e(n) { return { key: "k" + n, kind: "title", mediaType: "movie", tmdbId: n, title: "Title " + n, meta: "2024", overview: "", backdrop: "" }; }

    Component { id: spotComponent; WatchUi.WatchSpotlight { u: 0.5; width: 840; height: 250 } }
    Component { id: chipsComponent; WatchUi.WatchChips {
        u: 0.5
        chips: [{ key: "home", label: "For you" }, { key: "movies", label: "Movies" }, { key: "shows", label: "Shows" }]
    } }
    Component { id: tileComponent; WatchUi.WatchTile { u: 0.5; title: "Dune"; subtitle: "2024" } }
    SignalSpy { id: chosenSpy; signalName: "chosen" }

    TestCase {
        name: "WatchParts"
        when: windowShown

        function test_spotlight_wraps() {
            const s = createTemporaryObject(spotComponent, stage, { items: [e(1), e(2), e(3)] });
            s.previous();
            compare(s.page, 2);
            s.next();
            compare(s.page, 0);
        }
        function test_spotlight_advances() {
            const s = createTemporaryObject(spotComponent, stage, { items: [e(1), e(2), e(3)], interval: 100, running: true });
            tryCompare(s, "page", 1, 1000);
        }
        function test_spotlight_waits_while_hidden() {
            const s = createTemporaryObject(spotComponent, stage, { items: [e(1), e(2), e(3)], interval: 100, running: false });
            wait(400);
            compare(s.page, 0);
        }
        function test_spotlight_keeps_page_by_key() {
            const s = createTemporaryObject(spotComponent, stage, { items: [e(1), e(2), e(3)] });
            s.next();
            compare(s.page, 1);
            s.items = [e(9), e(2), e(3)];
            compare(s.page, 1);
            s.items = [e(3), e(9)];
            compare(s.page, 0);
        }
        function test_spotlight_empty_hidden() {
            const s = createTemporaryObject(spotComponent, stage, { items: [] });
            verify(!s.visible);
        }
        function test_chips_move_and_choose() {
            const c = createTemporaryObject(chipsComponent, stage, { current: "home" });
            chosenSpy.target = c;
            chosenSpy.clear();
            verify(c.move(1));
            compare(chosenSpy.count, 1);
            compare(chosenSpy.signalArguments[0][0], "movies");
            c.current = "shows";
            verify(!c.move(1));
        }
        function test_tile_text_only_when_shown() {
            const t = createTemporaryObject(tileComponent, stage, { focused: true });
            verify(!findChild(t, "tileName").visible);
            t.showText = true;
            tryVerify(() => findChild(t, "tileName").visible, 1000);
            tryCompare(findChild(t, "tileArt"), "scale", 1.08, 1000);
        }
    }
}
