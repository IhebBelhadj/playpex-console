# Playpex Console: plan

Status: proposed 2026-11-22. **P0 built and committed 2026-11-22.** **P1 built 2026-11-22** (not yet tried in the TV session; the server runs from `apps/server` as a service, `shell/server/install-server.sh`; Playpex TV is built from `apps/tv` by `npm run console:build`, with no update channel):
- console side: the boot sequence (KSplash), "Choose a profile" (PIN pad, Add Profile, on-screen keyboard), the mark and the profile in the top bar, Switch profile in the Home overlay;
- the forked parts (`apps/server`, `apps/tv`): `GET/PUT /console/profile` + `console.profile.changed` (S2), Playpex TV console mode (S7, profile part).

**Console themes built 2026-11-30** (branch `themes`; tried on the desktop session, not yet on the TV). Eclipse is the default; the boot, "Choose a profile" and the home draw the theme's ground (shader, picture or looped video), a game's picture morphs into it, and it answers the focus. Themes also bring an accent, a glass tint, icons, sounds and music. They're chosen from a gallery in Settings › Display, per profile, and installed from one `.playpex-theme` file in Files. Design: `docs/superpowers/specs/2026-11-30-console-themes-design.md`; makers' guide: `docs/themes.md`.

**P2 built 2026-11-22** (tried against `tools/fake-server.py` and a throwaway server, not yet in the TV session):
- Downloads (`ui/downloads/DownloadsScreen.qml`): the server's torrents by state, progress, speed, time left, peers; Pause / Resume, Remove (files kept or deleted); opened from the chip and the overlay card;
- the downloads chip in the top bar (while something downloads), the Downloads card in the Home overlay's tray (left of Sound), toasts when a download starts or finishes (on the home);
- `playpex-open-torrent` (`shell/downloads/`), the default for `x-scheme-handler/magnet` and `application/x-bittorrent` for `tv` and the owner (the installer);
- server: `DELETE /console/downloads/{infoHash}` (the console removes as the admin, from this machine).

Not done: avatar upload (S3); in Downloads, Add (typing a magnet; the phone relay), choosing files and Play on a finished video (P3, the player); a toast over a running game (the home's toast shows only on the home).

**P4 built 2026-11-22** (tried in a virtual KWin session against the real server, reading only; not yet in the TV session):
- Watch (`ui/watch/WatchView.qml`), the home's Watch tab: the profile's rows of the server's `home` section (Continue watching as wide cards with the amber line, For you, Because you watched…, My list, trending, plugins' rows), then "Apps for watching" (the Watch category's apps and its library); above them the focused title (name, where you are or what it is, its story), its backdrop drifting behind; cards as Playpex TV's (dim and grey until focused, then full colour at 1.1);
- the title page (`TitleSheet.qml`): Playpex's moving backdrop, Resume / Play (where the profile is: the Continue watching item, else its episodes' progress), My list, Open in Playpex; a show's seasons and episodes (seen ticks, where you are);
- Search (`WatchSearch.qml`, the top bar's Search on the Watch tab): on-screen keys, films and shows as you type (`/catalog/search/multi`);
- Playpex TV at a title: `playpex://movie|show|episode/…` links (`apps/tv/electron/intents.js`; its desktop entry handles `x-scheme-handler/playpex`, the installer makes it the default for `tv` and the owner), opened over Home on start or in the running app (`second-instance`).

On the console Playpex TV is **Media Manager** (its launcher's name, its art in `contents/art/playpex-tv/` from `tools/make-media-manager-art.py`; the console as a whole is Playpex Console). It is Watch's only app, in "Apps for watching", the first row of Watch; other players are in Apps.

Until P3, Resume and Play open Media Manager on that episode or film (one more press there to play); with the player they will play at once. Not done: the trailer, Sources (with the player), people.

**P3 built 2026-11-22** (tried in a virtual KWin session: a 4K HEVC 10-bit HDR test file through a throwaway server; not yet on the TV):
- the spike: libmpv in a Qt window under a transparent web view (option A) holds 4K60 HEVC 10-bit on NVDEC (0 to 1 dropped frames in 8 to 14 s); option B (Electron's experimental shared-texture import, a native add-on exporting mpv's frames as dmabufs) was not pursued. Chosen with the owner: one window, HDR tone mapped to SDR by mpv (mpvqt draws into Qt's 8-bit FBO). `apps/player/spike/bench.sh <file>` measures it on the real screen;
- `apps/player` (playpex-player): MpvItem (headless libmpv: no OSC / OSD, hardware decoding, no subtitle of mpv's own accord) and the QWebChannel object `player`; with `--request <json> --profile <id>` it loads Media Manager's web build from the server (`/tv/?host=mpv`);
- Media Manager's player page runs over it unchanged: `MpvVideo` (`player-page/mpv.ts`) stands in for `<video>` as EmbedVideo does for YouTube; nothing is transcoded (mpv plays every codec, HLS streams included), audio tracks switch in place, subtitles are mpv's (libass), size and delay from the player's settings; the page is see-through from its first paint (`host-player.ts`, `index.html`, `styles.scss`);
- Media Manager (Electron, Linux) hands every Play to it where it's installed (`electron/externalPlayer.js`, `PlaybackService.play`; YouTube embeds and development files stay in the app);
- the console's Resume / Play (Watch's title page, its episodes) open Media Manager with `?play=resume|start`: the page plays at once without asking Resume or start over again (`takeAutoplay`, console-mode.ts); where the server has several sources, Media Manager's source choice still shows;
- `npm run console:build` builds Media Manager's web build and playpex-player; `shell/install.sh` installs it to `/usr/local/bin`.

Not done: subtitle styling from Playpex's subtitle settings beyond size; the stats panel's mpv details; Downloads' Play on a finished video; Windows and macOS (P3.4).

**The on-screen keyboard rebuilt 2026-11-29** (plan `docs/superpowers/plans/2026-11-29-ps-keyboard.md`; tried in the harnesses, offscreen, not yet on the TV): every text field of the shell (profile names, Wi-Fi password, plugin options, Add a game, Downloads' link) uses `ui/keyboard/PsKeyboard.qml`, driven like the PlayStation's: QWERTY with Delete / Done / Shift at the row ends, &123 / Space (/ Show) below, word suggestions (the words typed before, then a 20 000-word list), a held A's accents. A types, B deletes (cancels when empty), X deletes, LB / RB move the cursor, LT is shift (twice: caps lock), RT is Done; Y (space), L3 (symbols) and R3 (suggestions) come from `Playpex.Gamepad` (`shell/gamepad`, SDL3), which the input handler doesn't send as keys. Tests: `shell/homescreen/tests/run.sh` (qmltestrunner), `ctest --test-dir shell/gamepad/build`. Not done: Watch's search keeps its own keys; the phone's keyboard in a field (the remote plan).

**P6 built 2026-11-22** (tried against `tools/fake-server.py`; the server part by its contract tests, 501 pass):
- server (S4): `security.consoleAdmin` (on by default since 2026-11-25: the console's Settings manage its own server; the dashboard's Settings, Security: "Settings on Playpex Console" turns it off): the console on this machine (loopback, its X-Playpex-Client, no Origin) passes `requireAdmin`;
- the console's Settings (`ui/settings/SettingsScreen.qml`), every section down a rail on the left with its live state under its name, the chosen one's page beside it (a section in parts: tabs over its rows). Library (the server's folders: add one from Files, what each holds, scan, take out), Downloads and Playpex server (the server's own settings, as the dashboard has them, with Restart the server), Network (Wi-Fi through NetworkManager's models: networks, connect with a password on the on-screen keys' password mode, disconnect, forget), Bluetooth (BluezQt: on / off, paired devices connect / disconnect / forget, Pair a device looks for devices while open), Display and sound (volume, mute, output, brightness; Bigscreen's pages for resolution, wallpaper, controllers, KDE Connect), Playpex player (`/settings`: autoplay, sources, stream quality, audio and subtitle languages, subtitle size, per profile or per device), Plugins (on / off; X: a plugin's options: switch, choice, slider, number, text / URL / secret with the on-screen keys, actions), Downloads (downloads at once, the router's port, the folder), Games (SteamGridDB's key), Profiles ("Choose a profile"), System (the server, the dashboard's address, Bigscreen's settings).

Not done: plugins' `list` options and profile-scope options (the dashboard); a QR code to the dashboard.

## 1. What we are building

A living-room console on Linux (Arch, Plasma Bigscreen, Wayland) where the TV boots into one product:

1. A **boot sequence** dedicated to the console (Playpex mark, sound, motion), not the Playpex TV splash video.
2. **Choose a profile**: console profiles, PlayStation-style, chosen at start, switchable from the Home overlay.
3. **Home** (what we have now, `PsHome`), with the Playpex mark in the top bar.
4. **Games**: the library we have, plus per-profile playtime, achievements and progress (read from save files where a game allows it) and per-profile saves.
5. **Watch**: Google TV-like: Continue watching, recommendations, search, all straight from the Playpex server. "Open Playpex" for the full app, with its filters and sources.
6. **Downloads**: the Playpex torrent server as the console's torrent client: a Bigscreen app, an indicator on Home and in the overlay, and the default handler for magnets and `.torrent` files.
7. **One native player** (libmpv) with the Playpex player's look, for the console and for Playpex TV when it runs on the console.
8. **Settings** that hold profiles, media plugins, game plugins and the system.

Not in this plan: the music player card in the overlay. Its slot is reserved, and it comes after step 7 (§7, P8).

### Rules

- **The Playpex folder (`~/projects/Playpex`) is never modified**, not even on a branch.
  - **This repo is the fork** (2026-11-22). It merged Playpex's history (remote `playpex`, fetch only, pushing is disabled) and kept only what the console needs:
    - kept: `apps/server`, `apps/tv`, `apps/dashboard`, `packages/protocol`, `engines/torrentd`, `plugins/`, the docs;
    - left out: Playpex Mobile, Server Manager, the website, the desktop tray server.
  - The kept parts are the console's to change as it needs. Playpex's new work can still be fetched and merged when wanted.
  - Playpex itself sees no difference.
- **One backend.** The Playpex Media Server is the console's data layer: profiles, progress, downloads, plugins, and now games. Nothing about the user is kept twice.
- **Everything Playpex follows the Playpex look, wherever it runs.**
  - Covered: the player, Watch, the title sheet, Downloads and the profile picker.
  - One source of truth: Playpex's design tokens (`apps/tv/src/styles/_tokens.scss`: palette, roles, durations), its fonts (Netflix Sans, Futura) and its avatars.
  - The console's QML reads them from a `PlaypexTheme.qml` that a script **generates from `_tokens.scss`**. Nothing is copied by hand, so a change in Playpex reaches the console.
  - The console's own frame (the PS-style Home, the overlay, the zen sounds) already shares Playpex's ink `#141414` and amber `#ffc107`, and moves onto the same tokens.
- **The player keeps Playpex's exact look** (D6): it is the same UI code, not a lookalike.

## 2. What already exists (verified 2026-11-22)

| Need | Exists today | Where |
|---|---|---|
| A standalone server | **Yes.** `apps/server` runs headless. On this machine it runs as the tray app `/opt/playpex-media-server` under `iheb`, with torrentd in `~/.cache/Playpex` | Playpex `docs/server-separation-plan.md` |
| Profiles (8, avatar, PIN, kids) | Yes, on the server | `docs/api/profiles.md` |
| Continue watching, history, resume | Yes, per profile | `GET /profiles/{pid}/library`, `/progress/*` |
| Recommendations | Yes: rows per profile ("For you", "Because you watched", Continue watching) | `GET /sections/home/rows?profile=` (`docs/api/rows.md`) |
| Search | Yes | `docs/api/search.md`, `/catalog/*` |
| Downloads (add magnet or `.torrent`, pause, files, queue) | Yes, for any client | `/downloads*`, events `download.*` |
| Live events | Yes, a WebSocket | `/api/v1/events` |
| No pairing on the same machine | Yes: loopback is trusted | `docs/api/auth.md` §loopback |
| Plugins with a settings schema | Yes. Setup is in the dashboard only (admin session) | `docs/plugins/`, `/admin/plugins*` |
| A libmpv player that speaks the API | Yes, in **Playpex Mobile** (`modules/expo-mpv`) | a model for ours |
| libmpv for QML | `mpvqt` 1.2.1 in Arch `extra` (KDE's, used by Haruna). Not installed yet, and neither is `mpv` | |
| A brand mark | `apps/tv/app_icon.svg` | |

Most of Watch and Downloads is client work against an API that's already there. The new backend work is the host profile, admin access for the console, the games module and plugin categories.

## 3. Architecture

```
┌──────────────────────── the console (user tv, Plasma Bigscreen session) ─────────────────────────┐
│ KSplash theme "Playpex Console"  → boot sequence (QML + shaders), while plasmashell starts       │
│ plasmashell + our homescreen containment (playpex-console)                                       │
│   ProfilePicker · Home (Games / Watch / Apps) · Home overlay · Downloads · Game hub · Settings   │
│   PlaypexClient (QML/C++ module): REST + events WebSocket to 127.0.0.1:28470, profile session   │
│ play-game (launcher): input suppression, per-profile saves (Ludusavi), sessions → server        │
│ playpex-player (Qt/QML + mpvqt/libmpv): the Playpex player look, every codec, HW decoding       │
│ Playpex TV (Electron), console mode: no splash/picker, follows the host profile, plays via     │
│   playpex-player, opened by intent ("open this title")                                          │
│ playpex-open-torrent: the default handler for magnet: and .torrent                              │
└────────────────────────────────────────────┬─────────────────────────────────────────────────────┘
                                             │ HTTP + WS, loopback (trusted)
┌────────────────────────── Playpex Media Server (systemd system service) ─────────────────────────┐
│ profiles · progress · rows · search · downloads (torrentd) · plugins (category media | games)   │
│ NEW host profile (who is on the console) · NEW games module (library, sessions, achievements,   │
│ progress, saves index) · NEW console client role (admin routes on loopback for the console)    │
└──────────────────────────────────────────────────────────────────────────────────────────────────┘
```

## 4. Decisions (recommended; flag any you disagree with)

**D1. Repositories.**
- `playpex-bigscreen` was frozen and tagged `bigscreen-1.0`; it has since been removed (2026-11-25): one repo only. Its state lives on as the tag `bigscreen-1.0` here.
- `playpex-console` is forked from it by `git clone`, so its history starts there.
- **Fused (2026-11-22):** `playpex-console` is itself the fork of Playpex.
  - The shell moved to `shell/`; Playpex's parts are at their usual paths.
  - The console's server and Playpex TV are built from this repo, never from `~/projects/Playpex`.
  - The interim `~/projects/playpex-fork` is no longer used.
- The plain Bigscreen setup, when wanted: `git worktree add ../bigscreen bigscreen-1.0`.

**D2. The server is a system service.** Already true: `server/install-server.sh` installed `playpex-media-server.service`, which starts at boot, before anyone logs in. It runs as `iheb`, the owner of the library, with iheb's data (`~/.config/Playpex`, `~/.cache/Playpex`).
- Downloads keep running whoever is logged in.
- `tv` and iheb's desktop both reach it on loopback.
- Moving it to a dedicated `playpex` user would only move data around for no gain, so it was dropped (2026-11-22).
- The tray app must not start a second server. Port 28470 is taken, so it can't anyway.

**D3. Profiles are the server's profiles.** The console reads and writes `/profiles`.
- New: a **host profile**, the profile currently on the console.
  - `GET/PUT /api/v1/host/profile`: loopback only, set after the PIN.
  - Event `host.profile.changed`.
- Playpex TV in console mode reads the host profile instead of showing "Who's watching?", and follows it when it changes. So Playpex inherits the console's profile, as you asked.
- Avatars: the 12 shared ids plus an uploaded picture (new: `PUT /profiles/{id}/avatar`, an image file).

**D4. Games live in the server, as a new module plus plugins.**
- Tables:
  - `games`: id, title, launcher, art, store ids (Steam appid, Epic app name).
  - `game_sessions`: profile, start, end, which gives playtime and last played.
  - `achievements`: per game, then unlocked per profile.
  - `game_progress`: per profile, e.g. "62 % · Chapter 9", with where it was read from.
- The plugin manifest gains `category: media | games | system`, with `media` as the default. Existing plugins don't change, and the dashboard groups by category.
- New hooks for game plugins:
  - `games.library`: Steam, Epic/Heroic, manual entries.
  - `games.achievements`: Steam, Epic, RetroAchievements.
  - `games.progress`: one game's save parser.
- A new permission `files` grants read access to listed paths. Plugins read save files; they never write them.
- Why the server and not a console daemon: profiles are already there, and the dashboard and Playpex Mobile can show trophies later for free.

**D5. Per-profile saves through Ludusavi.**
- Ludusavi's manifest knows where 10k+ games keep their saves, Proton prefixes included.
- `play-game` restores the profile's saves before a launch and backs them up after it exits, into `/mnt/data/Saves/<profile>/<game>`.
- Two limits, both stated in the UI:
  1. **Online progress stays with the store account.** Rocket League's progress lives on the Epic account, so it is shared by every console profile until a profile links its own Epic or Steam account (later).
  2. **Store cloud saves must be off for swapped games**, or they overwrite the swap. Legendary's `sync-saves` is simply not called.

**D6. One external player for Playpex everywhere: headless libmpv under Playpex's own player UI.**

The HTML `<video>` player goes away for Playpex TV everywhere, console or not. Playback moves to an external player, `playpex-player`.

- **The engine is headless mpv.** libmpv with no UI of its own (no OSC, no OSD, `osc=no`, `osd-level=0`), driven only through its API.
  - It plays every container, codec and subtitle format (ASS, PGS), with hardware decoding (VA-API, or NVDEC through `prime-run`), HDR and audio passthrough.
  - mpv draws subtitles itself, styled from Playpex's subtitle settings.
- **The UI is Playpex's player itself**, not a copy, so the look is the same by construction.
  - Today's player (`apps/tv/src/app/player-page`, ~2,100 lines, `<video>` reached about 10 times) gets a `PlayerEngine` interface: play, pause, seek, rate, volume, time, duration, buffered, tracks, events.
  - It gets two engines:
    - `MpvEngine`, for Playpex TV and the console;
    - `HtmlVideoEngine`, kept only where mpv can't run: Playpex TV in a web browser.
  - Timeline, Audio & subtitles, next episode, source picker, remote commands, progress saving: the same Angular components, tokens and fonts.
- **The host is `playpex-player`, a small native app** (Qt 6). Video renders through libmpv's render API (mpvqt) in a window. Above it, in the same window, a transparent web layer (QtWebEngine) shows Playpex's player UI.
  - The player UI is built from the same Angular code as a separate entry, `player`.
  - It talks to mpv through QWebChannel → `MpvEngine`.
  - One window, one compositor surface: no window stacking tricks.
- **Who opens it:**
  - Playpex TV (every OS): `window.playpex.play(request)` sends the `PlaybackRequest`, the server and the profile to `playpex-player`. When the player closes, Playpex is back on the page it left. Both screens fade through the same ink `#141414`, so the window change reads as one motion.
  - The console's Watch.
  - The Downloads app's Play.
- While it plays, the game rules apply: the controller goes to the player, and Home opens the overlay.
- **Spike first (P3.1).** Option B: libmpv drawing straight into Electron through Electron's shared-texture import, which needs no second app. If it holds 4K60 on your GPU, it replaces the Qt host. Otherwise the Qt host stays. The UI code is the same in both.
- Rejected:
  - Rebuilding the player in QML: the look would drift from Playpex.
  - mpv's own window under a transparent Electron window: stacking on Wayland is fragile.
  - Transcoding everything on the server: CPU cost and quality loss. It stays the fallback for the web player only.

**D7. The boot sequence is native QML, no video.**
- It's a **KSplash theme** (Plasma runs it while the session starts, so it hides loading for real):
  - the Playpex mark drawn in and lit by shaders;
  - a slow particle drift;
  - one zen chord, made with the same synthesizer as the navigation sounds.
- About 4 s. It ends on "Choose a profile".
- It renders sharp at any resolution and never stutters on a codec.
- I don't need EffectCraft for this. If you'd rather have a pre-rendered film, make it there and the theme plays it instead (QtMultimedia). The plan supports both.
- Later, an optional Plymouth theme can carry the same mark from power-on.

**D8. Watch is a native client of the server, not a web view.**
- Rows, a title sheet, search, play, all in the console's look. Under the hood:
  - rows from `/sections/home/rows`;
  - the title sheet from `/catalog/titles/*`;
  - play through `/play/sources`.
- **Open in Playpex** starts Playpex TV at an intent: `--open core.movie:603`, `core.show`, `core.search?q=`. Intents are already the plan in Playpex's `navigation-system-plan.md`.

**D9. Settings: native for everyday things, the dashboard for rare ones.**
- Native:
  - plugin lists, on/off and settings, drawn from each plugin's settings schema (the same types the dashboard's form uses);
  - profiles; downloads; launchers and accounts; display, sound and controllers (the existing Bigscreen KCMs).
- Rare things (installing from a repository, the Stremio bridge, logs) say "Continue on your phone" with a QR code to the dashboard.
- New on the server: a `console` client that may call `/admin/*` from loopback (`security.consoleAdmin`, on by default): the server's settings, library and plugins are changed from the console's Settings, the dashboard is optional.

**D10. Games and Watch get Playpex's moving backdrop.** This is `PlaypexBackdrop.qml`, ported from Playpex TV's shell (`apps/tv/src/app/app.component.ts` / `.scss`), with the same motion:
- **The image:** the focused title's backdrop (a game's `backdrop`, a film or show's TMDB backdrop), full screen.
- **The drift:** each new image slowly zooms from 1 to 1.13 over **20 s**, centred, easing out like GSAP's default `power1.out` (`Easing.OutQuad`). The zoom restarts with every new image.
- **The change:** the new image sits under the old one, and the old one fades out over **1 s**.
- **The grade:** Playpex's colour filter, saturation 0.9, contrast 0.8, brightness 0.9 (one small shader).
  - Playpex's 5 dp blur is left out, as agreed. It's a single switch in case it's wanted later.
- With "reduce motion" on, the drift stops and the change is instant, as in Playpex.
- Performance:
  - images decoded at screen size (`sourceSize`);
  - only the transform animates, on the GPU;
  - the old image is unloaded once it has faded.
- It replaces the console's current 500 ms crossfade on Games (P0) and is used by Watch and the title sheet (P4). The ground, scrim and art tint we already have stay on top of it.

## 5. The console's screens

- **Boot** → **Choose a profile**: Playpex's avatars in a row, the last one focused, a PIN pad when locked, and "Add profile" (name, avatar, kid, PIN).
- **Top bar**:
  - on the left, the zone tabs **Games · Watch · Apps**;
  - on the right, a downloads chip (only while something downloads), Search, Settings, the profile's avatar, the clock, and the Playpex mark, small, last (mark only, no name).
- **Games**: the row we have. The hero adds playtime, last played, a trophy count and a progress bar. Pressing Up on the hero opens the **Game hub**: achievements (locked and unlocked, rarity when known), progress, saves (backups with dates, restore) and settings for that game.
- **Watch**:
  - Continue watching, as wide cards with a progress line;
  - For you, Because you watched…, and the Library on this server;
  - Search, as a top-bar entry with an on-screen keyboard, results as you type, and People;
  - Open Playpex.
  - The title sheet has backdrop, logo, overview, Resume or Play, Sources (the server's ranked list), Trailer and Watchlist.
- **Apps**: everything else, including Playpex TV.
- **Home overlay**:
  - existing: recent apps, Sound card, controls;
  - new: a **Downloads card** (the top download's title, progress, speed; A opens Downloads);
  - new: the profile avatar → Switch profile, Sign out;
  - new: an empty slot left of Sound, for the music player later.
- **Downloads app**:
  - a list by state, with a progress line, speed, ETA and peers per download;
  - actions: pause/resume, choose files, remove (with or without data), Play (on a finished video);
  - "Add" with a magnet typed or pasted from a phone (the Playpex remote relay), or found by search;
  - a toast when a download finishes.
- **Settings**: Profiles · Media (media plugins, rows, player) · Games (game plugins, launchers and accounts, saves, Proton) · Downloads · Display · Sound · Controllers · System.

## 6. Changes to the forked Playpex parts (`apps/`, `packages/`)

| # | Change | Used by |
|---|---|---|
| S1 | systemd unit, `playpex` user, data migration script, tray app in "client of a system server" mode | D2 |
| S2 | `host/profile` routes and event, loopback only | D3 |
| S3 | avatar upload | D3 |
| S4 | `console` client role on loopback for `/admin/*` (setting `security.consoleAdmin`, on by default) | D9 |
| S5 | plugin `category` in the manifest schema (default `media`); dashboard and `/plugins` grouped by it | D4, D9 |
| S6 | `lib/games`: tables, routes `/games*`, `/profiles/{pid}/games*`, events `game.*`; hooks `games.library` / `games.achievements` / `games.progress`; permission `files` | D4 |
| S7 | Playpex TV console mode (`client.json` `mode: "console"` or `--console`): no splash, no picker, host profile, `--open <intent>` | D3, D8 |
| S7b | The player split: `PlayerEngine` interface, `MpvEngine` / `HtmlVideoEngine`, the `player` build entry, `window.playpex.play()`, `apps/player` (the Qt host, packaged with Playpex TV on every OS) | D6 |
| S8 | `openapi.yaml` and `docs/api/` updated for each of the above | all |

## 7. Phases

Each step ends with something you can try on the TV. The order puts the cheapest visible wins first, while each step leaves something working.

**P0. Foundations**
1. Freeze and fork (D1).
2. `playpex-console` builds and installs like today's `install.sh`.
3. `tools/gen-theme`: generate `PlaypexTheme.qml` from Playpex's `_tokens.scss`, and ship Playpex's fonts and avatars with the console. The console's own frame (`PsHome`, the overlay) then uses those tokens; its sounds and motion stay in `ConsoleTheme.qml`.
4. A `PlaypexClient` QML module (REST, the events WebSocket with reconnect, the current profile) and an offscreen harness with a fake server for screenshots.
5. ~~The server as a system service~~: already one (D2).
6. `PlaypexBackdrop.qml` (D10), on Games straight away.

Done when: Home looks the same, except that its backdrop now drifts like Playpex's, `PlaypexClient` lists profiles from the real server, and the server runs with no one logged in.

**P1. Boot and profiles**
1. The KSplash boot theme (D7) and the Playpex mark in the top bar.
2. "Choose a profile", the PIN pad and Add profile; S2 and S3 on the server.
3. Switch profile in the overlay.
4. Playpex TV console mode, profile part (S7).

As built:
- The route is `/console/profile`, not `/host/profile`: "host" already means the desktop app in the server.
- It is kept in `<config>/console.json`, so a restart of the server doesn't sign a locked profile out.
- The picker is titled "Choose a profile": the console does more than games.
- Playpex TV goes into console mode with `--console` or `PLAYPEX_CONSOLE=1`. The installer sets the variable for the TV session only.

Done when: the TV boots → the sequence → you pick a profile → Home; Playpex TV opens straight on that profile.

**P2. Downloads**
1. The Downloads app.
2. The chip in the top bar and the overlay card.
3. Toasts when a download finishes.
4. `playpex-open-torrent`, made the default for `x-scheme-handler/magnet` and `application/x-bittorrent` for `tv` and `iheb` (`xdg-mime`), so a magnet clicked in any browser lands on the server.

Done when: a magnet opened anywhere shows up downloading on Home and in the overlay.

**P3. The player** (D6, S7b)
1. A spike over a few days:
   - libmpv in Electron through a shared texture (option B), compared with the Qt host (mpvqt + a transparent QtWebEngine);
   - test file: 4K HEVC 10-bit HDR, TrueHD, ASS subtitles;
   - measured on your GPU: frame drops, CPU, input latency.
   - Pick one.
2. The `PlayerEngine` split in the Angular player, with `HtmlVideoEngine` first. Playpex TV must behave exactly as today, which is checked with screenshots of the player against the current ones.
3. `MpvEngine` and the host. Everything the player does today, through mpv:
   - resume, timeline and chapters, audio and subtitle tracks (external subtitles from `/subtitles` included);
   - next episode, stats, remote commands, cast target, progress every 15 s.
4. Playpex TV plays through the external player on Linux, then Windows and macOS (packaging libmpv and the host).
5. The console's Watch and Downloads open it.

Done when:
- that test file plays smoothly;
- screenshots of the player match today's Playpex player;
- its progress shows up on the phone.

**P4. Watch**
1. Rows, the title sheet, play and resume.
2. Search with the on-screen keyboard.
3. Open in Playpex at an intent.

Done when: you resume a show from Home in two presses, and "Open in Playpex" lands on the same title.

**P5. Games tracking**
1. S5 and S6 on the server.
2. Games move from the hard-coded list in `play-game` and `install.sh` into the server's library. `play-game` reads them, and records sessions.
3. Game plugins:
   - `steam` (library; achievements from Steam's local stats files and schema, or the Web API with your key);
   - `epic` (library through legendary; achievements through Epic's API with legendary's login, once tried);
   - `retroachievements` later.
4. Progress parsers: one per game, researched one at a time. Some saves expose a completion % or a chapter; many don't. A game without a parser shows playtime and achievements only.
5. The Game hub.
6. Per-profile saves through Ludusavi (D5).

Done when: two profiles play the same single-player game with separate saves, and each sees its own playtime and trophies.

**P6. Settings**
1. The console's Settings app (D9) with media and game plugins, drawn from their schemas.
2. Profile settings.
3. Downloads settings.
4. S4 on the server.

Done when: you can switch a plugin off and change its settings from the couch, without opening the dashboard.

**P7. Polish**
1. Achievement toasts during play: Steam games first, where unlocks can be seen live in local files; elsewhere, after the session.
2. Transitions between Boot, Picker and Home.
3. Sounds for the new moments.
4. Performance pass (cold start time, memory).
5. A one-command installer for a fresh machine.

**P8 (later). The music player** in the overlay slot, on MPRIS (any player: Spotify, mpv, the browser), then Playpex's own music, if you want that.

## 8. Risks and open questions

- **Achievements from Epic.** There is no official local source. The web API with legendary's token is unproven, so it's tried before it's promised.
- **Progress from save files.** It is reverse engineering per game and sometimes impossible: encrypted or compressed saves. So it's per-game plugins, never a promise for every game.
- **Cloud saves vs per-profile saves** (D5). Stated in the UI, and swaps happen only with the store's cloud sync off.
- **Moving the server to a system service** touches iheb's existing data. Back it up first (P0.5), and keep a way back to the tray app.
- **Admin from the console** (S4) weakens the "admin signs in" rule. It's off by default, loopback only, and turned on by the admin.
- **mpvqt on Plasma 6.8 / Qt 6.12** is assumed to work (Haruna ships on it). P3 starts with the spike before the full player.
- **The external player on Windows and macOS** adds libmpv (and Qt WebEngine, if the Qt host wins) to Playpex TV's installers, roughly +100–150 MB. Linux comes first; the other systems follow in P3.4.
- **Web browsers can't run mpv.** Playpex TV opened in a browser keeps the HTML engine and its codec limits. The server's transcoding covers what it can't play.
- **The Netflix Sans fonts** in `apps/tv/src/assets/fonts` are Netflix's. Fine for personal use; replace them before any public release of the console.
- **KSplash under the Bigscreen session**: check that the session runs ksplash and honours a custom theme, before P1's design work.
