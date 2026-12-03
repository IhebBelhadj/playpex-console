// watch/featured.js and watch/scroll.js: which titles Watch's spotlight shows,
// and where its column sits for a focus (Watch as a TV home plan, Task 2)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch/featured.js" as Featured
import "../org.kde.bigscreen.homescreen/contents/ui/watch/scroll.js" as Scroll

TestCase {
    name: "WatchLayout"

    function e(id, bd, type) { return { key: "k" + id, kind: "title", mediaType: type || "movie", tmdbId: id, title: "T" + id, backdrop: bd ? "file:///b" + id + ".jpg" : "" }; }

    function test_pick_skips_progress_and_missing_backdrops() {
        const rails = [
            { id: "cw", kind: "progress", items: [e(1, true)] },
            { id: "tr", kind: "titles", items: [e(2, false), e(3, true), e(4, true)] }
        ];
        compare(Featured.pick(rails, 6).map(x => x.tmdbId), [3, 4]);
    }
    function test_pick_distinct_and_capped() {
        const rails = [
            { id: "a", kind: "titles", items: [e(1, true), e(2, true), e(3, true), e(4, true)] },
            { id: "b", kind: "titles", items: [e(1, true), e(5, true), e(6, true), e(7, true)] }
        ];
        compare(Featured.pick(rails, 6).map(x => x.tmdbId), [1, 2, 3, 4, 5, 6]);
    }
    function test_pick_same_id_other_type_is_another_title() {
        compare(Featured.pick([{ id: "a", kind: "titles", items: [e(1, true, "movie"), e(1, true, "tv")] }], 6).length, 2);
    }
    function test_pick_none() { compare(Featured.pick([], 6), []); }
    function test_offset_rest_above_rows() {
        compare(Scroll.offset({ area: "chips", row: 0 }, [0, 300], 760, 214), 0);
        compare(Scroll.offset({ area: "spotlight", row: 2 }, [0, 300], 760, 214), 0);
    }
    function test_offset_row_title_at_anchor() {
        compare(Scroll.offset({ area: "rows", row: 0 }, [0, 300], 760, 214), 546);
        compare(Scroll.offset({ area: "rows", row: 1 }, [0, 300], 760, 214), 846);
    }
    function test_offset_never_negative() {
        compare(Scroll.offset({ area: "rows", row: 0 }, [0], 150, 214), 0);
    }
}
