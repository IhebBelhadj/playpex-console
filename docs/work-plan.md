# Playpex Console: Work (code, Claude agents, the phone remote)

Status: proposed 2026-11-29. **W3 (playpex-work, the agents backend) built 2026-11-29** (`apps/work`, the server's `/api/v1/work`, `shell/server/playpex-work.service`): tried end to end with the real Agent SDK (a tool request and a question answered over the API, diff, merge; a restart while waiting, then resumed); not yet installed as a service. The rest is not built. Research done the same day (GitHub, docs); what wasn't verified is marked (U).

## 1. What we are building

From the bed, with the controller or the phone:
- **Work**, an app of the console next to Watch and Games: Claude Code agents to create, watch and answer, and an editor to read and change their code.
- **A new on-screen keyboard** in every text field, modelled on the PlayStation's: the controller's buttons do space, delete, shift, symbols, cursor, done.
- **A stronger phone remote**: Server Manager's remote, working everywhere on the console (the home, games, Work, Media Manager), with the phone's own keyboard, an extra row of code keys (Esc, Tab, Ctrl, arrows), and agents' questions on the phone.
- Switching freely: play, go to Work to check the agents, back to the game or Media Manager. **The agents keep running** whatever is in front; when one needs you, it says so over the game and on the phone.

## 2. Ready-made pieces (verified 2026-11-29)

### The editor
| Option | Verdict |
|---|---|
| **CodeMirror 6** (MIT, small, modular) | **Chosen.** Keys, commands, panels and theme are all ours: the right base for a 10-foot UI driven by the pad. Its merge view doubles as the agents' diff review. Note: its GitHub repo was archived in April 2026; development continues at code.haverbeke.berlin, and the npm packages keep coming |
| code-server (MIT, VS Code in a browser) | Kept as an escape hatch: "Open in full IDE" for what our editor doesn't do. It's a desktop UI, not a 10-foot one |
| Monaco (MIT) | Works, but heavy and built around mouse and keyboard |
| Theia (EPL-2.0) | A framework for your own IDE: too big to reshape |
| Neovim `nvim --embed` | The only good "headless engine" (UI protocol + its own LSP client), but we'd write a QML grid renderer, and modal editing fights the pad. Plan B only |
| KTextEditor/Kate, QScintilla, Helix, Zed | Can't be embedded in QML or have no embedding API |

No maintained QML code editor exists. So the editor is a web view (see D2).

### Claude Code
| Option | Verdict |
|---|---|
| **Claude Agent SDK, TypeScript** (Anthropic's commercial terms: fine for us, check before shipping it to others) | **Chosen** as the engine. `query()` streams each agent's messages; `canUseTool` holds a tool call until we answer (allow, allow always, deny with a message), and AskUserQuestion arrives the same way; sessions list, resume and fork; `interrupt()`, `setPermissionMode()` mid-session; hooks for notifications |
| Headless CLI (`claude -p --output-format stream-json`) | What the SDK wraps; the docs point hosts to the SDK |
| Claude's Remote Control (`/rc`) | Anthropic-hosted, one session, no API for our own UI |
| claude-squad, claudecodeui, opcode | AGPL, and no reusable API: ideas only |
| vibe-kanban | Sunsetting (its README says so) |
| Nimbalyst (formerly Crystal, MIT, Electron + worktrees) | Good reference for the board of agents and worktrees; no headless API |
| ccmanager (MIT) | Reference for worktree handling: create, merge, `.worktreeinclude`, its Idle / Busy / Waiting states |
| Happy (MIT, phone client with a self-hostable relay) | Reference for the phone side |

None of them exposes an API we could build on; each wraps the CLI. We wrap the SDK ourselves, borrowing their ideas (worktree per agent, a board of states, a queue of what needs you).

### Keyboard and remote
| Piece | Use |
|---|---|
| PS4/PS5 on-screen keyboard (behaviour, not art) | The model for our button map (§5) |
| Windows 11's gamepad keyboard, Steam Deck's (two sticks, two key cursors) | Ideas worth borrowing |
| **plasma-keyboard** (KDE, Qt 6, Plasma 6's input method; layouts are QML packages) | The way to a keyboard for **every** app, Media Manager and the browser included (spike S4). License and prediction (U) |
| Qt Virtual Keyboard | GPLv3; no Wayland desktop integration: only inside our own windows. Its hunspell prediction is the reference |
| hunspell (LGPL) | Corrections and suggestions; next-word prediction from a word-frequency list of our own |
| **KDE Connect's mousepad** | The proven way to inject input on Wayland: the RemoteDesktop portal + libei, with a saved restore token. Our system remote target does the same (§6) |
| Termux's extra-keys row | GPLv3-only: we rewrite the idea, we don't copy the code |

## 3. Architecture

Two accounts on this machine (checked 2026-11-29): the console's session is the **`tv`** user (`shell/install.sh`); the media server runs as **the owner** (`iheb`, `shell/server/install-server.sh`), whose home holds the repos and the Claude login. Agents work as the owner; only the input injector lives in `tv`'s session.

```
 owner (iheb), system services                    tv's session (Plasma Bigscreen)
 ┌───────────────────────────────────────┐        ┌───────────────────────────────┐
 │ playpex-work (127.0.0.1:28472)        │        │ shell (QML): Work's tile,     │
 │  Agent SDK, worktrees, files, diffs   │        │  toasts over games            │
 │        ▲ token header                 │        │ Media Manager (Electron):     │
 │ media server (28470)                  │◄───────│  its Work section (§D2)       │
 │  /api/v1/work/* → playpex-work        │  HTTP  │ playpex-remote-target: libei, │
 │  /api/v1/remote (relay)               │◄───────│  injects the phone's input    │
 └───────────────────────────────────────┘        └───────────────────────────────┘
        ▲ admin session (Wi-Fi)
 phone: Server Manager → the dashboard: /remote, /work pages
```

- **`apps/work`, the playpex-work service** (Node, a system service `User=<owner>` like the server's, listening on 127.0.0.1:28472): it owns the agents. Each agent is a `query()` in its own git worktree. It keeps the pending questions and approvals, gives files and diffs, merges. REST for state, **Server-Sent Events** for streams (plain HTTP: trivial to proxy, read by the web UIs). A separate process from the server, so restarting the server (Settings has a button) doesn't kill the agents. Every request must carry a token (`<owner config>/Playpex/work.token`, 0600): other users of the machine (`tv`) can reach loopback, so loopback alone isn't enough.
- **The media server** proxies `/api/v1/work/*` to it, adding the token, behind the rule of D8. The protocol gets a `work` section. Nobody but the server talks to playpex-work.
- **The Work UI on the TV** lives in Media Manager (`apps/tv`): its navigation and movement systems, on-screen keyboard, sounds and look already do 10-foot; it gets a Work section with CodeMirror. The console's Work tile opens Media Manager there (`playpex://work`, like the `playpex://` links Watch uses). See D2.
- **Work on the phone** is dashboard pages (`apps/dashboard`: `/work`, `/work/:agentId`), since Server Manager shows the server's dashboard.
- **playpex-remote-target** (a user service of `tv`): the console's target for `/api/v1/remote`. It injects the phone's keys, pointer and text into the whole session through the RemoteDesktop portal and libei, as KDE Connect does. The remote then works in every app, games included.

## 4. Decisions (recommended; flag any you disagree with)

- **D1. Agents on the Agent SDK in our own service**, not on any of the open-source dashboards: none has a reusable API, the strongest ones are AGPL, and the SDK gives us permission requests and questions natively, which is the core of supervising from a couch.
- **D2. The Work UI on the TV is a section of Media Manager** (`apps/tv`), not a new web app: the editor has to be web (§2), and Media Manager already has the 10-foot navigation, focus movement, keyboard, sounds and Playpex's look; one Electron process instead of two. Spike S2 checks CodeMirror there at 4K. The phone gets its own pages in the dashboard (a phone screen and a TV screen want different layouts anyway); both are clients of the same `/api/v1/work` API.
- **D3. One keyboard design, two builds**: a QML one for the shell, a web one for Work and Media Manager (Media Manager's current `text-keyboard` is replaced). If spike S4 works, a third, system-wide build on plasma-keyboard, for any app.
- **D4. Typing is mostly the phone's.** The pad keyboard is there and good, but code is typed on the phone (or a real keyboard), and mostly by Claude. The editor on the pad is built for **reading, moving, selecting and reviewing**, not for long typing.
- **D5. Every agent works in its own git worktree** (where: D9), so several agents can work on one project at once; finishing an agent means: review the diff, then merge, open a PR, or discard.
- **D6. Approvals never time out by themselves**: an agent waiting on you just waits, with a toast over whatever is on screen and a notification on the phone.
- **D8. Who may use Work** (my call, to confirm): the server's admin (the phone and the dashboard, signed in), and on the TV only while the console's profile is the one set as the owner's (server setting `work.consoleProfileId`; that profile should have a PIN). The console's general admin pass (`security.consoleAdmin`) alone is not enough: anyone on the couch can use Settings, but agents run commands as the owner.
- **D9. Worktrees live outside the projects**: `~/.local/share/playpex-work/worktrees/<projectId>/<agentId>`, on the branch `work/<agentId>`, so no project needs a `.gitignore` change.
- **D7. Bring Server Manager into this repo** (`apps/manager`, from Playpex's `apps/manager`, like the other forked parts). Nothing in `~/projects/Playpex` is changed.

## 5. The keyboard (PlayStation-style)

Layout: a QWERTY grid with a function column and a row of suggestions above it (not A–Z in rows of nine). Pages: letters, numbers and symbols (two pages), accents; per field kind, helper keys (`@`, `.com`, `/`, `:` for addresses; `{} () [] ; =` and so on for code).

| Button | Does |
|---|---|
| D-pad / left stick | move over the keys |
| Cross (A) | type the key |
| Circle (B) | delete, or close when the text is empty |
| Square (X) | delete (backspace) |
| Triangle (Y) | space |
| L1 / R1 | move the text cursor left / right (held: by word) |
| L2 | shift; twice: caps lock |
| R2 | Done (submit) |
| L3 | numbers and symbols page |
| R3 | into the suggestions row |
| Options / Menu | extras: paste, select all, clear, the phone's keyboard |
| right stick | a second key cursor (Steam Deck's idea: both thumbs type) |
| Cross held on a letter | its accented variants |

The text field shows a real cursor and selection. A real keyboard always types straight in. When the phone's remote is connected, the field also opens on the phone (the protocol's `field` messages), and whichever types last wins.

Where it's used: every text field of the shell (search, Wi-Fi password, profile names, plugin options, Add a game…), Media Manager, the Work UI, and later every app (S4).

## 6. The phone remote

The app is Server Manager (D7), its remote page made robust:
- **Everywhere on the console**: the remote's target is the session (playpex-remote-target), not one app. The shell's own keyboards say when a field opens (`field`), so the phone's keyboard comes up by itself.
- **Typing that doesn't drop letters**: a native Capacitor plugin with its own `InputConnection` instead of a hidden `<input>` (Gboard's composing text and backspace on an empty field are the known traps). Two modes: text (suggestions on, whole words sent) and keys (raw keys, for the editor and terminals).
- **A row of code keys** above the phone's keyboard: Esc, Tab, Ctrl, Alt, the arrows, Home/End, and a few symbols; rewritten, not copied from Termux.
- **The touchpad, D-pad, media keys and volume buttons** as now.
- **Work on the phone**: the board of agents, an agent's conversation, its pending question or approval (Allow / Allow always / Deny with a reason), a new agent (project, prompt), notifications when an agent needs you or finishes.

## 7. Work, on the TV

- **Agents** (the board): each agent's card shows its project, its task, its state (working, needs you, done, failed), what it's doing now, its cost and time. **New agent**: a project (from a list of folders), a prompt (keyboard or phone), the model, the permission mode.
- **An agent**: its conversation as it streams (messages, tool calls folded), the question or approval at the bottom, big and answerable with the pad; Interrupt, Continue with a new message; its changes.
- **Review**: the diff of the agent's worktree, file by file, in CodeMirror's merge view; Accept / Reject a file, Merge, PR, Discard.
- **Editor**: a project's files (a tree on the left), tabs, find, go to line and symbol, the agents' changes marked in the gutter, "Ask Claude about this" on a selection (a new agent, or a message to one). Pad: the D-pad moves the cursor (L1/R1 by word, L2/R2 by page), Cross starts a selection, Triangle opens a command wheel, Options the command list; typing through the keyboard or the phone.
- **Switching**: Work is a window that stays open, like a game's. The Home button and the Home overlay switch between it, the game and Media Manager. The agents run in playpex-work whether Work is open or not.
- **Over everything**: a toast when an agent needs you or finishes, also over a running game (the shell can't show toasts over games yet: a layer-shell window, as the Home overlay is). A count on Work's tile on the home.

## 8. Spikes (first, before building)

- **S1. Done 2026-11-29: it works with the owner's Claude login, no API key.** `@anthropic-ai/claude-agent-sdk` 0.3.332, run through `systemd-run --user` with `ANTHROPIC_API_KEY` unset, authenticated with the owner's Claude Code login. Messages: `system`/`init` carries `session_id`; the end is `type: 'result'`, `subtype: 'success'` or `error_*`, `total_cost_usd`. `canUseTool(toolName, input, opts)` (`opts`: `signal`, `suggestions`, `toolUseID`, `requestId`…) is asked only for what the owner's permission rules don't settle (a plain `ls` passed without asking). `AskUserQuestion`'s input is `{questions: [{question, header, options: [{label, description}], multiSelect}]}`, answered by allowing with `updatedInput: {...input, answers: {[question]: label}}`. Resume: `options.resume = sessionId`. With no `settingSources`, the SDK loads the owner's settings like the CLI (their tools and permission rules). The question was: Does the SDK use Claude Code's login on this machine, or does it need an API key (`ANTHROPIC_API_KEY`)? Check what Anthropic's terms allow for your own use. This decides cost and setup. (U)
- **S2. CodeMirror 6 in Media Manager** at 4K with big fonts: start-up, memory next to a running game, the pad's input through Media Manager's navigation system.
- **S3. Injection on Wayland from a user service**: the RemoteDesktop portal + libei, one consent then the restore token, keys, text (including non-ASCII) and pointer into KWin; it must work with a game in front.
- **S4. plasma-keyboard with our layout**, driven by the pad: can it hold the pad's input while it's open, and does every app (Electron, Qt, Firefox) open it on a text field? If yes, D3 becomes one keyboard for everything.

## 9. Phases

**W0. Spikes** S1 to S4.

**W1. The keyboard**: the QML keyboard (§5) replaces `profiles/TextKeyboard.qml` in every field of the shell; suggestions from a word list; tried in the harnesses.

**W2. The remote everywhere**: `apps/manager` into the repo; playpex-remote-target; the shell's fields send `field`; the native typing plugin and the code-keys row.

**W3. playpex-work**: projects, agents (SDK, worktrees), questions and approvals, files, diffs, merge; the server's proxy and the protocol's `work` section; tests. Its implementation plan: `docs/superpowers/plans/2026-11-29-work-agents-backend.md`.

**W4. Work on the TV**: the board, an agent's page, approvals, review (merge view); the toasts over games.

**W5. The editor**: files, tabs, find, the pad's editing, "Ask Claude about this", code-server as "Open in full IDE".

**W6. Work on the phone**: the board, approvals, new agent, notifications.

**W7. Later**: the web build of the keyboard in Media Manager; the system-wide keyboard (if S4 works); LSP in the editor (go to definition, errors); a terminal view; voice prompts from the phone.

## 10. Risks and open questions

- Claude login and cost (S1).
- The TypeScript SDK's license is Anthropic's commercial terms: fine for this console, to be read again before giving the console to anyone.
- Agents with tools on the machine you sleep next to: the default permission mode asks for anything that writes outside the worktree or runs commands; "allow always" lists are per project and shown in Work.
- Injection is powerful: the remote target obeys only the server's admin controller, shows on screen while connected (as the protocol already asks), and can be turned off in Settings.
- Two web stacks on the TV (Media Manager, Work): memory, if both stay open with a game.
