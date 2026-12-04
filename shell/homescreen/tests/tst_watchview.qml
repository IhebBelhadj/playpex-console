// watch/WatchView.qml as a TV home: section chips, a spotlight, rows of
// landscape tiles (Watch as a TV home plan, Task 4). No server: the rows are
// handed in.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch" as WatchUi
import "../org.kde.bigscreen.homescreen/contents/ui/playpex"

Item {
    id: stage
    width: 1920
    height: 1080

    function title(id, type) {
        return { mediaType: type || "movie", tmdbId: id, title: "Title " + id, year: 2024, overview: "Story " + id, voteAverage: 7.5,
                 posterPath: "http://127.0.0.1:9/p" + id + ".jpg", backdropPath: "http://127.0.0.1:9/b" + id + ".jpg" };
    }
    function bare(id) { return { mediaType: "movie", tmdbId: id, title: "Bare " + id, posterPath: "http://127.0.0.1:9/p" + id + ".jpg" }; }
    readonly property var rows: [
        { id: "cw", title: "Continue watching", kind: "progress", items: [
            Object.assign(stage.title(1, "tv"), { kind: "resume", season: 1, episode: 2, positionS: 600, durationS: 1800, ratio: 0.33 }),
            Object.assign(stage.title(2), { kind: "resume", positionS: 60, durationS: 6000, ratio: 0.01 }) ] },
        { id: "a", title: "Trending", kind: "titles", items: [stage.title(10), stage.title(11), stage.title(12), stage.title(13)] },
        { id: "b", title: "Top rated", kind: "titles", items: [stage.title(20), stage.title(21), stage.title(22), stage.title(23)] }
    ]

    Component { id: viewComponent; WatchUi.WatchView { width: 1920; height: 1080; u: 1 } }
    SignalSpy { id: exitSpy; signalName: "exitUp" }

    TestCase {
        name: "WatchView"
        when: windowShown

        function initTestCase() {
            PlaypexClient.eventsEnabled = false;
            PlaypexClient.baseUrl = "http://127.0.0.1:9";
            PlaypexClient.profile = { id: "p1", name: "T" };
            PlaypexClient.watchSoon.stop();
        }
        function init() {
            PlaypexClient.watchSection = "home";
            PlaypexClient.watchSoon.stop();
            PlaypexClient.watchRows = stage.rows;
        }
        function make() {
            const v = createTemporaryObject(viewComponent, stage);
            v.forceActiveFocus();
            return v;
        }

        function test_starts_on_spotlight() {
            const v = make();
            compare(v.area, "spotlight");
            const s = findChild(v, "spotlight");
            verify(s.visible);
            verify(s.items.length > 0 && s.items.length <= 6);
        }
        function test_up_goes_to_chips_then_out() {
            const v = make();
            exitSpy.target = v;
            exitSpy.clear();
            keyClick(Qt.Key_Up);
            compare(v.area, "chips");
            keyClick(Qt.Key_Up);
            compare(exitSpy.count, 1);
        }
        function test_right_on_chips_chooses_section() {
            const v = make();
            keyClick(Qt.Key_Up);
            keyClick(Qt.Key_Right);
            compare(PlaypexClient.watchSection, "movies");
            PlaypexClient.watchSoon.stop();
        }
        function test_down_into_rows_scrolls() {
            const v = make();
            keyClick(Qt.Key_Down);
            compare(v.area, "rows");
            compare(v.railIndex, 0);
            tryVerify(() => findChild(v, "column").y < 0, 2000);
            keyClick(Qt.Key_Down);
            compare(v.railIndex, 1);
        }
        function test_back_from_rows_to_spotlight() {
            const v = make();
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);
            verify(v.canGoBack);
            verify(v.back());
            compare(v.area, "spotlight");
            tryCompare(findChild(v, "column"), "y", 0, 2000);
        }
        function test_no_spotlight_skips_it() {
            PlaypexClient.watchRows = [{ id: "a", title: "Bare", kind: "titles", items: [stage.bare(1), stage.bare(2)] }];
            const v = make();
            compare(v.area, "rows");
            verify(!findChild(v, "spotlight").visible);
            keyClick(Qt.Key_Up);
            compare(v.area, "chips");
            keyClick(Qt.Key_Down);
            compare(v.area, "rows");
        }
        function test_refresh_keeps_focus_and_page() {
            const v = make();
            const spotKey = findChild(v, "spotlight").current.key;
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Right);
            const key = v.current.key;
            PlaypexClient.watchRows = [{ id: "new", title: "New", kind: "titles", items: [stage.title(90), stage.title(91)] }].concat(stage.rows);
            compare(v.current.key, key);
            compare(v.area, "rows");
            compare(findChild(v, "spotlight").current.key, spotKey);
        }
        // in the rows, the focused title is told at the top left
        function test_header_follows_focus() {
            const v = make();
            const h = findChild(v, "watchHeader");
            verify(h);
            verify(!v.headerShown);
            keyClick(Qt.Key_Down);                       // Continue watching
            verify(v.headerShown);
            tryCompare(h, "opacity", 1, 1000);
            compare(findChild(h, "headerTitle").text, v.current.title);
            keyClick(Qt.Key_Down);                       // Trending
            keyClick(Qt.Key_Right);
            compare(findChild(h, "headerTitle").text, "Title 11");
            compare(findChild(h, "headerStory").text, "Story 11");
            keyClick(Qt.Key_Up);
            keyClick(Qt.Key_Up);                         // back to the spotlight
            verify(!v.headerShown);
            tryCompare(h, "opacity", 0, 1000);
        }
        // the focused title's backdrop behind the header, only in the rows
        function test_backdrop_only_in_the_rows() {
            const v = make();
            compare(String(v.backdrop), "");
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);                       // Trending, Title 10
            compare(String(v.backdrop), String(v.current.backdrop));
            verify(String(v.backdrop).length > 0);
            keyClick(Qt.Key_Up);
            keyClick(Qt.Key_Up);
            compare(String(v.backdrop), "");
        }
        // details are kept by title: one arriving for another never shows here
        function test_header_details_by_key() {
            const v = make();
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);                       // Trending, Title 10
            const m = Object.assign({}, v.details);
            m["movie:11"] = { overview: "Late", genres: [{ name: "War" }], runtime: 90 };
            v.details = m;
            const h = findChild(v, "watchHeader");
            compare(findChild(h, "headerGenres").text, "");
            keyClick(Qt.Key_Right);                      // Title 11: its own now
            compare(findChild(h, "headerGenres").text, "War");
        }
        // the TMDB star until IMDb's rating is known, kept by title like the details
        function test_header_imdb_by_key() {
            const v = make();
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);                       // Trending, Title 10
            const h = findChild(v, "watchHeader");
            compare(findChild(h, "headerMeta").text, "2024  ·  Movie  ·  ★ 7.5");
            const r = Object.assign({}, v.ratings);
            r["movie:11"] = { rating: 8.4 };
            v.ratings = r;
            compare(findChild(h, "headerMeta").text, "2024  ·  Movie  ·  ★ 7.5");
            keyClick(Qt.Key_Right);                      // Title 11: its own now
            compare(findChild(h, "headerMeta").text, "2024  ·  Movie  ·  IMDb 8.4");
            tryVerify(() => findChild(h, "headerImdb").visible, 1000, "the logo shown");
        }
        // known details with an IMDb id: its rating is asked for, and asked again when unanswered
        function test_rating_asked_and_retried() {
            const v = make();
            const d = Object.assign({}, v.details);
            d["movie:10"] = { overview: "", genres: [], runtime: 100, imdbId: "tt0000010" };
            v.details = d;
            PlaypexClient.online = true;
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);                       // Trending, Title 10 (the server isn't there)
            tryCompare(PlaypexClient, "online", false, 2000);   // asked
            wait(200);
            verify(v.ratings["movie:10"] === undefined, "not stuck: " + JSON.stringify(v.ratings["movie:10"]));
        }
        // the spotlight is told its titles' ratings
        function test_spotlight_gets_ratings() {
            const v = make();
            const s = findChild(v, "spotlight");
            const r = {};
            r[s.current.mediaType + ":" + s.current.tmdbId] = { rating: 9.1 };
            v.ratings = r;
            tryCompare(findChild(s, "spotlightMeta"), "text", "2024  ·  Movie  ·  IMDb 9.1", 1500);
        }
        // the header ends above the focused row, whatever it says
        function test_header_above_the_row() {
            const long = "Dr. Sleech and Dr. Klak, aliens, best friends and intergalactically renowned surgeons, tackle anxiety-eating parasites, illegal time loops and deep-space STIs while their hospital falls apart around them";
            PlaypexClient.watchRows = [{ id: "a", title: "Long", kind: "titles", items: [
                Object.assign(stage.title(1), { title: "The Second Best Hospital in the Galaxy and Some More Words", overview: long })] }];
            const v = make();
            const d = {};
            d["movie:1"] = { overview: "", genres: [{ name: "Animation" }, { name: "Comedy" }], runtime: 25, imdbId: "tt1" };
            v.details = d;
            v.ratings = { "movie:1": { rating: 7.9 } };
            keyClick(Qt.Key_Down);                       // the spotlight to the row
            compare(v.area, "rows");
            tryCompare(findChild(v, "column"), "y", -v.scrolled, 2000);
            const h = findChild(v, "watchHeader");
            const t = v.currentTile();
            const rowTitleY = t.mapToItem(v, 0, 0).y - 52;
            verify(h.y + h.height + 32 <= rowTitleY, "header ends " + (h.y + h.height) + ", the row's title at " + rowTitleY);
        }
        // the rows sit below the header, the last one whole on screen
        function test_last_row_on_screen() {
            const v = make();
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);
            compare(v.railIndex, 2);
            // once the column has come to rest
            tryCompare(findChild(v, "column"), "y", -v.scrolled, 2000);
            const t = v.currentTile();
            const p = t.mapToItem(v, 0, 0);
            verify(p.y >= v.anchorY, "below the header: " + p.y);
            verify(p.y + t.height <= v.height, "whole on screen: " + (p.y + t.height));
        }

        // away (an app in front, the Library): the spotlight stays on its page
        function test_spotlight_waits_while_away() {
            const v = make();
            const s = findChild(v, "spotlight");
            verify(s.running);
            v.awake = false;
            verify(!s.running);
        }
        // any key the spotlight sees restarts its wait
        function test_keys_restart_the_spotlight_timer() {
            const v = make();
            const s = findChild(v, "spotlight");
            s.interval = 600;
            s.restartTimer();
            wait(400);
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Up);
            wait(350);
            compare(s.page, 0);
        }
        // nothing scrolled: the chips stay
        // no spotlight: the header takes the chips' place, the first row below it
        function test_no_spotlight_rows_below_the_header() {
            PlaypexClient.watchRows = [{ id: "a", title: "Bare", kind: "titles", items: [stage.bare(1), stage.bare(2)] }];
            const v = make();
            compare(v.area, "rows");
            verify(v.headerShown);
            tryCompare(findChild(v, "chips"), "opacity", 0, 1000);
            tryCompare(findChild(v, "column"), "y", -v.scrolled, 2000);
            const t = v.currentTile();
            verify(t.mapToItem(v, 0, 0).y >= v.anchorY, "row 0 under the header: " + t.mapToItem(v, 0, 0).y);
            keyClick(Qt.Key_Up);                         // the chips: back, the header gone
            compare(v.area, "chips");
            tryCompare(findChild(v, "chips"), "opacity", 1, 1000);
            verify(!v.headerShown);
        }
        // a failed details request is asked again at the next rest
        // the rows come up closer to the smaller header
        function test_anchor_under_the_header() {
            const v = make();
            compare(v.anchorY, 440);
        }
        function test_details_failure_retried() {
            const v = make();
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);                       // Trending, Title 10 (the server isn't there)
            wait(1500);
            verify(v.details["movie:10"] === undefined, "not stuck: " + JSON.stringify(v.details["movie:10"]));
        }
        // the same profile again: where you were stays
        function test_same_profile_again_keeps_focus() {
            const v = make();
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Right);
            const key = v.current.key;
            PlaypexClient.profile = { id: "p1", name: "T again" };
            PlaypexClient.watchRows = stage.rows;
            compare(v.area, "rows");
            compare(v.current.key, key);
        }
    }
}
