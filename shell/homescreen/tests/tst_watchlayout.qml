// watch/featured.js and watch/scroll.js: which titles Watch's spotlight shows,
// and where its column sits for a focus (Watch as a TV home plan, Task 2)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch/featured.js" as Featured
import "../org.kde.bigscreen.homescreen/contents/ui/watch/scroll.js" as Scroll
import "../org.kde.bigscreen.homescreen/contents/ui/watch/cover.js" as Cover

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
    // rows that start above the anchor (no spotlight) come down to it
    function test_offset_rows_come_down_to_anchor() {
        compare(Scroll.offset({ area: "rows", row: 0 }, [0], 214, 480), -266);
    }

    // watch/cover.js: the part of a picture that covers its frame
    function near(a, b) { return Math.abs(a - b) < 1e-4; }
    function test_cover_wide_frame_crops_height() {
        const c = Cover.crop(1280, 720, 1680, 500, 0.5);
        verify(near(c.x, 0) && near(c.w, 1));
        verify(near(c.h, (500 / 1680) * (1280 / 720)) && near(c.y, (1 - c.h) / 2));
    }
    function test_cover_align_top() {
        verify(near(Cover.crop(1280, 720, 1680, 500, 0).y, 0));
    }
    function test_cover_poster_in_landscape() {
        const c = Cover.crop(342, 513, 320, 180, 0.5);
        verify(near(c.w, 1) && near(c.h, (180 / 320) * (342 / 513)));
    }
    function test_cover_tall_frame_crops_width() {
        const c = Cover.crop(1280, 720, 400, 600, 0.5);
        verify(near(c.h, 1) && near(c.w, (400 / 600) / (1280 / 720)) && near(c.x, (1 - c.w) / 2));
    }
    function test_cover_same_shape_is_whole() {
        const c = Cover.crop(960, 540, 320, 180, 0.5);
        verify(near(c.x, 0) && near(c.y, 0) && near(c.w, 1) && near(c.h, 1));
    }
    function test_cover_unknown_size_is_whole() {
        compare(Cover.crop(0, 0, 320, 180, 0.5), { x: 0, y: 0, w: 1, h: 1 });
        compare(Cover.crop(960, 540, 0, 180, 0.5), { x: 0, y: 0, w: 1, h: 1 });
    }
}
