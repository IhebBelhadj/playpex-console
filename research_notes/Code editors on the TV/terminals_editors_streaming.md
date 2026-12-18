# Terminals, editors, dev-server management and desktop streaming for a TV-hosted dev environment

Scope: the building blocks for putting a code editor, terminals and running dev servers on a living-room TV driven by a Linux box (KDE Plasma Bigscreen, Qt 6/QML shell, Electron apps, Node backend running as the owner, phone as remote), plus the "stream a desktop IDE instead" alternative. Research date 2026-11-29.

Repository metadata (stars, license, archived flag, last push, latest release) was pulled live from the GitHub REST API (`gh api repos/<owner>/<repo>` and `/releases/latest`) on 2026-11-29. npm versions came from `npm view` the same day. The links in the metadata lines point at the repositories those values came from.

## 1. Web terminals and QML terminals: xterm.js, node-pty, ttyd, Wetty, GoTTY; QMLTermWidget, Konsole, Qt terminals; font scaling, 4K, on-screen and phone keyboards

### Takeaway
xterm.js (MIT, 6.0.0) with node-pty (MIT, 1.1.0) is the obvious, actively maintained terminal stack for an Electron or web UI. Its WebGL addon is now the GPU renderer, because 6.0 removed the canvas renderer. ttyd, Wetty and the sorenisanerd GoTTY fork are all ready-made "terminal over HTTP" servers, and all three are built on xterm.js. The original yudai/gotty is abandoned. On the QML side the only real component is QMLTermWidget (GPL-2.0), whose Qt 6 support lives on a `feature/qt6` branch. KDE's QMLKonsole (the Plasma Mobile terminal) is the maintained reference for a QML terminal on Plasma. Every web terminal has weak mobile and virtual-keyboard input, so phone typing needs its own input path.

### Cited findings

**xterm.js and its add-ons**
- xterm.js: about 21.4k stars, MIT, not archived, last push 2026-11-27. Latest GitHub release 6.0.0 (2025-12-22). npm `@xterm/xterm` is 6.0.0 and `@xterm/addon-webgl` is 0.19.0, both modified 2026-11-27. — [GitHub xtermjs/xterm.js](https://github.com/xtermjs/xterm.js)
- Add-ons in the repo today: attach, clipboard, fit, image, ligatures, program-status, progress, search, serialize, unicode-graphemes, unicode11, web-fonts, web-links, webgl. There is no canvas addon any more. — [xterm.js addons folder](https://github.com/xtermjs/xterm.js/tree/master/addons)
- What changed in 6.0.0:
  - Breaking: the canvas renderer and canvas addon are gone (#5105). The release notes recommend the DOM or WebGL renderer instead.
  - The WebGL renderer gained shadow-DOM support and cursor alpha blending.
  - Breaking: VS Code's scrollbar and viewport code was integrated, and the viewport now behaves "very differently".
  - Synchronized output (DEC mode 2026) and OSC 52 clipboard were added.
  - Ligatures and font variants are supported in more detail, and glyphs up to the device's maximum texture size are handled.
  - IME fixes: duplicate input from some IMEs, and doubled CapsLock input on macOS.
  - Breaking: the alt-to-ctrl+arrow hack was removed, so embedders must add their own keybindings.

  — [xterm.js 6.0.0 release notes](https://github.com/xtermjs/xterm.js/releases/tag/6.0.0)
- The WebGL addon is a WebGL2 renderer. Browsers can drop the WebGL context (out of memory, after suspend), so embedders must handle `webglcontextlost`, for example by disposing the addon and falling back to DOM rendering. — [addon-webgl README](https://github.com/xtermjs/xterm.js/blob/master/addons/addon-webgl/README.md)
- Mobile input is weak:
  - Issue #5108 (July 2024, xterm.js 5.5.0): on Android inside a WebView, keyboard input is buffered until Enter is pressed twice.
  - Issue #5377 (July 2025): touch gestures and mobile input methods are poorly supported, and virtual-keyboard integration is basic.

  I did not see a maintainer fix in the search results. — [xterm.js #5108](https://www.goodfirstissue.org/xtermjs/xterm.js/issues/5108), [xterm.js #5377](https://www.goodfirstissue.org/xtermjs/xterm.js/issues/5377)
- Alternative renderer: coder/ghostty-web is "Ghostty for the web with xterm.js API compatibility". About 3.1k stars, MIT, last push 2026-11-23, latest release v0.4.0 (2025-12-09). It added focus-on-touch to bring up the mobile keyboard, and resizes on keyboard show and hide through the `visualViewport` API. — [GitHub coder/ghostty-web](https://github.com/coder/ghostty-web), [ghostty-web PR #76](https://github.com/coder/ghostty-web/pull/76)

**node-pty**
- About 2.1k stars, last push 2026-11-27, latest release v1.1.0 (2025-12-22). The npm `license` field says MIT; the GitHub API reports NOASSERTION. — [GitHub microsoft/node-pty](https://github.com/microsoft/node-pty)

**Ready-made terminal-over-HTTP servers**
- ttyd: about 12.7k stars, MIT.
  - The repo is still pushed (last push 2026-11-24), but the latest tagged release is 1.7.7 from 2024-03-30, more than two and a half years ago.
  - It is a C server with an xterm.js front end. (That ttyd uses xterm.js is from memory, not re-verified today.)

  — [GitHub tsl0922/ttyd](https://github.com/tsl0922/ttyd)
- Wetty: about 5.5k stars, MIT, latest release v4.2.1 (2026-10-25), last push 2026-11-27. Active. — [GitHub butlerx/wetty](https://github.com/butlerx/wetty)
- GoTTY:
  - The original yudai/gotty (about 19.6k stars) has had no push since 2024-08-01. Treat it as abandoned.
  - The maintained fork sorenisanerd/gotty (about 2.6k stars, MIT) released v1.11.0 on 2026-11-05.

  — [yudai/gotty](https://github.com/yudai/gotty), [sorenisanerd/gotty](https://github.com/sorenisanerd/gotty)

**QML and Qt terminals**
- QMLTermWidget (Swordfish90):
  - GPL-2.0, about 245 stars, last push 2026-05-31.
  - The last tagged release, 0.2.0, dates from 2018-12-18.
  - Branches include `feature/qt6` and `qt5`. Qt 6 support exists only on a branch, with no release.

  — [GitHub Swordfish90/qmltermwidget](https://github.com/Swordfish90/qmltermwidget)
- Distro packages still lag: Debian's `qml-module-termwidget` (0.2+git20220109) depends on Qt 5. An OpenEmbedded meta-kde recipe builds Swordfish90/qmltermwidget with Qt 6 tooling (qt6-qmake). — [Debian qml-module-termwidget](https://packages.debian.org/forky/qml-module-termwidget), [OpenEmbedded recipe](https://layers.openembedded.org/layerindex/recipe/398903)
- cool-retro-term, the best-known user of QMLTermWidget: about 26.6k stars, latest release 2.0.0-beta2 (2026-05-31). The GitHub API reports no license. — [GitHub Swordfish90/cool-retro-term](https://github.com/Swordfish90/cool-retro-term)
- KDE QMLKonsole, "Terminal app for Plasma Mobile":
  - Last push 2026-11-27, tags v26.11.90 and v26.11.80, so it ships with KDE Gear.
  - The repo has a `lib/` folder. That this folder is a vendored QMLTermWidget is from memory and not verified.

  — [GitHub mirror KDE/qmlkonsole](https://github.com/KDE/qmlkonsole)
- lxde/qtermwidget is a C++ terminal widget for Qt 6. Using it from QML requires a wrapper. — [GitHub lxde/qtermwidget](https://github.com/lxde/qtermwidget/)

**On-screen keyboards (Android TV and Termux as evidence)**
- Android TV's on-screen keyboard (Gboard) can be docked left, right or center. — [Android developers: TV on-screen keyboard](https://developer.android.com/training/tv/get-started/onscreen-keyboard?hl=en)
- A Termux-on-Android-TV guide recommends a physical keyboard and mouse. — [Singkong on Android TV via Termux (PDF)](https://nopri.github.io/singkong-android-tv-termux.pdf)

### Inferences
- For an Electron or web console, the most likely stack is xterm.js with the WebGL addon, the fit addon and node-pty in the Node backend, which already runs as the owner. Font scaling then means setting `fontSize` and refitting.
  - At 4K with `devicePixelRatio` 2, WebGL's texture atlas holds up well, and 6.0 handles glyphs up to the maximum texture size.
  - A DOM-renderer fallback on context loss is needed, because the console suspends and resumes.
- A QML-native terminal is feasible but costly:
  - QMLTermWidget has GPL-2.0 implications and no Qt 6 release.
  - Konsole's KPart is QWidget-based (my understanding, not verified) and does not embed cleanly in a Qt Quick scene.
  - QMLKonsole shows KDE itself maintains a QML terminal, and is the best code to borrow from.
- Typing from the phone should not go through xterm's hidden textarea on the phone. The phone remote should send composed strings or keys over the console's own socket, and the backend writes them to the pty. That sidesteps the mobile IME bugs above.

### Gaps
- No benchmarks found comparing xterm.js WebGL with DOM throughput at 4K. The xterm.js site has historically claimed WebGL is much faster (not re-verified).
- Whether QMLTermWidget's `feature/qt6` branch builds against Qt 6.8+ cleanly is unverified.
- Konsole KPart in QML: no source found either way.

## 2. Browser and web IDE components: CodeMirror 6 after the 2026 repo move, Monaco, code-server, openvscode-server, Theia, Zed remote, JetBrains Gateway and Fleet

### Takeaway
CodeMirror 6 is not abandoned. In April 2026 its maintainer moved the repositories from GitHub to a self-hosted Forgejo, and npm releases continue: `@codemirror/view` 6.44.2, `@codemirror/merge` 6.13.0 and `@codemirror/lsp-client` 6.3.1 all shipped in November 2026. Monaco (MIT, 0.58.0, 2026-11-23) and code-server (MIT, v4.146.0, 2026-11-20) are very active. openvscode-server is lagging, with its last release in February 2026. Theia (EPL-2.0) is active. Zed's remote mode needs Zed's native UI, so there is no browser client. JetBrains Fleet was discontinued in December 2025.

### Cited findings

**CodeMirror 6**
- The repository move:
  - The GitHub `codemirror/dev` repo was archived on 2026-04-15. Its README says "This repository has moved to https://code.haverbeke.berlin/codemirror/dev".
  - `codemirror/merge` and `codemirror/lsp-client` on GitHub are also archived (2026-04-15).

  — [GitHub codemirror/dev](https://github.com/codemirror/dev)
- Why it moved, and what it means for users:
  - Marijn Haverbeke announced the move on 2026-04-02 and carried it out on 2026-04-15. The goal is "reducing my dependence on GitHub and big 'free as in you have no recourse' platforms".
  - Existing setups keep working: "both your local git clone and npm installs will continue to work."
  - It is a single-maintainer project, and he says "there's no reason to worry about me no longer doing that in the near future."

  — [CodeMirror forum: migration to Forgejo](https://discuss.codemirror.net/t/codemirrors-migration-to-forgejo/9706)
- Releases continue on npm:

  | Package | Version | Modified |
  |---|---|---|
  | `@codemirror/view` | 6.44.2 | 2026-11-26 |
  | `@codemirror/merge` | 6.13.0 | 2026-11-25 |
  | `@codemirror/lsp-client` | 6.3.1 | 2026-11-16 |

  The lsp-client and merge packages are MIT. — `npm view` on 2026-11-29; [codemirror.net](https://codemirror.net/)

**Monaco**
- monaco-editor: about 47k stars, MIT, latest release v0.58.0 (2026-11-23), npm modified 2026-11-29.
- `monaco-languageclient` (the LSP bridge for Monaco) is 11.0.3, modified 2026-10-15.
- `@monaco-editor/react` was last modified 2025-11-21.

— [GitHub microsoft/monaco-editor](https://github.com/microsoft/monaco-editor); npm

**VS Code in the browser: code-server and openvscode-server**
- code-server: about 80k stars, MIT, latest release v4.146.0 (2026-11-20). Minimum specs: "Linux machine with WebSockets enabled, 1 GB RAM, and 2 vCPUs". — [GitHub coder/code-server](https://github.com/coder/code-server)
- openvscode-server: about 6.2k stars, MIT. Last push 2026-09-24, but the latest release is v1.109.5 from 2026-02-20, nine months old. It is lagging upstream VS Code. — [GitHub gitpod-io/openvscode-server](https://github.com/gitpod-io/openvscode-server)

**Eclipse Theia**
- About 21.8k stars, EPL-2.0, latest release v1.77.0 (2026-11-05). Active. — [GitHub eclipse-theia/theia](https://github.com/eclipse-theia/theia)

**Zed**
- Remote development works like this:
  - The UI runs locally. The remote runs a "Zed headless server" over SSH, which handles source, language servers, tasks and terminal.
  - Zed shells out to local `ssh` with a ControlMaster connection.
  - A remote server binary must exactly match the client's Zed version.
- The docs and search results mention no browser client. — [Zed docs: remote development](https://zed.dev/docs/remote-development)
- Repo: about 96k stars, last push 2026-11-29. The GitHub API reports the license as NOASSERTION; Zed uses a mix of GPL, AGPL and Apache licenses, which is from memory and not verified. — [GitHub zed-industries/zed](https://github.com/zed-industries/zed)

**JetBrains Fleet**
- JetBrains announced the discontinuation on 2025-12-08. Distribution and updates stopped on 2025-12-22.
- Fleet's platform is reused in "JetBrains Air", an agentic tool.

— [devclass](https://www.devclass.com/ai-ml/2025/12/09/jetbrains-abandons-fleet-ide-pins-hopes-on-forthcoming-air-agentic-development-tool/1728894), [AlternativeTo](https://alternativeto.net/news/2025/12/jetbrains-will-discontinue-its-fleet-ide-on-december-22-2025-due-to-overlapping-purposes), [JetBrains Fleet blog (Jan 2026)](https://blog.jetbrains.com/fleet/2026/01/l-avenir-de-fleet)

### Inferences
- For an embeddable editor in an Electron console, the most likely pick is CodeMirror 6:
  - It is small and modular, and its keymaps are plain extensions, so custom controller and D-pad keymaps are easy.
  - Large fonts are just CSS, and the merge view and LSP client are first-party.
  - The GitHub archiving is a hosting change, not abandonment. Its bus factor (one maintainer) is the real risk.
- Monaco is the choice when VS Code familiarity matters. It is heavier, and making its keybindings controller-friendly means overriding a large default keymap.
- Running code-server as the owner and loading it in an Electron window or webview gives a complete IDE quickly.
  - Its UI density is desktop-grade, so it would need zoom (`window.zoomLevel`) and is hard to drive with a pad.
  - It is a fit for "real work with a keyboard on the couch", not for pad navigation.
- Theia is the option for building a custom IDE product. EPL-2.0 and its size make it overkill here.
- Zed and JetBrains Gateway require their native clients, so neither fits a web or Electron shell. Fleet is dead.

### Gaps
- JetBrains Gateway's 2026 status was not checked.
- The Forgejo instance (code.haverbeke.berlin) was not fetched directly. The CodeMirror license is stated from the npm packages, not verified per package.

## 3. Process and dev-server management with a UI: Procfile runners, port detection and preview, tunneling to a phone

### Takeaway
Procfile and TUI runners are terminal-only and mostly quiet:
- overmind's last release was March 2024.
- foreman's last push was July 2025.
- mprocs has been renamed "dekit", which is active (v0.10.3, October 2026).

None offers an embeddable GUI or API worth building on, so a console would more likely run processes itself from Node with node-pty. code-server's `/proxy/<port>` and `--proxy-domain` are a ready model for "preview a dev server behind auth". cloudflared and Tailscale are the active ways to reach it from a phone off the LAN. localtunnel is quiet.

### Cited findings

**Procfile and TUI runners**
- overmind: about 3.8k stars, MIT, latest release v2.5.1 (2024-03-26), last push 2025-04-04. Low activity. — [GitHub DarthSim/overmind](https://github.com/DarthSim/overmind)
- foreman: about 6.2k stars, MIT, last push 2025-07-27. Low activity. — [GitHub ddollar/foreman](https://github.com/ddollar/foreman)
- mprocs:
  - `pvolok/mprocs` now redirects to `pvolok/dekit`, described as "Process manager for dev and prod". About 2.8k stars, MIT, last push 2026-11-25, latest release tag v0.10.3 (2026-10-25).
  - Its README lists:
    - config-defined tasks
    - dependencies, crash handling and restarts
    - a terminal UI
    - "A full CLI for humans and agents"
    - built-in JavaScript for scripts

  — [GitHub pvolok/dekit](https://github.com/pvolok/dekit), [dekit.run](https://dekit.run/)

**Previewing dev servers through code-server**
- code-server "can proxy to any port using either a subdomain or a subpath … using code-server's built-in authentication".
  - Subpath: browse to `/proxy/<port>/`. The guide also covers `/absproxy/<port>` for apps that need the path prefix kept, with framework notes for React, Vue, Angular and Svelte.
  - Subdomain: `--proxy-domain <domain>` gives `8080.<domain>`. This needs wildcard DNS and TLS, and relies on the Host header.

  — [code-server guide (docs/guide.md)](https://github.com/coder/code-server/blob/main/docs/guide.md)

**Tunnels for reaching it from a phone**
- cloudflared: Apache-2.0, about 16.8k stars, last push 2026-11-24. — [GitHub cloudflare/cloudflared](https://github.com/cloudflare/cloudflared)
- tailscale: BSD-3-Clause, about 39.9k stars, last push 2026-11-29. — [GitHub tailscale/tailscale](https://github.com/tailscale/tailscale)
- localtunnel: MIT, about 22.5k stars, last push 2025-08-29. Quiet. — [GitHub localtunnel/localtunnel](https://github.com/localtunnel/localtunnel)

### Inferences
- The console's Node backend can do the whole job itself:
  - spawn processes through node-pty
  - parse "listening on" output or poll `/proc/net/tcp`/`ss` for new LISTEN sockets owned by the child's process tree (the same idea as VS Code's auto port forwarding)
  - offer a reverse-proxied preview on the LAN, which the phone can open by QR code
- A tunnel such as cloudflared or Tailscale is only needed off the LAN.
- dekit's "CLI for agents" might be scriptable from the backend. Its docs were not checked.

### Gaps
- VS Code and Codespaces port-forwarding internals (the auto-detection mechanism) were not fetched this session. The `/proc`-polling description above is from memory.
- dekit's licensing and API surface beyond the README were not checked.

## 4. Streaming the whole desktop: Moonlight/Sunshine, Steam Link, Parsec, KRdp, VNC, for showing a desktop IDE on a TV

### Takeaway
Sunshine and Moonlight are the most active option and now target text clarity:
- Moonlight-qt 6.1 (2024) added experimental YUV 4:4:4 "for improved text clarity during remote desktop usage".
- Sunshine added hardware 4:4:4 on NVIDIA Linux (CUDA paths) in September 2026.
- Sunshine's Linux Wayland, KWin and Portal capture is under heavy active work.

KRdp (KDE's RDP server) is a maintained, Plasma-native option. TigerVNC and wayvnc are active VNC options; x11vnc is near dormant. I found no first-hand reports on how legible code is when a desktop IDE is streamed to a TV.

### Cited findings

**Sunshine and Moonlight**
- Sunshine's home has changed:
  - Repo: GitHub's API now redirects LizardByte/Sunshine to SunshineStream/Sunshine, "Self-hosted game stream host for Moonlight". GPL-3.0, about 44k stars.
  - Releases: the latest tagged release is v2026.914.233613 (2026-09-15), with dated builds such as v2026.1128.53041 (2026-11-28).

  — [GitHub SunshineStream/Sunshine](https://github.com/SunshineStream/Sunshine)
- Sunshine v2026.906.222525 (2026-09-06):
  - "Hardware YUV 4:4:4 and HDR encoding on NVIDIA Linux systems" through the CUDA and CUDA-GL capture paths.
  - "Major Wayland and PipeWire improvements … compatibility with KWin".
  - Linux KMS display indices may be reordered, so connector names such as `HDMI-A-1` are recommended.

  The November 2026 builds add Portal capture fallback and support for multiple XDG Portal implementations. — [Sunshine releases](https://github.com/SunshineStream/Sunshine/releases)
- Moonlight-qt (the client):
  - v6.1.0 (2024-09-17): "Experimental YUV 4:4:4 support for improved text clarity during remote desktop usage — Sunshine only currently supports YUV 4:4:4 encoding on Windows hosts". That restriction is superseded for NVIDIA Linux by the September 2026 Sunshine release above.
  - v6.2.0 (2026-10-04): 4:4:4 support in the DXVA2 renderer.
  - GPL-3.0, about 19.9k stars.

  — [moonlight-qt releases](https://github.com/moonlight-stream/moonlight-qt/releases)
- Decoding limits for 4:4:4, from a LizardByte discussion:
  - HEVC 4:4:4 decoding goes through Vulkan Video and libplacebo.
  - SDL software decoding does not handle YUV 4:4:4 textures.
  - 4:4:4 is not coming to moonlight-android soon.

  — [LizardByte discussion #220](https://github.com/orgs/LizardByte/discussions/220)
- The same trade-off shows up in commercial remote desktops: Citrix, Amazon DCV, Jump Desktop and Splashtop offer 4:4:4 modes, note the higher bandwidth, and note that most clients lack hardware 4:4:4 decoding. — [Amazon DCV high color accuracy](https://docs.aws.amazon.com/dcv/latest/userguide/using-high-color-accuracy.html), [Jump Desktop Fluid 2.0 4:4:4](https://changelog.jumpdesktop.com/fluid-2.0-beta-2-studio-quality-remote-desktop-with-4-4-4-and-10-bit-color-1IKhva)

**KRdp**
- "A Remote Desktop Protocol server for the KDE Plasma desktop", configured in System Settings > Remote Desktop.
  - Options: user identity, autostart, port, sharing the current desktop or a single session on a virtual display, quality, TLS certificate.
  - It runs as a user systemd service, `app-org.kde.krdpserver.service`.
- Tags v6.8.1 to v6.8.3; last push 2026-11-26.

— [GitHub mirror KDE/krdp](https://github.com/KDE/krdp)

**VNC**
- TigerVNC: GPL-2.0, last push 2026-11-27. Active. — [GitHub TigerVNC/tigervnc](https://github.com/TigerVNC/tigervnc)
- wayvnc (wlroots only): ISC, last push 2026-11-24. Active. — [GitHub any1/wayvnc](https://github.com/any1/wayvnc)
- x11vnc: last push 2025-05-01. Near dormant. — [GitHub LibVNC/x11vnc](https://github.com/LibVNC/x11vnc)

**What a TV does to text, independent of streaming**
- A user found macOS text "total garbage" on a 50" Sony 4K TV. — [MacRumors thread](https://spy.macrumors.com/threads/ui-and-text-looks-absolutely-horrendous-on-my-4k-sony-bravia-what-gives.2471471)
- Another fixed blurry text on a 43" Samsung by switching to full RGB range and the TV's "Input Signal Plus" PC mode. — [HardForum thread](https://hardforum.com/threads/using-a-samsung-43-4k-tv-as-a-monitor-but-having-issues-with-displaying-text-correctly.1990417/latest)
- TV viewing distance is 8 to 12 feet, and motion smoothing softens text. — [Access Rewind](https://accessrewind.substack.com/p/solving-small-text-and-contrast-issues)

### Inferences
- In this setup the console box would be the Moonlight client, streaming a desktop IDE from a work PC. Or the console would host Sunshine, streaming its own sessions to a phone or tablet.
- For code, 4:2:0 chroma subsampling blurs colored syntax-highlighted text. 4:4:4 needs a Sunshine NVIDIA (Linux) or Windows host, plus a client that decodes 4:4:4 in hardware, which on Linux means Vulkan or libplacebo.
- Streaming shows a desktop-density IDE at couch distance, so the UI must be zoomed heavily anyway. A native big-screen editor gets legibility without encoding artifacts or latency.
- Whatever the source, the TV itself must be in PC or Game mode with full RGB and no sharpening or motion smoothing.
- KRdp is the low-effort Plasma-native way to reach the console from a laptop, the reverse direction.

### Gaps
- No HN or Reddit first-hand reports were found on code legibility over Moonlight or VNC at TV distance, so legibility claims are inference.
- Steam Link and Parsec were not researched this session. From memory and unverified: Parsec does not support Linux as a host, and Steam Link is aimed at games.
- KRdp's encoding (H.264 4:2:0 vs AVC444) was not checked.

## 5. Existing "IDE on Android TV / Google TV" apps: Acode, Termux, code-server on a TV

### Takeaway
No product targets coding on a TV. People run phone and tablet tools (Termux, Acode, code-server through Termux or UserLAnd) on Android TV boxes, and the consistent advice is to attach a physical keyboard, because on-screen keyboards break terminal input. This is a gap, not an established category.

### Cited findings
- Acode:
  - Repo: about 8k stars, MIT, latest release v1.13.5 (2026-09-13), last push 2026-11-29. Active.
  - Its terminal (AcodeX plugin) needs Termux installed. Neither describes TV support.

  — [GitHub Acode-Foundation/Acode](https://github.com/Acode-Foundation/Acode), [AcodeX plugin](https://github.com/bajrangcoder/acode-plugin-acodex)
- Termux: about 66k stars, last push 2026-11-05. On-screen keyboard problems:
  - A past release had to restore Enter on the Android TV on-screen keyboard.
  - Ctrl combined with extra-keys characters is reported not to register on virtual keyboards.

  These come from search snippets of the issue tracker and changelog, not fetched first-hand. — [GitHub termux/termux-app](https://github.com/termux/termux-app), [Termux 0.46 notes (APKMirror)](https://www.apkmirror.com/apk/fredrik-fornwall/termux/termux-0-46-release/)
- code-server officially documents running on Android through Termux or UserLAnd, not on a TV specifically. A Termux code-server guide notes that backspace on Android's on-screen keyboard misbehaves. — [code-server Android docs](https://coder.com/docs/code-server/android), [code-server Termux docs (v3.12)](https://coder.com/docs/code-server/v3.12.0/termux)
- A Termux-on-Android-TV guide sets up VNC and recommends a physical keyboard and mouse. — [Singkong on Android TV via Termux (PDF)](https://nopri.github.io/singkong-android-tv-termux.pdf)
- Recent Google TV "hacking" coverage is about using Claude Code or Codex over ADB to debloat TVs, not about coding on the TV. — [Android Authority](https://www.androidauthority.com/android-tv-vibe-hacking-remove-ads-bloatware-3725338/), [TweakTown](https://tweaktown.com/news/114177/tcl-google-tv-owner-hands-the-remote-to-claude-code-and-the-ads-dont-survive)

### Inferences
- There is no prior art for a controller-first, big-screen coding UI. A console that pairs a TV-scaled editor and terminal with the phone as keyboard (and the controller for navigation, run, stop and preview) would be novel.
- The repeated failure of on-screen keyboards suggests the phone keyboard path should be a first-class, IME-aware text channel rather than emulated keystrokes.

### Gaps
- No Reddit or HN threads were found with user reports of coding on Android TV. Searches returned only phone and tablet guides.
- Acode's behavior with D-pad navigation on Android TV is unverified.
