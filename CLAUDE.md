# Playpex Console

A living-room console on Linux (Arch, Plasma Bigscreen, Wayland), **forked from Playpex**: it keeps what it needs of Playpex (the media server, Playpex TV, the dashboard, the protocol, the torrent engine, the plugins) and builds the console around them. The plan and its status: [`docs/console-plan.md`](docs/console-plan.md). Read its status line before working on any part.

## Layout

| Folder | What |
|---|---|
| `shell/` | The console itself on Plasma Bigscreen: the home (`shell/homescreen/org.kde.bigscreen.homescreen/`, QML: `ui/ps/` the home and the Home overlay, `ui/profiles/` "Choose a profile", `ui/playpex/PlaypexClient.qml` the link to the server, `ui/theme/` the look, `ui/notify/` the notifications at the top right and their feeds), the boot sequence and global theme (`shell/look-and-feel/`), the games (`shell/games/play-game`), sounds, the installer (`shell/install.sh`) |
| `shell/themes/` | Console themes: `playpex-themes` (lists, checks, installs, packs, removes themes), the template (`template/`). The built-in themes (Eclipse, Classic) are in the home's `contents/themes/`; `ui/theme/Themes.qml` is the chosen one. Guide for theme makers: [`docs/themes.md`](docs/themes.md) |
| `apps/server` | The Playpex Media Server, forked: profiles, catalog, rows, search, downloads, plugins, and the console's routes (`lib/routes/console.js`). Its guide: [`apps/server/CLAUDE.md`](apps/server/CLAUDE.md) |
| `apps/tv` | Playpex TV, forked (Angular in Electron): opened from the console, in console mode (`src/app/console-mode.ts`). Its guide: [`apps/tv/src/app/CLAUDE.md`](apps/tv/src/app/CLAUDE.md). Its design tokens (`src/styles/_tokens.scss`) are the source of the console's look |
| `apps/dashboard` | The server's admin web UI (first run, plugin setup) |
| `packages/protocol` | The API contract (`openapi.yaml`; generated types: `npm run generate -w packages/protocol`) |
| `engines/torrentd` | The Go torrent engine |
| `plugins/` | Playpex's reference plugins |
| `tools/` | The console's tools: `sync-playpex.sh` (theme, avatars, icons from `apps/tv` into the shell), `gen-theme.py`, `build-shaders.sh`, `fake-server.py`, `make-theme.sh` (checks, compiles and packs a console theme) |
| `docs/` | `console-plan.md`; Playpex's API guide (`docs/api/`), plugin guide (`docs/plugins/`) and plans; Playpex's former root guide, the architecture of the server and Playpex TV: [`docs/playpex-guide.md`](docs/playpex-guide.md) |

Left out of the fork: Playpex Mobile, Server Manager, the website, the desktop tray server (the console runs the server as a system service).

## Rules

- **Never modify `~/projects/Playpex`** (the original). This repo fetches from it (remote `playpex`, pushing disabled) to take Playpex's new work when wanted.
- Everything Playpex in the console follows Playpex's look: `ui/theme/PlaypexTheme.qml` is generated from `apps/tv/src/styles/_tokens.scss` (`tools/sync-playpex.sh`), never edited by hand.
- **Commits: a subject line only, no description**: `git commit -m "feat(console): …"`, never a body.
- **No `Co-Authored-By` trailer, no Claude attribution of any kind.** Commits are Iheb Belhadj's only (`IhebBelhadj <iheb.belhadj.dev@gmail.com>`, the git config's identity); never set or override the author.

## Commands

```sh
npm install                          # the workspaces (apps/*, packages/*)
npm run server                       # the media server from source (port 28470)
npm run test:server                  # the server's tests (contract test included)
npm run theme                        # Playpex TV's look into the shell
npm run shaders                      # the shell's shaders (.qsb)
tools/fake-server.py &               # a stand-in server for the shell's harnesses (port 28479)
/usr/lib/qt6/bin/qml shell/homescreen/ps-harness.qml -- <shots dir>         # the home, without Plasma
/usr/lib/qt6/bin/qml shell/homescreen/profiles-harness.qml -- <shots dir>   # "Choose a profile"
/usr/lib/qt6/bin/qml shell/homescreen/downloads-harness.qml -- <shots dir>  # Downloads
/usr/lib/qt6/bin/qml shell/homescreen/watch-harness.qml -- <shots dir>      # Watch, against the real server (reads only)
/usr/lib/qt6/bin/qml shell/homescreen/notify-harness.qml -- <shots dir>     # the notifications: one of each
npm run console:build                # the dashboard + Playpex TV's AppImage (into ~/.local/opt/playpex-tv/)
sudo shell/server/install-server.sh  # the server as a system service, from this repo's source
sudo shell/install.sh                # onto the TV user (log it out first)
```
