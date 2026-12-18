# Ten-foot text UX: reading code, diffs, logs and agent conversations on a TV with a gamepad and a phone

Research date: 2026-11-29. Pages marked "verified" were fetched and read; anything from search snippets or community posts is marked as such. Pixel conversions marked "(computed)" are my arithmetic from the cited inputs, not from a source.

## 1. Platform guidelines (Android TV / Google TV, tvOS, Xbox, Tizen/webOS, Steam Big Picture): text sizes, safe areas, focus states, D-pad models

### Takeaway
At 1080p, the platforms agree closely. Body text should be about 29-30 px: tvOS body is 29 pt with a 23 pt minimum, and Xbox asks for at least 15 epx at 200% scale, which is 30 px. Essential UI belongs inside a margin of about 5%: 48x27 dp on Android, which is 96x54 px at 1080p, and 80x60 pt on tvOS. Focus uses an explicit default/focused/pressed state model, shown by scaling the element (1.025-1.1x) plus an outline, glow or color change. Navigation is 4-way spatial (XY), with each axis given its own job, no more than about 6 presses to cross the screen, and Back always predictable.

### Cited Findings
**Apple tvOS (verified, HIG Typography and Layout; the Layout page's change log is dated 2026-09-09)**
- Default and minimum text sizes per platform: tvOS **29 pt default, 23 pt minimum**. For comparison, iOS is 17/11 and macOS is 13/10. Apple says to go larger than these sizes for thin custom fonts. — [Apple HIG Typography](https://developer.apple.com/design/human-interface-guidelines/typography)
- tvOS built-in text styles (size/leading in pt, weight Medium unless noted): Title 1 76/96, Title 2 57/66, Title 3 48/56, Headline 38/46, Subtitle 1 38/46 (Regular), Callout 31/38, **Body 29/36**, Caption 1 25/32, Caption 2 23/30. Body leading is 36/29, about **1.24x**. Apple's tvOS body text is Medium weight, not Regular. — [Apple HIG Typography](https://developer.apple.com/design/human-interface-guidelines/typography)
- "Inset primary content **60 points from the top and bottom** of the screen, and **80 points from the sides**", so that content stays visible whatever the overscan. — [Apple HIG Layout](https://developer.apple.com/design/human-interface-guidelines/layout)
- "Include appropriate padding between focusable elements". A focused element grows, so it must not overlap important information. Grid specs use 40 pt horizontal spacing and a minimum of 100 pt vertical spacing; for example, a 2-column grid uses 860 pt unfocused content width. — [Apple HIG Layout](https://developer.apple.com/design/human-interface-guidelines/layout)
- Viewers sit "often 8 feet or more" away. Apple tells apps to embrace "the tvOS focus system, letting it gently highlight and expand onscreen items". — [Designing for tvOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-tvos)
- tvOS supports Dynamic Type. A WWDC 2026 session reportedly brings system-wide "Large Text" scaling to every app in tvOS 27. This comes from a search snippet and is unverified. — [WWDC26 session 221](https://developer.apple.com/videos/play/wwdc2026/221/)

**Microsoft Xbox / UWP 10-foot (verified; the page is archived, ms.date 2020-09-24, so the guidance is old but still the canonical Xbox reference)**
- The 10-foot experience assumes "approximately 10 feet" of viewing distance. The amount of information on a TV "should be comparable to what you'd see on a mobile phone, rather than on a desktop." — [Designing for Xbox and TV](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- XAML apps are scaled to 200% on Xbox (HTML apps to 150%) and rendered at 1920x1080, which gives a 960x540 epx canvas. — [same](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- Text: "Main text and reading content: **15 epx minimum**" (30 px at 1080p). "Non-critical text and supplemental content: **12 epx minimum**" (24 px). Interactive elements are at least 32 epx (64 px) tall. — [same](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- Crossing the screen from edge to edge should take "no more than **six clicks**". — [same](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- TV-safe area: draw only non-essential visuals within 5% of the edges, and keep essential UI **27 epx from the top and bottom and 48 epx from the sides**. Scrolling lists may run to the edge, but the focused item must stay inside the safe area. One approach is to center the focused item with BringIntoView at VerticalAlignmentRatio 0.5. — [same](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- Xbox defaults to the **dark** theme. Don't rely on subtle color differences, because colors vary between TVs. TV-safe RGB is **16-235**, since extreme values band, wash out or bloom; Xbox now rescales full-range output automatically. — [same](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- Interaction models are **XY focus navigation**, an optional **mouse mode** for free-form surfaces, an explicit **focus visual**, and **focus engagement**, where you press A to enter a nested control. Avoid tooltips on TV, place nested actions in a context flyout, put CommandBar labels to the right of their icons, map **Y to search** and the **View button to open the nav pane**, and open search full-screen with the on-screen keyboard already showing. — [same](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)

**Android TV / Google TV (verified, developer.android.com TV design guides)**
- Design at 960x540 dp (MDPI, 1 dp = 1 px), with assets aimed at 1080p, which makes 1 dp = 2 px at 1080p. Overscan margins are 5%: "**48dp on the left and right sides, and 27dp on the top and bottom**". The same page also gives "58dp on the sides and 28dp top/bottom", which is inconsistent. It adds: "Most modern TVs no longer have overscan issues." — [Android TV Layouts](https://developer.android.com/design/ui/tv/guides/styles/layouts)
- Grid: 12 columns of 52 dp with 20 dp gutters. Leave padding for the focused state's growth. Prefer single-pane layouts for critical information and two-pane layouts for hierarchical, "task-forward" experiences. Don't send attention back and forth between panels. Templates include left, right, center and bottom overlays. — [Android TV Layouts](https://developer.android.com/design/ui/tv/guides/styles/layouts)
- Typography guidance is qualitative: Roboto by default, large counters, "thinner lines are not instantly recognisable", no decorative fonts, a 15-style type scale. It defers to the Material 3 tokens for exact sizes. — [Android TV Typography](https://developer.android.com/design/ui/tv/guides/styles/typography)
- Focus system: a focusable element has default, focused and pressed states, crossed with enabled, disabled and selected. Focusable groups nest. Indicators are **scale (defaults 1.025, 1.05, 1.1x)**, border/outline (width, inset, color), glow (elevation 2-32 dp) and color (surface and content). "At any given time, users should be able to focus on only one focusable element." — [Android TV Focus system](https://developer.android.com/design/ui/tv/guides/styles/focus-system)
- Navigation: "The D-pad moves focus from one element to the nearest element in the corresponding direction." Give each axis a specific function. "If there isn't a straight path to get to a control, consider relocating it." Back must be predictable and must not be gated by confirmations. Show no on-screen back button. Show a Cancel button when the only visible actions confirm or destroy something. For lists, "make sure the D-pad up and down buttons scroll the whole list". — [Android TV Navigation](https://developer.android.com/design/ui/tv/guides/foundations/navigation-on-tv)

**LG webOS / Fire TV / Steam**
- webOS toasts are non-modal overlays that disappear after about 5 seconds and need no action; alerts are reserved for critical system events. This is from a search snippet; the page itself was not fetched. — [webOS TV notifications](https://webostv.developer.lge.com/develop/guides/notifications)
- Fire TV heads-up notifications appear at the bottom of the screen; the page also says bottom-right, which is inconsistent. They fade after "a few seconds", can be dismissed with Back, and must be high priority. If not dismissed, they go to the Notification Center, a list with the newest first, and a bell icon marks unseen ones. "Do Not Interrupt" suppresses heads-up notifications but still records them. Toasts are rarely used. — [Fire TV Notifications](https://developer.amazon.com/docs/fire-tv/notifications.html)
- Steam Big Picture's legacy text entry is a radial "flower" (daisywheel) in which "each letter takes an equal amount of time to reach". Users find it slow at first. A 2022 request asked for the Steam Deck-style keyboard as the default. These are community posts, not official Valve documentation. — [Steam Community thread](https://steamcommunity.com/app/353370/discussions/0/618456760272668935); [Steam forum](https://steamcommunity.com/discussions/forum/1/3044985412482461071)

### Inferences
- In 1080p pixels, the safe area is **96x54 px** on Android and Xbox (5%) and **80x60 px** on tvOS. A code view that keeps all text inside roughly 1728x972 px, using 5% margins on every side, satisfies every platform. Panel backgrounds can bleed to the edges.
- A focused line or hunk in a code view should be centered or kept inside the safe area as you scroll. Xbox's "center the focused item" pattern carries over directly to a line cursor.
- Prefer 1.0x focus scale combined with an outline or background change for text rows. Scaling a line of code by 1.05-1.1x reflows its neighbours and blurs the glyphs, so keep scale for cards and tiles. (Inferred: none of the platforms specify text-row focus.)

### Gaps
- Android TV's exact body and label sizes in sp, from the Material 3 TV tokens, were not retrieved.
- Samsung Tizen's TV UX guidelines were not retrieved.
- Official BBC GEL TV guidance could not be fetched (bbc.co.uk blocks the fetcher), and the bbc.github.io GEL pages found cover web, not TV.
- Steam Big Picture has no official design documentation.

## 2. Legibility science: angular text size at 2-3 m, pixel sizes at 1080p/4K on 55-65", monospace, line length, contrast, dark themes/OLED/HDR, antialiasing

### Takeaway
The ISO 9241-303 rule is a 16 arcmin minimum character height, with 20-22 arcmin preferred. At 2.5-3 m from a 55-65" TV, that comes to a monospace font size of about **26-43 px at 1080p**. A 32-36 px code font at 1080p (64-72 px at 4K) is a sound default, and it matches tvOS body (29 pt) and Xbox's minimum (30 px). For contrast, use off-white text on a dark gray background rather than pure white on pure black (halation for the roughly half of people with some astigmatism), keep values inside the 16-235 range, and never encode meaning in subtle hue differences.

### Cited Findings
- ISO 9241-303 sets a minimum character height of 16 arcmin and prefers 20-22 arcmin for most tasks. That is the secondary quote; the ISO text itself was not read. — [ACORN HSI style guide (arXiv 2312.12579)](https://arxiv.org/pdf/2312.12579); [Taylor & Francis chapter](https://www.taylorfrancis.com/books/e/9781315098128/chapters/10.1201/b22361-52)
- The ACORN guide gives worked conversions on a 1920x1080 display: 16 arcmin is about 9 pt at 24 in and about 39 pt at 120 in (3.05 m). This comes from a search snippet. — [ACORN (arXiv)](https://arxiv.org/pdf/2312.12579)
- Legge & Bigelow measure print size as the x-height angle. Newspaper text is about 0.2° (12 arcmin) x-height at 40 cm, and the "fluent range" of reading spans roughly **0.2° to 2°** of x-height. ISO uses cap/character height, so the two measures are not interchangeable. — [Legge & Bigelow 2011, "Does print size matter for reading?"](https://legge.dl8.umn.edu/sites/legge.psych.umn.edu/files/2020-08/Legge%20Bigelow%202011%20Does%20size%20matter%20for%20reading%3F%20A%20review%20of%20findings%20from%20vision%20science%20and%20typography.pdf)
- DIN 1450 sizes type by x-height visual angle. The leserlich.info calculator assumes an x-height-to-font-size ratio of 0.47. — [leserlich.info font size calculator](https://www.leserlich.info/werkzeuge/schriftgroessenrechner/index-en.php)
- Android TV: "thinner lines are not instantly recognisable". Use large counters and avoid decorative fonts. — [Android TV Typography](https://developer.android.com/design/ui/tv/guides/styles/typography). Apple: thin custom fonts should be set larger than the recommended sizes. — [Apple HIG Typography](https://developer.apple.com/design/human-interface-guidelines/typography)
- Halation: accessibility vendors recommend avoiding white text on pure black, citing that "almost half of the population has at least 0.5 D of astigmatism". — [Level Access](https://www.levelaccess.com/blog/accessibility-for-people-with-astigmatism/); [BOIA](https://www.boia.org/blog/dark-mode-can-improve-text-readability-but-not-for-everyone)
- The studies on dark versus light polarity conflict. A 2013 *Ergonomics* study and a 2017 *Applied Ergonomics* study, both reported second-hand, point in different directions depending on ambient light. These are not primary reads. — [Bustle summary](https://www.bustle.com/p/what-happens-to-your-body-when-you-use-dark-mode-on-your-phone-according-to-experts-23619973)
- TV-safe RGB is 16-235. Extreme intensities can band, wash out or "bloom", where nearby pixels take on the same color. Colors vary between TVs. Xbox defaults to dark. — [Microsoft Designing for Xbox and TV](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)

**Computed sizing table (computed).** The inputs are the 16:9 screen height (55" → 0.685 m, 65" → 0.809 m), pixel pitch at 1080p (55" 0.634 mm, 65" 0.749 mm; halve these for 4K), and an assumed cap height of 0.70 em, typical of monospace fonts. The table gives font size in px at 1080p; double it for 4K.

| Screen / distance | 16' (ISO min) | 20' (ISO preferred) | 22' |
|---|---|---|---|
| 55", 2.0 m | 21 px | 26 px | 29 px |
| 55", 2.5 m | 26 px | 33 px | 36 px |
| 55", 3.0 m | 32 px | 39 px | 43 px |
| 65", 2.5 m | 22 px | 28 px | 31 px |
| 65", 3.0 m | 27 px | 33 px | 37 px |

This agrees with tvOS body text (29 px at 1080p), Xbox's main-text minimum (30 px) and ACORN's 39 pt at 3.05 m.

**Density this implies (computed).** Assume a 5% safe area (usable area 1728x972 px at 1080p), a monospace advance of 0.6 em and a line height of 1.3 em.
- 30 px font: about 96 columns by about 24 lines in the full safe area.
- 36 px font: about 80 columns by about 20 lines.
- 42 px font: about 68 columns by about 17 lines.

Each of these loses 2-4 lines to a header, status bar or hint bar. **Plan for about 18-22 visible code lines and 80 columns** as the default "comfortable" density on a 55-65" TV at 2.5-3 m. That is roughly a third to a half of a desktop editor's 50-60 lines.

### Inferences
- An 80-column target at about 36 px fits the safe area with room left for a narrow gutter (line numbers and diff +/- markers). Wider panes such as side-by-side diffs will not fit at legible sizes. Prefer unified diffs and soft-wrap or horizontal pan for long lines.
- Use a monospace font with a large x-height and medium weight (tvOS body text is Medium), and avoid Light or Thin weights. Pick a ±1 step "zoom" on a gamepad shoulder button so users can trade density against distance.
- Antialiasing (inferred): TVs often run with sharpening or "motion" processing, and subpixel (ClearType-style) rendering assumes an RGB stripe layout that many TV panels, including WOLED's RGBW, do not use. Use grayscale antialiasing and recommend the TV's Game/PC mode. I found no primary source for this; treat it as practitioner reasoning.
- For HDR and OLED, keep UI text in SDR white (about 200 nits or less) rather than HDR peak, to avoid glare and halation. This is inferred; I found no TV-specific primary source.

### Gaps
- I found no primary study measuring monospace or code legibility at TV distances, and no study of HDR or OLED text halation.
- The ISO 9241-303 text was not read directly; the arcmin figures are quoted via the ACORN guide and the T&F chapter.
- WCAG 2.x contrast ratios (4.5:1 for body text, 3:1 for large text, 3:1 for non-text focus indicators under WCAG 2.2 SC 1.4.11 and 2.4.13) come from general knowledge and were not fetched this session.

## 3. Large-screen code reading: practitioner reports, presentation modes, lines readable at a distance

### Takeaway
There is almost no research on reading code from a TV. Practitioners rely on IDE "presentation modes" with large fonts and hidden chrome, and on testing in the actual room. The computed estimate is that about 18-22 lines by 80 columns are comfortably legible on a 55-65" TV at 2.5-3 m.

### Cited Findings
- JetBrains IDEs have a separate Presentation Mode font size (Appearance & Behavior > Appearance > Presentation Mode), and the mode hides some UI such as tabs. — [JetBrains Guide: Presentation mode font size](https://www.jetbrains.com.cn/guide/java/tips/presentation-mode-font-size/)
- Visual Studio's presentation mode is a separate settings profile. One example sets the text editor to 18 pt and the environment to 12 pt. — [Microsoft devblog, Aug 2020](https://devblogs.microsoft.com/visualstudio/use-visual-studio-in-presentation-mode/)
- Practitioners advise testing font size at the venue, and say terminals are often the hardest thing to read from the back of a room. These come from search snippets. — [13 tips to show code on-screen](https://medium.com/@Fabinout/13-tips-to-show-code-on-screen-5d5a417aec88); [SSW rule](https://www.ssw.com.au/rules/enable-presentation-mode-in-visual-studio)
- A 2011 Springer chapter observes that "current code editors are designed for standard monitor sizes" and don't exploit large displays. Only the snippet was read, and no numbers were retrieved. — [Springer 2011](https://rd.springer.com/chapter/10.1007/978-3-642-21708-1_15)
- Xbox guidance says TV information density should be like a phone's, not a desktop's. — [Microsoft](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)

### Inferences
- Treat the TV as roughly "a phone's worth" of code: one focused pane, with the rest (file tree, agent log, outline) as overlays or panels you toggle into, following Android's left/right overlay templates.
- Spend resolution on context *around* the focused hunk, not on more lines. Use sticky function headers, a mini overview strip showing hunk positions, and dimmed unchanged lines.

### Gaps
- I found no empirical data on comprehension or error rates when reading code at 2-3 m, nor on pair-programming on TVs.
- No figures for VS Code's presentation and zoom levels were retrieved.

## 4. Navigating structured text with a D-pad/gamepad: jump by symbol/hunk/search, spatial navigation libraries, radial menus, command palettes

### Takeaway
Every TV platform uses nearest-neighbour spatial (XY) focus with nested focus groups, focus memory, and an "engage" step for nested controls. For code, that means treating hunks, files, symbols and messages as focusable units, not characters. Use axis assignment (vertical moves between units, horizontal changes level or pane), shoulder and trigger buttons for coarse jumps, and Y for search.

### Cited Findings
- Android: the D-pad moves "to the nearest element in the corresponding direction". Focusable groups nest. Give each axis a specific function, for example vertical for categories and horizontal for items. — [Android TV Navigation](https://developer.android.com/design/ui/tv/guides/foundations/navigation-on-tv); [Android TV Focus system](https://developer.android.com/design/ui/tv/guides/styles/focus-system)
- Xbox: XY focus navigation, **focus engagement** (press A to enter a control and B to leave it), **mouse mode** for free-form surfaces, Y as the search accelerator, View to open the navigation pane, nested actions placed in context flyouts, and about 6 clicks at most to cross the screen. — [Microsoft](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- Norigin Spatial Navigation (React; GitHub: about 500 stars, 173 commits) implements an "automatic spatial algorithm": components declare that they are focusable and the library picks the next target by direction. Its detailed API (focus boundaries, saving the last focused child, preferred child) is documented on the developer portal, which was not read here. — [Norigin-Spatial-Navigation on GitHub](https://github.com/NoriginMedia/Norigin-Spatial-Navigation)
- Apple: focus "gently highlight[s] and expand[s] onscreen items". Pad focusable elements so the enlarged focused item doesn't overlap content. — [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/layout)

### Inferences (design rules for a code/diff/agent UI)
- **Unit hierarchy:** repository → file → hunk → line, and session → message → tool call. D-pad up and down move between units at the current level. A drills into a level and B backs out to its parent, which is Xbox's focus engagement. Left and right switch panes, such as file list | diff | agent log.
- **Coarse jumps:** LB/RB for previous/next file or hunk; LT/RT (analog) for proportional page scroll; right stick for continuous smooth scroll of the focused pane; left-stick click for an outline or symbol picker.
- **Search and commands:** Y opens search, as on Xbox. A command palette opened with Menu or Start should be a short, filterable list ranked by recency and context, with results reachable in a few presses. Text queries go to the phone (see section 5).
- **Radial menus:** use them for 4-8 fixed, frequent actions on the focused hunk or message (approve, reject, comment, open file, copy, ask agent). A radial menu fits the stick well, since each item takes one flick. Each slice should be at least 45°, which is an inferred rule of thumb with no source found.
- **Focus memory:** returning to a pane restores the last focused hunk or message. Never move focus because new agent output arrived; show a "new below" pill instead.
- **Focus visibility on text:** use a full-width row highlight plus a 3-4 px outline or left bar at 3:1 or better contrast against neighbouring rows, with no scaling. Keep the focused line inside the safe area and center it when you jump.

### Gaps
- BBC LRUD (lrud/lrud-spatial) and the W3C CSS Spatial Navigation draft were not fetched.
- The Norigin docs portal was not read, and Android `FocusFinder` internals were not checked.
- I found no published study of radial or pie menus on gamepads; the well-known pie-menu studies, such as Callahan et al. 1988, use a mouse and were not fetched.

## 5. Gamepad/remote text entry evidence and when to defer to a phone keyboard

### Takeaway
Novices type about **5-7 WPM** on a gamepad selection keyboard, against roughly 40+ WPM typing on a phone and 25-40 on a phone touch keyboard (general knowledge, not fetched). Dual-stick QWERTY helps by about 20%, and word prediction helps somewhat. Anything longer than a short search or filter term belongs on the phone. On the TV itself, offer only quick picks, presets and short filters.

### Cited Findings
- Wilson & Agrawala, CHI 2006 (Microsoft Research), 14 participants. Mean WPM: single stick with an alphabetical layout **5.79**; single stick QWERTY **6.48**; dual stick alphabetical **6.42**; **dual stick QWERTY 7.08**. Error rates were about 3-6%. Individual subjects ranged from 3.6 to 9.1 WPM, and one author exceeded 13 WPM with little practice. Read from the PDF. — [Wilson & Agrawala, "Text Entry Using a Dual Joystick Game Controller", CHI 2006](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/10/Text-Entry-Using-a-Dual-Joystick-Game-Controller.pdf)
- Wobbrock et al., GI 2004, joystick text entry: selection keyboard **6.17 WPM**, joystick EdgeWrite **6.40**, date-stamp **4.43**. From a search snippet. — [Wobbrock et al., "Writing with a Joystick", GI 2004](https://faculty.washington.edu/wobbrock/pubs/gi-04.pdf)
- A daisy wheel on a touch-free interface reached **6.75 WPM** with less than one hour of practice. From a snippet. — [ResearchGate: Daisy Wheel for touch-free text entry](https://www.researchgate.net/publication/331214691_Implementation_and_evaluation_of_the_Daisy_Wheel_for_text_entry_on_touch-free_interfaces)
- Joystick text entry with word prediction (motor-impaired users) went from 5.82 WPM to 8.06 WPM with prediction-ordered layouts. From a snippet. — [a11ybob summary](https://a11ybob.com/writing/reviews/69daa1e1ed377cbc7d22f001)
- Xbox: open search with the on-screen keyboard already showing, and full-screen search works better on TV. — [Microsoft](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- Apple lists "apps running on their other devices" as a tvOS input. — [Designing for tvOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-tvos)

### Inferences
- At about 6 WPM, a 20-word agent prompt takes **over 3 minutes** on the pad, and on a phone well under a minute. Route every free-text prompt, commit message and review comment to the phone: show a QR code or pairing prompt, mirror the text live on the TV, and send with the phone or the pad's A.
- On the TV, offer canned replies ("approve", "retry", "explain this hunk", "run tests"), recent prompts, and voice input if available. Keep the on-screen keyboard as a fallback: a dual-stick split QWERTY with prediction, the best measured pad layout.

### Gaps
- No head-to-head comparison of daisywheel, split-QWERTY and grid keyboards on a modern gamepad was found.
- No published WPM figures exist for the Steam Deck keyboard or for current Android TV and Google TV phone-remote typing.
- The often-repeated claim of 30+ WPM after two hours of practice could not be traced to a primary source.

## 6. Presenting AI agent activity at a glance: status boards, non-intrusive TV notifications

### Takeaway
TV platforms converge on a small, bottom-anchored heads-up notification that lasts about 5 seconds, needs no action, can be dismissed with Back, and lands in a persistent notification center with an unseen badge. A "do not interrupt" mode keeps recording but stops the pop-ups. Modal alerts are reserved for critical events. An agent-supervision UI should copy this: a glanceable status board with one tile per agent, toasts only for state changes that need a human, and a backlog that persists.

### Cited Findings
- Fire TV: heads-up notifications appear at the bottom (bottom-right in one passage), fade after a few seconds, take one action button or Back, and require high priority. If not dismissed, they are saved to the Notification Center (newest first, with timestamps), and a bell icon marks unseen items. "Do Not Interrupt" suppresses heads-up display only. Heads-ups have no expanded layouts or progress bars. — [Fire TV Notifications](https://developer.amazon.com/docs/fire-tv/notifications.html)
- webOS: toasts are non-modal overlays that disappear after about 5 seconds with no action needed; alerts are only for critical system events. From a snippet. — [webOS TV notifications](https://webostv.developer.lge.com/develop/guides/notifications)
- Android TV input framework: overlays over video, such as messages and subtitles, are off by default. A 2012 Google TV advocate advised against stacking toasts to keep an overlay up (dated). — [Android TV TIF UI](https://developer.android.com/training/tv/tif/ui); [Google Groups 2012](https://groups.google.com/g/googletv-android/c/lu6zMatbbVs)
- Xbox: avoid tooltips on TV, because time-based pop-ups that come and go are distracting. — [Microsoft](https://learn.microsoft.com/en-us/windows/apps/design/devices/designing-for-tv)
- Android TV: center overlays are for "urgent information or prompt a decision", and right overlays are for actions independent of the background content. — [Android TV Layouts](https://developer.android.com/design/ui/tv/guides/styles/layouts)

### Inferences (rules)
- **Status board:** one tile per agent, at most about 6 across (the six-click rule), each with a large state word (Working / Waiting for you / Done / Failed), a color and icon that are both redundant (never color alone), elapsed time, and the last action in one line at 24 px or more (caption minimum).
- **Interrupt levels:** (1) a silent tile update; (2) a bottom toast lasting about 5 s for "needs approval" or "finished", inside the safe area and kept clear of video subtitles; (3) a center modal only for destructive or irreversible approvals. Store everything in an inbox with a badge.
- **During games and video:** a "do not interrupt" mode that only increments the badge or plays a soft sound. Never take focus away from the game, and let the toast be summoned with a Home/Guide press.

### Gaps
- Google's official Android TV notification UX rules and Apple's tvOS notification/top-shelf behaviour for third-party alerts were not retrieved.
- I found no research on glanceable multi-agent status boards specifically; the rules above are derived from TV notification patterns and general dashboard practice.
