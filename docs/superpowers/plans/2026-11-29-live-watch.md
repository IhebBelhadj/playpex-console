# Live Watch Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The console's Watch section and title pages show each show's current state and where you left off, updated as soon as Playpex records progress.

**Architecture:** The server publishes `progress.changed` on its existing events WebSocket after every progress write. The shell's `PlaypexClient` refetches the rows on that event and passes it on to the open title page. The shell catches up when the socket reconnects, and polls every 30 s while the socket is down. "Next" names the episode after the finished one.

**Tech Stack:** Node (apps/server, `ws`, `node --test`), OpenAPI (packages/protocol), QML (qmltestrunner).

**Spec:** `docs/superpowers/specs/2026-11-29-console-polish-design.md` (item 6)

## Global Constraints

- Commits: a subject line only, no body, no `Co-Authored-By`, no Claude attribution; never set the author.
- Never modify `~/projects/Playpex` (this server is the console's fork, `apps/server`).
- The API contract lives in `packages/protocol/openapi.yaml`. Regenerate the types with `npm run generate -w packages/protocol`. The contract test validates events against the `Event` schema.
- Server tests: `npm run test:server`. Shell tests: `shell/homescreen/tests/run.sh`.
- Paths `ui/…` are under `shell/homescreen/org.kde.bigscreen.homescreen/contents/ui/`.

## Review Focus

1. **Another profile's progress** (two people on the console): the shell ignores events whose `profileId` isn't the current profile. Tested in Task 2 (`test_other_profile_ignored`).
2. **The last progress write racing `session.ended`**: the rows must end up showing the final position. The event is published after the database write. Tested in Task 1 (the event arrives after the PUT's response, and carries the PUT's position).
3. **The socket down** (the server restarting): Watch must catch up when it reconnects, and poll while it's down. Tested in Task 2 (`test_reconnect_refetches`, `test_polls_while_socket_down`).
4. **The last episode of a season finished**: "Next" goes to episode 1 of the next season when the season's length is known, and to `episode + 1` otherwise. Tested in Task 3 (`test_rolls_over`).
5. **Marking unwatched** from Playpex TV: the card's progress goes away. Tested in Task 1 (`removed: true` on `markUnwatched`).

---

### Task 1: The server says when progress changes

**Files:**
- Modify: `apps/server/lib/services/playback.js` (publish after the write in `saveProgress` `:84-119`, `markWatched` `:211`, `markUnwatched` `:247`)
- Modify: `packages/protocol/openapi.yaml` (`/events` topics `:2283-2306`, a new schema `ProgressChangedEvent`, `Event.topic`'s list, which is also missing `rows.changed` and `console.profile.changed`), then regenerate the protocol types
- Test: `apps/server/test/contract.test.js` (next to `'events WebSocket'`, `:388-414`)

**Interfaces:**
- Produces: the client event `progress.changed`, published with `publish('progress.changed', data)` (not `internal`, not `admin`), `data`: `{ profileId: string, mediaType: 'movie'|'tv', tmdbId: number, season: number|null, episode: number|null, positionS: number, durationS: number, ratio: number, finished: boolean, removed: boolean }`.

- [ ] **Step 1: Write the failing tests** in `contract.test.js`

```js
test('progress.changed reaches clients after a progress write', async () => {
  // open /api/v1/events?topics=progress. as the events test does; PUT
  // /profiles/<p>/progress/tv/1399 {season:1, episode:2, positionS:600, durationS:3000}
  // expect an event { topic: 'progress.changed', data: { profileId: p, mediaType: 'tv',
  //   tmdbId: 1399, season: 1, episode: 2, positionS: 600, finished: false, removed: false } }
  // that validates against the Event schema, within 2 s
});
test('progress.changed says removed on unwatched', async () => {
  // PUT then DELETE /profiles/<p>/watched/tv/1399/1/2 → an event with removed: true
});
```
Use the file's existing helpers for the server, the profile and the socket. Follow the routes' real paths in `lib/routes/library.js:61-86`.

- [ ] **Step 2: Run to verify they fail.** Run `npm run test:server 2>&1 | grep -E "progress.changed|^# (pass|fail)"`. Expected: both new tests FAIL (timeout, no event).
- [ ] **Step 3: Implement** the publishes, each after its write is committed, with the payload above, plus the OpenAPI schema and topics. Then run `npm run generate -w packages/protocol`.
- [ ] **Step 4: Run to verify they pass.** Run `npm run test:server 2>&1 | tail -5`. Expected: `# fail 0`.
- [ ] **Step 5: Commit.** `git add apps/server packages/protocol && git commit -m "feat(server): clients told when a profile's progress changes"`

---

### Task 2: The shell follows it

**Files:**
- Modify: `ui/playpex/PlaypexClient.qml` (`handle()` `:451-455`, the socket's open handler `:412-415`, a `watchPoll` timer modelled on `downloadsPoll` `:356-377`)
- Modify: `ui/watch/TitleSheet.qml` (`refreshProgress()`, called on a matching `PlaypexClient.progressChanged` and on `onActiveFocusChanged` when focus comes back; `title.resume` dropped once fresh progress is in)
- Modify: `ui/watch/WatchView.qml` (sets `PlaypexClient.watchVisible` while it shows; TitleSheet does the same)
- Test: `shell/homescreen/tests/tst_playpexclient.qml`

**Interfaces:**
- Produces on `PlaypexClient`: `signal progressChanged(var data)` (only for the current profile), `property bool watchVisible: false`, `function handle(event)` (already there; `progress.changed` is added to it), and `watchPoll` (a `Timer`, 30000 ms, repeat, running `online && socket.status !== WebSocket.Open && watchVisible`, triggering `watchSoon.restart()`).
- Produces on `TitleSheet`: `function refreshProgress()`, which refetches `movieProgress` (movie) or `episodesProgress` (tv) for the open title, as `open()` does.

- [ ] **Step 1: Write the failing tests** (`tst_playpexclient.qml`, the `PlaypexClient` singleton imported from `ui/playpex`, `eventsEnabled = false` so no real socket is opened, `profile` set to `{id: "p1"}`)

```js
function test_progress_refetches_watch()   // handle({topic:"progress.changed", data:{profileId:"p1", mediaType:"tv", tmdbId:1}}): watchSoon.running, spy(progressChanged).count 1
function test_other_profile_ignored()      // profileId "p2": spy.count 0, watchSoon not started by it
function test_reconnect_refetches()        // call the socket-opened handler (factor it into function socketOpened()): watchSoon.running
function test_polls_while_socket_down()    // online true, watchVisible true, socket not open: watchPoll.running; watchVisible false: not running
```
If `watchSoon` isn't reachable from a test, expose it as a property alias (`readonly property alias watchTimer: watchSoon`) and note it as a ruling.

- [ ] **Step 2: Run to verify they fail.** Run `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`. Expected: the four FAIL (no `progressChanged`, `watchVisible`, `watchPoll`, `socketOpened`).
- [ ] **Step 3: Implement** the client changes, `TitleSheet.refreshProgress()` and its two triggers, and `watchVisible` from WatchView and TitleSheet (`visible` of each, OR-ed through a counter or two properties).
- [ ] **Step 4: Run to verify they pass.** Run `shell/homescreen/tests/run.sh | grep Totals`. Expected: `0 failed`.
- [ ] **Step 5: Commit.** `git commit -m "feat(watch): rows and the title page follow progress as Playpex records it"`

---

### Task 3: "Next" is the next episode

**Files:**
- Create: `ui/watch/episodes.js` (`.pragma library`)
- Modify: `ui/watch/WatchView.qml:69-82` and `ui/watch/TitleSheet.qml:109-129` (both use `nextEpisode`; TitleSheet passes the season lengths it already has, WatchView passes none)
- Test: `shell/homescreen/tests/tst_episodes.qml`

**Interfaces:**
- Produces: `nextEpisode(season: int, episode: int, seasonLengths: object) -> {season: int, episode: int}`. `seasonLengths` maps a season number to its episode count. With no length for `season`, it returns `episode + 1`. At the last episode of a known season, it returns `{season: season + 1, episode: 1}`.

- [ ] **Step 1: Write the failing tests**

```js
function test_next_in_season() { compare(E.nextEpisode(1, 2, {1: 10}), {season: 1, episode: 3}); }
function test_rolls_over()     { compare(E.nextEpisode(1, 10, {1: 10, 2: 8}), {season: 2, episode: 1}); }
function test_unknown_length() { compare(E.nextEpisode(3, 5, {}), {season: 3, episode: 6}); }
```

- [ ] **Step 2: Run to verify they fail.** Run `shell/homescreen/tests/run.sh 2>&1 | grep -E "FAIL|Totals"`. Expected: `tst_episodes` fails to load.
- [ ] **Step 3: Implement** `episodes.js`, then use it in both places for items of `kind === "next"` (labels "Next: S1 E3", and the Play button).
- [ ] **Step 4: Run to verify they pass.** Run `shell/homescreen/tests/run.sh | grep Totals`. Expected: `0 failed`.
- [ ] **Step 5: Commit.** `git commit -m "fix(watch): Next names the episode after the one finished"`

---

### Task 4: Tried with Playpex TV

Needs Iheb: install the server from this branch (`sudo shell/server/install-server.sh`) and the shell (`sudo shell/install.sh`, with the TV user logged out).

- [ ] **Step 1:** Play an episode in Playpex TV for a minute, then go back to the home. Watch's Continue watching shows the new position within a few seconds, and the title page, if open, shows it too.
- [ ] **Step 2:** Finish an episode. The card says "Next: S1 E<n+1>", and its Play button starts that episode.
- [ ] **Step 3:** Stop the server for a minute, play nothing, start it again. The rows refetch when it's back.
- [ ] **Step 4:** Note what was seen in `docs/console-next.md`, then `git commit -m "docs(console): Watch follows Playpex as it plays"`
