// watch/WatchSpotlight.qml, WatchChips.qml, WatchTile.qml: the pieces of
// Watch as a TV home (plan Task 3)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch" as WatchUi

Item {
    id: stage
    width: 960
    height: 540

    function bd(n) { return Object.assign(e(n), { backdrop: "file:///b" + n + ".jpg" }); }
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

        function test_spotlight_picture_covers() {
            // a 16:9 picture (960×540) in the wide spotlight: the whole width, a band of the height
            const s = createTemporaryObject(spotComponent, stage, { width: 1680, height: 500,
                items: [Object.assign(e(1), { backdrop: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/art/playpex-game-god-of-war/card.jpg") })] });
            // the first picture goes to whichever layer fades in over the other
            const layer = ["layerA", "layerB"].map(n => findChild(s, n)).find(l => l.source != "");
            const fx = findChild(layer, "layerEffect");
            verify(fx);
            tryVerify(() => fx.visible, 3000);
            verify(Math.abs(fx.crop.z - 1) < 1e-3, "width " + fx.crop.z);
            verify(Math.abs(fx.crop.w - (500 / 1680) * (960 / 540)) < 1e-3, "height " + fx.crop.w);
        }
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
        // the focused tile grows; its name is Watch's header now, not under it
        function test_tile_has_no_name_under_it() {
            const t = createTemporaryObject(tileComponent, stage, { focused: true });
            verify(findChild(t, "tileName") === null);
            tryCompare(findChild(t, "tileArt"), "scale", 1.08, 1000);
        }

        // a new page: the old words go out first, then the new ones come in
        function test_words_change_after_going_out() {
            const s = createTemporaryObject(spotComponent, stage, { items: [e(1), e(2)] });
            wait(500);
            s.next();
            compare(findChild(s, "spotlightTitle").text, "Title 1");
            tryCompare(findChild(s, "spotlightTitle"), "text", "Title 2", 1000);
        }
        // the page's score as the header's: IMDb's logo and rating once known, by title
        function test_spotlight_imdb_score() {
            const one = Object.assign(e(1), { vote: 7.4 });
            const s = createTemporaryObject(spotComponent, stage, { items: [one, e(2)] });
            compare(findChild(s, "spotlightMeta").text, "2024  ·  ★ 7.4");
            verify(!findChild(s, "spotlightImdb"));
            s.ratings = { "movie:2": { rating: 6.1 } };          // another title's
            compare(findChild(s, "spotlightMeta").text, "2024  ·  ★ 7.4");
            s.ratings = { "movie:1": { rating: 8.2 } };
            compare(findChild(s, "spotlightMeta").text, "2024  ·  IMDb 8.2");
            verify(findChild(s, "spotlightImdb").visible);
        }
        // its story told short, as the header's
        function test_spotlight_story_short() {
            const long = "Dr. Sleech and Dr. Klak, aliens, best friends and intergalactically renowned surgeons, tackle anxiety-eating parasites, illegal time loops and deep-space STIs while their hospital falls apart around them";
            const s = createTemporaryObject(spotComponent, stage, { items: [Object.assign(e(1), { overview: long })] });
            const story = findChild(s, "spotlightStory");
            verify(story.text.length <= 141 && story.text.endsWith("…"), story.text);
        }
        // two quick turns: the picture of the page shown ends up whole
        function test_quick_turns_settle() {
            const s = createTemporaryObject(spotComponent, stage, { items: [bd(1), bd(2), bd(3)] });
            wait(700);
            s.next();
            wait(100);
            s.next();
            wait(900);
            const a = findChild(s, "layerA"), b = findChild(s, "layerB");
            const front = a.z > b.z ? a : b;
            compare(String(front.source), "file:///b3.jpg");
            compare(front.opacity, 1);
        }
    }
}
