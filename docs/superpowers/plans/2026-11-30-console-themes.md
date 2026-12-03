# Console Themes and Eclipse Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A theme system any developer can extend, at PS4 level, with Eclipse as its first theme.

A theme sets the ground (shader, picture or video, reacting to the focus), the music, the colours, the icons and the sounds. Themes get a preview gallery, one-file packages and per-profile choice. Eclipse also brings a morph from a game's picture into the eclipse, and its own start animation and profile picker.

**Architecture:** A theme is a folder (`theme.json`, a compiled ground shader, optional sounds), listed by a helper CLI and normalised by a pure JS module. A `Themes` QML singleton holds the chosen theme. `ThemeGround.qml` draws its shader behind the home, the picker and the start animation. `PlaypexBackdrop` morphs a picture into the theme's point (`morph.frag`) when the picture goes away, and grows it back out of that point when it returns.

**Tech Stack:** QML (Qt 6.12, ShaderEffect, qmltestrunner), Vulkan-style GLSL 440 compiled with `qsb`, Python 3 (helper CLI), bash.

**Spec:** `docs/superpowers/specs/2026-11-30-console-themes-design.md`

## Global Constraints

- Commits: a subject line only, no body, no `Co-Authored-By`, no Claude attribution; never set the author.
- `PlaypexTheme.qml` is generated, never edited by hand.
- Paths `ui/…` are under `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/`; `contents/…` its parent.
- Shaders: GLSL 440 with `layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; … }`, compiled by `tools/build-shaders.sh` flags `--glsl "100 es,120,150" --hlsl 50 --msl 12`.
- Ground uniforms, in this order after `qt_Opacity`: `float time; float intro; vec2 resolution; vec2 focusAt; float tab; float pulse;` then the manifest's `ground.uniforms` in their order (colours `vec4`, numbers `float`).
- Ground kinds: `shader`, `image`, `video` (H.264/VP9 in MP4/WebM, looped, muted, `poster` while loading, hidden, or with reduced motion).
- Music: only while the home or the picker shows. Fade in 1.5 s, out 0.8 s. "Theme music" on by default, volume 40%.
- An accent under 3:1 contrast against `colors.ground` is refused (amber kept). Focus stays white.
- Packages: `.playpex-theme` = zip of a theme folder. 200 MB at most, no path leaving it.
- Per profile: the server setting `client.console.theme` on `PATCH /profiles/<id>/settings`. The console's choice is `Plasmoid.configuration.theme`.
- Theme folders: built in `contents/themes/<id>/`; system `/usr/local/share/playpex-console/themes/<id>/`; user `~/.local/share/playpex-console/themes/<id>/`. Later wins: user > system > built-in.
- Default theme: `"eclipse"`. Fallback: `"classic"` (no shader: today's wallpaper and scrim).
- Morph: 900 ms. With reduced motion, a 300 ms fade. Between two pictures, the existing 1 s fade.
- Watch titles keep their backdrops. The ground shows only where there's no picture.
- QML tests: `shell/homescreen/tests/run.sh`. Visual checks: ShaderEffects don't render offscreen. Run harnesses on the desktop session (`/usr/lib/qt6/bin/qml <harness> -- <dir>`, no `QT_QPA_PLATFORM=offscreen`) and look at the shots.

## Skills by task

| Task | Skills |
|---|---|
| 1 Manifest model | superpowers:test-driven-development |
| 2 Helper CLI and checker | superpowers:test-driven-development |
| 3 Themes singleton, Settings row, sounds | superpowers:test-driven-development |
| 4 Eclipse theme and ThemeGround | superpowers:test-driven-development, frontend-design, impeccable (craft floor), motion-design |
| 5 The morph | superpowers:test-driven-development, motion-design, frontend-design |
| 6 Start animation | motion-design, impeccable, superpowers:test-driven-development |
| 7 Profile picker | frontend-design, impeccable |
| 8 Picture and video grounds | superpowers:test-driven-development, frontend-design |
| 9 Reactive grounds | superpowers:test-driven-development, motion-design, frontend-design |
| 10 Theme music | superpowers:test-driven-development, motion-design (fades) |
| 11 Interface colours | superpowers:test-driven-development, impeccable (`colorize`, `audit` for contrast), frontend-design |
| 12 Icon sets | superpowers:test-driven-development, impeccable (icon consistency) |
| 13 Preview gallery | superpowers:test-driven-development, frontend-design, impeccable, motion-design |
| 14 One-file themes | superpowers:test-driven-development, security-review (the zip install) |
| 15 Per-profile themes | superpowers:test-driven-development |
| 16 For theme makers | frontend-design ("more on writing in design": plain copy) |
| 17 On the TV | superpowers:verification-before-completion, superpowers:systematic-debugging if anything is off |

Every task also runs superpowers:verification-before-completion before its commit. Any bug met on the way goes through superpowers:systematic-debugging first.

## Review Focus

1. **A broken user theme** (bad JSON, a shader that doesn't compile or is missing): the console still starts, on Classic, and Settings still lists the good themes. Tested in Task 2 (`bad theme listed as invalid, others fine`) and Task 3 (`test_broken_choice_falls_back`).
2. **Switching theme while the home shows:** the ground changes at once, with no stuck old shader and no black frame. Tested in Task 3 (`test_switch_applies_now`) and checked on the TV in Task 9.
3. **Rapid tab switching mid-morph** (B, LB, RB pressed quickly): no frozen half-morphed picture; the last request wins. Tested in Task 5 (`test_latest_request_wins`).
4. **Reduced motion:** no clock on the ground (`time` still), and a fade instead of the morph. Tested in Task 4 (`test_reduced_motion_stops_time`) and Task 5 (`test_reduced_motion_fades`).
5. **The TV's GPU and the music:** the ground at half resolution, stopped while an app or game has the screen, and a video ground paused with it. Music never plays over a game. Tested in Task 4 (`test_ground_sleeps_when_hidden`), Task 8 (`test_video_pauses_when_hidden`) and Task 10 (`test_music_stops_for_apps`).
6. **A hostile package** (paths with `..`, absolute paths, symlinks, a zip bomb): refused before anything is written. Tested in Task 14 (`zip-slip refused`, `symlink refused`, `too big refused`).

---

### Task 1: The manifest model

**Files:**
- Create: `ui/theme/themes.js` (`.pragma library`)
- Test: `shell/homescreen/tests/tst_themes.qml`

**Interfaces:**
- Produces:
  - `normalize(manifest: object, dir: string) -> {ok: bool, reason: string, theme: object}`.
    - `theme` is `{id, name, author, dir, colors: {ground, accent, glow}, ground: null | {shader: url, speed, uniforms: [{name, value, type: "color"|"float"}]}, morph: null | {x, y, radius}, sounds: {<name>: url}}`.
    - Relative paths are resolved against `dir` (a `file://` URL).
    - Defaults come from `CLASSIC` (`colors` `#141414` / `#FFC107` / `#FFFFFF`, `ground` null, `morph` null, `sounds` `{}`).
  - `merge(lists: array of theme arrays) -> theme array`: later ids replace earlier ones, keeping the first one's position.
  - `pick(themes, id) -> theme`: that id, else `classic`, else `CLASSIC`.
  - `CLASSIC`: the built-in fallback object.

- [ ] **Step 1: Write the failing tests** (`tst_themes.qml`, `import "../org.kde.bigscreen.homescreen/contents/ui/theme/themes.js" as T`)

```js
function test_minimal_manifest() {
  const r = T.normalize({ version: 1, id: "x", name: "X" }, "file:///t/x/");
  verify(r.ok); compare(r.theme.ground, null); compare(r.theme.colors.ground, "#141414");
}
function test_eclipse_manifest() {
  const r = T.normalize({ version: 1, id: "eclipse", name: "Eclipse",
    ground: { shader: "ground.frag.qsb", speed: 0.6, uniforms: { rim: "#F2CE85", size: 1 } },
    morph: { x: 0.93, y: 0.47, radius: 0.24 }, sounds: { boot: "sounds/boot.wav" } }, "file:///t/eclipse/");
  verify(r.ok);
  compare(r.theme.ground.shader, "file:///t/eclipse/ground.frag.qsb");
  compare(r.theme.ground.uniforms, [{ name: "rim", value: "#F2CE85", type: "color" }, { name: "size", value: 1, type: "float" }]);
  compare(r.theme.sounds.boot, "file:///t/eclipse/sounds/boot.wav");
}
function test_rejects() {
  verify(!T.normalize({ version: 2, id: "x", name: "X" }, "file:///t/").ok);   // unknown version
  verify(!T.normalize({ version: 1, name: "X" }, "file:///t/").ok);            // no id
  verify(!T.normalize({ version: 1, id: "../x", name: "X" }, "file:///t/").ok); // id must be [a-z0-9-]+
  verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "../../etc/x.qsb" } }, "file:///t/x/").ok); // no leaving the folder
  verify(!T.normalize({ version: 1, id: "x", name: "X", ground: { shader: "g.qsb", uniforms: { time: 1 } } }, "file:///t/x/").ok); // reserved names: time, intro, resolution, qt_*
}
function test_merge_and_pick() {
  const a = [{ id: "classic" }, { id: "eclipse", name: "built-in" }], b = [{ id: "eclipse", name: "user" }, { id: "mine" }];
  const m = T.merge([a, b]);
  compare(m.map(t => t.id), ["classic", "eclipse", "mine"]); compare(m[1].name, "user");
  compare(T.pick(m, "nope").id, "classic"); compare(T.pick([], "nope").id, "classic");
}
```

- [ ] **Step 2: Run to verify they fail.** Run `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`. Expected: `tst_themes` fails to load (`themes.js` unavailable).
- [ ] **Step 3: Implement** `themes.js`. Reject a path that is absolute or contains `..`. Uniform types: a string starting with `#` is `color`, a number is `float`, anything else is a rejection.
- [ ] **Step 4: Run to verify they pass.** Expected: `0 failed`.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): what a theme is: its manifest, checked and filled in"`

---

### Task 2: The helper that lists themes, and the developers' checker

**Files:**
- Create: `shell/themes/playpex-themes` (Python 3, executable). `playpex-themes list <builtin dir>` prints one JSON line `{"themes": [{"dir": "file:///…/", "manifest": {…}} …], "invalid": [{"dir": …, "reason": …}]}`. It scans the built-in dir, then `/usr/local/share/playpex-console/themes`, then `$XDG_DATA_HOME|~/.local/share/playpex-console/themes`; override the last two with `PLAYPEX_THEMES_SYSTEM` / `PLAYPEX_THEMES_USER` (for tests).
- Create: `tools/make-theme.sh <dir>`: validates the manifest with `playpex-themes check <dir>` (exit 1 with the reason), compiles `ground.frag` → `ground.frag.qsb` with the build's `qsb` flags when there's a `ground.frag`, then prints `ok <id>`.
- Create: `shell/themes/tests/test-themes.sh`
- Modify: `shell/install.sh` (install `playpex-themes` to `/usr/local/bin/`; create `/usr/local/share/playpex-console/themes` and the TV user's `~/.local/share/playpex-console/themes`, owned by them)

**Interfaces:**
- Produces: the CLI above. Its validity rules match Task 1's `normalize` (same reserved names, id pattern, no `..`). A manifest that isn't JSON, or a shader file that doesn't exist, goes to `invalid`.

- [ ] **Step 1: Write the failing test** `test-themes.sh`. In a temp dir, it makes a built-in `classic` and `eclipse`, a user `eclipse` override, a user `mine`, a user `broken` (invalid JSON) and a user `noshader` (`ground.shader` missing), then asserts:
  - `list` prints valid JSON with ids `classic, eclipse, mine` in that order, and the user's eclipse dir;
  - `invalid` has `broken` and `noshader`, each with a non-empty reason;
  - `check` exits 1 for `broken`;
  - `tools/make-theme.sh` on a copy of `shell/themes/template` prints `ok template` and leaves a `ground.frag.qsb`.

  It prints `ok`.
- [ ] **Step 2: Run to verify it fails.** Run `bash shell/themes/tests/test-themes.sh`. Expected: fails (no `playpex-themes`).
- [ ] **Step 3: Implement** the CLI and the checker. A minimal template theme is needed for the last assertion: write `shell/themes/template/theme.json` and `ground.frag` here. Task 8 documents them.
- [ ] **Step 4: Run to verify it passes.** Expected: `ok`. Then `bash -n shell/install.sh && echo syntax-ok`.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): themes listed from the console, the system and the user, and a checker for their makers"`

---

### Task 3: The chosen theme, Settings, and theme sounds

**Files:**
- Create: `ui/theme/Themes.qml` (singleton; add `singleton Themes 1.0 Themes.qml` to `ui/theme/qmldir`)
- Modify: `ui/HomeScreen.qml` (runs `playpex-themes list <contents/themes>` at start through the P5Support executable pattern of `games/GameHelper.qml`, sets `Themes.available` from the reply, and keeps `Themes.chosenId` ↔ `Plasmoid.configuration.theme`); `contents/config/main.xml` (`theme`, String, default `eclipse`); `ui/settings/DeviceSource.qml` (a `dchoice` row "Theme" in the `display` category, stepping through `Themes.available` names); `ui/ps/PsSounds.qml` (each sound's `source: Themes.current.sounds.<name> || Qt.resolvedUrl("../../sounds/<name>.wav")`)
- Test: `shell/homescreen/tests/tst_themesingleton.qml`

**Interfaces:**
- Consumes: Task 1's `normalize`, `merge`, `pick`; Task 2's JSON.
- Produces on `Themes`:
  - `property var available: []` (normalised themes);
  - `property string chosenId: "eclipse"`;
  - `readonly property var current` (= `T.pick(available, chosenId)`);
  - `function load(reply: object)` (reply = the CLI's JSON: normalises, merges, drops invalid ones and keeps their reasons in `invalid`);
  - `property var invalid: []`;
  - `signal changed()` emitted when `current` changes.
- Produces on `DeviceSource`: a row `{kind: "dchoice", key: "theme", label: "Theme", value: <current name>, stepper: true}`. `step(r, d)` sets `Themes.chosenId` to the next or previous theme's id.

- [ ] **Step 1: Write the failing tests**

```js
function test_load_and_current()        // load({themes:[classic, eclipse], invalid:[]}); chosenId "eclipse": current.id "eclipse"
function test_broken_choice_falls_back() // chosenId "gone": current.id "classic"; load with eclipse invalid: current.id "classic", invalid.length 1
function test_switch_applies_now()      // SignalSpy on changed; chosenId "classic" → spy.count 1, current.ground null
function test_settings_row_steps()      // a DeviceSource with Themes.available [classic, eclipse, mine], chosen "eclipse": row value "Eclipse"; step(+1) → chosenId "mine"; step(+1) → "classic" (wraps)
function test_theme_sounds()            // Themes.current with sounds.move "file:///t/m.wav": PsSounds' move source is it; without: ends with "sounds/move.wav"
```

- [ ] **Step 2: Run to verify they fail.** Expected: `Themes` not a type.
- [ ] **Step 3: Implement.** HomeScreen's helper call runs once at start and again when Settings opens, so a theme copied in shows without a restart.
- [ ] **Step 4: Run to verify they pass.** Expected: `0 failed`.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): the console's theme chosen in Settings, applied at once, its sounds too"`

---

### Task 4: The Eclipse theme and the ground

Skills: frontend-design, impeccable (read `craft-floor.md` before the shader), motion-design.

**Files:**
- Create: `contents/themes/eclipse/theme.json`. Spec values: colours ground `#141414`, accent `#F2CE85`, glow `#FFF6E0`; ground `ground.frag.qsb`, speed 0.6, uniforms rim `#F2CE85`, hot `#FFF6E0`, size 1.0, glow 1.0; morph `{x: 0.93, y: 0.47, radius: 0.24}`; sounds boot `sounds/boot.wav` (a copy of `contents/boot/boot.wav` for now).
- Create: `contents/themes/eclipse/ground.frag` (+ `.qsb` via `tools/build-shaders.sh`, extended to also compile `contents/themes/*/ground.frag`)
- Create: `contents/themes/classic/theme.json` (`ground: null`)
- Create: `ui/theme/ThemeGround.qml`
- Modify: `ui/ps/PsHome.qml` (a `ThemeGround` full-screen at the back; `ambience` hidden while `Themes.current.ground` isn't null; the glass copy `glassSource.sourceItem` becomes an Item holding ground and backdrop, called `glassScene`)
- Test: `shell/homescreen/tests/tst_themeground.qml`

**Interfaces:**
- Consumes: `Themes.current`.
- Produces: `ThemeGround { theme: var; intro: real (0..1, default 1); running: bool }`. It's a `ShaderEffect` (in a half-size `layer`) whose properties are `time`, `intro`, `resolution` and one property per `theme.ground.uniforms` entry (created by a `Loader` of a generated component, or `ShaderEffect` dynamic properties set via `setProperty`, whichever compiles). Colours are passed as `Qt.color`.
  - `time` advances at `theme.ground.speed` while `running && visible && !PlaypexTheme.reduceMotion`.
  - With `theme.ground` null, it's a `Rectangle` of `theme.colors.ground` with `visible: false`, letting the wallpaper show as Classic.
  - `property bool sleeping` is true when it's not advancing.

- [ ] **Step 1: Write the failing tests** (`tst_themeground.qml`; ShaderEffect draws nothing offscreen, so the tests check state)

```js
function test_uniforms_from_theme()        // theme eclipse (normalised from its theme.json text): ground.rim is a color equal to "#F2CE85"; ground.size 1
function test_classic_draws_nothing()      // theme classic: the shader item is not visible
function test_reduced_motion_stops_time()  // PlaypexTheme.reduceMotion true: time unchanged after wait(300)
function test_ground_sleeps_when_hidden()  // visible false: sleeping true, time unchanged after wait(300); visible true: advancing
```

- [ ] **Step 2: Run to verify they fail.** Expected: `ThemeGround` not a type.
- [ ] **Step 3: Implement.** Port the canvas's Eclipse shader to GLSL 440:
  - `gl_FragCoord.xy` becomes `vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y) * resolution`;
  - `uTime` becomes `time`;
  - the colours become `vec4.rgb`;
  - the corona and rim light are multiplied by `intro`, so the rim lights up from nothing as `intro` goes 0→1;
  - the result is multiplied by `qt_Opacity`.
- [ ] **Step 4: Run to verify, and look.** Run `shell/homescreen/tests/run.sh | grep Totals` (expected: `0 failed`), `bash tools/build-shaders.sh`, then the ps-harness on the desktop session (no offscreen). Expected: Games with tabs focused and Apps show the eclipse behind the row, with frosted tiles over it; a game's backdrop shows over it.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): Eclipse, the first theme: the home's ground a dark world with light round its rim"`

---

### Task 5: The morph

Skills: motion-design, frontend-design.

**Files:**
- Create: `contents/shaders/morph.frag` (+ `.qsb`): inputs `source` (the picture), `progress` (0 picture, 1 gone), `point` (vec2, 0..1 screen), `radius`, `accent` (vec4).
  - The picture's UVs are pulled toward `point` by `progress` (the picture shrinks into the point), its light is scaled by `1 - progress` and tinted toward `accent` past 0.6, and the mask is a circle that shrinks from the screen's diagonal to `radius` × (1 − progress).
- Create: `ui/ps/morph.js` (`.pragma library`): `plan(fromUrl, toUrl, theme, reducedMotion) -> {kind: "morph-out"|"morph-in"|"fade"|"none", duration}`.
- Modify: `ui/ps/PlaypexBackdrop.qml`. In `promote`, when `morph.js` says `morph-out`, the old slot is drawn through `morph.frag` animating `progress` 0→1 instead of `fadeOut()`. For `morph-in`, the new slot animates 1→0. Add the properties `property var theme` and `property bool reducedMotion`.
- Modify: `ui/ps/PsHome.qml` (passes `Themes.current` to `art.theme`)
- Test: `shell/homescreen/tests/tst_morph.qml`

**Interfaces:**
- Consumes: `Themes.current.morph`, `colors.accent`.
- Produces: `plan(...)` as above, with durations from the spec: morph 900, reduced-motion fade 300, picture-to-picture fade 1000, `none` 0.

- [ ] **Step 1: Write the failing tests**

```js
const eclipse = { morph: { x: 0.93, y: 0.47, radius: 0.24 }, colors: { accent: "#F2CE85" } }, classic = { morph: null };
function test_picture_to_ground() { compare(M.plan("file:///a.jpg", "", eclipse, false), { kind: "morph-out", duration: 900 }); }
function test_ground_to_picture() { compare(M.plan("", "file:///a.jpg", eclipse, false), { kind: "morph-in", duration: 900 }); }
function test_picture_to_picture() { compare(M.plan("file:///a.jpg", "file:///b.jpg", eclipse, false), { kind: "fade", duration: 1000 }); }
function test_classic_fades() { compare(M.plan("file:///a.jpg", "", classic, false).kind, "fade"); }
function test_reduced_motion_fades() { compare(M.plan("file:///a.jpg", "", eclipse, true), { kind: "fade", duration: 300 }); }
function test_nothing_to_nothing() { compare(M.plan("", "", eclipse, false).kind, "none"); }
function test_latest_request_wins()  // a PlaypexBackdrop with theme eclipse: source a.jpg, then "" (morph-out starts), then b.jpg before it ends: after wait(1200), front slot shows b.jpg at progress 0, opacity 1, and no slot is mid-morph
```

- [ ] **Step 2: Run to verify they fail.** Expected: `morph.js` unavailable.
- [ ] **Step 3: Implement** `morph.js`, `morph.frag`, and the PlaypexBackdrop change. A new `show()` during a morph stops it where it is and treats the morphing slot as the old one.
- [ ] **Step 4: Run to verify, and look.** Run `shell/homescreen/tests/run.sh | grep Totals` (expected: `0 failed`). Then the ps-harness on the desktop session with an extra shot series: a game focused, Up to the tabs, shots at 0/300/600/900 ms. Expected: the picture pulls into the sphere and is gone by 900 ms. Going Down, it grows back out.
- [ ] **Step 5: Commit.** `git commit -m "feat(home): a game's picture pulled into the eclipse when it leaves, grown out of it when it comes back"`

---

### Task 6: The start animation in the theme

Skills: motion-design, impeccable.

**Files:**
- Modify: `ui/boot/BootSequence.qml`:
  - a `ThemeGround` (with `intro` animated 0→1 over 1800 ms, InOutCubic) replaces the ink Rectangle, the amber radial glow and the gold dust when `Themes.current.ground` isn't null;
  - the mark's reveal starts at 900 ms, over the rising rim;
  - the theme's `boot` sound plays when present;
  - the closing fade is replaced by `handover` (the mark fades, the ground stays) when themed;
  - Classic keeps today's layers and timeline untouched.
- Modify: `ui/HomeScreen.qml` (the boot's ground and the picker's ground stay continuous: the picker opens over the same ground before the boot's ground fades)
- Modify: `shell/homescreen/boot-harness.qml` (a `theme` argument: `-- <dir> eclipse|classic`)
- Test: `shell/homescreen/tests/tst_boot.qml`

**Interfaces:**
- Consumes: `ThemeGround`, `Themes.current`.
- Produces on `BootSequence`: `readonly property bool themed`, and `signal finished()` (unchanged).

- [ ] **Step 1: Write the failing tests**

```js
function test_themed_boot()   // Themes.current eclipse: boot.themed true; after start(), ground intro 0 at 0 ms, ≥ 0.99 by 2000 ms; finished emitted by 4200 ms
function test_classic_boot()  // classic: themed false; the ink rectangle visible; finished by 4200 ms (today's)
```

- [ ] **Step 2: Run to verify they fail.** Expected: `themed` undefined.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run to verify, and look.** Run `shell/homescreen/tests/run.sh | grep Totals`. Then `/usr/lib/qt6/bin/qml shell/homescreen/boot-harness.qml -- <dir> eclipse` on the desktop session. Expected: frames show the rim lighting up from black, the mark over it, then the ground left alone (no black frame).
- [ ] **Step 5: Commit.** `git commit -m "feat(boot): the start animation lights the theme's ground and hands it to the home"`

---

### Task 7: The profile picker in the theme

Skills: frontend-design, impeccable (craft floor; the picker's content and motion stay).

**Files:**
- Modify: `ui/profiles/ProfilePicker.qml`. The ground Rectangle (`:180-183`) becomes `ThemeGround { theme: Themes.current }`, kept as the ink Rectangle when the theme has no ground. The aura's alpha stops become ×0.5 (0.21 / 0.06 / 0) when themed. The top gradient keeps the heading readable. Everything else stays.
- Modify: `shell/homescreen/profiles-harness.qml` (the `eclipse|classic` argument as in Task 6)
- Test: `shell/homescreen/tests/tst_pickertheme.qml`

- [ ] **Step 1: Write the failing test.** `test_picker_uses_theme_ground`: with `Themes.current` eclipse, the picker has a `ThemeGround` child whose `theme.id` is "eclipse", and the aura's first gradient stop alpha is 0.21. With classic, the ground is the ink Rectangle and the stop alpha is 0.42.
- [ ] **Step 2: Run to verify it fails.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run to verify, and look.** Run `shell/homescreen/tests/run.sh | grep Totals`, then the profiles harness on the desktop session with `tools/fake-server.py` running. Expected: the avatars and heading over the eclipse, as readable as before (text 4.5:1 against the brightest part behind it).
- [ ] **Step 5: Commit.** `git commit -m "feat(profiles): Choose a profile over the theme's ground"`

---

### Task 8: Picture and video grounds

Skills: superpowers:test-driven-development, frontend-design.

**Files:**
- Modify: `ui/theme/themes.js`. `normalize` reads `ground.kind`: `shader` (default when `shader` is set), `image` (`ground.image`) or `video` (`ground.video`, `ground.poster`). Paths are resolved like the shader's, and a kind without its file is rejected.
- Modify: `shell/themes/playpex-themes` (same rules, files must exist)
- Modify: `ui/theme/ThemeGround.qml`. By kind:
  - an `Image` (PreserveAspectCrop, `asynchronous`, `sourceSize` the screen);
  - a `MediaPlayer` + `VideoOutput` (`loops: MediaPlayer.Infinite`, no audio output), playing only while `!sleeping`, with the poster `Image` on top until the first frame and whenever it's paused;
  - or the shader as before.
- Test: `shell/homescreen/tests/tst_themes.qml` (extend), `tst_themeground.qml` (extend)

**Interfaces:**
- Produces: normalised `ground` is `{kind: "shader"|"image"|"video", shader?, image?, video?, poster?, speed, uniforms}`. `ThemeGround.videoPlaying: bool` (read-only).

- [ ] **Step 1: Write the failing tests.**
  - `test_image_ground` normalises `{kind:"image", image:"bg.jpg"}` to `kind` "image" with a resolved URL.
  - `test_video_needs_file` rejects `{kind:"video"}` with no `video`.
  - `test_video_pauses_when_hidden`: a ThemeGround with a video theme (`shell/homescreen/tests/data/loop.webm`, a 1 s black clip made with `ffmpeg -f lavfi -i color=black:s=64x36:d=1 -c:v libvpx-vp9 loop.webm`, committed). It has `videoPlaying` true when visible and false after `visible = false`.
  - `test_reduced_motion_shows_poster`: with reduced motion, `videoPlaying` is false and the poster is visible.
- [ ] **Step 2: Run to verify they fail.** Run `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run to verify they pass, and look.** Make a picture theme and a video theme in `~/.local/share/playpex-console/themes/` on the desktop, then run the ps-harness (not offscreen). Expected: the picture or video behind Apps, the tiles frosting it, the morph into the theme's point.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): a theme's ground can be a picture or a looped video"`

---

### Task 9: Grounds that answer the controller

Skills: superpowers:test-driven-development, motion-design, frontend-design.

**Files:**
- Modify: `ui/theme/Themes.qml`. It gains:
  - `property point focus: Qt.point(0.5, 0.5)`;
  - `property real tab: 0`;
  - `property real pulse: 0`;
  - `function nudge()` (pulse to 1, decaying to 0 over 600 ms, OutCubic).

  `focus` and `tab` are eased in ThemeGround (400 ms OutCubic), not here.
- Modify: `ui/ps/PsHome.qml`. On focus moves it sets `Themes.focus` (the focused tile's centre in 0..1 screen units) and calls `Themes.nudge()`, and sets `Themes.tab` to `categoryIndex`.
- Modify: `ui/theme/ThemeGround.qml` (passes the eased `focus`, `tab`, `pulse` to the shader), `contents/themes/eclipse/ground.frag` and `shell/themes/template/ground.frag` (declare the three uniforms in contract order).
  - Eclipse: the rim's light leans toward the focus. The sweep angle eases toward the direction from the sphere to the focus, within ±0.5 rad of its own slow travel, and `pulse` adds 15% to the rim.
- Test: `tst_themesingleton.qml` (extend)

**Interfaces:**
- Produces: `Themes.focus`, `Themes.tab`, `Themes.pulse`, `Themes.nudge()`.

- [ ] **Step 1: Write the failing tests.**
  - `test_nudge_decays`: after `nudge()`, `pulse` is 1, under 0.5 by 300 ms, and 0 by 700 ms.
  - `test_reduced_motion_no_pulse`: with `PlaypexTheme.reduceMotion`, `nudge()` leaves `pulse` 0.
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement.** Rebuild the shaders with `bash tools/build-shaders.sh`.
- [ ] **Step 4: Run to verify they pass, and look.** Run the ps-harness on the desktop session, stepping along the row. Expected: the rim's light visibly follows the focused tile and glows a little on each step, never jumping.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): the ground answers the controller: the light leans toward the focus"`

---

### Task 10: Theme music

Skills: superpowers:test-driven-development, motion-design (the fades).

**Files:**
- Create: `ui/theme/ThemeMusic.qml`. A `MediaPlayer` (`loops: Infinite`) and an `AudioOutput` whose `volume` animates:
  - 0 → `level` over 1500 ms InOutSine when `playing` becomes true;
  - → 0 over 800 ms when false, then pause.
- Modify: `ui/theme/themes.js` (`music` resolved like other paths); `shell/themes/playpex-themes` (the file must exist); `ui/HomeScreen.qml` (one `ThemeMusic`, `source: Themes.current.music || ""`, `playing: settings on && home or picker shown && root.shellHasFocus`, i.e. not over an app, game or Playpex TV); `contents/config/main.xml` (`themeMusic` Bool default true, `themeMusicVolume` Double default 0.4); `ui/settings/DeviceSource.qml` (rows "Theme music" on/off and "Music volume" stepping by 10%)
- Test: `shell/homescreen/tests/tst_thememusic.qml` (`tests/data/tone.ogg`, a 1 s tone: `ffmpeg -f lavfi -i sine=d=1 tone.ogg`)

**Interfaces:**
- Produces: `ThemeMusic { source: url; playing: bool; level: real; readonly property bool audible }`.

- [ ] **Step 1: Write the failing tests.**
  - `test_fades_in` (`playing` true: volume 0 at once, ≥ 0.39 by 1600 ms with level 0.4);
  - `test_music_stops_for_apps` (`playing` false: volume 0 by 900 ms and the player paused);
  - `test_no_music_in_theme` (source "": `audible` false, no error).
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run to verify they pass.**
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): a theme's music on the home, gone over games and apps"`

---

### Task 11: Interface colours

Skills: superpowers:test-driven-development, impeccable (`colorize` for where the accent goes, `audit` for contrast), frontend-design.

**Files:**
- Modify: `ui/theme/themes.js`. `colors.glass` (default `#FFFFFF`). An accent whose contrast ratio against `colors.ground` is under 3:1 is replaced by `#FFC107`, and `normalize` reports it in `warnings`.
- Modify: `ui/theme/ConsoleTheme.qml` (`readonly property color accent: Themes.current.colors.accent`, `readonly property color glassTint: Themes.current.colors.glass`)
- Modify: every `PlaypexTheme.amber` use outside `ui/theme/` (23 uses in 13 files) → `ConsoleTheme.accent`
- Modify: `ui/ps/GlassPane.qml` and `contents/shaders/glass.frag` (+ `.qsb`). A `tint` uniform, multiplied into the pane's light at 6% so a coloured glass reads as tinted, not painted.
- Test: `tst_themes.qml` (extend), `shell/homescreen/tests/test-no-amber.sh`

**Interfaces:**
- Produces: `ConsoleTheme.accent`, `ConsoleTheme.glassTint`; `normalize(...).warnings: string[]`.

- [ ] **Step 1: Write the failing tests.**
  - `test_low_contrast_accent` (ground `#141414`, accent `#202020` → accent `#FFC107`, warnings length 1);
  - `test_good_accent` (`#F2CE85` kept);
  - `test-no-amber.sh`: `grep -rn "PlaypexTheme.amber" ui | grep -v "^ui/theme/"` prints nothing.
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run, and look.** Run the suite and `bash shell/homescreen/tests/test-no-amber.sh`. Then the ps-harness and keyboard-harness with Eclipse on the desktop session. Expected: the gold accent on the downloads bar, caret and running dots; text contrast unchanged.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): a theme's accent and glass colours through the console"`

---

### Task 12: Icon sets

Skills: superpowers:test-driven-development, impeccable (consistency with the console's 24-grid, 1.75-stroke icons).

**Files:**
- Modify: `shell/themes/playpex-themes`. Each listed theme gains `icons`: the names of the `icons/*.svg` it has (no extension), since QML can't list a folder.
- Modify: `ui/theme/Themes.qml`. `function icon(name: string, fallback: url) -> url` returns the theme's `icons/<name>.svg` when `current.icons` includes `name`, else `fallback`.
- Modify: the icon sources in `ui/ps/PsHome.qml` (tabs), `ui/ps/PsQuickSettings.qml`, `ui/ps/PsControlCenter.qml` (controls), and `ui/ps/PsTile.qml` (`sys-<glyph>` and `-ink`), so each goes through `Themes.icon(...)`.
- Test: `tst_themesingleton.qml` (extend)

**Interfaces:**
- Produces: `Themes.icon(name, fallback)`.

- [ ] **Step 1: Write the failing tests.** `test_icon_override` (a theme with `icons: ["games"]`: `icon("games", X)` is its file, and `icon("watch", X)` is X).
- [ ] **Step 2: Run to verify it fails.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run to verify, and look.** Run the suite, then the ps-harness with a test theme that overrides `games` and `sys-globe`. Expected: those two replaced, every other icon as before.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): a theme can bring its own icons; the console's fill the rest"`

---

### Task 13: The preview gallery

Skills: superpowers:test-driven-development, frontend-design, impeccable, motion-design.

**Files:**
- Create: `ui/settings/ThemeGallery.qml`. A full-screen view over Settings:
  - a row of 400×225 cards, each `preview.png` cropped, else a panel of `colors.ground` with an accent bar;
  - each card shows the name and author;
  - the current theme has a white focus ring and a "Current" label;
  - A applies (`Themes.chosenId`, or the profile's: Task 15);
  - X on a user-installed theme asks "Remove <name>?" and calls `playpex-themes remove <id>`;
  - B closes.
  - Focus motion as the home's row: 200 ms OutCubic.
- Modify: `ui/theme/themes.js` (`preview` resolved; `origin: "builtin"|"system"|"user"` taken from the helper); `shell/themes/playpex-themes` (prints `origin`; `remove <id>` deletes only from the user folder); `ui/settings/DeviceSource.qml` (the Theme row's A opens the gallery; Left/Right still step)
- Test: `shell/homescreen/tests/tst_themegallery.qml`

**Interfaces:**
- Produces: `ThemeGallery { themes: var; currentId: string; signal applied(string id); signal removeRequested(string id); signal closed() }`.

- [ ] **Step 1: Write the failing tests.**
  - `test_apply` (Right, A → `applied("mine")`);
  - `test_builtin_not_removable` (X on eclipse → no `removeRequested`);
  - `test_user_removable` (X on mine, then A on "Remove" → `removeRequested("mine")`);
  - `test_back` (B → `closed`).
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run to verify, and look.** Run the suite, then settings-harness shots of the gallery on the desktop session.
- [ ] **Step 5: Commit.** `git commit -m "feat(settings): themes chosen from a gallery of previews"`

---

### Task 14: One-file themes

Skills: superpowers:test-driven-development, security-review (run on this task's diff before its commit: the install unpacks files from outside).

**Files:**
- Modify: `shell/themes/playpex-themes`. `install <file.playpex-theme>`:
  - opens it with Python's `zipfile`;
  - refuses any member with an absolute path, a `..` part, a symlink (external attributes), or a total uncompressed size over 200 MB;
  - finds `theme.json` at the root or in one top folder;
  - validates it with the same rules as `check`;
  - extracts to a temp dir, then atomically replaces `~/.local/share/playpex-console/themes/<id>`.

  It prints `{"ok": true, "id", "name"}` or `{"ok": false, "reason"}`. `pack <dir> <out>` zips a theme folder.
- Modify: `tools/make-theme.sh` (`--pack <dir>` checks, compiles, then packs to `<id>.playpex-theme`)
- Modify: `ui/files/FileExplorer.qml`. Opening a `.playpex-theme` doesn't call `Qt.openUrlExternally`. It asks "Install the theme <name>?" (a `PsContextMenu` with Install / Cancel), runs the helper's `install`, and on success reloads `Themes` and says "<name> installed".
- Test: `shell/themes/tests/test-themes.sh` (extend)

**Interfaces:**
- Produces: the CLI's `install`, `pack`, `remove`; `Themes.reload()` (reruns `list`).

- [ ] **Step 1: Write the failing tests.** In `test-themes.sh`:
  - `pack` then `install` of the template → ok, and listed as origin user;
  - zip-slip refused (a member `../evil`);
  - symlink refused;
  - too big refused (a 201 MB sparse member);
  - a zip without `theme.json` refused;
  - reinstalling the same id replaces it.
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement.** Then run the security-review skill on this task's diff, and fix what it finds before committing.
- [ ] **Step 4: Run to verify they pass.** Expected: `ok`.
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): a theme in one file, installed from Files"`

---

### Task 15: Per-profile themes

Skills: superpowers:test-driven-development.

**Files:**
- Modify: `ui/theme/Themes.qml`. It gains `property string consoleId` (from `Plasmoid.configuration.theme`) and `property string profileId` (the signed-in profile's `client.console.theme`, or ""). `chosenId` becomes `profileId || consoleId`, and `function choose(id)` sets the profile's when someone is signed in, else the console's.
- Modify: `ui/HomeScreen.qml`.
  - When the profile changes, it reads `client.console.theme` from `GET /settings?profile=<id>` and sets `Themes.profileId`.
  - `Themes.choose` writes `PATCH /profiles/<id>/settings {"client.console.theme": id}`.
  - It follows `settings.changed` events for that profile.
- Modify: `ui/settings/DeviceSource.qml` and `ThemeGallery.qml` (call `Themes.choose`)
- Test: `tst_themesingleton.qml` (extend); `apps/server/test/contract.test.js` (`client.console.theme` stored per profile and returned by `GET /settings?profile=`, if not already covered by the `client.*` tests; add the assertion either way)

**Interfaces:**
- Produces: `Themes.consoleId`, `Themes.profileId`, `Themes.choose(id)`.

- [ ] **Step 1: Write the failing tests.**
  - `test_profile_theme_wins` (consoleId eclipse, profileId mine → current mine);
  - `test_no_profile_theme` (profileId "" → eclipse);
  - `test_choose_while_signed_in` (with a fake writer, `choose("classic")` writes the profile's, and consoleId is unchanged);
  - the server contract assertion.
- [ ] **Step 2: Run to verify they fail.** Run `shell/homescreen/tests/run.sh` and `npm run test:server`.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run to verify they pass.**
- [ ] **Step 5: Commit.** `git commit -m "feat(themes): each profile can have its own theme"`

---

### Task 16: For theme makers

Skills: frontend-design ("more on writing in design": plain copy for the guide).

**Files:**
- Create: `docs/themes.md`. It covers:
  - what a theme can change (ground of three kinds, reacting to the controller, music, colours, icons, sounds, preview);
  - the folder and `theme.json` (every key, its type and default);
  - the shader contract (uniform order with `focus`/`tab`/`pulse`, `time`, `intro`, opaque output, half resolution);
  - video formats, the morph point, the icon grid;
  - packing and installing (`tools/make-theme.sh --pack`, opening the file in Files);
  - the user and system folders;
  - per-profile choice;
  - what's checked, and how a broken theme shows.
- Modify: `shell/themes/template/` (comments in `ground.frag` labelling each uniform, an `icons/` example, a `preview.png`, and a `README.md` of three lines pointing at `docs/themes.md`); `CLAUDE.md` (the layout table gains `shell/themes/`); `docs/console-plan.md` status line.

- [ ] **Step 1: Check the docs against the code.** Follow `docs/themes.md` literally in a temp dir:
  - copy the template, then run `tools/make-theme.sh --pack`;
  - run `playpex-themes install` on the result with `PLAYPEX_THEMES_USER=<tmp>`;
  - run `playpex-themes list contents/themes`.

  Expected: each step's documented output, and `template` listed as origin user.
- [ ] **Step 2: Commit.** `git commit -m "docs(themes): how to make, pack and install a theme"`

---

### Task 17: On the TV

Needs Iheb. Log the TV user out, then from the repo run `sudo shell/install.sh`, and log in again.

- [ ] **Step 1:** The start animation: the rim lights up from black, the mark appears, and "Choose a profile" comes in over the same eclipse with no black frame. The theme's music fades in.
- [ ] **Step 2:** Home on a game: its picture. Up to the tabs: the picture pulls into the sphere. Down: it grows back out. On Apps, the rim's light follows the focused tile.
- [ ] **Step 3:** Start a game: the music fades out and the ground stops. Back home: both return.
- [ ] **Step 4:** Settings › Display › Theme: the gallery. Classic brings back the wallpaper and amber at once; Eclipse returns the gold accent.
- [ ] **Step 5:** A `.playpex-theme` from Downloads opened in Files installs and shows in the gallery. Removing it works. A broken one is refused with a reason.
- [ ] **Step 6:** Two profiles with different themes: choosing each switches the theme.
- [ ] **Step 7:** Note what was seen in `docs/console-next.md`, then `git commit -m "docs(console): themes tried on the TV"`
