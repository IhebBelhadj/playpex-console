# Playpex Console

A living-room console on Plasma Bigscreen, **forked from Playpex**: the Playpex Media Server, Playpex TV and the dashboard (`apps/`), the protocol (`packages/`), the torrent engine (`engines/`) and the plugins (`plugins/`) come from Playpex (remote `playpex`); the console's shell is `shell/`. The plan and its status: [`docs/console-plan.md`](docs/console-plan.md). How the repo is laid out: [`CLAUDE.md`](CLAUDE.md). The shell started as `playpex-bigscreen`, now only in this repo's history (tag `bigscreen-1.0`).

The shell's paths below are inside `shell/` (`contents/` is the home's package, `shell/homescreen/org.kde.bigscreen.homescreen/contents/`).

## Playpex's look and the server (plan P0)

- `contents/ui/theme/PlaypexTheme.qml`: Playpex TV's design tokens in QML, **generated** by `tools/gen-theme.py` from `apps/tv/src/styles/_tokens.scss` (colours, dp lengths, durations, fonts, gradients). Never edited by hand: `tools/sync-playpex.sh` regenerates it from `apps/tv` and copies Playpex's avatars (`contents/avatars/`) and mark (`contents/brand/mark.svg`).
- `contents/ui/theme/ConsoleTheme.qml`: what is only the console's (Jost, the mark, avatars by id, the backdrop's motion).
- `contents/ui/playpex/PlaypexClient.qml`: the link to the Playpex Media Server on this machine (loopback, no pairing): requests as Promises, the profiles, the events WebSocket with back-off.
- `contents/ui/ps/PlaypexBackdrop.qml`: Playpex's moving backdrop (a 20 s zoom to 1.13, a 1 s fade, Playpex's grade in `contents/shaders/grade.frag`; `tools/build-shaders.sh` compiles it).
- `contents/ui/profiles/`: "Choose a profile" (plan P1), in Playpex's look: `ProfilePicker` (at start and from the Home overlay's profile control), `PinPad`, `ProfileEditor` (Add Profile), `TextKeyboard`, `ProfileAvatar`, `PxButton`. The profiles are the Playpex server's; choosing one signs it in on the console (`PUT /console/profile`), and Playpex TV, started in the TV session (`PLAYPEX_CONSOLE=1`, set by the installer), opens on it.
- Try it without Plasma: `tools/fake-server.py &` then `/usr/lib/qt6/bin/qml shell/homescreen/profiles-harness.qml -- <screenshot dir>`.
- `contents/ui/downloads/`: Downloads (plan P2), the console's torrent client on the Playpex server: `DownloadsScreen` (by state; Pause / Resume, Remove), `DownloadRow`, `DownloadToast`; the chip in the home's top bar and the card in the Home overlay come from `PlaypexClient.downloading`. `downloads/playpex-open-torrent` (installed to `/usr/local/bin`) is the default handler for magnet links and `.torrent` files for the TV user and the owner: it hands them to the server. Try it: `tools/fake-server.py &` then `/usr/lib/qt6/bin/qml shell/homescreen/downloads-harness.qml -- <screenshot dir>`. qBittorrent back for yourself: `xdg-mime default org.qbittorrent.qBittorrent.desktop x-scheme-handler/magnet application/x-bittorrent`.
- On the console Playpex TV is named **Media Manager** (the installer's launcher; its art from `tools/make-media-manager-art.py`): Watch's only app, first in Watch; other players are in Apps.
- `contents/ui/watch/`: Watch (plan P4), the home's Watch tab as a client of the server: `WatchView` (the apps for watching first, then the profile's rows of Playpex's Home), `TitleSheet` (a title's page: Resume / Play, My list, Open in Playpex, seasons and episodes), `WatchSearch`, `WatchCard`. Until the console's player, playing opens Playpex TV at the title through a `playpex:` link (`playpex://movie/603`, `playpex://episode/<show>/<season>/<episode>`; Playpex TV handles `x-scheme-handler/playpex`). Try it against the server on this machine (reads only): `/usr/lib/qt6/bin/qml shell/homescreen/watch-harness.qml -- <screenshot dir>` (cards and backdrops draw only with a GPU renderer: run it in the `kwin_wayland --virtual` session below).
- `contents/ui/settings/SettingsScreen.qml`: Settings (plan P6), from the top bar's Settings: plugins on / off and their options (from their manifests' settings), the server's download settings, profiles, and Bigscreen's own settings for display, sound, controllers and the network. Plugins and the server's settings need the admin's "Settings on Playpex Console" (dashboard, Settings, Security; the server's `security.consoleAdmin`). Try it: `tools/fake-server.py &` then `/usr/lib/qt6/bin/qml shell/homescreen/settings-harness.qml -- <screenshot dir>`.
- `contents/ui/ps/HintBar.qml`: what the controller's buttons do, bottom right on every screen of the home (each screen gives its `hints`). The controller's buttons (Bigscreen's input handler): A Enter, B Back, X the Menu key (Search on the home, My list on a title's page, Delete in Search), LB / RB the sections, Home the Home overlay.
- The boot sequence: played by the home itself (`contents/ui/boot/BootSequence.qml`, its assets in `contents/boot/`; `shell/homescreen/boot-harness.qml` tries it) once the session is up, then "Choose a profile". ksplash closes as soon as the session is ready (about two seconds), too soon to show it, so its theme only holds the ink and the glow the home picks up from. The ksplash theme: `look-and-feel/tv.playpex.bigscreen/contents/splash/Splash.qml`; the mark's shader `contents/shaders/mark.frag`, the chord `contents/boot/boot.wav` from `sounds/make-sounds.py`.
- The server runs as a system service from boot, from this repo's source (`apps/server`) with the system's Node 22 and ffmpeg (`shell/server/install-server.sh`, `playpex-media-server.service`), as the owner of the library, with their data: every session on this machine uses the same one.

## The Bigscreen dressing

Dresses Plasma Bigscreen as Playpex, for the TV user (`tv`):

- **Playpex TV** installed for every user (`/opt/playpex-tv`, its icon and launcher), first in Bigscreen's favourites
- **Colour scheme `Playpex`**, from Playpex TV's tokens (`apps/tv/src/styles/_tokens.scss`): the ink ground `#141414` and its greys, white text, focus and selection as a white card with ink text, amber `#ffc107` for progress, links and "on"
- **Fonts**: Netflix Sans for the interface, Futura Lt BT installed beside it (for this machine only: Netflix Sans isn't free to redistribute)
- **Global theme `Playpex`** (`tv.playpex.bigscreen`): the colours, breeze-dark icons, Playpex TV's wallpaper, and a splash with the Playpex mark and an amber progress line

## Install

Build as yourself, install the server, then log the TV user out of Bigscreen and install the console:

In one command (it asks for sudo once): `npm run console:install` (`tools/install-console.sh`). Or step by step:

```sh
npm install && npm run console:build    # the dashboard, Media Manager (AppImage into ~/.local/opt/playpex-tv/), its web build, playpex-player
sudo shell/server/install-server.sh     # the server as a service, from this repo
sudo shell/install.sh                   # or: sudo shell/install.sh <tv user>
```

`shell/install.sh` takes Playpex TV from `~/.local/opt/playpex-tv/Playpex-TV.AppImage` (`npm run console:build` puts it there; run both again to update). The console's Playpex TV never updates itself: its build has no update channel.

## Files

| Here | Installed to |
|---|---|
| `color-schemes/Playpex.colors` | `/usr/share/color-schemes/` |
| `look-and-feel/tv.playpex.bigscreen/` (defaults, layout, `splash/Splash.qml`) | `/usr/share/plasma/look-and-feel/` |
| `wallpaper/3840x2160.jpg` | `/usr/share/wallpapers/Playpex/` |
| `fonts/*.ttf` | `/usr/local/share/fonts/playpex/` |
| `icons/` | `/usr/share/icons/hicolor/` |
| `pin-favourite.py` | edits the TV user's `~/.config/bigscreen-favs` |

Preview the splash without logging in (from this folder):

```sh
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qml <harness that loads look-and-feel/tv.playpex.bigscreen/contents/splash/Splash.qml>
```

## Undo

In Bigscreen's settings pick the Breeze Dark colours and the Plasma Bigscreen global theme, or:

```sh
sudo rm -rf /usr/share/plasma/look-and-feel/tv.playpex.bigscreen /usr/share/color-schemes/Playpex.colors \
  /usr/share/wallpapers/Playpex /usr/local/share/fonts/playpex
```

## The console-style home screen

`homescreen/org.kde.bigscreen.homescreen/` is a copy of Bigscreen's home (`stock-6.8.3/` is KDE's original, to compare after a Plasma update), installed for the TV user in `~/.local/share/plasma/plasmoids/` (Plasma loads it before the system's). What changed: `contents/ui/HomeScreen.qml` (Plasma's models → the home) and `contents/ui/ps/` (the home itself: `PsHome`, `PsTile`, `PsButton`, `PsLibrary`, `PsSounds`) and `contents/sounds/` (`sounds/make-sounds.py`).

- one row: favourites in their order, then recent apps; the focused tile large, its name beside it; the row's last tile is the library (every app, A to Z)
- under it: the app's name, description, Open / Switch to, Close (when it runs); the background takes the app's colour
- sounds: move, row change, select, back, the end of a row (with a bump); opening the Home overlay; starting an app; going from one app to another
- Back: the library closes, the buttons go back to the row, the row goes back to its first tile, then Bigscreen's overlay

KDE's home back: `sudo rm -rf /home/tv/.local/share/plasma/plasmoids/org.kde.bigscreen.homescreen`, log in again.

The `ps/` part runs on its own (sample apps, keys pressed, screenshots): `/usr/lib/qt6/bin/qml shell/homescreen/ps-harness.qml -- <screenshot dir>`. With `QT_QPA_PLATFORM=offscreen` it needs no display, but shaders and masks (the backdrop, rounded art) don't draw there: run it in a desktop session to see them.

## Games

The owner's games (non-Steam shortcuts in their Steam, run with GE-Proton 11-12) for the TV user, without Steam: the installer copies GE-Proton to `/opt/ge-proton`, the owner's prefixes to the TV user's `~/.local/share/proton-prefixes/<game>` (saves included, separate from then on; links repointed to `/opt`), lets the TV user write in the game folders (ACLs on the NTFS drive) and adds `/usr/local/bin/play-game` (`games/play-game`: the same options as in Steam, RDR2 in gamescope on the NVIDIA GPU) with a launcher per game (`OnlyShowIn=KDE`). A prefix already there is kept (delete it to copy the owner's again).

While a game runs the controller is the game's alone: `play-game` sets the input handler's `inputSuppressed` (D-Bus `org.kde.plasma.bigscreen.inputhandler`) for as long as the game runs, so its buttons stop being system keys (B = Back, …) and only Home gets through, to open the Home overlay. The home screen (`main.qml`) asks the handler to ignore that while the shell has the focus (the overlay, or the home with no app window active), so the controller still drives those.

Call of Duty: Black Ops II (`/mnt/data/Games/Call of Duty - Black Ops 2`, the campaign only: `t6sp.exe`) isn't in the owner's Steam: `play-game black-ops-2` gives it a prefix of its own, made on its first start (`~/.local/share/proton-prefixes/black-ops-2`, reached as Steam id 202970 for protonfixes), on the NVIDIA GPU; in the installer's list its compatdata id is `-`.

Rocket League is an Epic game in the owner's Heroic, run without Heroic's window: `play-game rocket-league` uses Heroic's own `legendary` with the owner's Heroic login (shared through ACLs, so it never goes stale on either side) to update the game and sign in to Epic, then starts it through GE-Proton on the NVIDIA GPU with Easy Anti-Cheat's Proton runtime (copied to `/opt/eac-runtime`) in a fresh prefix (`~/.local/share/proton-prefixes/rocket-league`). Offline, it starts the installed version. Its log: the TV user's `~/.cache/play-game-rocket-league.log`. Add a game: a line in both lists in `install.sh`, a case in `play-game`, its art in `homescreen/…/contents/art/` and `index.js`.

Art: `contents/art/<storage id>/` `poster.jpg` (512², the tile), `backdrop.jpg` (1920 × 620, behind the home), `logo.png` (instead of the name). The games' come from Steam's store art (God of War 1593500, RDR2 1174180, Black Ops II 202970: its library hero (the poster and card cropped from it) and logo; Rocket League 252950: its logo and library hero; its poster from Epic's cover); Playpex TV's from its logo.

Test the home with a real GPU renderer (the offscreen platform is software: no shaders, so no posters or fades): `kwin_wayland --virtual --width 1920 --height 1080 --no-lockscreen --exit-with-session <script running the harness>`.

## Not done yet

- A Playpex cursor (the app's `assets/cursor/*.svg` turned into an Xcursor theme)
