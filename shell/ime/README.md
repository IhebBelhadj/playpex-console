# playpex-keyboard

The console's PlayStation-style keyboard as KWin's Wayland input method: any app's text field (Chrome, Qt, GTK apps) opens it, docked at the foot of the screen, and the controller types into the app. Design: [`docs/superpowers/specs/2026-11-29-system-keyboard-design.md`](../../docs/superpowers/specs/2026-11-29-system-keyboard-design.md).

- `vendor/`: Plasma Keyboard's `input-method-v1` client (the protocol, the input-panel surface, the keyboard grab), copied unchanged from https://invent.kde.org/plasma/plasma-keyboard at commit `4bbc05d`. `vendor/logging.h` is ours (Plasma Keyboard generates it).
- `src/imebridge.*`: what the QML sees of the focused field and the edits it sends to it. `src/main.cpp`: the program. `src/qwayland-wayland.h`: points the vendored include at Qt's own generated wrapper.
- `qml/main.qml`: the window. It loads `keyboard/ImeKeyboard.qml` from the home (`shell/homescreen/.../ui/keyboard/`), installed beside it with `theme/` in `/usr/share/playpex-console/ime/`. The home's keyboard and this one are the same files.

KWin only gives `input-method-v1` to the program it starts itself (`kwinrc` `[Wayland] InputMethod=/usr/share/applications/playpex-keyboard.desktop`, set by `setup-tv-keyboard`), so it only works in the TV session. Run from a terminal it exits with 1.

Build: `tools/build-console.sh`, or `cmake -S shell/ime -B shell/ime/build && cmake --build shell/ime/build && ctest --test-dir shell/ime/build`.

**Rebuild it after every Qt update** (`npm run console:build`, then `sudo shell/install.sh`). It uses Qt's private Wayland and xkb headers, so a binary built against one Qt release can crash with the next one. KWin restarts a crashing input method only a few times, and then apps get no keyboard until the next login.

## Licence

GPL-3.0-only ([LICENSE](LICENSE)), because `vendor/` is GPL-2.0-only/GPL-3.0-only and LGPL-2.1-only (each file says which). The keyboard QML it loads (`keyboard/`, `theme/` from the home) is licensed to this program under GPL-3.0-only too, by its author. The rest of the repo keeps its own licence.
