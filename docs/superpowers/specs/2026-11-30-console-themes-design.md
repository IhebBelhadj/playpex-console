# Console themes, and Eclipse (design)

Status: 2026-11-30. Iheb's requests; the design calls are Claude's unless marked as his.

## What Iheb asked for

- **The Eclipse ground in the console.** On the design canvas he chose it from the "No picture: the ground" page: a dark sphere half off the right edge, with a thin warm line of light travelling round its rim.
- **A morph from a game's picture into the eclipse** when switching tabs (and back).
- **A new start animation and profile picker in the Eclipse theme.** The picker's content stays as it is.
- **Custom themes, like a PlayStation's,** that any developer can make.

## What exists (found 2026-11-30)

- **Behind the home today:**
  - Plasma's wallpaper JPEG under a 0.75 black scrim (`main.qml:446`).
  - The top-band game picture (`PsHome.qml` `backdrop`, `PlaypexBackdrop`), which cross-fades in 1 s over a 20 s zoom.
  - A colour wash (`ambience`).
  - With no picture (tabs focused, Apps), you see the wallpaper.
  - Glass panes frost a 1/6-size copy of the backdrop only (`GlassContext`), and add smoked ink where it's empty.
- **Shaders:** Vulkan-style GLSL 440 `.frag` files in `contents/shaders/`, compiled to `.qsb` by `tools/build-shaders.sh` (`qsb --glsl "100 es,120,150" --hlsl 50 --msl 12`), with uniforms in a `std140` block after `qt_Matrix`/`qt_Opacity`. None has a clock yet. Animation runs from QML.
- **Start animation:** `ui/boot/BootSequence.qml`, about 4 s: ink, an amber radial glow, gold dust, the mark through `mark.frag`, and `boot.wav`. It then opens the profile picker. Before it, a ksplash (`look-and-feel/.../Splash.qml`) shows ink and an amber glow.
- **Profile picker:** `ui/profiles/ProfilePicker.qml`. An ink ground, a breathing radial aura in the focused avatar's colour, the mark and clock, then the content: heading, avatars, actions.
- **Settings:** `ui/settings/SettingsScreen.qml` with source objects. `settings/DeviceSource.qml` has the choice-row pattern (`dchoice`, Left/Right stepping) and a "display" category.
- **Config:** `Plasmoid.configuration` (`contents/config/main.xml`, group General).
- **Sounds:** `ui/ps/PsSounds.qml`, eight fixed wav files.
- **Folder listing:** QML can't read local text files. The shell's pattern is a helper CLI that prints JSON, run through the P5Support "executable" engine (`games/GameHelper.qml` with `playpex-games`).

## Decisions

1. **A theme is a folder.** `theme.json`, a compiled ground shader, and optionally sounds and a mark.

   ```
   <id>/theme.json
   <id>/ground.frag        (source, GLSL 440, for developers)
   <id>/ground.frag.qsb    (what the console loads)
   <id>/sounds/*.wav       (optional: move, row, select, back, edge, open, swap, launch, boot)
   <id>/preview.png        (optional: shown in Settings later)
   ```

   `theme.json`, version 1:

   ```json
   { "version": 1, "id": "eclipse", "name": "Eclipse", "author": "Playpex",
     "colors": { "ground": "#141414", "accent": "#F2CE85", "glow": "#FFF6E0" },
     "ground": { "shader": "ground.frag.qsb", "speed": 0.6,
                 "uniforms": { "rim": "#F2CE85", "hot": "#FFF6E0", "size": 1.0, "glow": 1.0 } },
     "morph": { "x": 0.93, "y": 0.47, "radius": 0.24 },
     "sounds": { "boot": "sounds/boot.wav" } }
   ```

   Unknown keys are ignored, and missing keys take the defaults of the built-in "Classic" theme.

2. **The ground shader contract** is the only code a theme has. It's a Qt `.qsb` fragment shader whose uniform block is `qt_Matrix, qt_Opacity, float time, float intro, vec2 resolution, vec2 focusAt, float tab, float pulse` (the last three: point 13), followed by the names in `ground.uniforms` in the order the manifest gives them.
   - Colours arrive as `vec4`; numbers arrive as `float`.
   - `time` is seconds at the theme's `speed`. It stands still with reduced motion.
   - `intro` goes 0→1 during the start animation, then stays at 1.
   - The shader must draw the whole screen opaque.
3. **Where themes live:**
   - built in: `contents/themes/<id>/` in the home package, holding "eclipse" and "classic";
   - system: `/usr/local/share/playpex-console/themes/<id>/`;
   - the TV user's: `~/.local/share/playpex-console/themes/<id>/`.

   A later folder with the same id wins (user over system over built-in). A helper, `playpex-themes list <builtin dir>`, prints them as JSON, rejects invalid ones with a reason, and never fails the list for one bad theme.
4. **The chosen theme** is `Plasmoid.configuration.theme` (default `"eclipse"`, which is Iheb's). It's changed by a "Theme" choice row in Settings › Display, which steps through the list. Switching applies at once, without a restart. A missing or broken chosen theme falls back to Classic.
5. **Classic** is today's look made into a theme: no shader (`"ground": null`), so the wallpaper and scrim show as now, and the console's current sounds. This keeps a known-good fallback.
6. **The ground is drawn by `ThemeGround.qml`,** one full-screen `ShaderEffect`, rendered at half resolution through a layer to keep the TV's GPU light.
   - It sits behind everything the home draws: in PsHome, under `ambience` and `backdrop`.
   - The glass copy (`GlassContext`) is taken from a container holding the ground and the backdrop, so tiles frost the eclipse.
   - The colour wash stays off while the ground is a theme's, because the eclipse has its own colours.
7. **The morph** happens when the backdrop goes from a picture to nothing (tabs focused, Apps), or back. It replaces the 1 s fade between them.
   - `morph.frag` takes the picture and a progress, and pulls the picture toward the theme's `morph` point (the sphere), shrinking and dimming it. Its last light tints toward `colors.accent` until it vanishes into the rim. The reverse grows the picture out of that point.
   - It lasts 900 ms, OutCubic in and InOutCubic out, as one authored moment.
   - Between two pictures, the existing fade stays.
   - With reduced motion it's a 300 ms fade.
   - Classic (no `morph`) keeps the fade.
8. **The start animation follows the theme.**
   - With a ground shader, BootSequence draws the theme's ground, driving `intro` 0→1 over the first 1.8 s (for Eclipse, the rim lights up). The mark reveals over it, and the theme's `boot` sound plays.
   - It then hands over without fading to ink: the picker and the home draw the same ground, so the screen never goes black between them.
   - Classic keeps today's sequence.
   - The ksplash before it stays ink.
9. **The profile picker** draws the theme's ground instead of its ink Rectangle. Its aura is kept but toned down: alpha ×0.5, so it reads as light from the avatar and not a second wash. All its content and motion stay. Classic keeps today's ink.
10. **Theme sounds** replace PsSounds' files when the theme names them. A theme that names none uses the console's.
11. **Developers get `docs/themes.md`, a template theme and a checker.**
    - The template is `shell/themes/template/`: `theme.json` and a minimal ground shader.
    - The checker is `tools/make-theme.sh <dir>`. It compiles `ground.frag` to `.qsb` with the same `qsb` flags, and validates `theme.json` with the same rules as the helper.

## PS4 level (added 2026-11-30, Iheb: "add what we are missing")

12. **Grounds of three kinds.** `ground.kind` is `"shader"` (default when `shader` is given), `"image"` or `"video"`.
    - An image is drawn cropped to fill.
    - A video loops muted, with `ground.poster` shown while it loads and in its place with reduced motion or while the home is hidden.
    - Videos: H.264 or VP9 in MP4/WebM, played through QtMultimedia (FFmpeg backend, installed).
    - The morph point applies to all three kinds.
13. **Reactive grounds.** The shader contract grows three uniforms after `resolution`:
    - `vec2 focusAt`: the focused tile's centre, 0..1, y down, eased over 400 ms;
    - `float tab`: the tab index, eased;
    - `float pulse`: 1 on each focus move, decaying to 0 over 600 ms.

    The home feeds them. Eclipse's rim light leans toward the focus and brightens a little on each pulse.
14. **Background music.**
    - `music` is a looped track in the theme. It plays only while the home or the profile picker shows, never over a game, an app or Playpex TV.
    - It fades in over 1.5 s and out over 0.8 s.
    - Settings has "Theme music" (on/off, default on) and its volume (default 40%).
15. **Interface colours.**
    - `colors.accent` replaces the console's amber everywhere amber is used: progress bars, the caret, caps lock, the Done underline, running dots and so on. Focus stays white.
    - `colors.glass` tints the frosted panes.
    - An accent with less than 3:1 contrast against `colors.ground` is refused, and amber is kept.
16. **Icon sets.**
    - A theme's `icons/<name>.svg` replaces the console's icon of that name: the tabs, quick settings, the overlay's controls, and the Apps glyphs (`sys-<glyph>`).
    - Any icon it doesn't have stays the console's.
    - Icons follow the console's grid (24, stroke 1.75, round ends), documented for makers.
17. **A preview gallery.** Settings › Display › Theme opens a row of theme cards. Each shows its `preview.png` (else its ground and accent colours), its name and its author.
    - A applies, and the current theme is marked.
    - X removes a theme the user installed.
18. **One-file themes.** A `.playpex-theme` file is a zip of a theme folder.
    - Opening one in Files asks "Install the theme <name>?" and installs it for the TV user.
    - `playpex-themes install` checks it first: no path leaving the folder, 200 MB at most, a valid `theme.json`, and the files it names present.
    - Makers pack one with `tools/make-theme.sh --pack <dir>`.
19. **Per-profile themes.**
    - A profile's theme is stored on the Playpex server as its setting `client.console.theme` (the server keeps `client.*` keys per profile; no server change).
    - The console's own choice (`Plasmoid.configuration.theme`) is the theme before anyone signs in, and for profiles without one.
    - Choosing a profile switches to its theme. The Theme setting sets the signed-in profile's.

## Non-goals

- A theme store, or downloading themes from the internet.
- Themes changing layout or fonts.
- A shader in Watch: Iheb rejected it. Watch's titles keep their backdrops, and the ground only shows where there's no picture.

## Left to the builder

- Exact morph easing curves within the stated durations.
- The Eclipse shader's port details (the GLSL ES 3.00 attempt on the canvas, ported to 440).
- The checker's messages.
