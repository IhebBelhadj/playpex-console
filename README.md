# Playpex for Plasma Bigscreen

Dresses Plasma Bigscreen as Playpex, for the TV user (`tv`):

- **Playpex TV** installed for every user (`/opt/playpex-tv`, its icon and launcher), first in Bigscreen's favourites
- **Colour scheme `Playpex`**, from Playpex TV's tokens (`apps/tv/src/styles/_tokens.scss`): the ink ground `#141414` and its greys, white text, focus and selection as a white card with ink text, amber `#ffc107` for progress, links and "on"
- **Fonts**: Netflix Sans for the interface, Futura Lt BT installed beside it (for this machine only: Netflix Sans isn't free to redistribute)
- **Global theme `Playpex`** (`tv.playpex.bigscreen`): the colours, breeze-dark icons, Playpex TV's wallpaper, and a splash with the Playpex mark and an amber progress line

## Install

Log the TV user out of Bigscreen first, then:

```sh
sudo ./install.sh          # or: sudo ./install.sh <tv user>
```

It takes Playpex TV from `~/.local/opt/playpex-tv/Playpex-TV.AppImage` (copy a newer build there, then run it again to update).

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

The `ps/` part runs on its own (sample apps, keys pressed, screenshots): see the harness in the `homescreen/ps-harness.qml` (its screenshots go to the scratch folder named in it), `QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qml <harness>.qml`.

## Games

The owner's games (non-Steam shortcuts in their Steam, run with GE-Proton 11-12) for the TV user, without Steam: the installer copies GE-Proton to `/opt/ge-proton`, the owner's prefixes to the TV user's `~/.local/share/proton-prefixes/<game>` (saves included, separate from then on; links repointed to `/opt`), lets the TV user write in the game folders (ACLs on the NTFS drive) and adds `/usr/local/bin/play-game` (`games/play-game`: the same options as in Steam, RDR2 in gamescope on the NVIDIA GPU) with a launcher per game (`OnlyShowIn=KDE`). A prefix already there is kept (delete it to copy the owner's again).

While a game runs the controller is the game's alone: `play-game` sets the input handler's `inputSuppressed` (D-Bus `org.kde.plasma.bigscreen.inputhandler`) for as long as the game runs, so its buttons stop being system keys (B = Back, …) and only Home gets through, to open the Home overlay. The home screen (`main.qml`) asks the handler to ignore that while the shell has the focus (the overlay, or the home with no app window active), so the controller still drives those.

Rocket League is an Epic game in the owner's Heroic, run without Heroic's window: `play-game rocket-league` uses Heroic's own `legendary` with the owner's Heroic login (shared through ACLs, so it never goes stale on either side) to update the game and sign in to Epic, then starts it through GE-Proton on the NVIDIA GPU with Easy Anti-Cheat's Proton runtime (copied to `/opt/eac-runtime`) in a fresh prefix (`~/.local/share/proton-prefixes/rocket-league`). Offline, it starts the installed version. Its log: the TV user's `~/.cache/play-game-rocket-league.log`. Add a game: a line in both lists in `install.sh`, a case in `play-game`, its art in `homescreen/…/contents/art/` and `index.js`.

Art: `contents/art/<storage id>/` `poster.jpg` (512², the tile), `backdrop.jpg` (1920 × 620, behind the home), `logo.png` (instead of the name). The games' come from Steam's store art (God of War 1593500, RDR2 1174180, Rocket League 252950: its logo and library hero; its poster from Epic's cover); Playpex TV's from its logo.

Test the home with a real GPU renderer (the offscreen platform is software: no shaders, so no posters or fades): `kwin_wayland --virtual --width 1920 --height 1080 --no-lockscreen --exit-with-session <script running the harness>`.

## Not done yet

- A Playpex cursor (the app's `assets/cursor/*.svg` turned into an Xcursor theme)
