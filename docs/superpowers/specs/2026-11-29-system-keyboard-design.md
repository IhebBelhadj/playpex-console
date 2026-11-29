# The console's keyboard in every app (design)

Status: 2026-11-29. The design calls are Claude's; Iheb asked for "our keyboard on all apps, like a PlayStation" and handed over the rest.

## Intent

The PlayStation-style keyboard (`shell/homescreen/.../ui/keyboard/PsKeyboard.qml`, on `main`) only types into the console home's own fields. Chrome's search, and any other app's text field, gets no keyboard at all. On a PlayStation, every text field in every app opens the same system keyboard. The console should do the same: one keyboard, one look, one set of controller buttons, everywhere.

## Goals

- Focusing a text field in any Wayland app (Chrome first; Qt, GTK, Firefox) opens our keyboard, docked at the bottom, with the app visible above it.
- Same controls as the home: d-pad moves, A types (held: accents), B deletes / closes on empty, X deletes, Y space, LB/RB cursor, LT shift, RT done, L3 page, R3 suggestions.
- What is typed goes into the app's field as it is typed. RT sends Return (submits a search or URL) and closes. In a multi-line field RT only closes.
- The kind of field sets the layout: passwords (no suggestions, dots), URLs and e-mails (the `@ . / : .com` row), numbers (the digits page first), plain text.
- Once the keyboard is closed, the controller goes back to the app; A on the still-focused field opens it again.

## Non-goals

- Playpex TV: it has its own keyboard (`apps/tv/src/app/text-keyboard`) and no `<input>` fields, so it never asks for one. It is left as it is.
- The home's own fields keep their in-process keyboard (same component, full screen). KDE's search field in the home will get the system keyboard, which is fine.
- Games and Steam (Steam has its own keyboard), XWayland apps (they can't talk to an input method).
- Languages other than English, and other layouts.

## Anti-goals

- The d-pad stuck in the keyboard after it closes (the app unusable).
- A second keyboard stacked on top of one already showing.
- Text in the app that differs from what the keyboard shows.

## How it works

- **Wayland input method.** On Wayland only one program can type into other apps: the input method KWin launches itself (`kwinrc [Wayland] InputMethod=<desktop file>`). It talks `input-method-unstable-v1`, and KWin turns that into `text-input` for the apps. KWin only gives that program the protocol, so it can only be tried in the TV session.
- **Controller keys.** Bigscreen's input handler sends the controller as keys through a kernel uinput device, so they pass through KWin's input filters. While an input-method context is active and the input method has grabbed the keyboard, KWin sends every key to it (`InputEventFilter::passToInputMethod`, kwin 6.8.3). The keyboard uses the ones it wants and sends the rest back to the app (`context.key`), which is what Plasma Keyboard does.
- **Showing.** KWin's default (`VirtualKeyboardMode` 1, "not mouse") only shows a keyboard after touch input. The console sets `VirtualKeyboardMode=2` (any input).
- **Chrome** only uses an input method as a native Wayland app with `--enable-wayland-ime --wayland-text-input-version=3` (from `~/.config/chrome-flags.conf`, which `google-chrome-stable` reads).

## Approaches

1. **Our own small input-method program hosting `PsKeyboard.qml`, with Plasma Keyboard's Wayland layer copied in** (chosen). Plasma Keyboard (kwin 6.8 era, commit 4bbc05d) already has a tested `input-method-v1` client, the input-panel surface for a QWindow, and the keyboard grab (~900 lines in `inputmethod.cpp`, `inputplugin.cpp`, `inputpanel*`, `qwaylandinputpanel*`). We copy those files unchanged, write a small bridge, and load our own QML. Costs: those files are GPL/LGPL, so this program is GPL (see Licence). Plasma Keyboard's engine, settings, overlays, emoji and KDE dependencies (ECM, KF6, PlasmaQuick, KEmoji) are left out.
2. **Fork Plasma Keyboard and replace its QML.** Its UI is compiled in, and it is built around its own key engine (`virtualkeyboard/`), overlays and settings. We'd carry and fight all of that, and keep up with KDE's changes. Rejected.
3. **Write the Wayland layer from the protocol XML ourselves.** Avoids GPL, but it's twice the work and redoes tested private Qt Wayland integration. Rejected unless the licence matters (see Licence).

## Design

- `shell/ime/`: a Qt 6 C++ program `playpex-keyboard` (CMake, no ECM): `vendor/` (Plasma Keyboard's files, headers and SPDX kept), `src/imebridge.*` (QML-facing: context, surrounding text, purpose and hints; commit, backspace, cursor, submit, hide; keys handed to QML, which says whether it used them), `src/main.cpp`, `qml/main.qml`. A desktop file with `X-KDE-Wayland-VirtualKeyboard=true`.
- The QML stays in one place: `keyboard/` and `theme/` from the home are installed beside `qml/main.qml` (`/usr/share/playpex-console/ime/`), so the system keyboard and the home's keyboard are the same files.
- `keyboard/ImeKeyboard.qml`: `PsKeyboard` docked (no backdrop, at the bottom, no title), wired to a `bridge`. Every change to the keyboard's text is turned into edits for the app: a pure function `K.edits(before, after)` gives how many characters to erase before the cursor, what to commit, and cursor moves. When the app sends its surrounding text, the keyboard shows it.
- Field kind from `text-input-v1` purpose and hints (`keyboard/ime.js`): password purpose or hidden-text hint → `password`; url, email → `address`; digits, number, phone → `address` opening on the digits page; name → `name`; otherwise `text` when the app asks for auto-capitalisation, else `search`. RT's label: "Go" for url, "Done" otherwise.
- Shared word history with the home (same `playpex-keyboard.conf`; QSettings locks it).
- Install: `shell/install.sh` installs the program, the QML, the desktop file, sets the TV user's `kwinrc` (`InputMethod`, `VirtualKeyboardMode=2`) and Chrome's flags, through a script `shell/ime/setup-tv-keyboard` that tests can run against a temporary home.

## Licence

The repo is PolyForm Noncommercial. The copied Plasma Keyboard files are GPL-2.0-only/GPL-3.0-only and LGPL-2.1-only. `shell/ime/` is therefore its own GPL-3.0-only program, with its own `LICENSE`, and the keyboard QML it loads is licensed to it under GPL-3.0 as well. Iheb owns that QML, so he can grant this. **Iheb decides**: if a GPL program in the repo isn't acceptable, approach 3 replaces `vendor/` and nothing else changes.

## Left to the builder

Exact panel height and margins, sounds in the input method, and how the bridge logs.
