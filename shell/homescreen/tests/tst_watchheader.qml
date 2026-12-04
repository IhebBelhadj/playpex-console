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
    readonly property var movie: ({ key: "a:movie10", kind: "title", title: "Dune", meta: "2021  ·  Movie", vote: 7.8, overview: "", progress: -1 })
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
        // the score: IMDb's once known, else TMDB's star; a card has none
        function test_score_prefers_imdb() {
            compare(Header.score(stage.movie, { rating: 8 }), { source: "imdb", text: "8.0" });
            compare(Header.score(stage.movie, { rating: null }), { source: "tmdb", text: "7.8" });
            compare(Header.score(stage.movie, null), { source: "tmdb", text: "7.8" });
            compare(Header.score(Object.assign({}, stage.movie, { vote: 0 }), null), null);
            compare(Header.score(Object.assign({}, stage.movie, { vote: 0 }), { rating: 6.45 }), { source: "imdb", text: "6.5" });
            compare(Header.score(stage.card, { rating: 8 }), null);
            compare(Header.score(null, null), null);
        }
        function test_meta_with_imdb() {
            compare(Header.metaLine(stage.movie, { runtime: 155 }, s => s, { rating: 8.1 }), "2021  ·  Movie  ·  IMDb 8.1  ·  2 h 35 min");
            const parts = Header.metaParts(stage.movie, { runtime: 155 }, s => s, { rating: 8.1 });
            compare(parts.length, 3);
            compare(parts[1], { source: "imdb", text: "8.1" });
            compare(parts[0], { source: "", text: "2021  ·  Movie" });
            // Continue watching: no vote of its own, IMDb's once known
            const cw = { key: "cw:tv1", kind: "title", title: "X", meta: "S1 E2 · 20 min left", vote: 0, progress: 0.3 };
            compare(Header.metaLine(cw, null, s => s, null), "S1 E2 · 20 min left");
            compare(Header.metaLine(cw, null, s => s, { rating: 7.2 }), "S1 E2 · 20 min left  ·  IMDb 7.2");
        }
        // what to ask the server next for a title: its details, then its IMDb rating
        function test_next_lookup() {
            compare(Header.nextLookup({}, {}, "movie:1"), "details");
            compare(Header.nextLookup({ "movie:1": null }, {}, "movie:1"), "");                       // asked
            compare(Header.nextLookup({ "movie:1": { imdbId: "" } }, {}, "movie:1"), "");             // none on IMDb
            compare(Header.nextLookup({ "movie:1": { imdbId: "tt1" } }, {}, "movie:1"), "rating");
            compare(Header.nextLookup({ "movie:1": { imdbId: "nope" } }, {}, "movie:1"), "");
            compare(Header.nextLookup({ "movie:1": { imdbId: "tt1" } }, { "movie:1": null }, "movie:1"), "");
            compare(Header.nextLookup({ "movie:1": { imdbId: "tt1" } }, { "movie:1": { rating: 7 } }, "movie:1"), "");
        }
        // a short story: whole sentences when they fill most of it, else whole words and "…"
        function test_short_story() {
            compare(Header.shortStory("A boy and his dog.", 140), "A boy and his dog.");
            compare(Header.shortStory("", 140), "");
            const two = "Paul Atreides unites with Chani and the Fremen while seeking revenge against the conspirators who destroyed his family. Facing a choice between the love of his life and the fate of the universe, he must prevent a terrible future.";
            compare(Header.shortStory(two, 140), "Paul Atreides unites with Chani and the Fremen while seeking revenge against the conspirators who destroyed his family.");
            const one = "Dr. Sleech and Dr. Klak, aliens, best friends and intergalactically renowned surgeons, tackle anxiety-eating parasites, illegal time loops and deep-space STIs while their hospital falls apart around them";
            const cut = Header.shortStory(one, 140);
            verify(cut.length <= 141, cut.length + ": " + cut);
            verify(cut.endsWith("…"), cut);
            verify(one.startsWith(cut.slice(0, -1)), "a beginning of the story: " + cut);
            verify(/[ ,;:]/.test(one.charAt(cut.length - 1)), "cut between words: " + cut);
            verify(!/[ ,;:]…$/.test(cut), "no space or comma before the ellipsis: " + cut);
            // a sentence too short to stand alone: words instead ("Dr." is no sentence end either)
            const short = "It ends. " + one;
            verify(Header.shortStory(short, 140).endsWith("…"));
            compare(Header.shortStory("x".repeat(200), 140), "x".repeat(140) + "…");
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
            verify(!findChild(h, "headerImdb"), "no IMDb logo without its rating");
        }
        // an IMDb rating: the logo and the score, instead of TMDB's star
        function test_header_imdb_logo() {
            const h = createTemporaryObject(hc, stage, { entry: stage.movie, details: { runtime: 155 }, imdb: { rating: 8.1 } });
            compare(findChild(h, "headerMeta").text, "2021  ·  Movie  ·  IMDb 8.1  ·  2 h 35 min");
            const logo = findChild(h, "headerImdb");
            verify(logo.visible);
            verify(String(logo.source).endsWith("icons/imdb.svg"), logo.source);
            tryCompare(logo, "status", Image.Ready);
            verify(logo.height > 0 && logo.width > logo.height * 1.8, logo.width + "x" + logo.height);
        }
        // the story told short in the header
        function test_header_story_is_short() {
            const long = "Dr. Sleech and Dr. Klak, aliens, best friends and intergalactically renowned surgeons, tackle anxiety-eating parasites, illegal time loops and deep-space STIs while their hospital falls apart around them";
            const h = createTemporaryObject(hc, stage, { entry: Object.assign({}, stage.movie, { overview: long }) });
            const s = findChild(h, "headerStory");
            verify(s.text.length <= Header.STORY_CHARS + 1, s.text);
            verify(s.lineCount <= 2, "lines: " + s.lineCount);
            verify(!s.truncated, "told whole, without Qt's cut");
        }
        // a long name stays on one line, smaller, so the header keeps above the rows
        function test_long_title_keeps_the_header_short() {
            const long = Object.assign({}, stage.movie, { title: "The Second Best Hospital in the Galaxy and Some More Words",
                overview: "Dr. Sleech and Dr. Klak — aliens, best friends and intergalactically renowned surgeons — tackle anxiety-eating parasites, illegal time loops and deep-space STIs, and then some more, and more again, and more." });
            const h = createTemporaryObject(hc, stage, { entry: long, details: { genres: [{ name: "Animation" }], runtime: 25 } });
            const t = findChild(h, "headerTitle");
            compare(t.lineCount, 1);
            verify(t.font.pixelSize < 60 || t.truncated, "smaller or cut");
            verify(t.font.pixelSize >= 40, "never below 40: " + t.font.pixelSize);
            verify(h.height <= 260, "header " + h.height);
        }
        // a name that fits once smaller is never cut
        function test_shrunk_title_is_whole() {
            const words = "Pirates of the Caribbean: Dead Man's Chest and more words to make it long".split(" ");
            const h = createTemporaryObject(hc, stage, { entry: stage.movie });
            const t = findChild(h, "headerTitle");
            for (let n = 4; n <= words.length; n++) {
                h.entry = Object.assign({}, stage.movie, { key: "k" + n, title: words.slice(0, n).join(" ") });
                verify(t.font.pixelSize <= 60, "at most 60: " + t.font.pixelSize);
                if (t.font.pixelSize > 40)
                    verify(!t.truncated, n + " words at " + t.font.pixelSize + "px cut");
            }
        }
        function test_header_accent_with_progress() {
            const h = createTemporaryObject(hc, stage, { entry: Object.assign({}, stage.movie, { progress: 0.4 }) });
            verify(h.accent);
            const h2 = createTemporaryObject(hc, stage, { entry: stage.movie });
            verify(!h2.accent);
        }
    }
}
