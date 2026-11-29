# The PlayStation-style keyboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the shell's A–Z on-screen keyboard (`profiles/TextKeyboard.qml`) in every text field with a QWERTY keyboard driven like the PlayStation's: face buttons for delete and space, shoulders for the cursor, triggers for shift and Done, pages for numbers and symbols, a suggestions row, accents on a held key.

**Architecture:** The text logic is a pure JS library (`keyboard/keys.js`) tested with `qmltestrunner`; one QML component (`keyboard/PsKeyboard.qml`) with the old component's API draws it and handles the keys Plasma Bigscreen's input handler already sends. The buttons that handler drops (Y, L3, R3) come from a small SDL3 QML plugin (`Playpex.Gamepad`), loaded through a `Loader` so the keyboard works without it.

**Tech Stack:** Qt 6 QML (QtQuick, QtQuick.Controls not needed), QtQuickTest (`/usr/lib/qt6/bin/qmltestrunner`), C++20 + SDL3 3.4 (`sdl3` package) + QtTest for the plugin, CMake (as `apps/player`).

**Spec:** `docs/work-plan.md` §5 "The keyboard (PlayStation-style)" (on branch `work-agents`, and as an untracked copy on `main`), with the adjustments under Global Constraints.

## Global Constraints

- Shell root: `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/` (below: `ui/`). New folder `ui/keyboard/`; imported as `import "../keyboard" as Kb`.
- What reaches the shell as keys (Plasma Bigscreen's `plasma-bigscreen-inputhandler`, SDL3, mapping built in): A `Qt.Key_Return`, B `Qt.Key_Escape`, X `Qt.Key_MenuKB`, LT and Select `Qt.Key_Back`, RT `Qt.Key_Forward`, LB `Qt.Key_Backtab`, RB `Qt.Key_Tab`, D-pad arrows. Y, L3, R3 and the right stick don't arrive.
- The button map (spec §5, adjusted to the hardware):

| Button | Does |
|---|---|
| D-pad | move over the keys |
| A | type the focused key; held 500 ms on a letter: its accents |
| B | delete before the cursor; with the text empty: cancel |
| X | delete before the cursor |
| Y (plugin) | space |
| LB / RB | text cursor left / right; with shift on: by word |
| LT (or Select) | shift: off → once → caps lock → off; a second press within 400 ms of the first turns caps lock on |
| RT | Done |
| L3 (plugin) | letters ⇄ numbers and symbols |
| R3 (plugin) | focus into the suggestions row (again: back to the keys) |

- Without the plugin every function is still reachable from on-screen keys (Space, Shift, &123, Delete, Done).
- Deferred from the spec, by decision: the right stick's second key cursor (no button left to type with it) the extras menu (paste, select all) — clipboard and the phone's keyboard come with the phone remote plan — and the code helper keys (`{} () ; =`): no shell field takes code.
- Kinds (`kind` property): `text` (default), `name` (a capital at each word start), `search` (Done label "Search"), `address` (helper keys `@` `.` `/` `:` `.com`, no auto-capital, no suggestions), `password` (dots until Show, no suggestions, never recorded).
- Pages: letters `qwertyuiop` / `asdfghjkl'` / `zxcvbnm,.?`; numbers and symbols 1 `1234567890` / `-/:;()$&@"` / `.,!?'#%*+=`; symbols 2 `[]{}<>^_\|` / `~`€£¥•§°«»` / `.,!?'#%*+=`. Function column: Delete, Shift, &123 (or ABC), Space, Done; `password` adds Show.
- Accents: a `àáâäãåā`, c `ç`, e `èéêëē`, i `ìíîïī`, n `ñ`, o `òóôöõøō`, s `ß`, u `ùúûüū`, y `ÿý` (capitals when shift is on).
- Suggestions: up to 4, for the word before the cursor (at least 1 letter typed), personal history first (by count), then the word list by frequency; choosing one replaces the word and adds a space. History kept with QtCore `Settings` (category `playpex-keyboard`), at most 500 words, never from `password`.
- Word list: `ui/keyboard/words-en.txt`, the 20 000 most frequent words of hermitdave/FrequencyWords `content/2018/en/en_50k.txt` (CC-BY-SA-4.0), words only, most frequent first; attribution in `ui/keyboard/WORDS-LICENSE`.
- The old component's API stays so call sites barely change: `title`, `placeholder`, `value`, `maxLength`, `capitalizeWords` (→ `kind: "name"` when true and no kind is set), `doneLabel`, `sounds`, `password` (→ `kind: "password"`), signals `done(string value)`, `cancelled()`. New: `kind`.
- Look: the shell's theme (`ui/theme`: `PlaypexTheme`, `ConsoleTheme`), keys as the home's glass (`ps/GlassPane.qml`) with the focused key white on ink like the home's focused tile; sounds through the existing `sounds` object (`play("move" | "select" | "back" | …)` as `TextKeyboard` does).
- Commits: subject line only (`feat(keyboard): …`), no body, no `Co-Authored-By` or any Claude attribution; author is the git config's identity.

## Skills for the frontend

The executor (or each task's subagent) loads these skills where the tasks say. They are written for the web: apply their principles to QML, with the shell's own theme (`ui/theme`) and the home's existing look (`ps/`), never CSS or a new visual language.

- **frontend-design**: before writing Task 3's look (keys, focus, function column, suggestions row, hint row), so the keyboard is a deliberate part of the console's look, not a generic grid.
- **motion-design**: in Task 3 for focus moving between keys, a key press, the page switch, shift and caps lock, the accents strip appearing; in Task 5 for the suggestions row taking the focus. Durations through the shell's `root.motion()` / `PlaypexTheme.reduceMotion` pattern so reduced motion turns them off.
- **impeccable**: a critique and polish pass on the keyboard harness's screenshots at the end of Task 3, and on the real screens' screenshots in Task 6 (legibility at 3 m, focus visibility, density, hierarchy, consistency with the home).

## Review Focus

- **The text is at `maxLength`**: typing, a space or a suggestion adds nothing past it (a suggestion is cut to fit), and nothing is lost (Task 1 test `max_length_holds`, Task 2 test `suggestion_respects_max_length`).
- **No plugin, no SDL or no controller**: the keyboard opens and every function works from on-screen keys and the handler's keys (Task 5 test `works_without_plugin`).
- **A held on a non-letter** (Space, Done, a digit): no accents popup; it acts once (Task 3 test `hold_on_non_letter_acts_once`).
- **Password fields**: no suggestions row, and what is typed never reaches the history (Task 2 test `password_not_recorded`, Task 3 test `password_has_no_suggestions`).
- **B on a field that already has text from before** (editing a saved name): B deletes one character, it doesn't cancel; the cursor starts at the end of the existing value (Task 3 test `b_deletes_then_cancels`).

---

### Task 1: The text logic (`keys.js`)

**Files:**
- Create: `ui/keyboard/keys.js` (`.pragma library`), `shell/homescreen/tests/tst_keys.qml`, `shell/homescreen/tests/run.sh`

**Interfaces:**
- Produces (a state is `{ text: string, cursor: int, shift: 0 | 1 | 2, maxLength: int }`; every function returns a new state, never mutates):
  - `layout(kind: string, page: int) -> Array<Array<string>>` (page 0 letters, 1 symbols 1, 2 symbols 2; `address` appends a helper row `["@", ".", "/", ":", ".com"]`)
  - `insert(state, text: string) -> state` (applies shift to letters: once → capital then shift 0, lock → capital; respects `maxLength` by cutting `text`)
  - `backspace(state) -> state`
  - `moveCursor(state, delta: int, byWord: bool) -> state` (clamped to `[0, text.length]`; by word: to the next / previous word boundary)
  - `nextShift(shift: int, msSinceLast: int) -> int` (0 → 1; 1 → 2 if `msSinceLast <= 400` else 0; 2 → 0)
  - `startShift(kind: string, state) -> int` (`name`: 1 at the start or after a space; `text`/`search`: 1 at the very start; else 0)
  - `accentsFor(ch: string) -> Array<string>` (from Global Constraints; capitals for a capital; `[]` for others)
  - `currentWord(state) -> { start: int, word: string }` (letters, digits and `'` before the cursor)
- `shell/homescreen/tests/run.sh`: `qmltestrunner -input "$(dirname "$0")" -import "$(dirname "$0")/../org.kde.bigscreen.homescreen/contents/ui"`, run headless with `QT_QPA_PLATFORM=offscreen`.

- [ ] **Step 1: Write the failing tests** in `tst_keys.qml` (`TestCase { name: "Keys" }`, `import "../org.kde.bigscreen.homescreen/contents/ui/keyboard/keys.js" as K`):
  - `test_layout_letters`: `K.layout("text", 0)[0].join("") === "qwertyuiop"`; `K.layout("address", 0)` has 4 rows, the last `["@", ".", "/", ":", ".com"]`.
  - `test_insert_shift_once`: `{text: "", cursor: 0, shift: 1, maxLength: 30}` + `"h"` → text `"H"`, shift 0; then + `"i"` → `"Hi"`.
  - `test_insert_at_cursor`: text `"ac"`, cursor 1, + `"b"` → `"abc"`, cursor 2.
  - `test_max_length_holds`: text `"abcd"`, maxLength 5, + `".com"` → `"abcd."`, cursor 5; + `"x"` → unchanged.
  - `test_backspace`: text `"abc"`, cursor 1 → `"bc"`, cursor 0; cursor 0 → unchanged.
  - `test_move_by_word`: text `"hello big world"`, cursor 15, by word −1 → 10; again → 6; cursor 0 by char −1 → 0.
  - `test_shift_cycle`: `nextShift(0, 9999) === 1`; `nextShift(1, 300) === 2`; `nextShift(1, 900) === 0`; `nextShift(2, 100) === 0`.
  - `test_start_shift`: `startShift("name", {text: "jo ", cursor: 3}) === 1`; `startShift("address", {text: "", cursor: 0}) === 0`.
  - `test_accents`: `accentsFor("e")` contains `"é"`; `accentsFor("E")` contains `"É"`; `accentsFor("1")` is `[]`.
- [ ] **Step 2:** `shell/homescreen/tests/run.sh` → FAIL (`keys.js` missing).
- [ ] **Step 3:** Write `keys.js`.
- [ ] **Step 4:** `shell/homescreen/tests/run.sh` → all PASS.
- [ ] **Step 5: Commit**: `git add shell/homescreen/tests shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard/keys.js && git commit -m "feat(keyboard): the text logic of the new keyboard"`

### Task 2: Suggestions and history

**Files:**
- Create: `ui/keyboard/words-en.txt`, `ui/keyboard/WORDS-LICENSE`, `tools/make-words.sh`, `ui/keyboard/Suggestions.qml`, `shell/homescreen/tests/tst_suggestions.qml`
- Modify: `ui/keyboard/keys.js` (add `suggest`, `applySuggestion`)

**Interfaces:**
- Consumes: `currentWord`, `insert` (Task 1).
- Produces in `keys.js`: `suggest(prefix: string, history: Object<string, int>, words: Array<string>, limit: int) -> Array<string>` (case-insensitive prefix match, the prefix itself excluded, history words by count first then `words` in order, no duplicates, the prefix's capitalisation kept on the first letter), `applySuggestion(state, word: string) -> state` (replaces `currentWord`, adds a space, cut to `maxLength`).
- Produces `Suggestions.qml` (non-visual `QtObject`): `property var words` (loaded once from `words-en.txt` with `XMLHttpRequest` on `file:`), `property var history` (from QtCore `Settings`, category `playpex-keyboard`, key `history`, JSON), `function forPrefix(prefix: string, kind: string) -> Array<string>` (`[]` for `password` and `address`), `function record(text: string, kind: string)` (each word ≥ 2 letters +1; nothing for `password`; keeps the 500 highest counts).
- `tools/make-words.sh`: downloads `https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/en/en_50k.txt`, keeps column 1 of the first 20 000 lines that are `^[a-z']+$`, writes `words-en.txt`.

- [ ] **Step 1: Write the failing tests** in `tst_suggestions.qml`: `test_suggest_order` (`suggest("th", {"thorn": 3}, ["the", "that", "thorn"], 4)` → `["thorn", "the", "that"]`), `test_suggest_keeps_capital` (`suggest("Th", {}, ["the"], 4)` → `["The"]`), `test_suggest_excludes_prefix` (`suggest("the", {}, ["the", "then"], 4)` → `["then"]`), `test_apply` (text `"I like th"`, cursor 9, `applySuggestion(…, "the")` → `"I like the "`), `suggestion_respects_max_length` (maxLength 10, text `"I like th"` → `"I like the"`), `password_not_recorded` (a `Suggestions` with an empty history: `record("secret words", "password")` leaves it empty; `record("hello hello", "text")` gives `{hello: 2}`).
- [ ] **Step 2:** `run.sh` → FAIL.
- [ ] **Step 3:** Write `tools/make-words.sh`, run it, write `WORDS-LICENSE` (source URL, CC-BY-SA-4.0, the author), the two `keys.js` functions and `Suggestions.qml`.
- [ ] **Step 4:** `run.sh` → all PASS; `wc -l ui/keyboard/words-en.txt` → 20000.
- [ ] **Step 5: Commit**: `git commit -m "feat(keyboard): word suggestions from a word list and what was typed before"` (add the new files)

### Task 3: The keyboard component (`PsKeyboard.qml`)

**Files:**
- Create: `ui/keyboard/PsKeyboard.qml`, `ui/keyboard/KeyCap.qml` (one key: glass at rest, white on ink when focused, the home's tile look), `ui/keyboard/AccentStrip.qml` (the accents of the held letter, in a row above it), `shell/homescreen/tests/tst_pskeyboard.qml`, `shell/homescreen/keyboard-harness.qml`

**Interfaces:**
- Consumes: `keys.js` (Tasks 1–2), `Suggestions.qml`.
- Produces `PsKeyboard` (a full-screen `FocusScope`, like `TextKeyboard`): the old API (Global Constraints) plus `property string kind: ""`, `property var suggestions` (a `Suggestions`; the component makes its own when unset), and the actions `function space()`, `function togglePage()`, `function focusSuggestions()` that Task 5 calls. Layout: title, the text field with a visible cursor (a 3 px amber bar) and the placeholder, the suggestions row, the key grid (rows of `layout(kind, page)`), the function column on the right, a hint row of the buttons (A Type, B Delete, Y Space, LT Shift, RT Done, L3 &123) using the shell's `ps/HintBar.qml`.
- Key handling (Global Constraints' map): arrows move over the grid, the function column and the suggestions row as one focus space (Up from the top row enters the suggestions row when it has words); `Return` types the focused key, held 500 ms (a timer started on press, stopped on release) on a letter opens `AccentStrip` (Left/Right pick, `Return` types, `Escape` closes); `Escape` = backspace, or `cancelled()` when the text is empty; `MenuKB` = backspace; `Backtab`/`Tab` = cursor; `Back` = shift (`nextShift`); `Forward` = Done (`suggestions.record`, then `done(value)`). A real keyboard's printable text is inserted directly, `Backspace` deletes, and when `InputMode.current === "keyboard"` Left/Right move the text cursor instead of the grid focus. Opening: cursor at the end of `value`, page 0, shift from `startShift`.

- [ ] **Step 1: Write the failing tests** in `tst_pskeyboard.qml` (a `PsKeyboard` under test, `keyClick` / `keyPress` / `keyRelease` / `wait`):
  - `test_type_and_done`: focus on `h` (navigate with arrows from the start), `Return`, `Forward` → `done("H")` for kind `name` (spy).
  - `b_deletes_then_cancels`: `value: "Ann"` → B → value `"An"`; B twice more → `""`; B again → `cancelled` emitted once.
  - `test_shift_lock`: `Back`, `Back` within 400 ms → caps lock; typing `a`, `b` → `"AB"`.
  - `test_accent_hold`: focus `e`, press `Return`, `wait(600)`, the accents strip is visible; `Right`, `Return` → value ends with `"é"`.
  - `hold_on_non_letter_acts_once`: focus Space, press `Return`, `wait(600)`, release → exactly one space added, no strip.
  - `password_has_no_suggestions`: `password: true`, type `th` → the suggestions row is empty and hidden.
  - `test_real_keyboard`: `keyClick("a")`, `keyClick(Qt.Key_Backspace)` → `""`.
- [ ] **Step 2:** `run.sh` → FAIL.
- [ ] **Step 3:** Load **frontend-design** and **motion-design**; write the three QML files and `keyboard-harness.qml` (as `profiles-harness.qml`: opens the keyboard in kinds `text`, `name`, `address`, `password`, focus on a letter, the accents strip, the suggestions row; saves a screenshot of each to the shots dir).
- [ ] **Step 4:** `run.sh` → all PASS; `/usr/lib/qt6/bin/qml shell/homescreen/keyboard-harness.qml -- <shots>` → screenshots with no QML warnings; look at them: QWERTY rows, the function column, the hint row, focus visible.
- [ ] **Step 5:** Load **impeccable** and run its critique on the screenshots; fix what it finds (tests stay green), take the screenshots again.
- [ ] **Step 6: Commit**: `git commit -m "feat(keyboard): a QWERTY keyboard driven like the PlayStation's"` (add the new files)

### Task 4: The `Playpex.Gamepad` plugin (Y, L3, R3)

**Files:**
- Create: `shell/gamepad/CMakeLists.txt`, `shell/gamepad/src/gamepad.h`, `shell/gamepad/src/gamepad.cpp`, `shell/gamepad/tests/tst_gamepad.cpp`
- Modify: `tools/build-console.sh` (configure and build `shell/gamepad` into `shell/gamepad/build`, run its test), `shell/install.sh` (install the module to `/usr/lib/qt6/qml/Playpex/Gamepad/`, like the player's step, with the same "not built" message)

**Interfaces:**
- Produces QML module `Playpex.Gamepad` 1.0, singleton `Gamepad`: `property bool active` (polls SDL only while true), `readonly property bool available` (an SDL gamepad is open), `signal pressed(string button)` with `button` ∈ `"y"`, `"leftstick"`, `"rightstick"` only (the others reach the shell as keys and must not arrive twice).
- Implementation: SDL3 `SDL_Init(SDL_INIT_GAMEPAD)` with `SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS` = `"1"` (the shell's window isn't an SDL window), a 16 ms `QTimer` pumping `SDL_PollEvent` while `active`, `SDL_EVENT_GAMEPAD_BUTTON_DOWN` for `SDL_GAMEPAD_BUTTON_NORTH` / `LEFT_STICK` / `RIGHT_STICK`, gamepads opened on `SDL_EVENT_GAMEPAD_ADDED`. SDL reads the device without grabbing it: the input handler keeps working.

- [ ] **Step 1: Write the failing test** `tst_gamepad.cpp` (QtTest): attach an SDL virtual gamepad (`SDL_AttachVirtualJoystick` with `SDL_GAMEPAD_TYPE_STANDARD`), set `active`, `SDL_SetJoystickVirtualButton` NORTH down → `QSignalSpy` on `pressed` gets `"y"`; LEFT_STICK → `"leftstick"`; SOUTH (A) → nothing; with `active` false → nothing; `available` true while attached, false after detach.
- [ ] **Step 2:** `cmake -S shell/gamepad -B shell/gamepad/build && cmake --build shell/gamepad/build && ctest --test-dir shell/gamepad/build` → FAIL.
- [ ] **Step 3:** Write the plugin.
- [ ] **Step 4:** The same commands → PASS (`QT_QPA_PLATFORM=offscreen`).
- [ ] **Step 5:** Add the build and install steps; `tools/build-console.sh` builds and tests it; `bash -n shell/install.sh`.
- [ ] **Step 6: Commit**: `git commit -m "feat(input): Playpex.Gamepad, the buttons the input handler leaves out"` (add `shell/gamepad`, the two scripts)

### Task 5: The plugin in the keyboard, optional

**Files:**
- Create: `ui/keyboard/GamepadExtras.qml` (imports `Playpex.Gamepad`; sets `Gamepad.active` from a `property bool active`; forwards `pressed` as `signal button(string name)`)
- Modify: `ui/keyboard/PsKeyboard.qml` (a `Loader` with `source: "GamepadExtras.qml"`, `active: root.visible`; on `button`: `"y"` → `space()`, `"leftstick"` → `togglePage()`, `"rightstick"` → `focusSuggestions()`; a `property var extras` overriding the loader's item for tests), `shell/homescreen/tests/tst_pskeyboard.qml`

**Interfaces:**
- Consumes: `space()`, `togglePage()`, `focusSuggestions()` (Task 3); `Gamepad` (Task 4).

- [ ] **Step 1: Write the failing tests**: `test_extras_buttons` (a fake extras `QtObject` with `signal button(string name)` set as `extras`: `button("y")` adds a space; `button("leftstick")` shows page 1, again page 0; `button("rightstick")` with words available puts the focus in the suggestions row), `works_without_plugin` (the import path without `Playpex/Gamepad`: the loader's status is `Loader.Error` or `Null`, the keyboard opens, Space and &123 reached with arrows and typed with `Return` work).
- [ ] **Step 2:** `run.sh` → FAIL.
- [ ] **Step 3:** Write `GamepadExtras.qml` and the `Loader` (**motion-design** for the focus entering the suggestions row).
- [ ] **Step 4:** `run.sh` → all PASS.
- [ ] **Step 5: Commit**: `git commit -m "feat(keyboard): Y types a space, L3 changes page, R3 picks a suggestion"`

### Task 6: Every field uses it

**Files:**
- Modify: `ui/profiles/ProfileEditor.qml:275` (`kind: "name"`), `ui/settings/SettingsScreen.qml:825` (Wi-Fi password → `password: true` as today; the SteamGridDB key → `kind: "address"`; other text options → `"text"`), `ui/games/AddGame.qml:718` (game name `"name"`, launch options `"address"`), `ui/downloads/DownloadsScreen.qml:971` (magnet → `"address"`), each `Profiles.TextKeyboard { … }` → `Kb.PsKeyboard { … }` with `import "../keyboard" as Kb`
- Delete: `ui/profiles/TextKeyboard.qml` (and its `qmldir` entry if it has one)
- Modify: `docs/console-plan.md` (a status line: the keyboard), `docs/console-next.md` (a done entry)

- [ ] **Step 1:** `grep -rn "TextKeyboard" shell/` → the four call sites (and the file). Replace them; delete the file.
- [ ] **Step 2:** `grep -rn "TextKeyboard" shell/` → nothing. `run.sh` → all PASS.
- [ ] **Step 3:** Run the harnesses that open these screens: `profiles-harness.qml` (Add Profile → name), `downloads-harness.qml` (Add), `ps-harness.qml` → no QML warnings in their output; look at the screenshots with the keyboard open.
- [ ] **Step 4:** Load **impeccable** for a last pass on those screenshots: the keyboard over each real screen.
- [ ] **Step 5: Commit**: `git commit -m "feat(keyboard): every text field of the console uses the new keyboard"`
