# Coding on the TV, with a gamepad, in VR, by voice, or from a phone: what exists

Scope note: about 20 searches and fetches (2026-11-29). Many findings come from forums, blogs and app pages rather than reviews. Anything not checked against a real page is marked UNVERIFIED.

## 1. Code editors or IDEs designed for TVs, gamepad-first editors, "couch coding"

### Takeaway
I found **no code editor or IDE designed for a TV platform** (Android/Google TV, tvOS, Tizen, webOS, Fire TV, Plasma Bigscreen), and no maintained gamepad-first code editor. The closest material is TV platform UI guidelines, phone and tablet editors, and scattered "big TV as a monitor" anecdotes. A 10-foot, controller-driven code reviewer appears to be an empty niche.

### Cited Findings
- A search for Android TV code editors only returned phone and tablet editors. For example, Acode is an open-source code editor and web IDE for Android phones and tablets and iOS. — [Acode GitHub](https://github.com/Acode-Foundation/Acode), [F-Droid](https://f-droid.org/en/packages/com.foxdebug.acode/)
- Android TV's baseline input contract is the D-pad remote: apps must be operable with only up, down, left, right, select, Back and Home. — [Android Developers: Manage TV controllers](https://developer.android.com/training/tv/get-started/controllers)
- A loosely related project is "couch-tv", an open-source home screen for Google TV, Android TV and Fire TV. It is configured by opening the repo in Claude Code: the agent asks questions, reads the plan back, and changes nothing until the user says yes. It is not an editor, but it shows the "agent does the work, human approves from the couch" pattern. — [Seagey/couch-tv](https://github.com/Seagey/couch-tv), [ansub/tv-detox](https://github.com/ansub/tv-detox)
- In a Hacker News thread (2020), a developer replaced multiple monitors with a single 43" UHD TV. They gained screen space and simplicity, but "the pixels were a bit too visible at the distance I was sitting", and the edges of the flat panel were uncomfortable. — [HN item 22458041](https://news.ycombinator.com/item?id=22458041)
- **Plasma Bigscreen status:** the project was dropped with Plasma 6 in 2024 and revived in 2025 by Devin Lin (espidev). He reworked the UI and Settings (sidebar layout, a TV component library). In 2025, HDMI-CEC remote support and **a virtual keyboard were still in progress**. The release target moved from Plasma 6.5 to Plasma 6.7 (per Wikipedia, March 2026), and Phoronix reported strong interest at the 6.7 beta. — [Devin Lin, Planet KDE, 2025-07-10](https://planet.kde.org/devin-lin-espidev-2025-07-10-diving-into-plasma-bigscreen/), [OMG! Ubuntu, 2025-07](https://www.omgubuntu.co.uk/2025/07/plasma-bigscreen-revival-kde-tv), [Wikipedia](https://en.wikipedia.org/wiki/Plasma_Bigscreen), [Phoronix](https://phoronix.com/news/plasma-6.7-beta-big-screen)
- **10-foot text size guidance varies by platform:**
  - Google treats about 3 m (10 ft) as typical viewing distance. Wikipedia notes the real distance exceeds 10 ft in half of households. — [Android: Design for TV](https://developer.android.com/design/ui/tv/guides/foundations/design-for-tv?authuser=1), [Wikipedia: 10-foot UI](https://en.wikipedia.org/wiki/10-foot_user_interface)
  - Microsoft's Xbox/TV guidance sets a 15 epx minimum for main reading text and 12 epx for supplemental text. — [Microsoft: Designing for Xbox and TV](https://learn.microsoft.com/pl-pl/windows/apps/design/devices/designing-for-tv)
  - Figures from secondary sources (UNVERIFIED against official docs): tvOS body text at least 29 pt and titles at least 48 pt (a community skill file); Fire TV text at least 28 px at 1080p (blog); "never smaller than 24 pt" (a designer's rule of thumb). — [tvOS skill file](https://raw.githubusercontent.com/ehmo/platform-design-skills/HEAD/skills/tvos/SKILL.md), [Fire TV UX guidelines](https://developer.amazon.com/docs/fire-tv/design-and-user-experience-guidelines.html), [Toptal](https://www.toptal.com/designers/ui/tv-ui-design)

### Inferences
- A TV-first code view would be new. The nearest precedents are 10-foot media UIs (focus-ring navigation, large type) and agent-approval flows like couch-tv's plan, confirm, apply loop.
- At 29 pt or more on a 1080p screen, a TV shows roughly 25 to 35 lines of code. That favours a reviewer that shows hunks or diffs and summaries over a full-file editor. (This is my estimate, not a sourced figure.)
- Plasma Bigscreen itself lacked a finished virtual keyboard as of 2025, so the console has to bring its own text entry.

### Gaps
- I found no Reddit, r/neovim or r/emacs threads about "couch coding" or "lean-back coding". The search tool returned no Reddit results.
- I could not reach official Apple HIG or Google figures for minimum TV point sizes.
- I did not search Tizen, webOS or Fire TV app stores directly for editors. Absence there is inferred from general searches.

## 2. Coding on Steam Deck, ROG Ally and other handhelds

### Takeaway
People do code on the Deck, but almost always in Desktop Mode, as a small Linux PC. The typical setup is the trackpad as mouse, triggers as clicks, Steam+X for the on-screen keyboard, back grips for app switching, and often voice dictation or a physical keyboard. Reports agree the on-screen keyboard is the bottleneck. Nobody reported a good controller-only editing workflow.

### Cited Findings
- A Japanese guide on coding on the Deck (VS Code from Discover):
  - The right trackpad works as the mouse, the triggers as clicks, and Steam+X opens the on-screen keyboard.
  - Back grips L4/R4/L5/R5 (unassigned by default) are mapped to app switching.
  - Voice input comes from Decky Dictation or "Steam Deck Assistant", and AI tools do much of the typing.
  - If the VS Code terminal misbehaves, switch the default profile to bash.
  
  — [note.com/aiwaribiki](https://note.com/aiwaribiki/n/nbcc985b84fa5?hl=en)
- On-screen keyboard behaviour:
  - Valve's FAQ says Steam+X opens it in Desktop Mode, that Valve is "still working on improving this", and that a physical keyboard and mouse may sometimes be needed. — [Steam Support: Desktop FAQ](https://help.steampowered.com/en/faqs/view/671A-4453-E8D2-323C)
  - Tapping a text field in Desktop Mode does not raise the keyboard automatically. — [caniplayonlinux guide](https://caniplayonlinux.com/guides/steam-deck-desktop-mode/)
- A Medium write-up says coding on the Deck needs "a little more work to get started… but not much". A guide says a physical keyboard is "dramatically faster" for terminal sessions. — [Brian Corbin, Medium](https://briancorbinxyz.medium.com/hello-nostalgia-re-discover-the-joy-of-programming-on-the-steam-deck-c99df477b96c), [caniplayonlinux](https://caniplayonlinux.com/guides/steam-deck-desktop-mode/)
- Steam Input layouts:
  - Non-Steam apps launched in Desktop Mode use the *Desktop* controller layout. — [Steam Community thread](https://steamcommunity.com/app/1675200/discussions/1/3816284554963254204)
  - Users report bugs: saved custom layouts revert, and editing a Desktop layout broke game layouts until a reboot. — [Steam Community thread](https://steamcommunity.com/app/1675200/discussions/1/6063574513311679590)
- Gyro: in 2023 Valve reworked "As Mouse" into "Gyro to Mouse" and added a gyro momentum option. — [GamingOnLinux, 2023-09](https://www.gamingonlinux.com/2023/09/valve-overhauled-steam-deck-as-mouse-gyro-option-in-new-beta/)
- Valve's keyboard work since 2023:
  - It added cursor keys to the on-screen keyboard, made the keyboard movable, and improved dual-trackpad typing performance. — [GamingOnLinux 2023-01](https://www.gamingonlinux.com/2023/01/steam-desktop-and-steam-deck-beta-fixes-up-more-on-screen-keyboard-issues/page=1/), [GamingOnLinux 2023-02](https://www.gamingonlinux.com/2023/02/big-new-stable-update-for-steam-deck-and-desktop-steam/page=1)
  - The Deck UI replaced Big Picture in February 2023, and the `-oldbigpicture` flag was later removed. — [PC Gamer](https://pcgamer.com/at-long-last-the-steam-deck-ui-has-replaced-steams-big-picture-mode)

### Inferences
- What helps on the Deck is: a pointer (trackpad or gyro), a few bound shortcuts on spare buttons, voice or AI for prose, and a physical keyboard for heavy typing. That supports a design where the controller navigates, selects and approves, and long text comes from voice, a phone or an agent.
- Layout fragility (reverting layouts, per-app vs. Desktop layouts) argues for the console owning its own input mapping rather than relying on Steam Input.

### Gaps
- No ROG Ally or Legion Go coding reports turned up.
- No r/SteamDeck threads were reachable through the search tool.
- No published Steam Input community configs for VS Code or Neovim were found (they likely exist in Steam's workshop but were not verified).
- No reports of Neovim with a controller on the Deck.

## 3. VR and spatial code editors as 10-foot analogues

### Takeaway
Spatial coding mostly means "a virtual monitor plus a real keyboard". Native spatial editors are niche or prototypes. Eye strain, weight and legibility are the recurring complaints, and Meta's flagship productivity app was shut down in February 2026. Research finds VR does not reliably make code comprehension better than a desktop.

### Cited Findings
- **Apple Vision Pro, Mac Virtual Display:**
  - visionOS 2.2 (late 2024) added Wide and Ultrawide (up to 32:9) modes. They need an Apple-silicon Mac on macOS 15.2 or later. — [MacRumors 2024-11-04](https://www.macrumors.com/2024/11/04/visionos-2-2-beta-ultrawide-mac-virtual-display/), [Apple Support](https://support.apple.com/guide/apple-vision-pro/tan357ede966/visionos)
  - Apple's own tips: make the window larger, move it farther away, and change the Mac display resolution. — [Apple Support](https://support.apple.com/guide/apple-vision-pro/tan357ede966/visionos)
- Developer reports on Vision Pro legibility (2024):
  - The Mac virtual display was "a bit blurry", and you cannot reach the text density of two 27" monitors at arm's length. — [vincelwt.com/visionpro](https://vincelwt.com/visionpro)
  - In an HN thread (Feb 2024), reading code was called "just... exhausting". Several people returned the device over eye strain, headaches, and neck and back pain from the weight. One daily user only made it work with a different band, by removing the light seal, or by reclining. Input that worked was a real Mac keyboard and trackpad, sometimes on a lap tray. — [HN 39403935](https://news.ycombinator.com/item?id=39403935)
  - visionOS 2.2 users on MacRumors said text looked "even crisper" (anecdotal). — [MacRumors](https://www.macrumors.com/2024/11/04/visionos-2-2-beta-ultrawide-mac-virtual-display/)
- Native visionOS coding apps:
  - Runestone, a text editor that shipped on visionOS at launch. — [9to5Mac 2024-02](https://9to5mac.com/2024/02/02/spatial-sprinkles-vision-pro-app-and-runestone/)
  - ShaderVision, a GPU shader editor with a beta VS Code extension. — [App Store](https://apps.apple.com/ca/app/shadervision/id6504403400)
  - CodeLayers, a 3D code and dependency visualization with AI chat. — [Product Hunt](https://www.producthunt.com/products/codelayers/reviews?page=1)
  - SuperCode, a GitHub project its author tested only in the simulator. — [StNiosem/SuperCode](https://github.com/StNiosem/SuperCode)
  - A December 2025 developer write-up describes a prototype with files as floating 3D panels. It was useful for architecture reviews and onboarding, but the author does not code that way daily. — [yuv.ai](https://yuv.ai/blog/apple-vision-pro-a-developer-s-perspective)
- **Meta Quest:**
  - Horizon Workrooms shut down on 2026-02-16 amid Reality Labs layoffs, with user data deleted. — [Engadget](https://www.engadget.com/big-tech/meta-is-closing-down-its-vr-meeting-rooms-as-part-of-its-wider-cull-140000422.html), [heise](https://heise.de/-11144019), [Road to VR](https://www.roadtovr.com/meta-horizon-workrooms-discontinued-2026), [Gizmodo, "working in VR has been one big failure"](https://gizmodo.com/its-time-to-admit-working-in-vr-has-been-one-big-failure-2000722789)
  - Immersed's software remains free on Quest and Vision Pro. Immersed is selling its own "Visor" headset (preorders, price raised $200). — [Gadget Review](https://www.gadgetreview.com/?p=408354)
  - One HN user coded lying down under a Quest 3 with Immersed. — [HN 39403935](https://news.ycombinator.com/item?id=39403935)
- Open-source VR editor Kairon: Quest 2 only, typing on a physical keyboard, Emacs bindings. — [felipereigosa/kairon](https://github.com/felipereigosa/kairon)
- 2020 Quest anecdote: text over Virtual Desktop was surprisingly legible, but typing in VR was harder than reading. — [HN 21939445](https://news.ycombinator.com/item?id=21939445)
- **Research:**
  - Code Park (UCF, 2017) shows classes as 3D rooms. Participants found it easy to learn and better for understanding than a traditional IDE. — [arXiv 1708.02174](https://arxiv.org/abs/1708.02174)
  - Dominic et al. (Empirical Software Engineering, 2022) found **no statistically significant difference** in measured or perceived productivity between VR and desktop code comprehension. — [PMC9486787](https://pmc.ncbi.nlm.nih.gov/articles/PMC9486787/)
  - CodeCity in VR vs. on screen (Information and Software Technology, 2022) was viable, with some benefits. — [Minelli/Lanza 2022 PDF](https://susi.usi.ch/documents/329624/files/Minelli_Lanza_2022_Elsevier_IST.pdf)
  - Headset legibility cannot be predicted from specs and has to be measured perceptually. — [Frontiers in VR 2023](https://www.frontiersin.org/journals/virtual-reality/articles/10.3389/frvir.2023.1243387/pdf)
  - Meta's accessibility guidance asks for higher-contrast and larger-UI options. — [Meta VRC.Quest.Accessibility.2](https://developers.meta.com/vr/resources/vrc-quest-accessibility-2/)

### Inferences
- The lesson that transfers to a TV: legibility at distance caps text density. Successful spatial setups compensate with very large virtual screens and still rely on a real keyboard for writing.
- Where spatial tools were praised, it was for *overview and review* (architecture, dependency maps, onboarding), not for authoring. That matches a "human reviews, agent writes" console.
- Fatigue drove people away (headset weight, the "strap on goggles" friction). A TV from the couch avoids the weight problem, but distance legibility remains.

### Gaps
- vSpatial's current status and coding features were not verified.
- I found no 2025–2026 measured legibility review of Vision Pro Ultrawide for code.
- The Immersed Visor ship status is unclear.

## 4. Voice-driven coding

### Takeaway
Talon plus Cursorless is the mature, maintained hands-free stack (MIT-licensed, active in 2026), but it has a steep learning curve and needs a desktop OS with VS Code. GitHub's Copilot Voice was killed in 2024 and folded into VS Code Speech ("Hey, Code"). Serenade looks dormant. The 2025–2026 trend is dictating natural language to agents (Cursor Voice Mode, Claude Code dictation) rather than speaking code syntax.

### Cited Findings
- **Cursorless** is "a spoken language for structural code editing":
  - It puts coloured and shaped "hats" on every token so users can refer to them by voice, and it sorts hat styles by syllable count.
  - It is a VS Code extension, currently dependent on Talon, and "a keyboard version is planned".
  - The repo has about 1.3k stars, an MIT license, about 1,878 commits, and a 2026 maintenance badge.
  
  — [cursorless-dev/cursorless](https://github.com/cursorless-dev/cursorless)
- **Talon:** a 2026 review says the public stable changelog was still at 0.4.0 (July 2023), with beta builds through December 2025 (UNVERIFIED against talonvoice.com). Guides call Talon plus Cursorless the "standard recommendation" for hands-free coding. — [softorbits Talon review 2026](https://www.softorbits.net/how-to/talon-voice-review.html), [dictaflow 2026 guide](https://dictaflow.io/blog/voice-dictation-for-programming-setup-2026.html), [awesome-talon](https://github.com/trillium/awesome-talon)
- **GitHub Copilot Voice ("Hey, GitHub!"):** the technical preview ended on 2024-04-03 and will not become a product. Its learnings moved into the GA VS Code Speech extension, whose wake word "Hey, Code" starts a Copilot chat. It had mainly targeted developers who have difficulty with keyboard and mouse. — [Visual Studio Magazine 2024-03-04](https://visualstudiomagazine.com/Articles/2024/03/04/copilot-voice.aspx), [GitHub Next](https://githubnext.com/projects/copilot-voice)
- **Serenade:**
  - The repo (Apache-2.0, about 416 stars, only 21 commits shown) has no archive notice and no visible recent activity. — [serenadeai/serenade](https://github.com/serenadeai/serenade)
  - A 2026 comparison says development "has stalled" (single source; no official end-of-life found). — [infina.so](https://www.infina.so/voice-coding-tools-compared)
- **Agent-era voice:** Cursor 2.0 (October 2025) added Voice Mode, built-in speech-to-text for driving the Agent with spoken submit keywords (secondary source). Many 2026 guides recommend plain dictation into Claude Code or Cursor rather than syntax-level voice commands. — [laxis voice coding](https://www.laxis.com/blog/voice-coding/), [novavoice](https://novavoice.app/article/voice-coding), [Wikipedia: Cursor](https://en.wikipedia.org/wiki/Cursor_(code_editor))

### Inferences
- When an agent writes the code, voice is valuable for *intent and feedback* in natural language ("rename this to…", "why did you change X?"). Syntax-level voice coding (Cursorless) is overkill for a reviewer.
- Cursorless's "hat" idea (short spoken or selectable labels on every token) maps directly to gamepad selection: label the hunks, symbols or lines so a short input can target them, like Vimium-style hints.

### Gaps
- Claude's own voice mode used for coding: I did not verify a Claude Code voice-input feature in this pass.
- No usage numbers for Talon or Cursorless.

## 5. Phone as controller or keyboard for a big-screen editor

### Takeaway
KDE Connect offers phone-to-PC remote input (touchpad and keyboard), and users want it for Plasma Bigscreen, but reports show breakage on Wayland. Anthropic's Claude Code Remote Control (2026) already lets a phone watch, reply to and approve a local Claude Code session, with push notifications when decisions are needed. That is the closest existing "review and approve agent work from elsewhere" product. I found no coding-specific phone-as-TV-keyboard app.

### Cited Findings
- **KDE Connect:**
  - A user explicitly wants "to use my phone as a TV remote for KDE Bigscreen". ydotool did not work with KDE Connect run-commands. — [KDE Discuss](https://discuss.kde.org/t/how-to-enter-keystrokes-and-combos-via-cli/29000)
  - Remote input from the phone stopped working on Kubuntu under Wayland, and switching to X11 fixed it. — [KDE Discuss](https://discuss.kde.org/t/kde-connect-mouse-keyboard-input-from-phone-to-pc-stopped-working/49022)
  - A thread complains that the remote input keyboard is limited. — [KDE Discuss](https://discuss.kde.org/t/kdeconnect-remote-input-keyboard-limited/40891)
  - The Remote Keyboard plugin is missing outside Plasma. — [KDE bug 476959](https://bugs.kde.org/show_bug.cgi?id=476959)
- **Claude Code Remote Control:**
  - Started with `/remote-control` or `claude --remote-control` and used from the Code tab in the Claude app (iOS and Android).
  - The session runs on the local machine, and the phone is a window into it: read, reply, approve, attach files.
  - Push notifications arrive when a task finishes or needs a decision.
  - One remote session per instance, and the machine must stay on.
  - Launched as a research preview in February 2026.
  
  — [Claude Code Docs: mobile](https://code.claude.com/docs/en/mobile), [Help Net Security 2026-02-25](https://www.helpnetsecurity.com/2026/02/25/anthropic-remote-control-claude-code-feature/)
- Third-party alternatives include Caprock (Apache-2.0, iPhone app or browser), Tailscale with tmux, and Orca. — [explainx guide](https://explainx.ai/blog/claude-code-mobile-remote-control-phone-guide-2026)

### Inferences
- The phone is the natural "long text" device: it pairs with a gamepad that does navigation and approval on the TV. Wayland remote input is fragile through KDE Connect, so the console may be better off with its own phone web page (QR pairing, typing into the server over a WebSocket) than with injecting keystrokes.
- The Remote Control approve-and-notify model is a ready reference interaction for agent approvals on the TV.

### Gaps
- Unified Remote and generic Android "remote keyboard" apps were not researched in this pass.
- Whether KDE Connect remote input works on current Plasma 6.x Wayland is unverified. The breakage reports are undated or dated.

## 6. Gamepad text entry for programming (symbols, brackets) and measured speeds

### Takeaway
Gamepad text entry is slow. Selection keyboards reach about 6 to 10 WPM; better designs (dual-stick, gesture or quadrant schemes) reach about 15 to 23 WPM for trained users, against about 38 WPM on a keyboard. No study targets programming symbols specifically. This supports avoiding character-level code entry on a controller altogether.

### Cited Findings
- **Wilson and Agrawala, "Text Entry Using a Dual Joystick Game Controller" (CHI 2006, Microsoft Research and UC Berkeley):**
  - The on-screen QWERTY keyboard is split into halves, one per stick, and each trigger types its half's highlighted key.
  - Both triggers together give space. Both sticks pushed left give backspace. Clicking a stick gives a sticky shift.
  - **Numbers and symbols require switching layouts** by moving both sticks up at once.
  - Dual-stick was 22% faster than a single-stick selection keyboard, even for first-time users.
  
  — [Wilson & Agrawala PDF](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/10/Text-Entry-Using-a-Dual-Joystick-Game-Controller.pdf) (pages 1–2 read; the WPM figures below come from secondary sources)
- Commonly cited figures: single-stick hunt-and-peck about 5.8 WPM vs. split dual-stick about 6.4 WPM. — [Game Developer, "Towards Better Gamepad Text Input", Charlie Deck, 2017-07-21](https://www.gamedeveloper.com/design/towards-better-gamepad-text-input). Note: the Game Developer author calls the gain "about 10%", which conflicts with the paper's 22%. The difference likely reflects different conditions.
- The same article judges hunt-and-peck too input-heavy. Its author's quadrant free-selection design ("SQuEDSOS") did best in informal tests, but needed a learning curve; autocomplete-based designs were judged unsuitable. — [Game Developer](https://www.gamedeveloper.com/design/towards-better-gamepad-text-input)
- Alphabetic vs. multi-tap selection keyboards on a game controller (longitudinal): 10.29 WPM (SD 1.16) vs. 8.46 WPM (SD 1.01), with more errors on multi-tap. — [ACM DL, CHI EA 2007](https://dl.acm.org/doi/pdf/10.1145/1240866.1241033)
- Other figures (from search snippets, not fully read):
  - H4-Writer, 1 thumb and 4 buttons: about 20 WPM.
  - PizzaText, a dual-thumbstick circular VR keyboard: 17.65 WPM for novices and 22.97 WPM for experts.
  - Average keyboard typing: about 38 WPM.
  
  — [ResearchGate: dual joystick](https://www.researchgate.net/publication/221517201_Text_entry_using_a_dual_joystick_game_controller), [ResearchGate: To Write not Select](https://www.researchgate.net/publication/300638514_To_Write_not_Select_a_New_Text_Entry_Method_Using_Joystick). (The H4-Writer and PizzaText numbers are UNVERIFIED against the original papers.)
- Steam's old controller keyboard was called "legacy" and "discontinued" in a 2022 feature request asking for the Deck-style keyboard. The current Steam keyboard supports dual-trackpad typing (performance improved in 2023). — [Steam Client Beta discussion](https://steamcommunity.com/groups/SteamClientBeta/discussions/3/3185738755279036096), [GamingOnLinux](https://www.gamingonlinux.com/2023/02/big-new-stable-update-for-steam-deck-and-desktop-steam/page=1)
- **Steam "Daisywheel":** from memory, Big Picture launched in 2012–2013 with a radial "Daisywheel" keyboard (letter clusters picked with the stick, then a face button). My searches did not surface a page confirming it, its history or its removal. UNVERIFIED.

### Inferences
- Symbols and brackets cost even more on a gamepad because they sit on secondary layouts. A code editor driven by a controller should not ask for character-level entry. Instead:
  - choose from structured options (approve or reject hunks, pick from agent-proposed edits, run or rerun commands, jump to symbols or labels),
  - send prose to the agent via voice or phone,
  - keep a fallback on-screen keyboard with a dedicated symbol page (brackets, quotes, operators) for short edits.
- Quadrant and radial schemes beat hunt-and-peck but need learning. For rare use, a familiar QWERTY split (Wilson) is easier for novices.

### Gaps
- I found no HCI study of gamepad entry *for code or symbols* specifically, and no error-rate data for symbol-heavy text.
- I found no studies of TV-remote D-pad text entry speed in this pass.
- I found no CHI or UIST work on 10-foot code reading.
