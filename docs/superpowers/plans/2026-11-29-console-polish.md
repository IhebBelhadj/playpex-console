# Console Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A blurred keyboard over apps, the right icons and a brightness card in the Home overlay, tabs without a background, and Edit the game without the picture options.

**Architecture:** Five independent changes in the shell. The keyboard window asks KWin to blur behind the keyboard (`KWindowEffects`). The overlay looks each window up among the home's entries (`cards.js`, with the glyph table shared from `ps/glyphs.js`) and gets a Brightness tray card backed by the home's existing `ScreenBrightnessControl`. `PsHome`'s tab pill becomes a sliding bar. `AddGame`'s rows drop the pictures in Edit.

**Tech Stack:** QML (qmltestrunner), Qt 6.12 C++ with KF6 WindowSystem 6.32, bash.

**Spec:** `docs/superpowers/specs/2026-11-29-console-polish-design.md`

## Global Constraints

- Commits: a subject line only, no body, no `Co-Authored-By`, no Claude attribution; never set the author.
- `PlaypexTheme.qml` is generated, never edited by hand.
- All paths under `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/` are written `ui/…` below.
- QML tests: `shell/homescreen/tests/run.sh` (offscreen). C++: ctest under `QT_QPA_PLATFORM=offscreen`. Harnesses run with `QT_QPA_PLATFORM=offscreen`, screenshots into the scratchpad.
- UI steps follow impeccable's craft floor (`~/.claude/skills/impeccable/reference/craft-floor.md`) and the motion-design skill's durations.
- The home's look: ink `#141414`, white focus tiles, amber only where it means something.

## Review Focus

1. **A window with no home entry** (a Chrome PWA, a terminal) must get a glyph card, never an empty or broken icon. Tested in Task 2 (`test_unknown_app_gets_glyph`).
2. **A screen with no brightness control** (a TV without DDC): no Brightness card, and tray navigation still works across Downloads and Sound. Tested in Task 3 (`test_no_brightness_card`).
3. **Two games from the same launcher** (two custom games both under Proton): each card finds its own game by slug, not by the shared Wine app id. Tested in Task 2 (`test_game_by_slug`).
4. **KWin's blur effect is off** on the TV user: the keyboard still reads, and setup turns blur on. Tested in Task 1 (`test-setup.sh` checks `blurEnabled`).
5. **Adding a game** still offers Cover, Background and Logo; only Edit loses them. Tested in Task 5 (`test_add_keeps_pictures`).

---

### Task 1: Blur behind the keyboard over apps

**Files:**
- Modify: `shell/ime/src/imebridge.h`, `shell/ime/src/imebridge.cpp`, `shell/ime/CMakeLists.txt` (`find_package(KF6WindowSystem 6.0 REQUIRED)`, link `KF6::WindowSystem`), `shell/ime/qml/main.qml`, `shell/ime/setup-tv-keyboard`, `ui/keyboard/PsKeyboard.qml` (docked glass 0.55 → 0.45)
- Test: `shell/ime/tests/tst_imebridge.cpp`, `shell/ime/tests/test-setup.sh`

**Interfaces:**
- Produces: `Q_INVOKABLE void ImeBridge::setBlurRegion(QObject *window, const QRectF &keyboard)`, which is `KWindowEffects::enableBlurBehind(window, true, QRegion(keyboard.toAlignedRect()))`, or `false` for an empty rect. `main.qml` calls it wherever it calls `setInputRegion`.

- [ ] **Step 1: Write the failing tests.** In `tst_imebridge.cpp`, `blurRegionAcceptsAWindow()`: a `QWindow` 1920×1080, `bridge.setBlurRegion(&window, QRectF(500,600,900,400))`, then `bridge.setBlurRegion(&window, QRectF())`. No crash offscreen; `QVERIFY(true)` after both, because offscreen has no compositor and the real check is Task 6's on the TV. In `test-setup.sh`, assert `kreadconfig6 --file $H/.config/kwinrc --group Plugins --key blurEnabled` is `true`.
- [ ] **Step 2: Run to verify they fail.** Run `cmake --build shell/ime/build 2>&1 | grep error; bash shell/ime/tests/test-setup.sh`. Expected: a build error (`setBlurRegion` missing) and `FAIL: blurEnabled is ''`.
- [ ] **Step 3: Implement.** The bridge method, the CMake link, the `main.qml` calls (`onKeyboardRectChanged`, `onWidthChanged`, `onHeightChanged`), `kwriteconfig6 --file "$KWINRC" --group Plugins --key blurEnabled true` in `setup-tv-keyboard`, and the docked surface colour `Qt.rgba(0.08, 0.08, 0.08, 0.45)`.
- [ ] **Step 4: Run to verify they pass.** Run `cmake --build shell/ime/build -j"$(nproc)" && QT_QPA_PLATFORM=offscreen ctest --test-dir shell/ime/build && bash shell/ime/tests/test-setup.sh && shell/homescreen/tests/run.sh | grep Totals`. Expected: `100% tests passed`, `ok`, `0 failed`.
- [ ] **Step 5: Commit.** `git commit -m "feat(ime): the page under the keyboard blurred, so the keys read"`

---

### Task 2: The overlay's cards show what the home shows

**Files:**
- Create: `ui/ps/glyphs.js` (`.pragma library`: the `glyphs` map, `appGlyphs` table and `appGlyph(app)` moved out of `ui/ps/PsHome.qml:158-185`; PsHome imports and uses it unchanged)
- Create: `ui/homeoverlay/cards.js`
- Modify: `ui/homeoverlay/HomeOverlayWindow.qml:146-192` (`filterHidden: true`, skip `playpex-keyboard`, cards from `cardFor`, task `pid` passed to the slug lookup), `ui/main.qml:197-222` (the cgroup reader keeps the slug), `ui/ps/PsControlCenter.qml:382-423` (a card with a `glyph` passes it to `PsTile`'s `glyph`)
- Test: `shell/homescreen/tests/tst_cards.qml`

**Interfaces:**
- Produces (`cards.js`): `cardFor(task: {appId, name, pid}, entries: [{id, name, icon, poster}], slug: string) -> {name, poster: string, glyph: string}`. The lookup goes in this order:
  1. `slug` non-empty: the entry whose id is `"playpex-custom-" + slug` or `"playpex-game-" + slug`, or whose `slug` equals it.
  2. Otherwise, the entry whose id equals the bare `appId` (`.desktop` stripped), compared case-insensitively.
  3. Otherwise, a glyph card: `{name: task.name, poster: "", glyph: Glyphs.appGlyph({id: appId, icon: "", name: task.name})}`.
  4. A matched entry gives `poster: entry.poster || ""` and `glyph: entry.poster ? "" : Glyphs.appGlyph(entry)`.
- Produces (`main.qml`): `function gameSlugOf(pid: int, cb: function(string))`. The slug is captured from `app-playpex(-|\x2d)(game|custom)(-|\x2d)<slug>(\.service|\.scope|-)`, or `""`. `inGameUnit(pid, cb)` becomes `gameSlugOf(pid, s => cb(s !== ""))`, and the cache stores the slug.
- Consumes: `HomeScreen.rows.games` and `HomeScreen.rows.apps` (entries `{id, name, icon, poster}`), reached from the overlay as `homeScreen.rows` (`main.qml` has `homeScreen` in scope).

- [ ] **Step 1: Write the failing tests** (`tst_cards.qml`, `import "…/ui/homeoverlay/cards.js" as Cards`)

```js
const entries = [
  { id: "playpex-custom-hollow-knight", name: "Hollow Knight", poster: "file:///g/hk/poster.jpg" },
  { id: "playpex-custom-celeste", name: "Celeste", poster: "file:///g/ce/poster.jpg" },
  { id: "google-chrome", name: "Chrome", icon: "google-chrome", poster: "" }
];
function test_game_by_slug() {
  compare(Cards.cardFor({ appId: "steam_app_0", name: "wine", pid: 10 }, entries, "celeste").poster, "file:///g/ce/poster.jpg");
  compare(Cards.cardFor({ appId: "steam_app_0", name: "wine", pid: 11 }, entries, "hollow-knight").name, "Hollow Knight");
}
function test_app_by_id() {
  const c = Cards.cardFor({ appId: "Google-Chrome.desktop", name: "Google Chrome", pid: 3 }, entries, "");
  compare(c.poster, ""); compare(c.glyph, "globe"); compare(c.name, "Chrome");
}
function test_unknown_app_gets_glyph() {
  const c = Cards.cardFor({ appId: "org.kde.konsole", name: "Konsole", pid: 4 }, entries, "");
  compare(c.glyph, "terminal"); compare(c.poster, "");
  compare(Cards.cardFor({ appId: "xyz", name: "Thing", pid: 5 }, entries, "").glyph, "app");
}
```
Use the glyph names the moved table really gives for "chrome" and "konsole". Read `appGlyphs` and correct `"globe"` and `"terminal"` if the table names them differently.

- [ ] **Step 2: Run to verify they fail.** Run `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`. Expected: `tst_cards` fails to load (`cards.js` unavailable).
- [ ] **Step 3: Implement** `glyphs.js` (PsHome switched to it, behaviour unchanged), `cards.js`, the `main.qml` slug, and `HomeOverlayWindow.updateCards()`. Each task's card is filled when its slug lookup answers (`gameSlugOf` is asynchronous: build the list with `""` first, then update it). The Home card stays as it is.
- [ ] **Step 4: Run to verify, and the harnesses.** Run `shell/homescreen/tests/run.sh | grep Totals` and `QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qml shell/homescreen/ps-harness.qml -- <scratch>/ps`. Expected: `0 failed`. `8-menu-home.png` shows poster cards and white glyph cards like the home's Apps row, and the home's Apps row (`4-…` shots) is unchanged.
- [ ] **Step 5: Commit.** `git commit -m "fix(overlay): each window's card shows its game's poster or the app's glyph, as on the home"`

---

### Task 3: Brightness in the overlay

**Files:**
- Modify: `ui/HomeScreen.qml` (around `quickSys`, `:529-563`), `ui/homeoverlay/HomeOverlayWindow.qml` (`brightness` into `PsControlCenter`, `onBrightnessRequested`), `ui/ps/PsControlCenter.qml` (a third tray card), `shell/homescreen/ps-harness.qml` (a brightness value and a shot `8b-menu-brightness`)
- Test: `shell/homescreen/tests/tst_controlcenter.qml`

**Interfaces:**
- Produces on `HomeScreen`: `readonly property real brightness` (0..1, or `-1` when no display has a brightness control) and `function setBrightness(v: real)`, delegating to the existing `quickSys.brightness` / `quickSys.setBrightness`.
- Produces on `PsControlCenter`: `property real brightness: -1` and `signal brightnessRequested(real value)`. The tray's cards are Downloads, Sound, Brightness (the last only when `brightness >= 0`). Brightness copies the Sound card: icon `sys-brightness`, the percentage, the bar. A starts adjusting, Left and Right step by 0.05 clamped to 0.05..1, and B or A finishes.

- [ ] **Step 1: Write the failing tests** (`tst_controlcenter.qml`: a `PsControlCenter` with two fake cards, controls `[]`, `volume: 0.5`, `brightness: 0.5`, a `SignalSpy` on `brightnessRequested`; drive it with the keys `ps-harness.qml` uses to reach the Sound card in the tray, then Right once more)

```js
function test_brightness_card()     // reach Brightness, A, Right: spy.count 1, value ≈ 0.55
function test_brightness_floor()    // brightness 0.05, A, Left: value 0.05 (never 0: a black screen)
function test_no_brightness_card()  // brightness -1: from Sound, Right stays on Sound; Left goes to Downloads
```

- [ ] **Step 2: Run to verify they fail.** Run `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`. Expected: the first two FAIL (no `brightnessRequested`). The third may pass already: note it in the ledger.
- [ ] **Step 3: Implement** the card, the tray's index logic for 2 or 3 slots, and the wiring.
- [ ] **Step 4: Run to verify, and the harness.** Run `shell/homescreen/tests/run.sh | grep Totals` and the ps-harness. Expected: `0 failed`, and `8b-menu-brightness.png` shows a Brightness card beside Sound in the same style.
- [ ] **Step 5: Commit.** `git commit -m "feat(overlay): screen brightness beside the sound"`

---

### Task 4: Tabs without a background

**Files:**
- Modify: `ui/ps/PsHome.qml:611-689` (the white `pill` becomes a 3dp white bar under the selected tab, on the same `pill.dir` stretch animation; `lit` and the ink icon/text variants go: tabs are always white, the selected one at opacity 1 and weight 600, the others 0.62 and 500)
- Test: `shell/homescreen/ps-harness.qml` shot `4b-tabs` (a visual change: no logic to unit-test; recorded as a ruling)

- [ ] **Step 1: Take the before shot.** Run the ps-harness into `<scratch>/tabs-before`. Expected: `4b-tabs.png` shows the white pill.
- [ ] **Step 2: Implement** the bar: width the tab's label width, 3dp, radius 1.5, `PlaypexTheme.white`, 6dp under the label, left and right edges animated as the pill's were (230/440 ms OutQuint), reduce-motion respected.
- [ ] **Step 3: Verify.** Run the ps-harness into `<scratch>/tabs-after` and `shell/homescreen/tests/run.sh | grep Totals`. Expected: `4b-tabs.png` shows white labels on the capsule with a short white bar under the selected tab, no filled background; `0 failed`.
- [ ] **Step 4: Commit.** `git commit -m "feat(home): the selected tab marked by a bar under it, no background"`

---

### Task 5: Edit the game without the pictures

**Files:**
- Modify: `ui/games/AddGame.qml:280-306` (`rows`: Cover, Background and Logo only when `root.mode !== "look" && root.slug === ""` (Add) or in look mode; `buttons` in Edit: Save, "Change how it looks", Remove from Games; the new button calls `root.look({ id: "playpex-custom-" + root.slug, name: root.name })`)
- Modify: `shell/homescreen/games-harness.qml` (step `6-edit` unchanged; add `6b-edit-to-look` pressing the new button)
- Test: `shell/homescreen/tests/tst_addgame.qml`

**Interfaces:**
- Consumes: `AddGame.rows`, `AddGame.buttons`, `AddGame.mode`, `AddGame.slug`, `AddGame.look(entry)`.

- [ ] **Step 1: Write the failing tests** (`tst_addgame.qml` creates a `Games.AddGame` and sets `mode` and `slug` directly; if `GameHelper` can't load in qmltestrunner, rule it, and verify through the games-harness only)

```js
function keys(a) { return a.rows.map(r => r.key); }
function test_edit_has_no_pictures() {
  add.mode = "edit"; add.slug = "hollow-knight";
  verify(keys(add).indexOf("poster") < 0 && keys(add).indexOf("backdrop") < 0 && keys(add).indexOf("logo") < 0);
  verify(add.buttons.some(b => b.key === "look"));
}
function test_add_keeps_pictures() {
  add.mode = "add"; add.slug = "";
  verify(keys(add).indexOf("poster") >= 0 && keys(add).indexOf("logo") >= 0);
}
function test_look_keeps_pictures() {
  add.mode = "look";
  verify(keys(add).indexOf("backdrop") >= 0);
}
```

- [ ] **Step 2: Run to verify they fail.** Run `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`. Expected: `test_edit_has_no_pictures` FAILs.
- [ ] **Step 3: Implement** the rows, the button, and `onButton` for `look`.
- [ ] **Step 4: Run to verify, and the harness.** Run `shell/homescreen/tests/run.sh | grep Totals` and `QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qml shell/homescreen/games-harness.qml -- <scratch>/games`. Expected: `0 failed`; `6-edit.png` without Cover, Background and Logo; `6b-edit-to-look.png` showing "Edit how it looks".
- [ ] **Step 5: Commit.** `git commit -m "feat(games): Edit the game keeps to the game; its pictures are in how it looks"`

---

### Task 6: Tried on the TV

Needs Iheb at the TV (KWin's blur, real windows, DDC). He logs the TV user out, runs `cd ~/projects/playpex-console-ime && sudo shell/install.sh`, then logs in again.

- [ ] **Step 1:** Chrome on a bright page: the keyboard's glass blurs the page under it, and the keys read.
- [ ] **Step 2:** Start a custom game and Chrome, then press Home: the game's card shows its poster and Chrome a white globe glyph. No keyboard card.
- [ ] **Step 3:** In the overlay, Brightness changes the screen, and doesn't appear on a display without it.
- [ ] **Step 4:** The tabs have no background, and a bar marks the selected one. Edit the game has no pictures, and "Change how it looks" opens them.
- [ ] **Step 5:** Note what was seen in `docs/console-next.md`, then `git commit -m "docs(console): the polish round tried on the TV"`
