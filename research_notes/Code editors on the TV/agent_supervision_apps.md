# Supervising AI coding agents away from a desk: mobile/remote supervision apps and agent orchestration UIs

Research date: 2026-11-29. Pages fetched this session are marked as primary or secondary. "Unverified" = only seen in search snippets or single third-party pages. About 26 tool calls; Amp, Factory, Devin mobile and Jules mobile coverage is thin (see Gaps).

## 1. Anthropic: Claude Code on the web, Remote Control (/rc), Claude mobile app, Agent SDK

### Takeaway
Anthropic now has two phone-reachable modes that share one UI (claude.ai/code + the **Code** tab in the Claude iOS/Android app). **Cloud sessions** run in an Anthropic VM and finish with a Changes card, a diff view with inline comments, a PR, and optional CI auto-fix. **Remote Control** mirrors a session running on your own machine: permission prompts and questions are forwarded to the phone and **held open until answered**, a diff pane shows the git changes, and push notifications come in two toggles. A `claude remote-control` *server mode* hosts up to 32 concurrent sessions, each optionally in its own **git worktree**. That is very close to the Playpex backend's model.

### Cited Findings
**Remote Control (primary: official docs)**
- RC connects claude.ai/code or the Claude iOS/Android app to a Claude Code session on your machine; code execution and the filesystem stay local, and "the web and mobile interfaces are a window into that local session". — [Claude Code docs: Remote Control](https://code.claude.com/docs/en/remote-control)
- Three ways to start it: `claude remote-control` (server mode), `claude --remote-control`/`--rc` (interactive), or `/remote-control`/`/rc` inside an existing session (carries the conversation over). It can also start from Claude Desktop and VS Code. Server mode prints a URL and shows a **QR code on spacebar** for pairing a phone. — [docs](https://code.claude.com/docs/en/remote-control)
- Server-mode flags: `--spawn same-dir|worktree|session` (worktree = each on-demand session gets its own git worktree), `--capacity <N>` (default **32** concurrent sessions), `--permission-mode <mode>` (e.g. `acceptEdits`), `--name`, `--settings`, `--chrome`. The spawn mode is saved per project, and you press `w` to toggle it. — [docs](https://code.claude.com/docs/en/remote-control)
- In the mobile app you tap **Code** to see the session list. RC sessions show **a computer icon with a green status dot when online**. On connect, the device shows running subagents/workflows, and stopping one from the phone stops it on the machine. — [docs](https://code.claude.com/docs/en/remote-control)
- **Diff pane:** "when the session's directory is in a git repository, a connected device's diff pane shows your changes", including uncommitted edits since the branch split from the default branch. — [docs](https://code.claude.com/docs/en/remote-control)
- Model and effort can be changed from the phone. Sessions can be **forked** from the browser, including from an earlier message. Photos and files can be attached from the phone. — [docs](https://code.claude.com/docs/en/remote-control)
- **Holding prompts:** "Claude Code keeps permission prompts and `AskUserQuestion` questions open until you answer them." Other forwarded dialogs expire after 5 min by default (`dialogExpiry`) and take their no-action default. — [docs](https://code.claude.com/docs/en/remote-control)
- **Push notifications:** a push arrives "when a long-running task finishes or when Claude needs a decision". There are just two toggles in `/config`: **"Push when Claude decides"** (proactive) and **"Push when actions required"** (permission prompts and questions), with "no per-event configuration". You can also ask in the prompt, e.g. "notify me when the tests finish". Pushes are **suppressed while you're typing in or focused on the terminal**, and `CLAUDE_CLIENT_PRESENCE_FILE` extends that suppression to "whenever I'm at the machine" (e.g. tied to screen lock). — [docs](https://code.claude.com/docs/en/remote-control)
- Commands from mobile are text-only versions: `/model sonnet`, `/effort high`, `/config key=value`, `/compact`, `/context`, `/usage`. Picker-based and terminal-only commands (`/plugin`, `/resume`) aren't available from the phone. — [docs](https://code.claude.com/docs/en/remote-control)
- Transport is outbound HTTPS only, with no inbound ports: the machine polls the Anthropic API, which relays. The transcript is stored on Anthropic servers while connected. — [docs](https://code.claude.com/docs/en/remote-control)
- **Trusted Devices** (opt-in): each phone/browser enrolls a credential, the sign-in must be no more than 18 hours old, and it's refreshed with Face ID/Touch ID/passkey. — [docs](https://code.claude.com/docs/en/remote-control)
- Resilience: sessions reconnect after sleep or network drops. Server mode gives up after ~10 min of network outage. Sessions can be brought back for ~4 h after the server stops (`--continue`, `--session-id`). — [docs](https://code.claude.com/docs/en/remote-control)
- Other "away" modes listed in the docs: **Dispatch** (message a task from the mobile app to Desktop; "isn't available to new users"), **Channels** (push events from Telegram/Discord/your own server), and self-hosted environments. — [docs](https://code.claude.com/docs/en/remote-control)
- Third-party claim: RC's approval flow is "broken for MCP tool calls (GitHub #69371)", and it is TLS-only rather than end-to-end encrypted. Source is the Grass vendor blog, so this is unverified. — [Grass blog](https://codeongrass.com/blog/best-app-to-control-coding-agents-from-mobile/)
- Third-party claim: you can't select Bypass permissions or Auto from the app for an RC session. Unverified (blog via search snippet). — [ultralab.tw](https://ultralab.tw/en/blog/claude-code-remote-control-mobile-2026)

**Cloud sessions / Claude Code on the web (primary)**
- Cloud sessions can be started from the browser, the mobile app's **Code** tab, the Desktop app, `claude --cloud "task"`, or scheduled/triggered runs. They keep running after the laptop closes. — [Claude Code docs: cloud](https://code.claude.com/docs/en/claude-code-on-the-web)
- The permission mode is picked from a **mode dropdown** both at creation and while the session runs. — [docs](https://code.claude.com/docs/en/claude-code-on-the-web)
- Review: after Claude pushes, a **Changes card** shows `+42 -18`. Tapping the counts opens a diff view with **inline line comments**, which are sent to Claude with your next message, and a "Compare against" branch picker. PRs are created from the web UI. — [docs](https://code.claude.com/docs/en/claude-code-on-the-web)
- If Claude asks a question and the session sits idle, you can answer later, up to environment expiry. A session waiting on an MCP approval counts as inactive and can expire. — [docs](https://code.claude.com/docs/en/claude-code-on-the-web)
- Queued messages: a message sent while Claude works is queued and can be taken back (✕) until read. — [docs](https://code.claude.com/docs/en/claude-code-on-the-web)
- **Auto-fix PRs:** Claude subscribes to the PR's GitHub events and fixes CI failures and review comments. For ambiguous ones it **asks you first**. From the mobile app you turn it on by saying "watch this PR and fix any CI failures". — [docs](https://code.claude.com/docs/en/claude-code-on-the-web)
- Moving work: `--teleport` pulls a cloud session into the terminal (one-way). `claude -p "msg" --cloud <id>` queues a follow-up. Desktop has "Continue in cloud". — [docs](https://code.claude.com/docs/en/claude-code-on-the-web)
- Desktop (Feb 20, 2026): previews running dev servers in-app (Claude reads console logs, and you can select UI elements to give feedback), a "Review code" button that leaves inline comments in the diff view, CI status tracking, auto-fix, and **auto-merge when checks pass**. — [Claude blog](https://claude.com/blog/preview-review-and-merge-with-claude-code)

### Inferences
- RC server mode with `--spawn worktree` is essentially the Playpex design (a Node backend running agents in worktrees with held approvals). Anthropic's UI choices give direct precedents: a session list with an online dot, a diff pane against the branch base, held prompts, two-level push, presence-based push suppression, and text-argument versions of picker commands for remote surfaces.
- The presence-file idea maps well to a TV: don't push to the phone while the TV session is active or in focus.

### Gaps
- No primary screenshot or description of how the mobile app renders a permission prompt (buttons, "always allow" option). Not verified this session.
- The Agent SDK's `canUseTool` callback and permission-update ("always allow") semantics were not re-fetched this session. Check the SDK docs directly.
- Whether the mobile app can merge a PR or only create one was not confirmed.

## 2. Commercial competitors: Codex, Cursor, GitHub Copilot, Jules, Devin, Replit, Amp, Factory

### Takeaway
Two archetypes have converged. **(a) Cloud-async, PR-centric** (Copilot coding agent, Cursor cloud agents, Jules, Devin, Claude cloud sessions): a session list with state filters, logs, a diff/PR at the end, follow-up "steering" messages, and artifacts (screenshots/video) as proof. **(b) Phone-as-remote-to-host** (Codex in the ChatGPT app since May 2026, Claude RC, and third-party apps): live thread, approvals, diffs, terminal output, with the host keeping credentials. The phone is treated as an "interrupt surface", not a coding surface.

### Cited Findings
**OpenAI Codex**
- On May 14, 2026, OpenAI put Codex in the ChatGPT iOS/Android app as a preview. If Codex "needs clarification or permission to continue, you can answer or approve from your phone". Files and credentials stay on the host, and updates stream in real time. — [OpenAI: Work with Codex from anywhere](https://openai.com/index/work-with-codex-from-anywhere/); [Codex docs: mobile](https://developers.openai.com/codex/app/mobile)
- Pairing: the host's Codex app enables remote access and shows a **QR code**. The phone and host need the same ChatGPT account and workspace. The docs warn against exposing app-server transports on public networks. — [Codex remote connections](https://developers.openai.com/codex/remote-connections.md) (via search summary)
- The phone shows active threads, diffs, **test results, screenshots and terminal output**, approval prompts, model switching and starting new work. A secure relay is used. Remote SSH (Codex discovers hosts from `~/.ssh/config`) is GA. — [The LGTM, 15 May 2026](https://thelgtm.dev/codex-on-mobile-is-not-about-coding-on-a-phone-it-is-about-keeping-long-running-agents-inside-the-approval-loop/) (secondary)
- The Codex app was merged into the ChatGPT desktop app on July 9, 2026. — [Wikipedia](https://en.wikipedia.org/wiki/OpenAI_Codex_(AI_agent)) (secondary, unverified against OpenAI)
- Cloud tasks from mobile: coverage is inconsistent across blogs. Unverified.

**Cursor**
- Cloud agents (formerly "background agents") can be started from the **Cursor iOS app (iPhone and iPad)**, cursor.com/agents (installable as a PWA on Android), Desktop, Slack @cursor, GitHub/Bitbucket comments, Linear, Teams, Jira, or the API. — [Cursor docs: cloud agent](https://cursor.com/docs/cloud-agent)
- Each agent has a VM. It can build, test, and control a desktop and browser, and it produces **artifacts (screenshots, videos, logs)** showing how it verified the change. You can **take over the agent's remote desktop** to test, then hand control back. It delivers "merge-ready PRs". A shared agent URL lets teammates view the conversation, changes and artifacts. — [Cursor docs](https://cursor.com/docs/cloud-agent)
- The native iOS app launched in public beta on June 29, 2026; reported features are start agents, review diffs, merge PRs. — [Startup Fortune](https://startupfortune.com/cursors-mobile-app-signals-that-coding-has-become-a-job-you-supervise-not-a-desk-you-sit-at/), [baeseokjae review](https://baeseokjae.github.io/posts/cursor-mobile-app-review-2026/) (secondary; date unverified against Cursor)
- Criticism: the mobile app has "no terminal, file browser, or tool-call approval", and it only works with Cursor. — [Grass blog](https://codeongrass.com/blog/best-app-to-control-coding-agents-from-mobile/) (vendor-biased)

**GitHub Copilot coding agent (now "cloud agent")**
- GitHub Mobile (Apr 1, 2026): a Copilot tab with a Home that summarizes agent sessions, a **session list sortable by state that updates in real time**, native session logs, create a PR from a completed session, review the PR in depth, and **stop a running session**. — [GitHub changelog](https://github.blog/changelog/2026-04-01-github-mobile-stay-in-flow-with-a-refreshed-copilot-tab-and-native-session-logs)
- Steering from mobile: send a follow-up prompt to a running session, at **one premium request per steering message**. Not available for third-party agents. The CLI can stream logs (`--log --follow`). — [GitHub docs: track sessions](https://docs.github.com/en/copilot/how-tos/use-copilot-agents/cloud-agent/track-copilot-sessions); [use cloud agent on mobile](https://docs.github.com/en/copilot/how-tos/use-copilot-agents/cloud-agent/use-cloud-agent-on-mobile) (via search summaries)
- The flow is PR-based: logs are reached from the PR timeline ("Copilot started work… View session") and show the agent's reasoning and tools. — [GitHub docs: logs](https://docs.github.com/en/copilot/using-github-copilot/coding-agent/using-the-copilot-coding-agent-logs)

**Google Jules**
- It is a plan-then-execute async agent. On Jan 26, 2026 it added a **Planning Critic** sub-agent that reviews plans "that do not require human intervention" before code runs, plus scheduled and event triggers. Humans still review and merge. — [Jules changelog](https://jules.google/docs/changelog/2026-01-26-1); [Tessl](https://tessl.io/blog/google-wants-to-make-jules-a-more-proactive-coding-colleague/) (via search)
- A critic agent that reviews code before the human sees it has existed since Aug 2025. — [Google Developers Blog](https://developers.googleblog.com/meet-jules-sharpest-critic-and-most-valuable-ally/)

**Devin (Cognition)**
- A Devin Mobile iOS beta waitlist was reported ("kick off agents, review PRs, manage sessions"). No primary Cognition source was found, so this is unverified. — [AlphaSignal](https://alphasignal.ai/news/cognition-brings-devin-mobile-to-iphone-so-developers-code-on-the-go)

**Replit**
- The redesigned mobile app (≈July 2026) lets you **swipe between chat, tasks and preview** and uses iOS **Live Activities** to follow Agent's progress. — [Replit on X](https://x.com/Replit/status/2079975095120900285) (via search summary)

**Amp, Factory**
- No evidence of mobile supervision apps was found. Amp's "threads" are shareable for reviewing the agent's reasoning, per a single comparison article. Unverified. — [rework.com roundup](https://resources.rework.com/tools/ai-agents/best-ai-coding-agents-2026)

### Inferences
- The universal end-state object is "a session/thread whose output is a branch or PR with a diff". Almost everyone uses a **state-filtered session list** as the home screen.
- Verification is shifting from "read the diff" to **artifacts**: Cursor's videos and screenshots, Codex's screenshots and test results, Replit's live preview. These suit a TV well.

### Gaps
- No primary details found on Devin, Amp or Factory mobile, or on Jules mobile.
- Codex mobile's exact approval UI (per-command vs "always") was not confirmed.

## 3. Open source and indie supervision/orchestration tools

### Takeaway
The tools fall into three UI families. **Phone companions** pair with a desktop/CLI by QR and do push plus approvals plus diffs: Happy, Nimbalyst mobile, Grass, PhoneCMD, Ciao. **Board/workspace managers** run one worktree per task, with diff review with inline comments to the agent and a built-in preview browser: Vibe Kanban (now sunsetting), Nimbalyst, Conductor. **Terminal multiplexers** use worktrees plus tmux: claude-squad, ccmanager.

### Cited Findings
- **Happy (slopus/happy):** ~24.9k stars, MIT. iOS, Android and web clients. The `happy` CLI wraps Claude Code and Codex. An encrypted relay (happy-server) syncs end-to-end encrypted sessions, and a Cloudflare push worker uses APNs/FCM. You can invite others to watch and steer. The repo now describes itself as "Orchestrate Claude, Codex and Grok" and adds a desktop app on its own runtime. — [GitHub](https://github.com/slopus/happy)
- Happy reliability: issue #1383 reports no iPhone push when Claude finished or needed approval, while manual `happy notify` worked. — [issue #1383](https://github.com/slopus/happy/issues/1383). Criticism: the laptop must stay awake, and the E2EE claim has no public audit. — [Grass blog](https://codeongrass.com/blog/best-app-to-control-coding-agents-from-mobile/) (vendor-biased)
- **CloudCLI / claudecodeui (siteboon):** ~14.8k stars, AGPL-3.0. A responsive web UI for Claude Code, Cursor CLI, Codex and OpenCode. It has a file tree with editing, a Git explorer (stage/commit/branch), an integrated shell, and multi-session history. Tools are **disabled by default and enabled selectively in settings**, with no per-action approval described. — [GitHub](https://github.com/siteboon/claudecodeui)
- **Vibe Kanban (BloopAI):** ~28.8k stars, Apache-2.0. The README says **"Vibe Kanban is sunsetting"**. It had a kanban of issues, a workspace per agent (branch + terminal + dev server), **diff review with inline comments that go straight to the agent**, a built-in preview browser with devtools/inspect/device emulation, 10+ agents, and AI-written PR descriptions plus merge. — [GitHub](https://github.com/BloopAI/vibe-kanban). Paid cloud ended after an April 10, 2026 shutdown (secondary). — [shifthands](https://shifthands.com/alternatives/vibe-kanban)
- **Nimbalyst (successor to Crystal, which was deprecated Feb 2026):** MIT. A desktop app (macOS/Windows/Linux) with a session kanban, visual editors and diff review. Its **iOS companion pairs by QR** and can "approve tool permissions, answer questions, review plans". It was free in beta, and Android status is unclear. — [GitHub](https://github.com/nimbalyst/nimbalyst); [App Store](https://apps.apple.com/us/app/nimbalyst/id6756393105); [Nimbalyst docs](https://docs.nimbalyst.com/mobile/mobile-app) (via search)
- **claude-squad:** AGPL-3.0, ~8.9k stars, worktrees + tmux TUI, with no graphical board. Last release reported as v1.0.20 (Aug 2026), so activity is unclear. — [faun.dev](https://faun.dev/toolbox/claude-squad-vs-conductor/), [amux.io](https://amux.io/guides/best-claude-code-session-managers-2026/) (secondary)
- **ccmanager:** MIT, ~1.3k stars. A CLI session manager across Claude Code, Gemini CLI, Codex, Cursor Agent, Copilot CLI, Cline, OpenCode and Kimi, with worktrees. — [GitHub](https://github.com/kbwo/ccmanager)
- **opcode:** ~22k stars, AGPL-3.0. Sources conflict on activity: one says no commits since Oct 2025 (dormant), another reports a Sep 2026 commit. — [amux.io](https://amux.io/guides/best-claude-code-session-managers-2026/) (secondary, conflicting)
- **Conductor:** closed-source and macOS-only. A parallel-worktree workspace app. Pro is reportedly $50/mo. — [faun.dev](https://faun.dev/toolbox/claude-squad-vs-conductor/) (secondary)
- **Other phone apps (vendor roundup):** Grass (cloud VM via Daytona, syntax-highlighted approval previews, per-file diff viewer, iOS, MIT app), Ciao (P2P via iroh), swe-mux (SSH + PWA raw PTY, no structured approvals), PhoneCMD (WebRTC P2P, Android, 7 agents). — [Grass blog](https://codeongrass.com/blog/best-app-to-control-coding-agents-from-mobile/) (vendor; date unclear)

### Inferences
- The recurring "kanban of agents + worktree per card + diff with comments-to-agent + embedded preview" pattern (Vibe Kanban, Nimbalyst, Conductor) is the closest analogue to a TV "agent board". Vibe Kanban sunsetting despite 28k stars suggests the board alone isn't a business. It is still a validated UX.
- Comments on the diff being sent back to the agent as the next message appears in Claude web, Vibe Kanban and Nimbalyst, which makes it a de facto standard review loop.

### Gaps
- No verified data on Nimbalyst's mobile push behaviour or on Happy's permission UI details (allow-always, batching).
- Star counts are from fetched pages (Happy, CloudCLI, Vibe Kanban) or secondary roundups (others), not re-checked via the API.

## 4. Notifications and attention management

### Takeaway
The products agree on a small set of mechanisms: **push on "needs you" vs "finished"** as separate channels, **presence-based suppression**, **inline approval buttons including "Always"**, a **fallback timeout** to the local prompt, and **autonomy set per session** (permission-mode dropdown, acceptEdits, allow rules) rather than per action. Batching of approvals is rare. Nobody documents a true "approval queue across agents", apart from session lists filtered by state.

### Cited Findings
- Claude RC: two toggles ("Push when Claude decides", "Push when actions required"), on-demand pushes via prompt, suppression while focused on the terminal, `CLAUDE_CLIENT_PRESENCE_FILE`, and iOS Focus/Android battery caveats. — [Claude docs](https://code.claude.com/docs/en/remote-control)
- claude-remote-approver: each permission prompt becomes an ntfy.sh push with **Approve / Always Approve / Deny** buttons, falling back to the terminal prompt after 120 s. — [GitHub](https://github.com/yuuichieguchi/claude-remote-approver) (via search summary)
- cc-remote-approval forwards requests to Telegram and blocks each turn up to `stop_wait_seconds` (default 180 s). Forge Remote (iOS) pushes when the agent needs permission. — via search summary of [Maude guide](https://maude.pilotdev.fr/guides/approve-coding-agent-permissions-from-phone/), [App Store: Forge Remote](https://apps.apple.com/dk/app/forge-remote/id6760141378) (unverified)
- Notify-only tools: Agent Notify (ntfy, desktop, voice alerts on finish or needs-input) and Agent Notifier (push for Claude Code, Codex and Cursor approvals and milestones). SwarmWatch is a desktop pet plus an approvals pane where guarded actions pause the runner. — [HN: Agent Notify](https://news.ycombinator.com/item?id=46794537), [HN: desktop pet](https://news.ycombinator.com/item?id=47244461) (via search)
- Live progress on the lock screen: Replit uses iOS Live Activities. — [Replit on X](https://x.com/Replit/status/2079975095120900285)
- Session-level autonomy: Claude's cloud sessions use a mode dropdown that can change mid-run, and RC server mode has `--permission-mode`. Copilot meters steering per message. — [Claude cloud docs](https://code.claude.com/docs/en/claude-code-on-the-web), [GitHub docs](https://docs.github.com/en/copilot/how-tos/use-copilot-agents/cloud-agent/use-cloud-agent-on-mobile)
- Pre-human filtering: Jules' Planning Critic reviews plans before execution, and the Claude Desktop "Review code" button produces AI comments on the diff before a human reads it. — [Jules changelog](https://jules.google/docs/changelog/2026-01-26-1), [Claude blog](https://claude.com/blog/preview-review-and-merge-with-claude-code)
- The approval prompt should show the command, working directory, target files, network intent, sandbox reason and likely side effects, because phone approvals are made with partial attention. — [The LGTM](https://thelgtm.dev/codex-on-mobile-is-not-about-coding-on-a-phone-it-is-about-keeping-long-running-agents-inside-the-approval-loop/)

### Inferences
- For a TV plus phone setup, a natural split is that the phone gets the "needs you" push and quick Approve/Always/Deny, while the TV shows the rich context (diff, preview, logs). Suppress phone pushes while someone is driving the TV.
- "Always approve" should write a scoped rule (tool + pattern + worktree), not a blanket allow. This is consistent with Claude's permission rules.

### Gaps
- No product found that batches pending approvals across many agents into one queue. This looks like an open design space (absence of evidence, not confirmed absence).

## 5. What users say works or fails

### Takeaway
Phone supervision works for **unblocking** (answering questions, approving safe commands, steering, kicking off tasks). It fails for **deep review** and for anything security-sensitive. Practical complaints are unreliable pushes, hosts that must stay awake, and lack of audit trails.

### Cited Findings
- "Mobile is an interrupt surface more than a coding surface"; its value is keeping long-running agents moving when they stop for permission. — [The LGTM](https://thelgtm.dev/codex-on-mobile-is-not-about-coding-on-a-phone-it-is-about-keeping-long-running-agents-inside-the-approval-loop/)
- Risks: approvals made with partial attention (destructive commands, dependency installs, network, credentials). Hooks are "a guardrail rather than a complete enforcement boundary" (OpenAI, quoted). HN commenters say a phone that controls the desktop agent could wipe the desktop, and that every coffee line becomes work. — [The LGTM](https://thelgtm.dev/codex-on-mobile-is-not-about-coding-on-a-phone-it-is-about-keeping-long-running-agents-inside-the-approval-loop/); [HN thread](https://news.ycombinator.com/item?id=50526152) (via search)
- Cursor mobile is mostly used to kick off and monitor agents, with detailed work finished on desktop. — [eesel](https://www.eesel.ai/blog/cursor-ios-app) (via search, secondary)
- Push unreliability (Happy #1383) and the host needing to stay awake (Happy, Ciao, swe-mux). A PhoneCMD launch user asked for an audit trail, not just approvals. — [Happy #1383](https://github.com/slopus/happy/issues/1383); [Grass blog](https://codeongrass.com/blog/best-app-to-control-coding-agents-from-mobile/)
- A dev.to author running four agents at once says the phone is "the only thing stopping them from eating my token budget". Cost oversight is a supervision job. — [dev.to (pygg)](https://dev.to/pygg/i-run-four-coding-agents-at-once-my-phone-is-the-only-thing-stopping-them-from-eating-my-token-2b97) (title only, via search)

### Inferences
- A TV is the missing middle: a big screen for diffs, previews and artifacts, without a keyboard. The phone stays the interrupt and approval device, and the gamepad navigates sessions and diffs. Showing usage and cost per agent is worth surfacing.

### Gaps
- Few first-hand HN/Reddit threads were fetched in full. The sentiment above relies on one long article plus search snippets. No TV-based agent supervision product was found.
