# Watch: a cover-cropped spotlight and Playpex's title header over the rows — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Two changes to Watch. The spotlight's pictures cover their frame instead of stretching. In the rows, the focused title is told in a big header at the top left (Playpex TV's title, details and story) instead of the small name under the tile.

**Architecture:**
- **The stretch.** The spotlight, the tiles and the cards all draw their picture through `shaders/card.frag`. They hand it the `Image` as a texture. A texture is the whole picture, so `fillMode: Image.PreserveAspectCrop` never applies: a 16:9 backdrop is pulled across the 1680×500 spotlight, about 1.9 times wider than it should be.
- **The crop fix.** `card.frag` gets a `crop` rectangle in texture coordinates. A pure function `Cover.crop()` works it out from the picture's size and the frame's size.
- **The header.** It is a new `WatchHeader.qml`, fixed at the top left of Watch while the focus is in the rows. Its text comes from a pure `header.js`. The rows now scroll to sit below it, and the tiles no longer write their names under themselves.

**Tech Stack:** Qt 6 QML (Plasma Bigscreen home plasmoid), GLSL 440 → `.qsb` (`tools/build-shaders.sh`), qmltestrunner (`shell/homescreen/tests/run.sh`).

**Spec:** The user's request (2026-12-03), quoted here because there is no separate spec:
> "the carousel's images are stretched and we don't want that, cover instead of stretching and the name is so small for the titles in the posters (so what we do instead is when we scroll to posters we show the title and the other details just like we used to (the way playpex is doing it with a big header on the top left and the description and the other details)"

References for the look:
- Playpex TV's `apps/tv/src/app/ui/title/px-title-info.component.{html,scss}`: the title, then a meta line, then genres, then the overview. The overview is clamped, at most 700dp wide.
- The old Watch header in `git show a923eb4:shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/WatchView.qml` (lines 257–330): `ConsoleTheme.displayFont` ExtraBold title, a 24u meta line (accent when there is progress), a 3-line story, and a 320 ms fade with a 14u rise when the title changes.

## Global Constraints

- Paths below are relative to `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/` unless they start with `shell/`, `tools/` or `docs/`.
- Sizes are in `u`: 1u is 1px at 1080p. Use `root.u` / `tile.u` / `spot.u` as the files already do.
- `theme/PlaypexTheme.qml` is generated: never edit it by hand.
- Commits: a subject line only, `git commit -m "…"`, never a body. No `Co-Authored-By`, no attribution of any kind. Never set the author.
- Reduced motion: every new animation's duration goes through the file's existing `ms()` (0 when `PlaypexTheme.reduceMotion`).
- Tests: `shell/homescreen/tests/run.sh` (all tests) or `shell/homescreen/tests/run.sh -input <file>` (one file). Also run `shell/homescreen/tests/test-compiles.sh` and `shell/homescreen/tests/test-no-amber.sh`.
- After any `.frag` change, run `npm run shaders` (or `tools/build-shaders.sh`) and commit the `.qsb` with the `.frag`.

## Review Focus

1. **Pictures whose shape isn't 16:9 in a 16:9 tile**, such as a poster fallback (2:3) in a landscape tile. They must crop too, not squash. Covered by `test_cover_poster_in_landscape` (Task 1).
2. **A picture not loaded yet** (size 0×0). The crop must fall back to the whole texture, never NaN, which would draw a black frame. Covered by `test_cover_unknown_size_is_whole` (Task 1).
3. **A plugin card or an item with no story, year or genres.** The header must show only the title, with no empty lines and no stray "·". Covered by `test_header_card_only_title` (Task 2).
4. **Scrolling fast through a row.** The header must follow the focus and never show an older title's details. Details arrive later by key, so a late answer for an old title must not land on the new one. Covered by `test_header_details_by_key` (Task 2) and `test_header_follows_focus` (Task 3).
5. **The last row near the bottom of the screen.** With the rows now starting lower, the last row's tiles must still be fully on screen when focused. Covered by `test_last_row_on_screen` (Task 3).

---

### Task 1: Pictures cover their frame (spotlight, tiles, cards)

**Files:**
- Create: `watch/cover.js`
- Modify: `shell/homescreen/org.kde.bigscreen.homescreen/contents/shaders/card.frag` (+ rebuilt `card.frag.qsb`)
- Modify: `watch/WatchSpotlight.qml` (the `Layer` component, ~lines 90–113), `watch/WatchTile.qml` (~line 57 ShaderEffect), `watch/WatchCard.qml` (~line 60 ShaderEffect)
- Test: `shell/homescreen/tests/tst_watchlayout.qml`, `shell/homescreen/tests/tst_watchparts.qml`

**Interfaces:**
- Produces: `Cover.crop(srcW: real, srcH: real, dstW: real, dstH: real, alignY: real) -> {x, y, w, h}`. These are texture coordinates in 0..1. The picture is scaled to cover the frame and centred horizontally. Vertically, `alignY` sets the band: 0 keeps the top, 0.5 the middle, 1 the bottom. When any size is ≤ 0, it returns `{x: 0, y: 0, w: 1, h: 1}`.
- Produces: the `card.frag` uniform `vec4 crop` (x, y, w, h). It samples `texture(source, crop.xy + qt_TexCoord0 * crop.zw)`. The rounded-corner maths keeps using the unshifted `qt_TexCoord0`.

- [ ] **Step 1: Write the failing tests** in `tst_watchlayout.qml` (import `"../org.kde.bigscreen.homescreen/contents/ui/watch/cover.js" as Cover`):

```qml
function near(a, b) { return Math.abs(a - b) < 1e-4; }
function test_cover_wide_frame_crops_height() {
    // 1280×720 into 1680×500: full width, a 0.5952 band of the height
    const c = Cover.crop(1280, 720, 1680, 500, 0.5);
    verify(near(c.x, 0) && near(c.w, 1));
    verify(near(c.h, 0.59524) && near(c.y, (1 - 0.59524) / 2));
}
function test_cover_align_top() {
    const c = Cover.crop(1280, 720, 1680, 500, 0);
    verify(near(c.y, 0));
}
function test_cover_poster_in_landscape() {
    // 2:3 poster into a 16:9 tile: full width, a band of the height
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
```

In `tst_watchparts.qml`, add a spotlight case with a real 16:9 picture. `../art/playpex-game-god-of-war/card.jpg` is 960×540; use it by its `Qt.resolvedUrl` from the test file. Check that the shader is fed the crop:

```qml
function test_spotlight_picture_covers() {
    // a 1680×500 spotlight, one item whose backdrop is the 960×540 card.jpg
    const s = createTemporaryObject(spotlightComponent, stage, { width: 1680, height: 500,
        items: [{ key: "k1", kind: "title", title: "T", backdrop: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/art/playpex-game-god-of-war/card.jpg") }] });
    const fx = findChild(findChild(s, "layerA"), "layerEffect");
    tryVerify(() => fx.visible, 3000);
    verify(Math.abs(fx.crop.z - 1) < 1e-3);                          // the whole width
    verify(Math.abs(fx.crop.w - (500 / 1680) * (960 / 540)) < 1e-3); // a 0.5357 band of the height
}
```

The `crop` value is a `vector4d` (x, y, z = width, w = height). Give each Layer's ShaderEffect `objectName: "layerEffect"`. Make the spotlight with the same Component and item shape the file's spotlight tests already use. If its name differs from `spotlightComponent`, use the file's name.

- [ ] **Step 2: Run them to see them fail**

Run: `shell/homescreen/tests/run.sh -input shell/homescreen/tests/tst_watchlayout.qml` and `… -input shell/homescreen/tests/tst_watchparts.qml`
Expected: FAIL. `cover.js` doesn't exist, and `layerEffect` isn't found.

- [ ] **Step 3: Implement**
  - `watch/cover.js`: `.pragma library` with `crop(srcW, srcH, dstW, dstH, alignY)` as in Interfaces.
  - `card.frag`: add `vec4 crop;` to the uniform block, placed after `vec2 size;`, and sample through it. Rebuild with `npm run shaders`.
  - In each of the three files, the ShaderEffect gets `property vector4d crop`. Its value comes from `Cover.crop(img.implicitWidth, img.implicitHeight, width, height, a)`, returned as `Qt.vector4d(c.x, c.y, c.w, c.h)`. `a` is 0.3 for the spotlight (faces sit in a backdrop's upper part) and 0.5 for tiles and cards. `implicitWidth/Height` are the loaded picture's size, after `sourceSize`.
  - In `WatchTile.qml`, keep `sourceSize.width` as is.
  - In `WatchSpotlight.qml`, keep `sourceSize.width: 1280`.

- [ ] **Step 4: Run them to see them pass, then the whole suite**

Run: `shell/homescreen/tests/run.sh` then `shell/homescreen/tests/test-compiles.sh`
Expected: all pass.

- [ ] **Step 5: Look at it**

Run: `tools/fake-server.py &` then `QT_QPA_PLATFORM=xcb QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qml shell/homescreen/watch-harness.qml -- /tmp/claude-1000/s/808757453999/scratchpad/cover`. The scratch directory is this session's.
Expected: in the spotlight shot, faces and objects keep their proportions, with the top and bottom of the backdrop cut away. Tiles look the same as before.

- [ ] **Step 6: Commit**

```bash
git add shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/cover.js shell/homescreen/org.kde.bigscreen.homescreen/contents/shaders/card.frag shell/homescreen/org.kde.bigscreen.homescreen/contents/shaders/card.frag.qsb shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/WatchSpotlight.qml shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/WatchTile.qml shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/WatchCard.qml shell/homescreen/tests/tst_watchlayout.qml shell/homescreen/tests/tst_watchparts.qml
git commit -m "fix(watch): the spotlight's, tiles' and cards' pictures cover their frame instead of stretching"
```

---

### Task 2: The header's words and its view

**Files:**
- Create: `watch/header.js`, `watch/WatchHeader.qml`
- Test: `shell/homescreen/tests/tst_watchheader.qml` (new)

**Interfaces:**
- Consumes: a Watch entry as `WatchView.entry()` builds it. Its fields are `key, kind ("title"|"card"), title, meta, overview, progress, item`. `item` is the server's catalog item, with `year`, `releaseDate`, `voteAverage` and `mediaType`.
- Consumes: details as `PlaypexClient.title(mediaType, tmdbId)` answers them (`CatalogDetails`): `overview`, `genres: [{id, name}]`, `runtime` (minutes or null) and `tagline`.
- Produces `header.js`:
  - `metaLine(entry, details, translate) -> string`. For a title: `entry.meta`, then the runtime when known (`"1 h 52 min"`, or `"48 min"` under an hour). Parts are joined with `"  ·  "`, as the entry's meta already is. For a card: `entry.meta`. Empty parts are dropped.
  - `genreLine(details) -> string`: up to 3 genre names joined with `", "`, or `""`.
  - `story(entry, details) -> string`: `entry.overview`, else `details.overview`, else `""`.
- Produces `WatchHeader.qml`, with properties:
  - `u: real`, `translate: var`
  - `entry: var`: the focused entry, or null
  - `details: var`: the details for `entry`, or null
  - `accent: bool`: true when `entry.progress >= 0`
  - objectNames `headerTitle`, `headerMeta`, `headerGenres` and `headerStory`.

**Look (from Playpex's px-title-info, sized for the 10-foot screen):**
- A Column 1100u wide.
- Title: `ConsoleTheme.displayFont`, ExtraBold (`font.variableAxes: ({ "wght": 800 })`), 72u, letter-spacing −0.035 × size, white. At most 2 lines (`wrapMode: Text.WordWrap`, `maximumLineCount: 2`, elide right).
- Meta, 16u below: `PlaypexTheme.fontBook` 24u, tabular figures. Colour `ConsoleTheme.accent` when `accent`, else `PlaypexTheme.colorTextMuted`.
- Genres, 6u below: `fontBook` 22u, `colorTextMuted`.
- Story, 22u below: `fontBook` 24u, `colorTextSecondary`, line height 1.25, at most 3 lines, at most 820u wide (Playpex's 700dp).
- Each line is hidden when its text is empty, so the Column closes up.
- On a new `entry.key`, the Column runs the old header's change: opacity 0→1 over `ms(320)` and y +14u→0 over `ms(380)`, both OutCubic. Details arriving for the same key don't replay it.

- [ ] **Step 1: Write the failing tests** in `tst_watchheader.qml`:

```qml
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch" as WatchUi
import "../org.kde.bigscreen.homescreen/contents/ui/watch/header.js" as Header

Item {
    width: 1920; height: 1080
    readonly property var movie: ({ key: "a:movie10", kind: "title", title: "Dune", meta: "2021  ·  Movie  ·  ★ 7.8", overview: "", progress: -1 })
    readonly property var card: ({ key: "p:x", kind: "card", title: "Live news", meta: "", overview: "", progress: -1 })
    Component { id: hc; WatchUi.WatchHeader { u: 1 } }

    TestCase {
        name: "WatchHeader"; when: windowShown
        function test_meta_adds_runtime() {
            compare(Header.metaLine(movie, { runtime: 155 }, s => s), "2021  ·  Movie  ·  ★ 7.8  ·  2 h 35 min");
            compare(Header.metaLine(movie, { runtime: 48 }, s => s), "2021  ·  Movie  ·  ★ 7.8  ·  48 min");
            compare(Header.metaLine(movie, null, s => s), "2021  ·  Movie  ·  ★ 7.8");
        }
        function test_genres_three_at_most() {
            compare(Header.genreLine({ genres: [{ name: "Sci-Fi" }, { name: "Adventure" }, { name: "Drama" }, { name: "War" }] }), "Sci-Fi, Adventure, Drama");
            compare(Header.genreLine(null), "");
        }
        function test_story_prefers_entry() {
            compare(Header.story(Object.assign({}, movie, { overview: "A" }), { overview: "B" }), "A");
            compare(Header.story(movie, { overview: "B" }), "B");
            compare(Header.story(movie, null), "");
        }
        function test_header_card_only_title() {
            const h = createTemporaryObject(hc, parent, { entry: card });
            compare(findChild(h, "headerTitle").text, "Live news");
            verify(!findChild(h, "headerMeta").visible);
            verify(!findChild(h, "headerGenres").visible);
            verify(!findChild(h, "headerStory").visible);
        }
        function test_header_shows_details() {
            const h = createTemporaryObject(hc, parent, { entry: movie, details: { runtime: 155, genres: [{ name: "Sci-Fi" }], overview: "Paul…" } });
            compare(findChild(h, "headerGenres").text, "Sci-Fi");
            compare(findChild(h, "headerStory").text, "Paul…");
        }
    }
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `shell/homescreen/tests/run.sh -input shell/homescreen/tests/tst_watchheader.qml`
Expected: FAIL. `header.js` and `WatchHeader` don't exist.

- [ ] **Step 3: Implement** `watch/header.js` and `watch/WatchHeader.qml` as in Interfaces and Look. The runtime's words go through `translate` (`"h"`, `"min"`).

- [ ] **Step 4: Run it to see it pass**

Run: `shell/homescreen/tests/run.sh -input shell/homescreen/tests/tst_watchheader.qml`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/header.js shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/WatchHeader.qml shell/homescreen/tests/tst_watchheader.qml
git commit -m "feat(watch): a title header in Playpex's way: the name, its details, its genres and its story"
```

---

### Task 3: The header over the rows, the tiles without names

**Files:**
- Modify: `watch/WatchView.qml`. Touch the stories cache (`stories`, `storyOf`, `storyRest`, ~lines 172–193), the page geometry (`anchorY`, ~line 349) and the rail's tiles (`showText`, ~line 479). Add the header outside `column`.
- Modify: `watch/WatchTile.qml`. Remove the `words` Column (`tileName`, ~lines 128–158), `showText` and `wordsIn`. Keep the name drawn on poster or no-picture tiles. Update its top comment.
- Test: `shell/homescreen/tests/tst_watchview.qml`, `shell/homescreen/tests/tst_watchparts.qml`

**Interfaces:**
- Consumes: `WatchHeader { u, translate, entry, details, accent }` (Task 2).
- Produces, on `WatchView`:
  - `details: var`: a map from `mediaType + ":" + tmdbId` to `{overview, genres, runtime}`. It replaces `stories`.
  - `detailsOf(e) -> object|null`.
  - `readonly property bool headerShown: area === "rows" && current !== null`.
  - The header has `objectName: "watchHeader"`.

**Behaviour:**
- **Placement.** The header sits at `x: leftMargin, y: 150u`. It is a child of the view, not of `column`, so it stays put while the column scrolls. It is shown when `headerShown`: opacity 0→1 over `ms(250)`, the same fade the chips and spotlight use going out.
- **Its entry.** The header's `entry` is `current`, and `details` is `detailsOf(current)`.
- **Fetching details.** This replaces the stories fetch. When the focus rests 350 ms on a title (the existing `storyRest`, renamed `detailsRest`), call `PlaypexClient.title(e.mediaType, e.tmdbId)` once per key per session. Store `{overview: d.overview || "", genres: d.genres || [], runtime: d.runtime || null}` under that key. Don't fetch for `kind: "card"` or a missing `tmdbId`. Since the answer is stored by its own key and read through `detailsOf(current)`, a late answer can't land on another title.
- **Row geometry.** `anchorY` becomes `480 * u`: the focused row's title sits below the header. The header is at most 150u + 72u×2 + 16u + 24u + 6u + 22u + 22u + 3×30u ≈ 474u tall. Keep `rowsTop` as it is (the resting page doesn't change).
- **Tiles.** The rail stops passing `showText`, and `textShown`, `restKey` and `textRest` go too. The focused tile still shows its focus ring and scale as today.

- [ ] **Step 1: Write the failing tests.**
  - In `tst_watchview.qml`, replace `test_focused_tile_names_itself` with:

```qml
function test_header_follows_focus() {
    const v = make();
    const h = findChild(v, "watchHeader");
    verify(!v.headerShown);
    keyClick(Qt.Key_Down);                       // Continue watching
    verify(v.headerShown);
    tryCompare(h, "opacity", 1, 1000);
    compare(findChild(h, "headerTitle").text, v.current.title);
    keyClick(Qt.Key_Down);                       // Trending
    keyClick(Qt.Key_Right);
    compare(findChild(h, "headerTitle").text, "Title 11");
    compare(findChild(h, "headerStory").text, "Story 11");
    keyClick(Qt.Key_Up); keyClick(Qt.Key_Up);    // back to the spotlight
    verify(!v.headerShown);
    tryCompare(h, "opacity", 0, 1000);
}
function test_header_details_by_key() {
    const v = make();
    keyClick(Qt.Key_Down); keyClick(Qt.Key_Down);   // Trending, Title 10
    const m = Object.assign({}, v.details);
    m["movie:11"] = { overview: "Late", genres: [{ name: "War" }], runtime: 90 };
    v.details = m;                                  // an answer for another title
    compare(findChild(findChild(v, "watchHeader"), "headerGenres").text, "");
    keyClick(Qt.Key_Right);                         // Title 11: its own details now
    compare(findChild(findChild(v, "watchHeader"), "headerGenres").text, "War");
}
function test_last_row_on_screen() {
    const v = make();
    keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); keyClick(Qt.Key_Down);
    compare(v.railIndex, 2);
    const t = v.currentTile();
    tryVerify(() => { const p = t.mapToItem(v, 0, 0); return p.y >= 480 && p.y + t.height <= v.height; }, 2000);
}
```

  - In `tst_watchparts.qml`, delete `test_tile_text_only_when_shown`, `test_words_change_after_going_out` and `test_quick_turns_settle`, which tested the names under tiles. Add:

```qml
function test_tile_has_no_name_under_it() {
    verify(findChild(tile, "tileName") === null);
}
```

  - Use the tile instance the file already builds for the removed tests.

- [ ] **Step 2: Run them to see them fail**

Run: `shell/homescreen/tests/run.sh -input shell/homescreen/tests/tst_watchview.qml` and `… tst_watchparts.qml`
Expected: FAIL. `watchHeader` isn't found, `headerShown` is undefined, and `tileName` still exists.

- [ ] **Step 3: Implement** as in Behaviour. Update the top comments in `WatchView.qml` and `WatchTile.qml`.

- [ ] **Step 4: Run the whole suite**

Run: `shell/homescreen/tests/run.sh && shell/homescreen/tests/test-compiles.sh && shell/homescreen/tests/test-no-amber.sh`
Expected: all pass.

- [ ] **Step 5: Look at it**

Run the watch-harness as in Task 1, Step 5. It also needs a shot after Down×2 and Right. If the harness has no such shot, add one in `shell/homescreen/watch-harness.qml`, following its existing shots.
Expected:
- The header is at the top left: big title, meta line, genres, 3 lines of story.
- The focused row's name is under the header, with the tiles fully visible.
- Nothing is written under the focused tile.
- The second row's tiles show below.

- [ ] **Step 6: Commit**

```bash
git add shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/WatchView.qml shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/WatchTile.qml shell/homescreen/tests/tst_watchview.qml shell/homescreen/tests/tst_watchparts.qml shell/homescreen/watch-harness.qml
git commit -m "feat(watch): in the rows, the focused title in a big header at the top left instead of a small name under its tile"
```

---

### Task 4: The focused title's backdrop behind the header

This is the old Watch's "behind it, its backdrop" and Playpex TV's. It is its own task so it can be dropped if the plain ground is preferred.

**Files:**
- Modify: `ps/backdrop.js` (`sourceFor`), `ps/PsHome.qml` (the `Backdrop.sourceFor({...})` call, ~line 507), `watch/WatchView.qml` (`backdrop`, ~line 35)
- Test: the existing backdrop tests (`grep -ln "backdrop.js" shell/homescreen/tests/`)

**Interfaces:**
- `WatchView.backdrop` becomes `headerShown && current && current.backdrop ? current.backdrop : ""`.
- `Backdrop.sourceFor(s)`: while `s.watching`, it returns `s.watchBackdrop` (`""` keeps the plain ground). The rest is unchanged.

- [ ] **Step 1: Write the failing test** in the backdrop test file:

```qml
function test_watch_rows_show_their_backdrop() {
    compare(Backdrop.sourceFor({ watching: true, watchBackdrop: "file:///b.jpg", category: "", current: null, onTabs: false }), "file:///b.jpg");
    compare(Backdrop.sourceFor({ watching: true, watchBackdrop: "", category: "", current: null, onTabs: false }), "");
    compare(Backdrop.sourceFor({ watching: true, watchBackdrop: "file:///b.jpg", category: "", current: null, onTabs: true }), "");
}
```

Also replace any existing assertion that says watching always gives `""`.

- [ ] **Step 2: Run it to see it fail.** Expected: the first `compare` gets `""`.

- [ ] **Step 3: Implement** as in Interfaces. Update the comments: `backdrop.js`'s header, and `WatchView.qml` line 8 ("No backdrop behind Watch").

- [ ] **Step 4: Run the whole suite, then look** (the watch-harness shot from Task 3)

Expected:
- The suite passes.
- In the rows, the title's backdrop is behind the header at the top, fading into the ground as the home's backdrop already does.
- On the spotlight, there is no backdrop.

- [ ] **Step 5: Commit**

```bash
git add shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/ps/backdrop.js shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/ps/PsHome.qml shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/watch/WatchView.qml shell/homescreen/tests/
git commit -m "feat(watch): the focused title's backdrop behind its header in the rows"
```
