// watch/header.js and WatchHeader.qml: the focused title told at the top left
// of Watch, as Playpex TV's title info (Watch header plan, Task 2)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch" as WatchUi
import "../org.kde.bigscreen.homescreen/contents/ui/watch/header.js" as Header

Item {
    id: stage
    width: 1920
    height: 1080
    readonly property var movie: ({ key: "a:movie10", kind: "title", title: "Dune", meta: "2021  ·  Movie  ·  ★ 7.8", overview: "", progress: -1 })
    readonly property var card: ({ key: "p:x", kind: "card", title: "Live news", meta: "", overview: "", progress: -1 })
    Component { id: hc; WatchUi.WatchHeader { u: 1 } }

    TestCase {
        name: "WatchHeader"
        when: windowShown

        function test_meta_adds_runtime() {
            compare(Header.metaLine(stage.movie, { runtime: 155 }, s => s), "2021  ·  Movie  ·  ★ 7.8  ·  2 h 35 min");
            compare(Header.metaLine(stage.movie, { runtime: 120 }, s => s), "2021  ·  Movie  ·  ★ 7.8  ·  2 h");
            compare(Header.metaLine(stage.movie, { runtime: 48 }, s => s), "2021  ·  Movie  ·  ★ 7.8  ·  48 min");
            compare(Header.metaLine(stage.movie, null, s => s), "2021  ·  Movie  ·  ★ 7.8");
            compare(Header.metaLine(stage.card, { runtime: 48 }, s => s), "");
            compare(Header.metaLine(null, null, s => s), "");
        }
        function test_genres_three_at_most() {
            compare(Header.genreLine({ genres: [{ name: "Sci-Fi" }, { name: "Adventure" }, { name: "Drama" }, { name: "War" }] }), "Sci-Fi, Adventure, Drama");
            compare(Header.genreLine({ genres: [] }), "");
            compare(Header.genreLine(null), "");
        }
        function test_story_prefers_entry() {
            compare(Header.story(Object.assign({}, stage.movie, { overview: "A" }), { overview: "B" }), "A");
            compare(Header.story(stage.movie, { overview: "B" }), "B");
            compare(Header.story(stage.movie, null), "");
            compare(Header.story(null, null), "");
        }
        function test_header_card_only_title() {
            const h = createTemporaryObject(hc, stage, { entry: stage.card });
            compare(findChild(h, "headerTitle").text, "Live news");
            verify(!findChild(h, "headerMeta").visible);
            verify(!findChild(h, "headerGenres").visible);
            verify(!findChild(h, "headerStory").visible);
        }
        function test_header_shows_details() {
            const h = createTemporaryObject(hc, stage, { entry: stage.movie, details: { runtime: 155, genres: [{ name: "Sci-Fi" }], overview: "Paul…" } });
            compare(findChild(h, "headerMeta").text, "2021  ·  Movie  ·  ★ 7.8  ·  2 h 35 min");
            compare(findChild(h, "headerGenres").text, "Sci-Fi");
            compare(findChild(h, "headerStory").text, "Paul…");
        }
        function test_header_accent_with_progress() {
            const h = createTemporaryObject(hc, stage, { entry: Object.assign({}, stage.movie, { progress: 0.4 }) });
            verify(h.accent);
            const h2 = createTemporaryObject(hc, stage, { entry: stage.movie });
            verify(!h2.accent);
        }
    }
}
