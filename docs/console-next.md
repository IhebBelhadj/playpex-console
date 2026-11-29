# Playpex Console: the next round

Asked on 2026-11-22, in this order. Each step ticks when it is done and
committed.

## 1. Fixes

- [x] **Title page buttons** (Watch → a film, show or episode): Resume, My list
  and Open in Media Manager are Playpex TV's square outlined buttons. They
  become the home's pills (as Games' Open / Close). One main action shows as a
  button; the rest go in a context menu (a "More" pill opening a 10-foot
  menu) instead of a cascade of buttons.
- [x] **No Menu key on keyboards**: the keyboard hint for X is a key that
  exists, and that key does what X does (the shell's X handlers).
- [x] **Keyboard hints reset on Tab**: Tab (LB/RB on the controller) switched
  the hints back to the controller. Keys both devices send (arrows, Enter,
  Esc, Tab) keep the device in use; only a controller's own keys (Back,
  Forward, Menu) or a new controller switch to it.

## 2. Downloads: a 10-foot torrent client (an app of Apps) ✓

- Like Media Manager, an app in Apps ("Downloads"), opening a full screen.
- Modelled on the dashboard's Downloads page (apps/dashboard/src/pages/
  downloads.tsx): what downloads, speeds, filters, per-download details
  (files, peers, trackers as the server gives them), pause / resume / remove,
  adding a magnet. Controller first.

## 3. A 10-foot file explorer ✓

- One component (ui/files/) for every place that needs a file or a folder:
  pick a file (with filters), pick a folder, or just browse.
- Places, a folder's contents, a path bar; controller first, hints.
- Hooked to: Settings' download folder, adding a game (the .exe), the art of
  a game (a picture). Also an app of Apps ("Files"). Torrent files: the
  server's add takes links only from the console, so not yet.

## 4. Add a game by hand (Games) ✓

- An "Add a game" tile in Games (and the library).
- Pick the game's .exe (or a Linux binary) with the file explorer.
- The game's name detected (folder and file name, cleaned), matched on the
  Steam store (no key needed: the store's search); the match gives the
  Steam app id (for achievements later) and the art: poster, hero
  (backdrop), logo, card. Wrong match: the person searches and picks the
  right game; any picture can be replaced (the file explorer), the name
  edited.
- Options as in Steam: compatibility layer (native, GE-Proton / Proton
  versions found on the machine, Wine), launch options (`%command%` style:
  environment variables, arguments, wrappers like gamescope / prime-run).
- Kept in ~/.local/share/playpex-console/games/<slug>/ (game.json and the
  art); a .desktop entry (Categories=Game) so the home lists it; play-game
  starts it (`play-game --custom <slug>`).
- A helper does what QML can't (files, network, processes):
  `playpex-games` (shell/games/), run through Plasma's executable engine.

## Notes

- Telling a keyboard from a controller: the controller's buttons arrive as
  key presses (the input handler sends them through the portal), so the keys
  both send (arrows, Enter, Esc, Tab) keep the device in use; only a
  controller's own keys (X's Menu, Select's Back, B's Cancel) switch to it.
- A game's Edit (Games, a game added here: Open, Edit) changes its name, its
  match, its program, its layer, its options and any picture; Remove forgets
  it (its files stay).
- Achievements later: each added game keeps its Steam app id (game.json,
  X-Playpex-SteamAppId in its .desktop).

# Round 2 (2026-11-23)

## 5. Pictures to choose from
- [x] Cover, background and logo each open a gallery of options: the Steam
  match's own (library cover, header, capsule; hero, store background,
  screenshots; logo), SteamGridDB's when a key is set
  (~/.config/playpex-console/steamgriddb-key), a picture from Files, none.

## 6. Removing, the Apps row, editing any app or game
- [x] A removed game leaves the Games row at once (hidden right away, its
  .desktop gone after).
- [x] Apps: Media Manager, Downloads, Files, then YouTube, a terminal and
  Chrome by default, and only these; the others are added by hand (Library ›
  an app › Add to Apps), in that order after the defaults.
- [x] Every app and game: a More (⋯) menu beside Open: Edit how it looks
  (name, cover, background, logo, from the gallery), Remove from the home;
  a game added here: Edit the game (its program, layer, options) too.
  Pictures and names set this way live in
  ~/.local/share/playpex-console/art/<app id>/.

## 7. Tabs: the depth of field, redesigned
- [x] A better look and motion for the shelf stepping back when the tabs
  have the focus (/frontend-design): a rack focus. The shelf sinks a little
  and shrinks towards the tabs, its blur following the move as a lens racks;
  ink rises from the bottom (further from the tabs, darker); a warm light
  comes up behind the tabs, which come forward with a small overshoot.
  Stepping back slow and deep (560 ms), coming forward quick (300 ms);
  none with reduced motion.

# Round 3

- [x] The build's SteamGridDB key reached the session's environment only on
  a fresh user manager: install.sh also writes it as a file (tv only).
- [x] No home before "Choose a profile": the home shows only once a profile
  is chosen (it flashed between the boot and the picker).
- [x] The games come from one games database (playpex-games: game.json per
  game), the four first games included (shell/games/defaults.json, imported
  on install; play-game still starts the ones that need its care). Nothing
  special about them in the home: edit, look, remove like any other.
- [x] A game is everyone's or one profile's (Add a game: Who it's for); the
  Games row is the profile's; a look set by a profile is that profile's.
- [x] Loading: the Games row shows placeholders while the database is read.

# Round 4

- [x] Backdrops in depth: each backdrop gets a depth map (playpex-depth:
  Depth Anything V2 Small, int8 ONNX on the CPU, ~1 s a picture, once, in
  the background: on install, on new art, or after a picture has been shown
  1.5 s without one). The home's slow zoom becomes a camera pushing into
  the picture (near parts grow a little more than far ones, a slight drift),
  and a new backdrop arrives from the side the focus moved to. One small
  shader pass (shaders/depth.frag), on the zoom it replaces: nothing more
  is drawn than before, and nothing moves once the 20 s zoom ends. Any
  picture works (the user's own too); without a map it's shown flat, as
  before. Needs python-onnxruntime-cpu; the model is downloaded on install.
- [x] The console's own apps (Media Manager, Downloads, Files, Add a game,
  the Library) as frosted glass tiles with white line icons
  (icons/ui/sys-*.svg), white with the icon in ink when focused; the hero
  shows the icon before the name. The glass reads one small copy of the
  backdrop shared by every pane (shaders/glass.frag). A look set on one wins.
- [x] The tab switch: the pill stretches to the next tab (the edge in front
  races, the one behind follows), the new row arrives from that side a tile
  at a time, the hero after it, the backdrop gliding in. A cut with reduced
  motion.
- [x] Quick settings, above the tabs (Up from them): Volume, Sound output,
  Brightness (screens that have one: a panel, or DDC/CI), Wi-Fi, Power
  (Sleep, Restart, Turn off), on the same glass; the home comes down under
  them. quick-harness.qml tries them with made-up values.
- [x] Quick settings peek in at the top while the tabs have the focus (Up
  opens them; the hint bar says so too).
- [x] Tabs as the tab-motion sheet: the chosen tab always a white pill, its
  word in ink; no ring, no glow behind.
- [x] The console's apps as the quick settings' tiles: glass, the white icon
  top left and the name under it on the focused one (the small ones: the
  icon alone); no colour of their own anywhere (no tint, no glow, neutral
  art: tools/make-app-art.py); GlassPane is the surface of PsButton and
  PsPill too (frosting the home's backdrop inside the home, smoked glass
  elsewhere), white when focused, no ring.
- [x] Watch: no Media Manager button (it's in Apps).

# Round 3 (2026-11-29)

## The PlayStation-style keyboard ✓

- Every text field of the shell uses `ui/keyboard/PsKeyboard.qml` (see console-plan.md); the old A–Z `profiles/TextKeyboard.qml` is gone.
- Y, L3 and R3 through `Playpex.Gamepad` (shell/gamepad, SDL3); without it the on-screen keys do all of it.
