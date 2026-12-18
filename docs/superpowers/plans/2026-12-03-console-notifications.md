# Console Notifications Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every system notification on the console appears in one console-styled, PS5-like way: a card at the top right that shows over games and films, a volume level beside it, and a list of recent notifications in the control center. Feedback on an action inside a screen becomes one shared toast.

**Architecture:** Every notification goes through `Notify`, a singleton in `ui/notify/`. Its queueing rules live in a pure `notify.js`. `NotifyWindow`, a click-through layer-shell window at the top right, draws the current card (`NotifyBanner`) and the volume level (`NotifyLevel`). "Feeds" turn the system's events into `Notify.post(...)` calls; each feed is a plain QML object whose handler functions the tests call directly: system (controllers, remotes, screenshot), Playpex (downloads, server, plugins, playback), devices (volume, sound output, network) and apps (freedesktop notifications through KDE's notification server). Plasma's own volume OSD is switched off, and `Plasmoid.showOSD` is no longer used.

**Tech Stack:** Qt 6 QML, the Plasma Bigscreen home plasmoid, `org.kde.layershell`, `org.kde.notificationmanager`, `org.kde.plasma.private.volume`, `org.kde.plasma.networkmanagement`, qmltestrunner.

**Spec:** No separate spec. The user asked for "better notification indications like android tv or ps5, choose what fits the style the best … every type of system notification". The **Design** section below is the spec, written from that request and the codebase.

## Design

**PS5, not Android TV.** The console is already modelled on a PlayStation: `ps/PsHome`, `ps/PsControlCenter` (the Home button's quick menu), tiles and hint bars. Android TV's side panel covers a third of the screen and works like a phone's notification shade. A PS5 card is small, stays in one corner and leaves the film or game alone. It sits in the same world as the control center, where its history lives.

**Who it's for:** someone 3 m from a TV with a controller, often mid-game or mid-film. A notification has one job: say what changed in one glance, then get out of the way.

**Tokens** (all lengths in `u = screen height / 1080`):

| | |
|---|---|
| Card | `PlaypexTheme.surfacePaneSolid` (#f0141414); a 1u `PlaypexTheme.colorLine` border; radius 18u; width 560u; padding 24u; shadow 0/12u/40u in black at 55% (MultiEffect) |
| Position | top right, 56u from the top and 72u from the right (inside a TV's overscan); one card at a time |
| Icon tile | 64u square, radius 14u. `info`: `surface3` with a white glyph. `success`: `ConsoleTheme.accent` with a `PlaypexTheme.ink` glyph. `error`: `PlaypexTheme.red` with a white glyph. `app`: the app's own icon, unmasked, on `surface2` |
| Type | title `PlaypexTheme.fontBold` 26u white, one line, elided. Body `fontBook` 22u `colorTextSecondary`, at most 2 lines. Source line (app notifications only) `fontBook` 18u `colorTextMuted`, above the title |
| Level | a capsule 380×88u in the same surface and corner, above the card when both show (the card moves down by 88u + 16u). Speaker glyph 36u, a 200×8u bar (track `surface3`, fill white, radius 4u), then the value in `fontBold` 26u with tabular figures. Muted: the muted glyph, the bar at 40% opacity, "Muted" for the value |
| Motion | in: x from +48u to 0 and opacity 0 to 1, 320 ms OutCubic. Out: opacity to 0 and x to +24u, 220 ms InCubic. Same key while showing: the texts crossfade in 150 ms, the card doesn't move. Durations come from `PlaypexTheme` (0 when `reduceMotion`, which leaves only the fades) |
| Life | `info`/`success` 5000 ms, `error` 8000 ms, the level 1500 ms after its last change |
| Sound | `notify.wav`, soft and two-note, made by `shell/sounds/make-sounds.py` and themeable as `Themes.sound("notify", …)`. Played when a card appears, and only if navigation sounds are on and the console isn't quiet. Never for the level |
| Quiet | while a film plays on this console, only `important` notifications show as cards. The rest go straight to the list, unread |

**In-screen toast** (`ActionToast`): what Settings, Files and Downloads answer to a press of A ("Saved", "Forgot Home-Wifi"). It stays in the screen, because it answers something you just did there. It is the existing download toast's pill: centred at the bottom, 64u from the edge, 72u high, `surfacePaneSolid`, a 1u `colorLine` border, `fontBook` 24u, 4000 ms. Errors get a `PlaypexTheme.red` dot before the text.

**Every notification and its copy** (sentence case, plain, no "!"):

| Event | kind | important | title | text | key |
|---|---|---|---|---|---|
| Controller connected | info | | Controller connected | name | `pad:<name>` |
| Controller disconnected | error | yes | Controller disconnected | name | `pad:<name>` |
| Remote connected / disconnected | info / error | / yes | Remote connected / Remote disconnected | name | `remote:<name>` |
| Screenshot taken | success | | Screenshot taken | | `shot` |
| Download started | info | | Downloading | title | `dl:<hash>` |
| Download finished | success | | Download finished | title | `dl:<hash>`, group `dl-done` |
| Download failed | error | yes | Download failed | title | `dl:<hash>` |
| Server lost (online for at least 10 s, then offline for 10 s) | error | yes | Can't reach the Playpex server | Films and shows come back when it does | `server` |
| Server back | success | | Playpex server is back | | `server` |
| Plugin notification (`plugin.notification`) | its tone | tone `error` | plugin name | its text | `plugin:<id>` |
| Volume / mute | level | | | | |
| Sound output changed | info | | Sound output | device description | `output` |
| Internet lost (connectivity Full, then lower for 5 s) | error | yes | No internet connection | | `net` |
| Internet back | success | | Back online | | `net` |
| App notification (freedesktop: apps, KDE Connect's phone notifications) | app | if urgency is critical | summary | body (plain text) | `app:<id>` |

A run of `dl-done` cards waiting in the queue becomes one card: "3 downloads finished", with the titles joined by ", " as its text.

**Left out (rulings):**
- **"Application taking over controller input" and "System taking over controller input".** Today these OSDs fire every time a game window gains or loses focus. That is noise, and the control center already shows who has the controller. They are dropped.
- **KDE Connect pairing request.** It stays a dialog (`PairWindow`), because it needs an answer and grants access.
- **Battery and brightness.** The TV has no battery, and brightness only changes from the control center's own slider.

## Global Constraints

- Commits are a subject line only (`git commit -m "feat(notify): …"`). No body, no `Co-Authored-By`, no attribution. Never set the author.
- `PlaypexTheme.qml` is generated: never edit it. The accent is `ConsoleTheme.accent`; `tests/test-no-amber.sh` must stay `ok`.
- Never modify `~/projects/Playpex`.
- Installing (`sudo shell/install.sh`) is the user's to run.
- QML paths below are under `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/` (written `ui/`). Tests live in `shell/homescreen/tests/`.
- Tests: `shell/homescreen/tests/run.sh` (all) or `run.sh -input tests/tst_x.qml` (one file); `shell/homescreen/tests/test-compiles.sh` must print `ok`.
- Copy is exactly as in the Design table. User-facing strings go through `i18n` in `main.qml`/`HomeScreen.qml` and through `translate` in components (the existing pattern).

## Review Focus

1. **A burst at session start.** Controllers, the server and the network all report at boot. Nothing may show before the profile picker closes; after that, at most one card per key. Owned by Task 2 (`test_holds_until_ready`) and Task 4 (`test_boot_reports_are_silent`).
2. **A flapping server or network.** Down and up within the grace period must give no card at all. Owned by Task 5 (`test_server_blip_is_silent`) and Task 6 (`test_network_blip_is_silent`).
3. **Very long text.** A 300-character app body or an 80-character torrent name must elide inside the card, never widen it. Owned by Task 3 (`test_long_text_stays_in_card`).
4. **Holding volume up.** Twenty changes in two seconds keep one level on screen with its timer restarted, and no card sound. Owned by Task 2 (`test_level_restarts_life`).
5. **The window stealing input.** The layer-shell window takes neither keyboard nor clicks. It is visible only while something shows. Owned by Task 4 (`NotifyWindow`: `keyboardInteractivity` none, empty input mask; checked in the harness step).

---

### Task 1: The rules (`notify.js`)

**Files:**
- Create: `ui/notify/notify.js`
- Test: `tests/tst_notifyrules.qml`

**Interfaces:**
- Produces (`.pragma library`):
  - `normalize(n) -> {key, kind, title, text, source, icon, important, group, action}`. Defaults: `kind` "info", `key` a fresh unique "n:<counter>", and "" or `false` for the rest. `kind` ∈ `info|success|error|app`.
  - `enqueue(queue, n) -> queue`. When an item with `n.key` is already queued, the new one replaces it in place; otherwise `n` is appended.
  - `coalesce(queue, t) -> queue`. Two or more items with the same non-empty `group` merge into the first one's place: title from `t.groupTitle(group, count)`, text = the titles joined by ", ".
  - `life(n) -> int`: 8000 for `error`, 5000 otherwise.
  - `shows(n, quiet) -> bool`: `!quiet || n.important`.
  - `remember(history, n, max) -> history`. Newest first, `n` stamped with `at: Date.now()` and `unread: true`. An existing entry with the same key is removed first. Capped at `max` (30).

- [ ] **Step 1: Write the failing tests** in `tst_notifyrules.qml` (a `TestCase` that imports `"../org.kde.bigscreen.homescreen/contents/ui/notify/notify.js" as Rules`):
  - `test_normalize_defaults`: `normalize({title:"A"})` gives `kind` "info", `important` false, and a `key` starting with "n:"; two calls give different keys.
  - `test_same_key_replaces`: `enqueue([{key:"dl:1",title:"Downloading"}], {key:"dl:1",title:"Download finished"})` has length 1 and title "Download finished".
  - `test_coalesce_group`: three items with group "dl-done" and titles "A", "B", "C", with `groupTitle: (g,c) => c + " downloads finished"`, become one item with title "3 downloads finished" and text "A, B, C". An item with no group in between keeps its place after the merged one.
  - `test_life`: `life({kind:"error"})` is 8000 and `life({kind:"success"})` is 5000.
  - `test_quiet`: `shows({important:false}, true)` is false, `shows({important:true}, true)` is true and `shows({important:false}, false)` is true.
  - `test_remember_caps_and_dedupes`: 35 items go in with `max` 30, giving length 30 and the newest first. Remembering key "k" twice leaves one entry.
- [ ] **Step 2: Run** `tests/run.sh -input tests/tst_notifyrules.qml`. Expected: FAIL, because the import fails (the file doesn't exist yet).
- [ ] **Step 3: Implement `notify.js`** with the signatures above. Use pure functions that return new arrays and never mutate their input.
- [ ] **Step 4: Run** the same command. Expected: all 6 pass.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): the rules: one card per key, finished downloads in one, quiet while watching"`

### Task 2: `Notify`, the singleton

**Files:**
- Create: `ui/notify/Notify.qml`, `ui/notify/qmldir` (`singleton Notify 1.0 Notify.qml`)
- Test: `tests/tst_notify.qml`

**Interfaces:**
- Consumes: Task 1's functions.
- Produces (`Notify`):
  - `function post(n)`: normalizes `n`. Always calls `remember`. If `shows(n, quiet)` is true it enqueues (with `coalesce`), otherwise it only adds to the history.
  - `property var current` (the card on screen, or `null`), `property var queue`, `property var history`, `readonly property int unread` (the count of `history` entries with `unread`).
  - `property bool ready: false`: until true, `post` only remembers. Nothing queues before "Choose a profile" closes.
  - `property bool quiet: false`.
  - `property var groupTitle: (g, c) => …`, set by `main.qml` with i18n. The default returns `c + " downloads finished"`.
  - `function level(value /*0..1.5*/, muted)`: sets `levelValue`, `levelMuted` and `levelShown: true`, and restarts a 1500 ms timer that hides it.
  - `function markAllRead()`, `function clear()` (history), `function dismiss()` (ends `current` now).
  - `signal shown(var n)` (for the sound), `signal activated(string action)`, `function activate(n)` (emits `activated(n.action)` when it isn't empty).
  - `property real lifeScale: 1`: tests set it to 0.01 so lives run 100 times faster.

- [ ] **Step 1: Write the failing tests** (`import "../org.kde.bigscreen.homescreen/contents/ui/notify"`; `init()` sets `Notify.ready = true`, `quiet = false`, `lifeScale = 0.01`, and clears the queue, history and current):
  - `test_post_shows_then_ends`: after `post({title:"A"})`, `current.title` is "A". `tryCompare(Notify, "current", null, 500)`.
  - `test_queue_in_order`: post A, then B. `current` is A, then B, then null.
  - `test_same_key_updates_current`: post `{key:"dl:1", title:"Downloading"}`, then `{key:"dl:1", title:"Download finished"}`. `current.title` becomes "Download finished", the queue stays empty, and the life restarts.
  - `test_holds_until_ready`: with `ready = false`, `post` leaves `current` null, `history.length` is 1 and `unread` is 1.
  - `test_quiet_goes_to_history`: with `quiet = true`, a plain post doesn't show but an `important` one does.
  - `test_level_restarts_life`: call `level(0.4,false)` 20 times, 5 ms apart. `levelShown` stays true throughout, then `tryCompare(Notify, "levelShown", false, 500)`. `shown` is never emitted.
  - `test_mark_read`: two posts give `unread` 2; after `markAllRead()` it is 0.
- [ ] **Step 2: Run** `tests/run.sh -input tests/tst_notify.qml`. Expected: FAIL, because the `Notify` module isn't found.
- [ ] **Step 3: Implement `Notify.qml`** (QtObject singleton). A `Timer` drives the life: `interval: Rules.life(current) * lifeScale`. Its trigger sets `current` to null, then takes the next one from the queue after the out-animation's 220 ms (scaled). A second `Timer` hides the level.
- [ ] **Step 4: Run** the same command. Expected: all 7 pass.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): Notify posts, queues, remembers and keeps the volume level"`

### Task 3: The card and the level (views)

**Files:**
- Create: `ui/notify/NotifyBanner.qml`, `ui/notify/NotifyLevel.qml`
- Modify: `shell/sounds/make-sounds.py` (a `notify` sound: two soft sine notes, D5 then A5, each 90 ms with a 300 ms decay, peak -18 dBFS), and add `shell/sounds/notify.wav` (generated)
- Test: `tests/tst_notifyviews.qml`

**Interfaces:**
- Produces:
  - `NotifyBanner { property var notification; property real u; readonly property bool showing }`. objectNames: "card", "iconTile", "title", "body", "source". It animates in when `notification` goes from null to a value and out when it goes to null. While the key stays the same and the text changes, it crossfades.
  - `NotifyLevel { property real value; property bool muted; property bool showing; property real u }`. objectNames: "levelBar" (its fill's width is `value` × 200u, clamped to 0..1, with 1.5 shown full), "levelValue".
- Values are in the Design tokens table.

- [ ] **Step 1: Write the failing tests:**
  - `test_kinds_color_the_tile`: for `success`, the tile's colour is `ConsoleTheme.accent`. For `error` it is `PlaypexTheme.red`. For `info` it is `PlaypexTheme.surface3`.
  - `test_source_only_for_apps`: "source" is visible only when `kind === "app"`.
  - `test_long_text_stays_in_card`: an 80-character title and a 300-character body give `card.width` 560u, `title.truncated` true, and `body.lineCount` at most 2.
  - `test_no_body_centres_title`: with empty text, "body" is not visible and the title is centred vertically on the tile.
  - `test_level_value`: at `value` 0.45, "levelValue" reads "45" and the bar fill is 90u. When `muted`, it reads "Muted" and the bar's opacity is 0.4.
- [ ] **Step 2: Run** `tests/run.sh -input tests/tst_notifyviews.qml`. Expected: FAIL (the types are missing).
- [ ] **Step 3: Implement both views** to the Design tokens. Use `Kirigami.Icon` for glyphs (`isMask` except for `app`), `MultiEffect` for the shadow, and `textFormat: Text.PlainText` everywhere. Then run `python3 shell/sounds/make-sounds.py` to write `notify.wav`.
- [ ] **Step 4: Run** the same command. Expected: all 5 pass.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): the card at the top right and the volume level, in the console's look"`

### Task 4: On screen over everything, and the system's own events

**Files:**
- Create: `ui/notify/NotifyWindow.qml`, `ui/notify/SystemFeed.qml`, `shell/homescreen/notify-harness.qml`
- Modify: `ui/main.qml` (the `ControllerHandler` handlers at lines ~138–164 now call `systemFeed`, and `Plasmoid.showOSD` is removed; add `NotifyWindow`, `SystemFeed`, `Notify.groupTitle` with i18n, and the `notify` sound on `Notify.shown`), `ui/homeoverlay/HomeOverlayWindow.qml` (the screenshot timer posts "Screenshot taken" after `takeScreenshot()`), `ui/HomeScreen.qml` (`Notify.ready = true` when the picker first closes), `CLAUDE.md` (Layout: `ui/notify/` the notifications)
- Test: `tests/tst_systemfeed.qml`

**Interfaces:**
- Consumes: `Notify`, `NotifyBanner`, `NotifyLevel`.
- Produces:
  - `NotifyWindow`: a `Window` with `LayerShell.Window.layer: LayerOverlay`, `scope: "playpex-notify"`, anchors Top|Right, margins top 56u and right 72u, `keyboardInteractivity: KeyboardInteractivityNone`, `exclusionZone: -1`, and size 560u by (88u + 16u + 240u). `visible: Notify.current !== null || Notify.levelShown || banner.showing`. Its input region is empty (`flags: Qt.WindowTransparentForInput`). `u` comes from `Screen.height / 1080`.
  - `SystemFeed { property var translate; property bool started: false; function controllerAdded(name); function controllerRemoved(name); function remoteAdded(name); function remoteRemoved(name); function screenshotTaken() }`. Before `started` (set 3 s after the feed is created, the time it takes the controller service to enumerate) the "added" calls post nothing. Copy and keys follow the Design table.

- [ ] **Step 1: Write the failing tests** (`tst_systemfeed.qml`, with `Notify.lifeScale = 0.01`, `ready = true`, and everything cleared):
  - `test_controller_added`: with `started = true`, `controllerAdded("DualSense")` makes `Notify.current` `{title:"Controller connected", text:"DualSense", kind:"info", key:"pad:DualSense"}`.
  - `test_controller_removed_is_important`: `controllerRemoved("DualSense")` has `kind` "error" and `important` true.
  - `test_boot_reports_are_silent`: with `started = false`, `controllerAdded("X")` leaves `current` null and the history empty.
  - `test_screenshot`: `screenshotTaken()` gives the title "Screenshot taken" and kind "success".
- [ ] **Step 2: Run** `tests/run.sh -input tests/tst_systemfeed.qml`. Expected: FAIL (`SystemFeed` is missing).
- [ ] **Step 3: Implement** `SystemFeed.qml` and `NotifyWindow.qml`, then make the `main.qml`, `HomeOverlayWindow.qml` and `HomeScreen.qml` changes. Write `notify-harness.qml` the way `watch-harness.qml` is written: a 1920×1080 Window on the dark ground that hosts `NotifyBanner` and `NotifyLevel` directly (not the layer-shell window). It posts one of each kind (info, success, error, app with a 300-character body, a level at 45, a level muted, a card under a level) and saves `1-info.png` … `7-stacked.png` to the shots folder.
- [ ] **Step 4: Run** `tests/run.sh -input tests/tst_systemfeed.qml`, which should all pass. Then run `tests/test-compiles.sh`, expected `ok`, and `QT_QPA_PLATFORM=xcb /usr/lib/qt6/bin/qml notify-harness.qml -- <scratch>/notifyshots`, and look at all 7 shots against the Design tokens: corner position, elision, the tile colours, the stacking.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): notifications over everything at the top right; controllers, remotes and screenshots use them, Plasma's OSD is gone"`

### Task 5: Playpex: downloads, the server, plugins, playback

**Files:**
- Create: `ui/notify/PlaypexFeed.qml`
- Modify: `ui/playpex/PlaypexClient.qml` (in `merge(d)`: `signal downloadFailed(var download)` when `before.state !== "error"` and `d.state === "error"`); `ui/HomeScreen.qml` (remove `Downloads.DownloadToast` and its `Connections`, lines ~778–796, and add `PlaypexFeed`); delete `ui/downloads/DownloadToast.qml`
- Test: `tests/tst_playpexfeed.qml`, plus a case in `tests/tst_playpexclient.qml`

**Interfaces:**
- Consumes: `PlaypexClient.downloadAdded/downloadFinished/downloadFailed`, `PlaypexClient.downloadTitle(d)`, `PlaypexClient.online`, `PlaypexClient.event(topic, data)`, `PlaypexClient.get(path)`, `PlaypexClient.profile`.
- Produces: `PlaypexFeed { property var translate; property int grace: 10000; function downloadAdded(d); function downloadFinished(d); function downloadFailed(d); function onlineChanged(online); function event(topic, data) }`. The feed wires these to `PlaypexClient` itself through `Connections`; the tests call them directly.
  - Downloads: only `d.intent === "download"`, as today. Each post carries `action: "downloads"`, and finished ones carry `group: "dl-done"`.
  - Server: it remembers the time it went online. Offline after at least `grace` online starts a `grace` timer; if the server is still offline when it ends, it posts "Can't reach…". Back online after that card was posted gives "Playpex server is back".
  - `plugin.notification` for the current profile: `get("/plugins/notifications?profile=" + id)` and post each `{id, name, text, tone}` (tone becomes kind; important when tone is error; key `plugin:<id>`).
  - `session.started` / `session.ended` where `data.address` is `127.0.0.1`, `::1` or `::ffff:127.0.0.1` (Playpex TV on this console) set and clear `Notify.quiet`.

- [ ] **Step 1: Write the failing tests:**
  - `tst_playpexclient.qml` `test_download_failed_signal`: merging a download in "downloading", then the same one in "error", emits `downloadFailed` once, and a second "error" merge emits nothing.
  - `tst_playpexfeed.qml` (`grace: 50`, Notify sped up):
    - `test_download_finished`: posts "Download finished" with the title as text and `action` "downloads".
    - `test_stream_ignored`: `intent: "stream"` posts nothing.
    - `test_server_lost`: `onlineChanged(true)`, wait 60, `onlineChanged(false)`, then `tryVerify` that the history has "Can't reach the Playpex server" with `important`. After that, `onlineChanged(true)` posts "Playpex server is back".
    - `test_server_blip_is_silent`: online, wait 60, offline, online again after 10 ms. The history is empty after 120 ms.
    - `test_playing_here_is_quiet`: `event("session.started", {address:"127.0.0.1"})` makes `Notify.quiet` true, and `session.ended` with the same address makes it false. An address of `192.168.1.5` leaves it unchanged.
- [ ] **Step 2: Run** both files. Expected: FAIL (no signal, no feed).
- [ ] **Step 3: Implement** the client signal, `PlaypexFeed`, and the `HomeScreen.qml` swap. Delete `DownloadToast.qml`. `Notify.activated("downloads")` opens the Downloads screen in `HomeScreen.qml`, the same way its Downloads tile does.
- [ ] **Step 4: Run** both files, then the full suite: `tests/run.sh`. Expected: all pass, with 0 failed.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): downloads, the server, plugin news, and quiet while a film plays here"`

### Task 6: Sound and network

**Files:**
- Create: `ui/notify/DeviceFeed.qml`
- Modify: `ui/main.qml` (add `DeviceFeed`, bound to `PreferredDevice.sink` from `org.kde.plasma.private.volume` and `NetworkStatus.connectivity` from `org.kde.plasma.networkmanagement`); `shell/install.sh` (next to the other `kw` lines: `kw --file plasmaparc --group General --key VolumeOsd false`, the same for `MuteOsd` and `DefaultOutputDeviceOsd`)
- Test: `tests/tst_devicefeed.qml`

**Interfaces:**
- Consumes: `Notify.level`, `Notify.post`.
- Produces: `DeviceFeed { property var translate; property bool controlCenterOpen; property int grace: 5000; function volumeChanged(value, muted); function outputChanged(description); function connectivityChanged(c) }`.
  - `volumeChanged` calls `Notify.level` unless `controlCenterOpen` (the control center shows its own slider). Bind `controlCenterOpen` to the home overlay window's visibility in `main.qml`. In `main.qml`, the sink's `volume` and `muted` changes call it with `volume / PulseAudio.NormalVolume`, but not for the first value after the sink appears.
  - `outputChanged` fires when `PreferredDevice.sink` changes to a different sink after the first, and posts "Sound output" with the description.
  - `connectivityChanged`: NetworkManager's `Full` is 4. A drop from 4 to below 4 that lasts `grace` posts "No internet connection" (important). Back to 4 after that card was posted gives "Back online".

- [ ] **Step 1: Write the failing tests** (`grace: 50`):
  - `test_volume_shows_level`: `volumeChanged(0.3, false)` gives `Notify.levelShown` true and `levelValue` 0.3.
  - `test_volume_hidden_under_control_center`: with `controlCenterOpen` true, `levelShown` stays false.
  - `test_output_change`: `outputChanged("TV speakers")` posts the title "Sound output" with the text "TV speakers".
  - `test_network_lost_then_back`: `connectivityChanged(4)`, then `(1)`. The history gets "No internet connection" with `important`. Then `(4)` posts "Back online".
  - `test_network_blip_is_silent`: 4, 1, then 4 again after 10 ms. Nothing is posted.
- [ ] **Step 2: Run** `tests/run.sh -input tests/tst_devicefeed.qml`. Expected: FAIL.
- [ ] **Step 3: Implement** `DeviceFeed.qml`, the `main.qml` bindings and the `install.sh` lines.
- [ ] **Step 4: Run** the same command, then `bash -n shell/install.sh`. Expected: all pass, and no syntax error.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): the volume level in the console's look, sound output and internet changes; Plasma's volume OSD off"`

### Task 7: App notifications (freedesktop, KDE Connect)

**Files:**
- Create: `ui/notify/AppFeed.qml`
- Modify: `ui/notify/notify.js` (add `fromApp(a) -> n`), `ui/main.qml` (add `AppFeed`)
- Test: add cases to `tests/tst_notifyrules.qml`

**Interfaces:**
- Produces:
  - `fromApp({id, summary, body, appName, appIcon, urgency}) -> n`: `kind: "app"`, `title: summary || appName`, `text`: the body with tags removed (`/<[^>]*>/g`) and its entities `&amp; &lt; &gt; &quot; &#39;` decoded, `source: appName`, `icon: appIcon`, `important: urgency === 2` (critical), `key: "app:" + id`.
  - `AppFeed`: holds a `NotificationManager.Notifications` model (`showNotifications: true`, `showJobs: false`, `expandUnread: false`). Creating that model is what makes plasmashell register as `org.freedesktop.Notifications`. On `rowsInserted` it reads each new row by role (`NotificationManager.Notifications.IdRole`, `SummaryRole`, `BodyRole`, `ApplicationNameRole`, `ApplicationIconNameRole`, `UrgencyRole`) and posts `fromApp(...)`. It skips rows whose `ApplicationNameRole` is "Playpex Console", so the shell never echoes itself.

- [ ] **Step 1: Write the failing tests:**
  - `test_from_app_strips_markup`: body `"<b>Mum</b>: dinner &amp; film?"` gives the text "Mum: dinner & film?".
  - `test_from_app_critical_is_important`: urgency 2 gives `important` true, and urgency 1 gives false.
  - `test_from_app_falls_back_to_app_name`: an empty summary with appName "KDE Connect" gives the title "KDE Connect".
- [ ] **Step 2: Run** `tests/run.sh -input tests/tst_notifyrules.qml`. Expected: the 3 new cases FAIL.
- [ ] **Step 3: Implement** `fromApp` and `AppFeed.qml`.
- [ ] **Step 4: Run** the same command, then `tests/test-compiles.sh`. Expected: everything passes, and `ok`. Then record in the ledger the check the user does on the TV after installing: run `busctl --user list | grep org.freedesktop.Notifications` as the TV user, and the owner should be `plasmashell`; then run `notify-send "Test" "From the shell"` as the TV user, and a card should show. If another daemon owns the name, `AppFeed` stays inert and that daemon goes on drawing its own: ledger it as a ruling and tell the user.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): apps' and the phone's notifications as console cards"`

### Task 8: One toast for answers inside a screen

**Files:**
- Create: `ui/notify/ActionToast.qml`
- Modify: `ui/settings/SettingsScreen.qml` (the `root.message` text at ~line 677 becomes an `ActionToast`, and `message` assignments stay as they are), `ui/files/FileExplorer.qml` (the pill at ~lines 524–545 and `messageTimer` become an `ActionToast`), `ui/downloads/DownloadsScreen.qml` (`notice()`/`noticeText`/`noticeTimer` and its label become an `ActionToast`)
- Test: `tests/tst_actiontoast.qml`

**Interfaces:**
- Produces: `ActionToast { property real u; function show(text, isError) }`. It sits bottom-centre and lasts 4000 ms. A new `show` replaces the text in place and restarts the life. Errors get the 12u `PlaypexTheme.red` dot. objectNames: "toast", "toastText", "toastDot". The screens keep their `message` property and call `toast.show(message, isError)` from `onMessageChanged` when it isn't empty. A message is an error when its source passed it through the existing error paths; add `property bool messageIsError` next to each screen's `message` and set it in their `.catch` branches.

- [ ] **Step 1: Write the failing tests:**
  - `test_show_and_go`: `show("Saved", false)` makes "toastText" read "Saved" with "toast" opaque. With `lifeScale`-style `life: 50` overridden, opacity ends at 0.
  - `test_replace_restarts`: `show("A")`, then `show("B")` at 30 ms. It reads "B" and is still showing at 60 ms.
  - `test_error_dot`: "toastDot" is visible only for `isError`.
- [ ] **Step 2: Run** `tests/run.sh -input tests/tst_actiontoast.qml`. Expected: FAIL.
- [ ] **Step 3: Implement** `ActionToast` (`property int life: 4000`) and swap it into the three screens.
- [ ] **Step 4: Run** the full suite and `tests/test-compiles.sh`. Expected: 0 failed, and `ok`.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): one toast for what a screen answers, in Settings, Files and Downloads"`

### Task 9: Notifications in the control center

**Files:**
- Modify: `ui/ps/PsControlCenter.qml` (a "Notifications" quick control and a list panel), `ui/homeoverlay/HomeOverlayWindow.qml` (it feeds `Notify.history` and `Notify.unread`, carries out `activate` and `clear`, and calls `markAllRead()` when the list opens)
- Test: add cases to `tests/tst_controlcenter.qml`

**Interfaces:**
- Consumes: `Notify.history`, `Notify.unread`, `Notify.markAllRead()`, `Notify.clear()`, `Notify.activate(n)`, `NotifyBanner` (reused for each row with a static `notification`, no animation: add `property bool still: false` to `NotifyBanner` that skips its in/out animations).
- Produces, on `PsControlCenter`: `property var notifications: []`, `property int unread: 0`, `signal notificationActivated(var n)`, `signal notificationsCleared()`, `signal notificationsOpened()`. The quick control `{key: "notifications", name: "Notifications", icon: "notifications-symbolic"}` carries a badge with `unread` (an accent circle, 28u, the count in ink `fontBold` 18u, hidden at 0). A opens the list: a column of up to 6 cards on the right edge of the panel. Up and Down move, A activates the focused one (and the control center closes), X clears all, B goes back to the quick controls. When empty it reads "No notifications" in `colorTextMuted`.

- [ ] **Step 1: Write the failing tests:**
  - `test_badge_counts_unread`: `unread: 3` shows the badge text "3", and `unread: 0` hides it.
  - `test_list_opens_and_marks_read`: focusing the notifications control and pressing Return emits `notificationsOpened` and shows "notifList" with as many cards as notifications (capped at 6).
  - `test_activate_entry`: with the list open, pressing Down then Return emits `notificationActivated` with the second item.
  - `test_clear`: with the list open, pressing X (the key `Qt.Key_X`, which is how the controller's X arrives) emits `notificationsCleared`.
  - `test_empty_list`: with `notifications: []`, opening the list shows "No notifications".
- [ ] **Step 2: Run** `tests/run.sh -input tests/tst_controlcenter.qml`. Expected: the new cases FAIL, and the existing ones pass.
- [ ] **Step 3: Implement** the control and the list in `PsControlCenter.qml`, and the wiring in `HomeOverlayWindow.qml`. Add the list's state to the hint bar: "A Open", "X Clear all", "B Back".
- [ ] **Step 4: Run** the full suite, `tests/test-compiles.sh` and `tests/test-no-amber.sh`. Expected: 0 failed, `ok`, `ok`. Re-run `notify-harness.qml`, and also capture the control center's list in `ps-harness.qml` if it shows the overlay (if not, add an `8-centre.png` step that hosts `PsControlCenter` with three notifications) and look at it.
- [ ] **Step 5: Commit** `git commit -m "feat(notify): the control center keeps the recent notifications, with an unread count"`
