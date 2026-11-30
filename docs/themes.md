# Making a theme for Playpex Console

A theme changes how the console looks and sounds: what's behind the home, "Choose a profile" and the start animation, the colour that marks progress and the caret, the frosted panes, the icons, the sounds, and music on the home. It doesn't change the layout or the fonts.

The console comes with two themes: **Eclipse** (the default) and **Classic** (the console as it was before themes, with the wallpaper behind the home). You choose a theme in Settings › Display › Theme. Left and Right step through the themes; A opens the gallery.

## Start from the template

```sh
cp -r shell/themes/template ~/my-theme
# edit ~/my-theme/theme.json (at least "id" and "name") and ground.frag
tools/make-theme.sh ~/my-theme            # compiles ground.frag, checks it: "ok my-theme"
tools/make-theme.sh --pack ~/my-theme     # the same, then packs it: "ok my-theme (my-theme.playpex-theme)"
```

`--pack` writes `<id>.playpex-theme` in the current folder. Copy that one file to the console (a USB stick, a download) and open it in Files. The console asks "Install the theme …" and installs it for the TV's user. It then shows in Settings › Display › Theme.

## The folder

```
my-theme/
  theme.json          what the theme is (below)
  ground.frag         the ground's shader source (GLSL 440), for you
  ground.frag.qsb     what the console loads (tools/make-theme.sh makes it)
  preview.png         its card in the gallery, 16:9 (optional)
  sounds/*.wav        sounds that replace the console's (optional)
  music/*.ogg         music for the home (optional)
  icons/*.svg         icons that replace the console's (optional)
```

Every file `theme.json` names must be inside the folder. A path that leaves it (`..`, `/…`, `C:…`, a URL) makes the theme invalid.

## theme.json

```json
{
  "version": 1,
  "id": "my-theme",
  "name": "My theme",
  "author": "You",
  "colors": { "ground": "#141414", "accent": "#FFC107", "glow": "#FFFFFF", "glass": "#FFFFFF" },
  "ground": { "shader": "ground.frag.qsb", "speed": 1.0, "uniforms": { "tint": "#FFC107", "strength": 1.0 } },
  "morph": { "x": 0.93, "y": 0.47, "radius": 0.24 },
  "sounds": { "move": "sounds/move.wav" },
  "music": "music/home.ogg",
  "preview": "preview.png"
}
```

| Key | Type | Default | What it does |
|---|---|---|---|
| `version` | number | required | Must be `1`. |
| `id` | string | required | Lower-case letters, digits and dashes, starting with a letter or digit, at most 63 characters. A theme with the same id in a later folder replaces this one (see "Where themes live"). |
| `name` | string | the id | Shown in Settings and the gallery. |
| `author` | string | `""` | Shown under the name in the gallery. |
| `colors.ground` | `#rrggbb` | `#141414` | The theme's ground colour: the gallery card when there's no preview, and the colour the accent is checked against. |
| `colors.accent` | `#rrggbb` | `#FFC107` | Replaces the console's amber everywhere: progress bars, the caret, Caps Lock, running dots, "Current" in the gallery. It must have at least 3:1 contrast against `colors.ground`, or the console keeps its amber. Focus stays white. |
| `colors.glass` | `#rrggbb` | `#FFFFFF` | Tints the frosted panes (tiles, pills, cards) faintly. |
| `colors.glow` | `#rrggbb` | `#FFFFFF` | Kept for the theme's own use. The console doesn't read it yet. |
| `ground` | object or `null` | `null` | What's behind the home. `null` keeps the wallpaper, as Classic does. See "The ground". |
| `morph` | object or `null` | `null` | Where a game's picture goes when you leave it for the ground. See "The morph". Without it, the picture fades. |
| `sounds` | object | `{}` | Sounds that replace the console's, by name. See "Sounds". |
| `music` | path | none | A track that loops on the home. See "Music". |
| `preview` | path | `preview.png` if the folder has one | The gallery card. |

Colours may also be `#aarrggbb`. Keys the console doesn't know are ignored, so a theme made for a later console still loads.

## The ground

The ground fills the screen behind the home, "Choose a profile" and the start animation. Wherever a game's or a title's picture shows, the picture covers it. It is one of three kinds:

```json
"ground": { "kind": "shader", "shader": "ground.frag.qsb", "speed": 1.0, "uniforms": { … } }
"ground": { "kind": "image", "image": "ground.jpg" }
"ground": { "kind": "video", "video": "ground.webm", "poster": "poster.jpg" }
```

`kind` can be left out when `shader` is given.

- **Image:** cropped to fill the screen. A JPEG or PNG the size of the screen (1920×1080 or 3840×2160) is enough.
- **Video:** loops with no sound, cropped to fill the screen. It plays only while the home shows, and pauses behind an app or a game. The `poster` (optional) shows until the first frame, while it's paused, and in its place when the console's Reduce motion is on. Use H.264 in MP4 or VP9 in WebM, 1080p, at a low bit rate (a few Mbit/s). It loops forever, so make the last frame meet the first.
- **Shader:** a fragment shader the console runs every frame, at half the screen's resolution. It's the only code a theme has, and it follows the contract below.

### The shader contract

`ground.frag` is Vulkan-style GLSL 440, the way Qt Quick's `ShaderEffect` takes it. Its uniform block must start with these, in this order:

```glsl
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;        // seconds, at the theme's speed; still with Reduce motion
    float intro;       // 0 to 1 during the start animation, then 1
    vec2 resolution;   // the size it's drawn at, in pixels (half the screen)
    vec2 focusAt;      // the centre of what has the focus, 0 to 1, y down, eased over 400 ms
    float tab;         // the tab's index (Games 0, Watch 1, Apps 2), eased
    float pulse;       // 1 on each focus move, back to 0 in 600 ms
    // then the theme's own, in the order theme.json lists them
    vec4 tint;         // a colour in theme.json arrives as a vec4
    float strength;    // a number arrives as a float
};
```

- `time` runs at `ground.speed` (1 is real time). It stops while nobody sees the ground (an app in front), and with Reduce motion on.
- `intro` is your start animation: draw the ground's light multiplied by it, and the console's start animation lights your ground up from dark.
- `focusAt`, `tab` and `pulse` let the ground answer the controller. Eclipse's rim light leans toward the focus and brightens a little on each move. Keep the answer gentle: the ground is behind everything.
- The output must be **opaque** over the whole screen: `fragColor = vec4(colour, 1.0) * qt_Opacity`.
- Your uniforms can't use the console's names (`time`, `intro`, `resolution`, `focusAt`, `tab`, `pulse`, `source`, `qt_…`), nor a name the ground itself has (`x`, `y`, `z`, `width`, `height`, `opacity`, `visible`, `enabled`, `scale`, `rotation`, `clip`, `layer`, `status` and the like). Each must be a `#rrggbb` colour or a number.
- Keep it cheap. It runs at half resolution on a TV's GPU, every frame, under the whole interface. Avoid loops over many samples. Eclipse is a good measure.

`tools/make-theme.sh` compiles it with the console's own flags:

```sh
qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o ground.frag.qsb ground.frag
```

## The morph

When you move from a game (its picture fills the top of the screen) to somewhere without a picture (the tabs, Apps), the picture is pulled into a point of your ground and vanishes there. Coming back, it grows out of that point. `morph` names that point:

```json
"morph": { "x": 0.93, "y": 0.47, "radius": 0.24 }
```

`x` and `y` are a point on the screen, from 0 to 1 (`y` down). `radius` is the circle the picture closes to, in screen heights. Eclipse's point is its sphere, so the picture goes into the eclipse. Without `morph`, the picture fades as it did before themes. With Reduce motion on, it's always a short fade.

## Sounds

A theme can replace any of the console's sounds by naming a WAV file for it:

| Name | When |
|---|---|
| `move` | the focus moves |
| `row` | the focus moves to another row |
| `select` | A |
| `back` | B |
| `edge` | the focus can't go further |
| `open` | the Home overlay comes up |
| `swap` | going to an app that's already running, or back to the home |
| `launch` | an app or a game starts |
| `boot` | the start animation's chord |

The sounds a theme doesn't name stay the console's. Keep them short (under 200 ms, except `boot`) and quiet: they play on every press.

## Music

`music` is one track that loops while the home or "Choose a profile" shows. It rises over 1.5 s and falls away over 0.8 s when a game, an app or Playpex TV comes in front, and goes on from where it was when you come back. Settings › Display has "Theme music" (on or off) and "Music volume" (40% by default). Use Ogg Vorbis or MP3, and make it loop without a seam.

## Icons

A theme can replace the console's icons. Put `icons/<name>.svg` in the folder, and that icon is used instead of the console's. The console's own fills in any icon the theme doesn't have.

- The tabs: `games`, `watch`, `apps`.
- `download` (the Downloads chip and card).
- The system icons, used on tiles, buttons, pills and menus: `check drive edit file folder gamepad home image magnet more pause play plus restart search trash up` and `sys-add-game sys-app sys-bluetooth sys-brightness sys-display sys-downloads sys-files sys-folder sys-gamepad sys-globe sys-grid sys-image sys-library sys-media sys-music sys-phone sys-player sys-plugins sys-power sys-profile sys-sliders sys-speaker sys-store sys-system sys-terminal sys-video sys-volume sys-volume-muted sys-wifi`. The `sys-` icons are Apps' tiles and Quick settings.
- The Home overlay's controls: `ctl-profile ctl-search ctl-controller ctl-keyboard ctl-sound ctl-wifi ctl-edit ctl-settings ctl-screenshot`.

Most icons also have an `-ink` version, drawn in ink (`#141414`) for the white surface of a focused tile or pill: `games-ink`, `sys-globe-ink` and so on. Give both, or the focused one stays the console's.

Draw them like the console's: a 24×24 view box, strokes 1.75 wide with round ends and joins, no fill. White (`#FFFFFF`) for the plain version, ink for `-ink`. Names are lower-case letters, digits and dashes.

## Where themes live

| Folder | Who puts themes there |
|---|---|
| the console's own (`contents/themes/` in the home) | the console: Eclipse, Classic |
| `/usr/local/share/playpex-console/themes/<id>/` | the system (an installer, by hand with sudo) |
| `~/.local/share/playpex-console/themes/<id>/` (the TV user's) | Files, when you open a `.playpex-theme`; or copied by hand |

A theme in a later folder replaces one with the same id in an earlier folder (the user's over the system's over the console's). Themes installed from Files can be removed in the gallery with X. The console's and the system's can't be removed there.

On a development machine, list what the console would see:

```sh
shell/themes/playpex-themes list shell/homescreen/org.kde.bigscreen.homescreen/contents/themes
```

## Each profile its own

The theme you choose while signed in to a profile is that profile's. It's kept on the Playpex server as the profile's setting `client.console.theme`, so it follows the profile. The console's own choice is the theme before anyone signs in, and for profiles that haven't chosen one. Choosing a profile switches to its theme.

## What's checked, and what a broken theme does

The console checks every theme when it lists them (when the home starts and each time Settings opens). It checks:

- that `theme.json` is JSON and `version` is 1;
- the id;
- the colours;
- the ground's kind and its file;
- the uniforms' names and values (numbers must be real numbers: no `NaN`, no `Infinity`);
- the morph's numbers;
- that every file named exists inside the folder.

A theme that fails isn't shown, and the others still are. The id `classic` is the console's own: another theme can't take it. `tools/make-theme.sh` runs the same checks and prints the reason (for example `ground.shader (ground.frag.qsb) is missing`).

If the chosen theme is missing or broken, the console uses Classic. A ground that fails on screen (a `.qsb` that doesn't load) is set aside the same way, until the console restarts. A shader that loads but draws wrongly isn't caught. Try your theme on the console before you share it.

Installing a `.playpex-theme` refuses a file with:

- a path leaving its folder;
- a link;
- more than 200 MB unpacked or more than 4096 files;
- no `theme.json`;
- anything that fails the checks above.

An install that fails leaves the theme that was there before.
