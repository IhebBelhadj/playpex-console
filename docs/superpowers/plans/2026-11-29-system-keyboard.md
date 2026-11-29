# The Console's Keyboard in Every App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every app's text field on the TV (Chrome first) opens the console's PlayStation-style keyboard, docked at the bottom, typing into the app, driven by the controller.

**Architecture:** A small Qt 6 program `playpex-keyboard` (`shell/ime/`) that KWin launches as its Wayland input method. It reuses Plasma Keyboard's `input-method-v1` client layer, copied unchanged into `shell/ime/vendor/`, and loads the home's own `keyboard/` and `theme/` QML. A new `keyboard/ImeKeyboard.qml` docks `PsKeyboard` and turns its text changes into edits for the app (`K.edits`). The keyboard grabs the controller's keys while it is open and sends them back to the app when it is closed.

**Tech Stack:** QML (QtQuick, qmltestrunner), Qt 6.12 C++ (Qt6 Gui/Quick/WaylandClient private, `qt6_generate_wayland_protocol_client_sources`), libxkbcommon, wayland-protocols 1.50, KWin 6.8.3, bash.

**Spec:** `docs/superpowers/specs/2026-11-29-system-keyboard-design.md`

## Global Constraints

- Commits: a subject line only, no body, no `Co-Authored-By`, no Claude attribution; never set the author (CLAUDE.md).
- Never modify `~/projects/Playpex`.
- `PlaypexTheme.qml` is generated, never edited by hand.
- `shell/ime/` is GPL-3.0-only with its own `LICENSE`. Every file in `shell/ime/vendor/` keeps its original SPDX header and stays byte-identical to Plasma Keyboard commit `4bbc05d` (https://invent.kde.org/plasma/plasma-keyboard), except `logging.h`, which is ours.
- No ECM, KF6 or PlasmaQuick dependency; only Qt 6, libxkbcommon, wayland-client, wayland-protocols.
- KWin settings for the TV user: `[Wayland] InputMethod=/usr/share/applications/playpex-keyboard.desktop`, `VirtualKeyboardMode=2`, `VirtualKeyboardEnabled=true`.
- Chrome flags: `--enable-wayland-ime --wayland-text-input-version=3`, each on its own line in `~/.config/chrome-flags.conf`.
- The home's existing keyboard behaviour and its 46 QML tests stay green. `PsKeyboard` defaults stay exactly as they are (`docked: false`).
- QML tests: `shell/homescreen/tests/run.sh` (offscreen). C++ tests: ctest under `QT_QPA_PLATFORM=offscreen`.
- Skills for UI steps (Task 2's docked look): impeccable (craft-floor), frontend-design, motion-design.

## Review Focus

1. **The d-pad trapped after closing.** When the keyboard is hidden but the field still has focus, every key except A/Return must reach the app; with no context, KWin sends nothing to us. Tested in Task 3 (`test_hidden_forwards_keys`).
2. **The app's text and the keyboard's drift apart** (an app that sends no surrounding text, or edits the field itself, like autocomplete). The keyboard re-syncs from every surrounding-text update and never erases more than it typed in this session when the app sends none. Tested in Task 3 (`test_sync_from_app`, `test_no_surrounding_text`).
3. **Multi-byte text.** `text-input-v1` cursor positions are UTF-8 byte offsets; `é`, `€` and emoji must not shift the cursor. Tested in Task 4 (`utf8ToIndex`).
4. **A password field.** No suggestions, nothing recorded in history, dots shown. Tested in Task 3 (`test_password_field`).
5. **Repeat of held keys while open** (held B clearing an app's long field, held X) must only erase, never close or reach the app. Tested in Task 3 (`test_held_b_in_app`).

---

### Task 1: The edits for the app, and the field kinds

**Files:**
- Modify: `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/keys.js` (add `edits`)
- Create: `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/ime.js`
- Test: `shell/homescreen/tests/tst_keys.qml` (extend), `shell/homescreen/tests/tst_ime.qml`

**Interfaces:**
- Produces: `K.edits(before, after) -> { erase: int, commit: string, move: int }`. `before`/`after` are keyboard states `{text, cursor}`. `erase` = characters to delete before the cursor, then `commit` is inserted, then the cursor moves by `move` (negative left).
- Produces (`ime.js`, `.pragma library`): `kindFor(purpose: int, hints: int) -> string`, `startPageFor(purpose: int) -> int`, `doneLabelFor(purpose: int) -> string`, `isMultiline(hints: int) -> bool`. The numbers are `zwp_text_input_v1` values: purposes normal 0, alpha 1, digits 2, number 3, phone 4, url 5, email 6, name 7, password 8, date 9, time 10, datetime 11, terminal 12; hints auto_capitalization 0x2, hidden_text 0x40, sensitive_data 0x80, multiline 0x200.

- [ ] **Step 1: Write the failing tests**

In `tst_keys.qml` add `test_edits`:
```js
compare(K.edits({text: "ab", cursor: 2}, {text: "abc", cursor: 3}), {erase: 0, commit: "c", move: 0});
compare(K.edits({text: "abc", cursor: 3}, {text: "ab", cursor: 2}), {erase: 1, commit: "", move: 0});
// a letter typed in the middle: "hel|lo" -> "hell|lo"
compare(K.edits({text: "hello", cursor: 3}, {text: "helllo", cursor: 4}), {erase: 0, commit: "l", move: 0});
// a suggestion replaces the word before the cursor
compare(K.edits({text: "go th", cursor: 5}, {text: "go the ", cursor: 7}), {erase: 2, commit: "the ", move: 0});
compare(K.edits({text: "abc", cursor: 3}, {text: "abc", cursor: 1}), {erase: 0, commit: "", move: -2});
compare(K.edits({text: "abc", cursor: 1}, {text: "abc", cursor: 1}), {erase: 0, commit: "", move: 0});
```
New `tst_ime.qml` (`import "../org.kde.bigscreen.homescreen/contents/ui/keyboard/ime.js" as Ime`), `test_kinds`:
```js
compare(Ime.kindFor(8, 0), "password");
compare(Ime.kindFor(0, 0x40), "password");
compare(Ime.kindFor(5, 0), "address");
compare(Ime.kindFor(6, 0), "address");
compare(Ime.kindFor(2, 0), "address");
compare(Ime.kindFor(7, 0), "name");
compare(Ime.kindFor(0, 0x2), "text");
compare(Ime.kindFor(0, 0), "search");
compare(Ime.startPageFor(3), 1);
compare(Ime.startPageFor(0), 0);
compare(Ime.doneLabelFor(5), "Go");
compare(Ime.doneLabelFor(0), "Done");
verify(Ime.isMultiline(0x200));
verify(!Ime.isMultiline(0x2));
```

- [ ] **Step 2: Run to verify they fail**

Run: `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`
Expected: FAIL in `test_edits` (`K.edits` is not a function) and `tst_ime.qml` (ime.js not found).

- [ ] **Step 3: Implement `edits` in keys.js and `ime.js`**

`edits`: the text after the cursor is unchanged by every keyboard action, so `tail = before.text.length - before.cursor`; `p` = common prefix length of `before.text.slice(0, before.cursor)` and `after.text.slice(0, after.text.length - tail)`; `erase = before.cursor - p`; `commit = after.text.slice(p, after.text.length - tail)`; `move = after.cursor - (p + commit.length)`. `kindFor`: password purpose or hidden_text/sensitive_data → password; 5, 6, 2, 3, 4 → address; 7 → name; auto_capitalization hint → text; else search.

- [ ] **Step 4: Run to verify they pass**

Run: `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`
Expected: `Totals: 48 passed, 0 failed`

- [ ] **Step 5: Commit**

```bash
git add docs/superpowers/specs/2026-11-29-system-keyboard-design.md docs/superpowers/plans/2026-11-29-system-keyboard.md shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/keys.js shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/ime.js shell/homescreen/tests/tst_keys.qml shell/homescreen/tests/tst_ime.qml
git commit -m "feat(keyboard): the edits an app needs for each change, and the kind of an app's field"
```

---

### Task 2: PsKeyboard docked, with a start page and a way to set its text

**Files:**
- Modify: `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/PsKeyboard.qml`
- Test: `shell/homescreen/tests/tst_pskeyboard.qml` (extend), `shell/homescreen/keyboard-harness.qml` (add a docked shot)

**Interfaces:**
- Produces on `PsKeyboard`: `property bool docked: false`; `property int startPage: 0` (the page `reset()` opens on); `readonly property real panelHeight` (the docked panel's height, for the input method's window); `signal edited(var before, var after)` emitted with the `{text, cursor}` before and after on every text or cursor change (`apply`, `moveCursor`), never on `reset`/`setText`; `function setText(text: string, cursor: int)` replaces the text and cursor without emitting `edited`, keeps focus and page.
- Consumes: nothing new.

- [ ] **Step 1: Write the failing tests** in `tst_pskeyboard.qml`

```js
function test_edited_signal() {
    const kb = open({ kind: "address" });
    const seen = [];
    kb.edited.connect((b, a) => seen.push([b.text, b.cursor, a.text, a.cursor]));
    verify(kb.focusKey("a")); keyClick(Qt.Key_Return);
    keyClick(Qt.Key_Backtab);
    compare(seen, [["", 0, "a", 1], ["a", 1, "a", 0]]);
}
function test_set_text_is_quiet() {
    const kb = open({ kind: "address" });
    let n = 0; kb.edited.connect(() => n++);
    kb.setText("hello", 2);
    compare(kb.value, "hello"); compare(kb.cursor, 2); compare(n, 0);
}
function test_start_page() {
    const kb = open({ kind: "address", startPage: 1 });
    compare(kb.page, 1);
}
function test_docked() {
    const kb = open({ kind: "text", docked: true });
    verify(kb.panelHeight > 0 && kb.panelHeight < stage.height * 0.6);
}
```

- [ ] **Step 2: Run to verify they fail**

Run: `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`
Expected: the four new tests FAIL (no `edited`, `setText`, `startPage`, `panelHeight`).

- [ ] **Step 3: Implement**

`edited` from `apply` and `moveCursor` with `{text, cursor}` copies. `reset()` sets `page = startPage`. Docked: no full-screen backdrop and no title; the panel sits at the bottom (`anchors.bottom`, margin `PlaypexTheme.dp(32)`) on its own ink rounded surface the width of the keys plus padding; `panelHeight` is that surface's height plus the margin. Follow the impeccable craft floor: same keys, field and hints as the full-screen keyboard; the opening rises 16dp over 160 ms OutCubic, none under `reduceMotion`.

- [ ] **Step 4: Run to verify they pass, and the harness**

Run: `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`
Expected: `Totals: 52 passed, 0 failed`
Run: `QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qml shell/homescreen/keyboard-harness.qml -- <scratch dir>` after adding a shot `8-docked` (a dark stand-in "app" above, the docked keyboard below).
Expected: 8 PNGs; `8-docked.png` shows the app above and the keyboard on the bottom, not overlapping the top half.

- [ ] **Step 5: Commit**

```bash
git add shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/PsKeyboard.qml shell/homescreen/tests/tst_pskeyboard.qml shell/homescreen/keyboard-harness.qml
git commit -m "feat(keyboard): docked at the bottom for apps, opening on a chosen page, its text set from outside"
```

---

### Task 3: ImeKeyboard: the keyboard wired to an app

**Files:**
- Create: `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/ImeKeyboard.qml`
- Modify: `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/qmldir` (add `ImeKeyboard 1.0 ImeKeyboard.qml`)
- Test: `shell/homescreen/tests/tst_imekeyboard.qml`

**Interfaces:**
- Consumes: Task 1 `K.edits`, `Ime.*`; Task 2 `docked`, `startPage`, `edited`, `setText`, `panelHeight`, `handleKey`, and PsKeyboard's existing `Keys.onReleased` logic exposed as `function handleRelease(k: int, isAutoRepeat: bool) -> bool` (move the body of `Keys.onReleased` into it; `Keys.onReleased` calls it).
- Consumes the bridge (Task 4's `ImeBridge`, a fake in tests), duck-typed: properties `active: bool`, `surroundingText: string`, `cursor: int` (characters), `purpose: int`, `hints: int`, `hasSurroundingText: bool`; methods `commit(text)`, `erase(n)`, `moveCursor(n)`, `submit()`; signal `reset()`.
- Produces on `ImeKeyboard` (an `Item`): `property var bridge`; `property bool shown` (true when the bridge becomes active or gets a new context; false after Done or B on empty); `readonly property real panelHeight`; `function imeKeyPressed(key: int, text: string, isAutoRepeat: bool) -> bool` and `function imeKeyReleased(key: int, isAutoRepeat: bool) -> bool` (true = used, false = send it to the app).

- [ ] **Step 1: Write the failing tests** (`tst_imekeyboard.qml`, a `FakeBridge` QtObject recording calls in an array `log`)

```js
function test_typing_reaches_app()      // kind text; type "h","i" via focusKey+Return: log == ["commit:H", "commit:i"]
function test_backspace_reaches_app()   // X: log ends with "erase:1"
function test_cursor_reaches_app()      // LB: "move:-1"
function test_suggestion_reaches_app()  // type "th", pick "the": log ends ["erase:2", "commit:the "]
function test_done_submits_and_hides()  // RT: log ends "submit"; shown false (single-line)
function test_done_multiline_only_hides() // hints 0x200: RT hides, no "submit"
function test_b_on_empty_hides()        // B with empty text: shown false, nothing in log
function test_hidden_forwards_keys()    // after hiding: imeKeyPressed(Qt.Key_Down,"",false) === false; Key_Escape false; Key_Return === true and shown true again
function test_sync_from_app()           // bridge.surroundingText "hello", cursor 5: kb value "hello", cursor 5, no log entries
function test_no_surrounding_text()     // hasSurroundingText false, start empty; B repeated 5 times after typing 2 letters: log has exactly two "erase:1"
function test_password_field()          // purpose 8: suggestionWords empty; after typing "ab" + RT, SharedSuggestions history has no "ab"
function test_field_kind()              // purpose 5: kind "address", doneLabel "Go"; purpose 3: page 1
function test_held_b_in_app()           // text "ab": Escape press, then 4 repeats: two "erase:1", shown still true
```

- [ ] **Step 2: Run to verify they fail**

Run: `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`
Expected: `tst_imekeyboard.qml` fails to load (`ImeKeyboard` not a type).

- [ ] **Step 3: Implement `ImeKeyboard.qml`**

A `PsKeyboard { docked: true; visible: root.shown }` with `kind`, `startPage`, `doneLabel` from `ime.js`, `maxLength: 100000`. `onEdited`: `const e = K.edits(b, a)`; `erase(e.erase)` if >0, `commit(e.commit)` if non-empty, `moveCursor(e.move)` if non-zero. When the bridge has no surrounding text, `erase` is capped by a counter of characters committed this session. `onDone`: `submit()` unless multiline, then `shown = false`. `onCancelled`: `shown = false`. A `Connections` on the bridge: `onActiveChanged`/`onReset` → `shown = active`, `setText(surroundingText, cursor)`; `onSurroundingTextChanged`/`onCursorChanged` → `setText` when they differ from the keyboard's. `imeKeyPressed` while hidden: Return/Enter/Select → `shown = true`, return true; anything else false. While shown: `kb.handleKey(...)`; return true for every key (nothing leaks to the app while the keyboard is open).

- [ ] **Step 4: Run to verify they pass**

Run: `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`
Expected: `Totals: 65 passed, 0 failed`

- [ ] **Step 5: Commit**

```bash
git add shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/ImeKeyboard.qml shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/qmldir shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/PsKeyboard.qml shell/homescreen/tests/tst_imekeyboard.qml
git commit -m "feat(keyboard): ImeKeyboard types into an app's field and hands the controller back when closed"
```

---

### Task 4: playpex-keyboard, the input-method program

**Files:**
- Create: `shell/ime/LICENSE` (GPL-3.0 text, from `/usr/share/licenses/common/GPL3/license.txt`), `shell/ime/README.md` (what it is, the vendored commit, the licence note)
- Create: `shell/ime/vendor/` — copy unchanged from Plasma Keyboard `4bbc05d` `src/`: `inputmethod.cpp`, `inputmethod_p.h`, `inputplugin.cpp`, `inputplugin.h`, `inputpanelintegration.cpp`, `inputpanelintegration.h`, `inputpanelrole.h`, `qwaylandinputpanelshellintegration.cpp`, `qwaylandinputpanelshellintegration_p.h`, `qwaylandinputpanelsurface.cpp`, `qwaylandinputpanelsurface_p.h`; plus our `vendor/logging.h` (`Q_DECLARE_LOGGING_CATEGORY(PlasmaKeyboard)`, defined in `src/main.cpp` as `"playpex.keyboard"`)
- Create: `shell/ime/CMakeLists.txt`, `shell/ime/src/imebridge.h`, `shell/ime/src/imebridge.cpp`, `shell/ime/src/main.cpp`, `shell/ime/qml/main.qml`, `shell/ime/playpex-keyboard.desktop`
- Test: `shell/ime/tests/tst_imebridge.cpp`
- Modify: `tools/build-console.sh` (build and test `shell/ime` like `shell/gamepad`), `.gitignore` (`shell/ime/build/`)

**Interfaces:**
- Consumes: vendored `InputMethod`, `InputPlugin` (`setGrabbing`, `commit`, `keysym`, `surroundingText`, `cursorPos`, `contentPurpose`, `contentHint`, `hasContext`, signals `contextChanged`, `surroundingTextChanged`, `contentTypeChanged`, `resetRequested`, `keyPressed(QKeyEvent*)`, `keyReleased(QKeyEvent*)`), `initInputPanelIntegration(QWindow*, InputPanelRole::Keyboard)`.
- Produces: `ImeBridge` (`QML_ELEMENT`, `QML_SINGLETON`, module URI `Playpex.Ime`) with exactly Task 3's bridge contract; `active` = `hasContext()`; `hasSurroundingText` = the app has sent surrounding text in this context; `reset()` is emitted on `contextChanged` (a new field) and `resetRequested`; `erase(n)` = n × `keysym(XKB_KEY_BackSpace)` press+release; `moveCursor(n)` = |n| × Left/Right keysyms; `submit()` = Return keysym; `property QObject *handler` — the QML object whose `imeKeyPressed`/`imeKeyReleased` it calls synchronously (`QMetaObject::invokeMethod` with a `bool` return) for each grabbed key, accepting the event when they return true. `static int utf8ToIndex(const QString &text, int byteOffset)`.
- Produces: `qml/main.qml`: a `Window` (transparent, width = screen width, height = `ime.panelHeight`) holding `ImeKeyboard { id: ime; bridge: ImeBridge }`, setting `ImeBridge.handler = ime`; imports `"../keyboard"` (installed beside it, Task 5).

- [ ] **Step 1: Write the failing test** `tst_imebridge.cpp` (QtTest, offscreen, no Wayland)

```cpp
void utf8ToIndex() {
    QCOMPARE(ImeBridge::utf8ToIndex(u"abc"_s, 2), 2);
    QCOMPARE(ImeBridge::utf8ToIndex(u"é a"_s, 2), 1);   // é is 2 bytes
    QCOMPARE(ImeBridge::utf8ToIndex(u"€x"_s, 3), 1);    // € is 3 bytes
    QCOMPARE(ImeBridge::utf8ToIndex(u"a😀b"_s, 5), 3);  // emoji: 4 bytes, 2 UTF-16 units
    QCOMPARE(ImeBridge::utf8ToIndex(u"ab"_s, 99), 2);   // clamped
}
void inactiveWithoutContext() {
    ImeBridge bridge(nullptr);   // no InputPlugin: no context
    QVERIFY(!bridge.active());
    bridge.commit(u"x"_s);       // does nothing, doesn't crash
    bridge.erase(3);
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cmake -S shell/ime -B shell/ime/build -DCMAKE_BUILD_TYPE=Release && cmake --build shell/ime/build`
Expected: build fails (`imebridge.h` missing).

- [ ] **Step 3: Implement**

CMake: `find_package(Qt6 6.6 REQUIRED COMPONENTS Gui Quick Qml WaylandClient Test GuiPrivate WaylandClientPrivate)`, `pkg_check_modules(XKB REQUIRED IMPORTED_TARGET xkbcommon)`, `find_package(Wayland` via `pkg_check_modules(WL REQUIRED IMPORTED_TARGET wayland-client)`, `qt6_generate_wayland_protocol_client_sources(<target> PRIVATE_CODE FILES /usr/share/wayland-protocols/unstable/input-method/input-method-unstable-v1.xml /usr/share/wayland-protocols/unstable/text-input/text-input-unstable-v1.xml)`; a static library `ime_core` (vendor + imebridge) linked by the executable `playpex-keyboard` and by `tst_imebridge`. If a vendored file needs `wayland.xml` code (`QtWayland::wl_keyboard`), add `/usr/share/wayland/wayland.xml` to the generated protocols. `main.cpp` follows Plasma Keyboard's: one `InputMethod` (global), one `InputPlugin(&im)` with `setGrabbing(true)`, the bridge registered as the `Playpex.Ime` singleton instance, `QQmlApplicationEngine` loading `qml/main.qml` from `PLAYPEX_IME_QML` or the default `/usr/share/playpex-console/ime/ime/main.qml`, `initInputPanelIntegration(window, InputPanelRole::Keyboard)` on `objectCreated`, exit 1 if it fails (not launched by KWin). Window visible = `active && ime.shown`. Desktop file: `Name=Playpex Keyboard`, `Exec=/usr/local/bin/playpex-keyboard`, `X-KDE-Wayland-VirtualKeyboard=true`, `NoDisplay=true`.

- [ ] **Step 4: Run to verify it passes**

Run: `cmake --build shell/ime/build -j"$(nproc)" && QT_QPA_PLATFORM=offscreen ctest --test-dir shell/ime/build --output-on-failure`
Expected: `100% tests passed out of 1`
Run: `shell/ime/build/playpex-keyboard; echo $?`
Expected: exit `1` with the "not launched by KWin" message (a desktop session doesn't give it `input-method-v1`).

- [ ] **Step 5: Commit**

```bash
git add shell/ime tools/build-console.sh .gitignore
git commit -m "feat(ime): playpex-keyboard, the console's keyboard as KWin's input method"
```

---

### Task 5: Installed for the TV user, with Chrome asking for it

**Files:**
- Create: `shell/ime/setup-tv-keyboard` (bash; `setup-tv-keyboard <tv home>`: writes `kwinrc [Wayland]` with `kwriteconfig6 --file <home>/.config/kwinrc`, and adds the two Chrome flags to `<home>/.config/chrome-flags.conf` once each, keeping lines already there)
- Create: `shell/ime/tests/test-setup.sh`
- Modify: `shell/install.sh` (new step after "Playpex.Gamepad": install `shell/ime/build/playpex-keyboard` → `/usr/local/bin/`, the desktop file → `/usr/share/applications/`, `shell/ime/qml/main.qml` → `/usr/share/playpex-console/ime/ime/`, the home's `ui/keyboard` and `ui/theme` → `/usr/share/playpex-console/ime/{keyboard,theme}`, then `setup-tv-keyboard "$TV_HOME"` and `chown` what it wrote; "not built" message and skip when the binary is missing)

**Interfaces:**
- Consumes: Task 4's binary, desktop file and `qml/main.qml` path.

- [ ] **Step 1: Write the failing test** `test-setup.sh`

Runs `setup-tv-keyboard` on a `mktemp -d` home whose `chrome-flags.conf` already holds `--force-dark-mode`, twice, then asserts: `kreadconfig6 --file $H/.config/kwinrc --group Wayland --key InputMethod` = `/usr/share/applications/playpex-keyboard.desktop`; `VirtualKeyboardMode` = `2`; `chrome-flags.conf` has `--force-dark-mode`, `--enable-wayland-ime` and `--wayland-text-input-version=3` exactly once each. Prints `ok` and exits 0.

- [ ] **Step 2: Run to verify it fails**

Run: `bash shell/ime/tests/test-setup.sh`
Expected: fails (`setup-tv-keyboard`: no such file).

- [ ] **Step 3: Implement `setup-tv-keyboard` and the install step**

- [ ] **Step 4: Run to verify**

Run: `bash shell/ime/tests/test-setup.sh && bash -n shell/install.sh && echo syntax-ok`
Expected: `ok` then `syntax-ok`

- [ ] **Step 5: Commit**

```bash
git add shell/ime/setup-tv-keyboard shell/ime/tests/test-setup.sh shell/install.sh
git commit -m "feat(ime): installed as the TV's keyboard, and Chrome asks for it"
```

---

### Task 6: Tried on the TV, and the docs

**Files:**
- Modify: `docs/console-plan.md` (status line), `docs/console-next.md` (a "System keyboard" entry: what works, what's left)

This task can't be done without Iheb at the TV: KWin only gives `input-method-v1` to the program it launches. Ask him to run `npm run console:build`, log the TV user out, `sudo shell/install.sh`, log back in, then check, reading `journalctl --since <login> | grep -iE "playpex-keyboard|playpex.keyboard|input method"` after each:

- [ ] **Step 1:** Chrome: focus the search box with the controller. Expected: the docked keyboard opens, typing shows in Chrome as it's typed, RT searches and the keyboard closes, the d-pad then moves around the page.
- [ ] **Step 2:** Chrome's address bar: the `.com` row, RT reads "Go". A password field on a login page: dots, no suggestions.
- [ ] **Step 3:** B on an empty field closes it; A on the same field opens it again; Y, L3, R3 work.
- [ ] **Step 4:** The home's own fields (Profiles → name): still the full-screen keyboard, and no second keyboard on top.
- [ ] **Step 5:** Update the docs with what was seen, and commit

```bash
git add docs/console-plan.md docs/console-next.md
git commit -m "docs(console): the console's keyboard in every app"
```
