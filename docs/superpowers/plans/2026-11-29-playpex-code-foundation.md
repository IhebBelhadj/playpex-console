# Playpex Code: foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A rebranded fork of Zed, "Playpex Code", in its own repo, that builds and runs on Linux and has a TV mode (big type, a Playpex dark theme, controller key bindings, Claude Code through ACP), switched on by an environment variable and tried on the living-room TV.

**Architecture:** Fork Zed at its latest stable tag. Keep the fork thin: TV mode is a settings profile in Zed's embedded default settings, a theme JSON and a keymap JSON, activated at startup by a new crate `playpex_tv` (two one-line hooks into Zed's `crates/zed`). Every edit to an upstream file is listed in `FORK.md`, and a script fails the build when one isn't.

**Tech Stack:** Rust 1.100.0 (Zed's `rust-toolchain.toml`), GPUI, Zed's settings/keymap/theme JSON, bash for scripts, `npx @agentclientprotocol/claude-agent-acp@0.94.0` for Claude Code.

**Spec:** `docs/superpowers/specs/2026-11-29-playpex-code-design.md` (in playpex-console; copied to the new repo as `docs/design.md` in Task 1). Facts about Zed's tree were verified on 2026-11-29 against commit 9fa23a0 (v1.32.0-dev); the fork starts from tag `v1.30.2` (stable, 2026-11-25), so re-check any path that differs.

## Global Constraints

- New repo: `~/projects/playpex-code`, forked from `https://github.com/zed-industries/zed` at tag `v1.30.2`. Remote `upstream` = Zed's repo, fetch only (`git remote set-url --push upstream DISABLED`).
- Name: **Playpex Code** (Dev / Nightly / Preview variants: "Playpex Code Dev", "Playpex Code Nightly", "Playpex Code Preview"); app ids `app.playpex.code`, `app.playpex.code.dev`, `app.playpex.code.nightly`, `app.playpex.code.preview`; installed binary `playpex-code`; config and data dirs `playpex-code`. No user-visible "Zed" in names, window titles, desktop entries or icons; the README and About credit Zed.
- Licenses unchanged: GPL-3.0-or-later as a whole (`LICENSE-GPL`), Apache-2.0 crates stay Apache-2.0 (`LICENSE-APACHE`). New crates are GPL-3.0-or-later.
- Thin fork: new code goes in new crates and new asset files; every changed upstream file is listed in `FORK.md` as `` `path` — reason ``.
- TV mode is on only when `PLAYPEX_CODE_PROFILE=TV` is set at launch.
- TV values (from the spec's D6, at 1080p logical pixels; a 4K TV runs at scale 2): `ui_font_size` 30, `buffer_font_size` 34, `agent_ui_font_size` 30, `agent_buffer_font_size` 32, `terminal.font_size` 32, text `#e5e5e5` on ground `#141414` (no pure white on pure black), accent `#ffc107`.
- Controller keys as Playpex Console sends them (its input handler): A `enter`, B `escape`, X `xf86menukb`, Select/LT `back`, RT `forward`, LB `shift-tab`, RB `tab`, D-pad arrows.
- Commits: subject line only (`feat(tv): …`, `chore(fork): …`), no body, no `Co-Authored-By` or any Claude attribution; author is the git config's identity (IhebBelhadj). The new repo's `CLAUDE.md` states these rules.
- Building Zed needs the packages `script/linux` installs (Arch: gcc clang lld musl cmake alsa-lib fontconfig glib2 libva wayland libgit2 libxcb libxkbcommon-x11 llvm openssl zstd pkgconf sqlite pipewire xdg-desktop-portal jq git), tens of GB of disk in `target/`, and 16 GB+ RAM. Use `cargo build -p zed` / `cargo test -p <crate>`, never the whole workspace.

## Review Focus

- **A real keyboard in TV mode**: Tab and Shift+Tab move between panes instead of indenting, by design (LB/RB send them). Outside TV mode the TV keymap must not be loaded at all (Task 5 test `tv_keymap_absent_without_profile`).
- **`PLAYPEX_CODE_PROFILE` set to a name that isn't a profile** (a typo, `tv` in lower case): the app starts normally with no profile and logs a warning, never panics (Task 3 test `unknown_profile_is_ignored`; names match exactly).
- **A machine that already has Zed**: Playpex Code must not read or write `~/.config/zed` or `~/.local/share/zed` (Task 2 test `paths_are_playpex_code`).
- **Merging an upstream release**: an upstream file changed but missing from `FORK.md` fails `script/fork-check` (Task 1 self-test).
- **Claude Code can't start** (no Node, no network for `npx`): the agent panel shows the error and the app keeps working (Task 7 step 3, recorded in the findings).

---

### Task 1: The repo, fork hygiene and `fork-check`

**Files:**
- Create (by cloning): `~/projects/playpex-code` at tag `v1.30.2`, branch `main`
- Create: `FORK.md`, `CLAUDE.md`, `docs/design.md` (copy of the spec), `docs/plans/2026-11-29-foundation.md` (copy of this plan), `script/fork-check`, `script/test-fork-check`
- Modify: `README.md` (top section: what Playpex Code is, "based on Zed by Zed Industries", licenses; Zed's README kept below a rule)

**Interfaces:**
- Produces: `script/fork-check [BASE]` — `BASE` defaults to `v1.30.2` (later: the last merged upstream tag, read from the first line of `FORK.md`, `Upstream: v1.30.2`). Exit 0 when every path in `git diff --name-only --diff-filter=MRD BASE..HEAD` (changed or deleted upstream files) appears in `FORK.md` as `` `path` ``; else exit 1 and print each missing path. Files added by the fork never need listing.
- Produces: `FORK.md` format: line 1 `Upstream: <tag>`, then one line per changed upstream file: `` - `path` — reason ``.

- [ ] **Step 1: Clone and set remotes**

```bash
git clone --branch v1.30.2 https://github.com/zed-industries/zed ~/projects/playpex-code
cd ~/projects/playpex-code && git switch -c main
git remote rename origin upstream && git remote set-url --push upstream DISABLED
```
Expected: `git remote -v` shows `upstream` fetch = Zed, push = `DISABLED`; `git log -1 --format=%D` contains `tag: v1.30.2`.

- [ ] **Step 2: Write `script/test-fork-check`**, a self-test that makes a throwaway clone of the repo in a temp dir at `v1.30.2` and checks: (a) no changes → exit 0; (b) `README.md` modified and committed, `FORK.md` lacking it → exit 1 and output contains `README.md`; (c) the same with `` - `README.md` — why `` added to `FORK.md` → exit 0; (d) a new file `crates/playpex_tv/x.rs` committed and not listed → exit 0.
- [ ] **Step 3:** `script/test-fork-check` → FAIL (`script/fork-check` missing).
- [ ] **Step 4: Write `script/fork-check`** (bash, `set -euo pipefail`).
- [ ] **Step 5:** `script/test-fork-check` → all four cases pass.
- [ ] **Step 6: Write `FORK.md`** (`Upstream: v1.30.2`, entry for `README.md`), `CLAUDE.md` (what this repo is, the thin-fork rule and `FORK.md`, `script/fork-check` before every commit, the commit rules from Global Constraints, build commands and their cost), the README top section, and the two docs copies. Then `script/fork-check` → exit 0.
- [ ] **Step 7: Commit**: `git add -A && git commit -m "chore(fork): Playpex Code, forked from Zed v1.30.2"`

### Task 2: Rebrand

**Files:**
- Modify: `crates/release_channel/src/lib.rs` (display names ~L208-211, app ids ~L230-233; add tests), `crates/paths/src/paths.rs` (config/data dir names; add test), `crates/zed/resources/zed.desktop.in` (name, comment, `x-scheme-handler/playpex-code`), `script/bundle-linux` (APP_IDs ~L226-240), `script/install-linux` (installs `~/.local/bin/playpex-code`), `crates/zed/resources/app-icon*.png` (Playpex Code icons: the Playpex mark from playpex-console's `shell/icons/playpex-tv.svg` on `#141414`, rendered at each existing size), `assets/settings/default.json` (`"auto_update": false`; `server_url` unchanged, listed in findings), `FORK.md`

**Interfaces:**
- Produces: `ReleaseChannel::display_name()` → `"Playpex Code"` (Stable), `"Playpex Code Preview"`, `"Playpex Code Nightly"`, `"Playpex Code Dev"`; `ReleaseChannel::app_id()` → `"app.playpex.code"`, `"app.playpex.code.preview"`, `"app.playpex.code.nightly"`, `"app.playpex.code.dev"`; `paths::config_dir()` and `paths::data_dir()` end in `playpex-code`.

- [ ] **Step 1: Write the failing tests**: in `release_channel`'s test module, `names_are_playpex_code` and `app_ids_are_playpex_code` asserting the eight values above; in `paths`, `paths_are_playpex_code` asserting `config_dir()` and `data_dir()` end with `playpex-code` and contain no `zed` component.
- [ ] **Step 2:** `cargo test -p release_channel -p paths` → the three tests FAIL.
- [ ] **Step 3:** Change the names, ids and dirs; the desktop template, `bundle-linux`, `install-linux`, icons and `auto_update`.
- [ ] **Step 4:** `cargo test -p release_channel -p paths` → PASS. `cargo build -p zed` → builds. `script/install-linux` → `~/.local/bin/playpex-code` exists; launching it opens a window titled "Playpex Code Dev" (or the channel's name), and `~/.config/playpex-code/` is created while `~/.config/zed/` is untouched (`stat` its mtime before and after).
- [ ] **Step 5:** List every changed upstream file in `FORK.md`; `script/fork-check` → exit 0.
- [ ] **Step 6: Commit**: `git commit -am "feat(fork): Playpex Code's name, app ids, folders, icons and installer"`

### Task 3: The `playpex_tv` crate and the TV profile

**Files:**
- Create: `crates/playpex_tv/Cargo.toml` (GPL-3.0-or-later; deps `gpui`, `settings`, `log`), `crates/playpex_tv/src/playpex_tv.rs`
- Modify: root `Cargo.toml` (workspace member and dependency), `crates/zed/Cargo.toml` (dependency), `crates/zed/src/main.rs` (one line after `settings_profile_selector::init(cx);` ~L783: `playpex_tv::init(cx);`), `assets/settings/default.json` (a top-level `"profiles"` entry `"TV"`), `FORK.md`

**Interfaces:**
- Produces in `playpex_tv`: `pub const PROFILE_ENV: &str = "PLAYPEX_CODE_PROFILE";`, `pub const TV_PROFILE: &str = "TV";`, `pub fn startup_profile(env_value: Option<&str>, known: &[String]) -> Option<String>` (exact, case-sensitive match; `None` for unset, empty or unknown, logging `log::warn!` for unknown), `pub fn tv_mode_active(cx: &App) -> bool` (the active `settings::ActiveSettingsProfileName` is `TV_PROFILE`), `pub fn init(cx: &mut App)` (reads `PROFILE_ENV`, lists the settings store's profile names, sets `ActiveSettingsProfileName` when `startup_profile` returns one).
- The `"TV"` profile in `default.json`: `"base": "user"`, settings: `ui_font_size` 30, `buffer_font_size` 34, `agent_ui_font_size` 30, `agent_buffer_font_size` 32, `terminal: { font_size: 32 }`, `buffer_line_height` `"comfortable"`, `"unstable.ui_density"` `"comfortable"`, `theme: { mode: "dark", dark: "Playpex Dark", light: "Playpex Dark" }`, `cursor_blink` false, `minimap: { show: "never" }`, `scrollbar: { show: "never" }`, `gutter: { runnables: false, breakpoints: false, folds: false, bookmarks: false }`, `title_bar: { show: "never" }`, `tab_bar: { show_nav_history_buttons: false, show_tab_bar_buttons: false }`, `toolbar: { quick_actions: false, selections_menu: false, code_actions: false }`, `agent: { single_file_review: true }`, `agent_servers: { "Claude Code": { type: "custom", command: "npx", args: ["--yes", "@agentclientprotocol/claude-agent-acp@0.94.0"] } }`.

- [ ] **Step 1: Write the failing tests** in `playpex_tv`: `startup_profile_matches_exactly` (`Some("TV")` with known `["TV"]` → `Some("TV")`), `unknown_profile_is_ignored` (`Some("tv")`, `Some("Nope")`, `Some("")`, `None` → `None`), and a `#[gpui::test]` `tv_profile_sets_tv_values` that initialises settings with Zed's default settings (as `test_bundled_settings_and_themes`, `crates/zed/src/zed.rs` ~L6361, does), sets the active profile to `TV`, and asserts the resolved `ui_font_size` is 30 and `buffer_font_size` is 34, and with no profile they are Zed's defaults (16 and 15).
- [ ] **Step 2:** `cargo test -p playpex_tv` → FAIL.
- [ ] **Step 3:** Write the crate, the profile, the `main.rs` hook.
- [ ] **Step 4:** `cargo test -p playpex_tv` → PASS; `cargo test -p zed test_bundled_settings_and_themes` → PASS (default.json still parses).
- [ ] **Step 5:** `FORK.md` gets root `Cargo.toml`, `crates/zed/Cargo.toml`, `crates/zed/src/main.rs`, `assets/settings/default.json`; `script/fork-check` → exit 0.
- [ ] **Step 6: Commit**: `git commit -am "feat(tv): a TV profile, chosen at launch with PLAYPEX_CODE_PROFILE"` (add the new crate first)

### Task 4: The Playpex Dark theme

**Files:**
- Create: `assets/themes/playpex/playpex.json` (schema `https://zed.dev/schema/themes/v0.2.0.json`, one theme `"Playpex Dark"`, appearance `dark`)
- Test: in `crates/playpex_tv/src/playpex_tv.rs` tests

**Interfaces:**
- Consumes: the theme name `"Playpex Dark"` used by Task 3's profile.
- Colours (from Playpex's tokens, `apps/tv/src/styles/_tokens.scss`): background and editor background `#141414`; panels, tab bar, status bar `#1d1d1d`; elevated surfaces, hovered and selected rows `#2a2a2a`; borders `#333333`; muted text and comments `#808080`; text `#e5e5e5`; accent, focus border, cursor and active line number `#ffc107`; created / success `#46d369`; modified / warning `#f5a524`; deleted / error `#e5383b`. Syntax: keyword `#ffc107`, string `#2bb673`, number and constant `#f5a524`, function `#e88aa1`, type `#b0884a`, comment `#808080` (italic), variable and punctuation `#e5e5e5`. Diff hunks in the agent review: added background `#46d369` at 15 % alpha, deleted `#e5383b` at 15 %.

- [ ] **Step 1: Write the failing test** `playpex_dark_is_bundled_and_readable` (`#[gpui::test]`, loading themes like `test_bundled_settings_and_themes`): the registry has `"Playpex Dark"`; its editor background is `#141414`, its text `#e5e5e5`, its focus border `#ffc107`; the WCAG contrast ratio of text on background is ≥ 7.0 and of muted text (`#808080`) on background ≥ 4.5.
- [ ] **Step 2:** `cargo test -p playpex_tv playpex_dark` → FAIL.
- [ ] **Step 3:** Write `playpex.json`.
- [ ] **Step 4:** `cargo test -p playpex_tv` and `cargo test -p zed test_bundled_settings_and_themes` → PASS.
- [ ] **Step 5: Commit**: `git add assets/themes/playpex crates/playpex_tv && git commit -m "feat(tv): Playpex Dark, the theme of the TV mode"`

### Task 5: The TV keymap

**Files:**
- Create: `assets/keymaps/tv.json`
- Modify: `crates/zed/src/zed.rs` (in the function that loads the default keymap, after it: `playpex_tv::load_tv_keymap(cx);`), `crates/playpex_tv/src/playpex_tv.rs`, `FORK.md`

**Interfaces:**
- Produces: `pub fn load_tv_keymap(cx: &mut App)` — when `tv_mode_active(cx)`, loads `keymaps/tv.json` from the bundled assets (as Zed loads `DEFAULT_KEYMAP_PATH`, `crates/settings/src/settings.rs` ~L165) and binds it; otherwise does nothing. Called each time Zed reloads keymaps, so a user keymap change doesn't drop it.
- `tv.json` bindings (controller → action):

| Context | Key (button) | Action |
|---|---|---|
| `Workspace` | `xf86menukb` (X) | `command_palette::Toggle` |
| `Workspace` | `forward` (RT) | `agent::ToggleFocus` |
| `Workspace` | `tab` (RB) / `shift-tab` (LB) | `workspace::ActivateNextPane` / `workspace::ActivatePreviousPane` |
| `Editor && mode == full` | `tab` / `shift-tab` | `workspace::ActivateNextPane` / `workspace::ActivatePreviousPane` |
| `Editor && editor_agent_diff` | `enter` (A) | `agent::Keep` |
| `Editor && editor_agent_diff` | `xf86menukb` (X) | `agent::Reject` |
| `AgentPanel` | `forward` (RT) | `agent::AllowOnce` |
| `AgentPanel` | `xf86menukb` (X) | `agent::OpenPermissionDropdown` |
| `AgentPanel` | `back` (Select) | `agent::OpenAgentDiff` |

`back` stays `pane::GoBack` everywhere else (Zed's default).

- [ ] **Step 1: Write the failing tests**, modelled on `test_base_keymap` (`crates/zed/src/zed.rs` ~L5962) and placed in a new file `crates/zed/src/playpex_tv_tests.rs` (`mod playpex_tv_tests;` under `#[cfg(test)]` in `zed.rs`): `tv_keymap_loads_without_errors` (every binding resolves to a registered action), `tv_keymap_binds_controller_keys` (with the TV profile active: `xf86menukb` in a workspace dispatches `command_palette::Toggle`; `tab` in a full editor dispatches `workspace::ActivateNextPane`), `tv_keymap_absent_without_profile` (no profile: `tab` in a full editor still dispatches `editor::Tab`).
- [ ] **Step 2:** `cargo test -p zed playpex_tv` → FAIL.
- [ ] **Step 3:** Write `tv.json`, `load_tv_keymap`, the hook.
- [ ] **Step 4:** `cargo test -p zed playpex_tv` → PASS; `cargo test -p zed test_base_keymap` → PASS.
- [ ] **Step 5:** `FORK.md` gets `crates/zed/src/zed.rs`; `script/fork-check` → exit 0.
- [ ] **Step 6: Commit**: `git add -A && git commit -m "feat(tv): the controller's buttons in Zed's keymap, in TV mode"`

### Task 6: Installing the TV launcher

**Files:**
- Create: `script/install-tv`, `script/test-install-tv`, `crates/zed/resources/playpex-code-tv.desktop.in`

**Interfaces:**
- Consumes: `script/install-linux` (Task 2), `PROFILE_ENV` / `TV_PROFILE` (Task 3).
- Produces: `script/install-tv [--no-build]`: builds a release (`cargo build --release -p zed`) unless `--no-build`, runs `script/install-linux`, then writes `$XDG_DATA_HOME/applications/app.playpex.code.tv.desktop` (Name "Playpex Code (TV)", `Exec=env PLAYPEX_CODE_PROFILE=TV <bin dir>/playpex-code %U`, `Categories=Development;TextEditor;`). Never touches user settings or keymaps.

- [ ] **Step 1: Write `script/test-install-tv`**: with `HOME` and `XDG_DATA_HOME` in a temp dir and a fake built binary, `script/install-tv --no-build` creates the TV desktop file whose `Exec` line is exactly `env PLAYPEX_CODE_PROFILE=TV <tmp>/.local/bin/playpex-code %U`; running it twice leaves one file; an existing `~/.config/playpex-code/settings.json` is unchanged (checksum).
- [ ] **Step 2:** `script/test-install-tv` → FAIL.
- [ ] **Step 3:** Write the template and the script.
- [ ] **Step 4:** `script/test-install-tv` → PASS.
- [ ] **Step 5: Commit**: `git add script crates/zed/resources/playpex-code-tv.desktop.in && git commit -m "feat(tv): a TV launcher"`

### Task 7: On the TV, and the findings

**Files:**
- Create: `docs/findings/2026-foundation-on-the-tv.md`

- [ ] **Step 1:** As the console's `tv` user: `script/install-tv`, then open "Playpex Code (TV)" from the console (as an app). Expected: the window fills the screen, no title bar, Playpex Dark, large type.
- [ ] **Step 2: Walk the goal with the controller only**, on a throwaway git repo: open the project; RT to the agent panel; start a Claude Code thread (`/login` on first run, from the phone or a keyboard); ask it to change a file; answer its permission request with RT (allow once) and with X (the options); review its edits with A (keep) and X (reject); move between panes with LB/RB; open the command palette with X; open a terminal from the palette and run `git status`.
- [ ] **Step 3: Failure cases**: rename `npx` out of `PATH` for one launch (`env PATH=/usr/bin/false-dir`): the agent panel shows an error and the editor keeps working. Launch with `PLAYPEX_CODE_PROFILE=tv`: normal mode, a warning in the log (`~/.local/share/playpex-code/logs` or the channel's log path).
- [ ] **Step 4: Write the findings**: what read well at sofa distance and what didn't (sizes, contrast, density, lines of code visible), each controller step that worked or needed a keyboard, what settings couldn't fix (the to-do list of plan 2: the tile rail, safe-area padding, focus visibility, on-screen keyboard), `server_url` and other Zed-service defaults still pointing at zed.dev, and build time, disk and RAM measured.
- [ ] **Step 5: Commit**: `git add docs/findings && git commit -m "docs: the foundation on the TV"`
