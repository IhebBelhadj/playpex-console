# Console polish and a live Watch section (design)

Status: 2026-11-29. Iheb's requests, after trying the keyboard in Chrome. The design calls are Claude's unless marked as his.

## What Iheb asked for

1. Backdrop blur behind the keyboard over apps, so the keys read over any page.
2. The Home overlay's app icons fixed.
3. A brightness setting in the Home overlay.
4. No background on the home's tabs when one is selected.
5. "Edit the game" without the Cover, Background and Logo options: they belong to the game's appearance settings ("Edit how it looks").
6. The Watch section showing each show's current state and where he left off, kept up to date by the server telling the console, or by polling.

## What exists (found 2026-11-29)

- **Keyboard over apps:** `shell/ime` (a full-screen see-through window, input only on the keyboard). KWin's blur is reachable with `KWindowEffects::enableBlurBehind(QWindow*, bool, QRegion)` (KWindowSystem 6.32, installed).
- **Overlay cards:** `homeoverlay/HomeOverlayWindow.qml:146-192`. Each card shows the window's raw `decoration`, plus a poster only when its app id is in the static `art/index.js`.
  - Games run under Wine, Proton or gamescope, so their window ids never match: they get Wine's or gamescope's icon. Custom games' `.desktop` files have no `StartupWMClass`.
  - `filterHidden: false` lists hidden windows, `playpex-keyboard` included.
  - The home already knows a window's game from its cgroup (`main.qml:184-222`, which keeps only a yes or no today). It draws apps as white line glyphs (`PsHome.qml:158-185`).
- **Brightness:** the home already drives it through Plasma's `ScreenBrightnessControl` (`HomeScreen.qml:529-563`, `quickSys`): the laptop panel's backlight and DDC/CI over HDMI. This machine's HDMI display answers DDC. The overlay's tray (`PsControlCenter.qml:429-688`) has Downloads and Sound cards, and Sound is a slider adjusted with A, then Left and Right.
- **Tabs:** `PsHome.qml:611-641`. A dark capsule sits behind the three tabs, and a white pill marks the selected one. The tab's ink text depends on that pill (`lit`).
- **Edit the game:** `games/AddGame.qml:280-300`, `rows`. Edit and Add share the same rows, Cover, Background and Logo included. "Edit how it looks" is the same file's `look` mode.
- **Watch:** the server already has an events WebSocket (`/api/v1/events`, `lib/events.js`), and the shell is connected to it (`PlaypexClient.socket`). The shell refetches the rows on `session.ended`, `rows.changed`, `plugin.changed` and `library.changed`, when the tab shows, and when the home gets focus back. It goes stale for four reasons:
  - Progress writes (`lib/services/playback.js`: `saveProgress`, `markWatched`, `markUnwatched`) publish nothing to clients, and `session.ended` races the player's last progress write.
  - The title page (`watch/TitleSheet.qml`) never refetches, and it prefers the card's stale `resume`.
  - A row of kind `next` names the finished episode as "Next" (`WatchView.qml:71-72`, `TitleSheet.qml:112-113`). The server sends the finished one; Playpex TV adds one.
  - Nothing catches up after the socket reconnects, and there's no fallback when it's down.

## Design

1. **Blur:** `ImeBridge.setBlurRegion(window, rect)` calls `KWindowEffects::enableBlurBehind` on the keyboard's rectangle, set together with the input region. The glass goes to 45% ink, because the blur now carries legibility. `setup-tv-keyboard` makes sure KWin's blur effect is on (`kwinrc [Plugins] blurEnabled=true`).
2. **Overlay icons:** the overlay finds each window's home entry, and the card shows what the home shows for it: the poster for games and pictures, the white glyph for apps.
   - Pure function `cardFor(task, entries, slug)` in `homeoverlay/cards.js`.
   - The glyph table moves out of `PsHome.qml` into `ps/glyphs.js`, shared by both.
   - `main.qml`'s cgroup reader keeps the game's slug, not only yes or no.
   - Hidden windows and `playpex-keyboard` are left out.
3. **Brightness in the overlay:** a Brightness card in the tray after Sound. It works like Sound (A, then Left and Right in steps of 0.05) and uses the home's existing backend through new `HomeScreen` properties. It isn't shown where the screen has no brightness control.
4. **Tabs:** the white pill goes. The selected tab is white at full opacity and weight 600, the others at 62% and weight 500 (as now). A 3dp white bar under the selected tab slides with the pill's old stretch animation, so the selection is still visible from the sofa. The capsule stays as the bar's ground.
5. **Edit the game:** Cover, Background and Logo leave Edit. Add keeps them, since a new game has no look yet. Edit gets a button, "Change how it looks", that opens the look mode for this game.
6. **Live Watch:**
   - The server publishes `progress.changed` to clients after every progress write (`saveProgress`, `markWatched`, `markUnwatched`), with `{profileId, mediaType, tmdbId, season, episode, positionS, durationS, ratio, finished, removed}`.
   - The shell refetches the rows on it, for the current profile. The open title page refetches its progress when the title matches, and whenever it gets focus back. Rows are refetched when the socket reconnects.
   - While the socket is down and Watch or a title page is showing, the shell polls every 30 s.
   - "Next" names the episode after the finished one, rolling over to the next season where the season's length is known.

## Non-goals

- Per-profile event filtering on the server.
- Throttling `progress.changed`: about one every 15 s while something plays is fine.
- A Brightness card in the home's own quick settings (already there).
- Moving pictures out of Add.

## Left to the builder

The bar's exact width under a tab, the brightness card's icon (`sys-brightness`, already in the icons), and the copy of the "Change how it looks" button.
