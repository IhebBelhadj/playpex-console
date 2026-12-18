# Playpex Code: design

Date: 2026-11-29. Status: agreed in conversation; the first implementation plan is
`docs/superpowers/plans/2026-11-29-playpex-code-foundation.md`. This document moves to the new repo
(`~/projects/playpex-code`, `docs/design.md`) in that plan's first task.

## Intent

A code editor for the TV, agent-first: AI agents (Claude Code first) write most of the code; the person
on the couch starts them, answers them, reviews and verifies what they did, and runs commands and
servers, with a gamepad and a phone. Nothing like it exists (research: `reports/Code editors on the
TV.md` in playpex-console): every TV, handheld and headset coder today brings a keyboard.

It is a product anyone can install on a Linux TV box, and it is Playpex Console's code app.

## Decisions (settled with the owner)

- **D1. A fork of Zed**, in Rust, in its own repo (`playpex-code`). Zed gives native GPU rendering
  (sharp at 4K), language servers, a terminal, git, and an agent panel that reviews an agent's edits
  hunk by hunk. Rejected: VS Code's engine (Monaco / monaco-vscode-api, Theia) — broader extensions,
  but in an agent-first editor the agent does what extensions used to; language servers are what the
  editor still needs, and Zed has them.
- **D2. A thin fork.** In order of preference: Zed's settings, theme and keymap; then new crates
  (the 10-foot panels); edits to Zed's own crates last and smallest, so weekly upstream releases can be
  merged. Every edit to an upstream file is listed in `FORK.md` with its reason.
- **D3. Its own name**: Playpex Code (binary `playpex-code`, app id `app.playpex.code`). "Zed" is
  Zed Industries' trademark; the fork keeps Zed's licenses and credits Zed.
- **D4. Agents through ACP** (Zed's Agent Client Protocol): Claude Code first, any ACP agent after.
  Agent workflows (skills, plugins, MCP servers, orchestrators) stay in the agents' own ecosystems; the
  editor imposes none.
- **D5. Generic through tiles, not an extension system**: a terminal tile runs any command (lazygit,
  btop, test watchers, dev servers, `claude`), a web tile shows any URL (a preview, docs), an agent tile
  hosts any ACP agent, an editor tile is Zed's. Tiles are configured in settings. Zed's own extensions
  (languages, themes, language servers) keep working.
- **D6. 10-foot rules** (research): code at about 32–36 px at 1080p (twice at 4K), about 80 columns
  by 20 lines; one main view, not a grid; unified diffs, one hunk at a time; focus shown by a
  full-width highlight, not scaling; safe area 48 px sides, 27 px top and bottom at 1080p; at most six
  presses to cross the screen; new agent output never moves the focus.
- **D7. The controller drives, it doesn't type.** Playpex Console turns controller buttons into key
  presses; the 10-foot mode binds them in Zed's keymap. A gamepad backend of its own (for other
  systems) comes later. Text comes from the phone or a real keyboard; an on-screen keyboard is a
  fallback.
- **D8. The phone is the keyboard, the remote and the "needs you" channel** (later plan), pairing by
  QR code.
- **D9. One approvals queue across all agents** (later plan): no product has it (research).

## Goals

- The person on the couch can, with the controller only: open a project, start an agent, follow it,
  answer its permission requests and questions, review its edits hunk by hunk, accept or reject, open a
  file and read it, run a task in a terminal, see a dev server's output.
- Readable at 2.5–3 m on a 55–65" TV.
- Installs on any Linux; first on Playpex Console (Arch, Plasma Bigscreen, Wayland).

## Non-goals

- Writing long code on the controller.
- A new extension system, a new agent engine, or an agent orchestrator of our own.
- Windows and macOS (Zed runs there; the 10-foot mode isn't tried there).

## Anti-goals

- A fork so deep that Zed's releases can no longer be merged.
- A screen that moves under you while you read (agent output stealing focus).

## Plans, in order

1. **Foundation** (this plan): the repo, the rebranded fork building and running, the 10-foot mode
   (settings, theme, keymap) as a switch, Claude Code through ACP, tried on the TV. Its findings list
   what settings can't do: that list feeds plan 2.
2. **The tile rail**: the main view and a rail of live tiles (terminals, web views, agents), from
   settings.
3. **The agents board and the approvals queue.**
4. **The phone**: pairing, keyboard, remote, notifications.
5. **Playpex Console integration**: the home's tile, the controller, notifications over games.
6. **Upstream**: merging Zed's releases (a routine and a script).
