#version 440
// The console's world (docs/superpowers/specs/2026-11-30-console-world-design.md):
// the black hole. A dark world half off the right edge, a thin warm rim light
// gliding slowly along its edge, a soft corona breathing. Calm: no noise, no
// rays. It answers the UI a little: the rim's light leans toward the focus and
// brightens on each move.
//
// It owns the background when nothing else has a picture (`morph`, the cover:
// 1 it owns, 0 it yields completely: plain ink under a game's picture). Between
// the two, the picture (`art`) is drawn here, through the event horizon: a
// bright line that closes from beyond the screen onto the sphere as the
// black hole takes the background back (the picture inside squeezed toward it,
// spiralling, dimming, gone), and opens out of it as a picture takes it. The
// horizon ripples as it moves: the picture rings like water near it, and three
// echoes trail it. When the black hole lands it gulps (`wake`): it swells
// fast, its rim flashing, and settles back slowly.
// It has depth: as the focus moves up to the tabs and quick settings, the
// camera pulls back a step at a time (`depth`), and comes back with it.
// When an app with no art opens, it grows over the whole screen (`engulf`)
// and the app starts from inside it.
// The boot and "Choose a profile" place it themselves (`hole`): born at the
// mark's heart, it eats the mark (`mark`, `eat`): the mark falls in, turning a
// little, heats to white near the edge and dissolves, the rim burning while
// it feeds; then it sits behind the focused profile, and leans back to the
// right edge as a profile is chosen.
// Drawn at the window's own resolution, every frame.
// Compiled to world.frag.qsb with tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;        // seconds
    float intro;       // 0: the room dark, 1: lit
    vec2 resolution;   // pixels
    vec4 accent;       // the theme's accent
    vec4 glow;         // the rim's hottest light
    vec4 focusRect;    // the focused item, screen uv (x, y, w, h), y down
    float focusGlow;   // 0..1: how much the light leans
    vec2 pulseOrigin;  // screen uv, y down
    float pulse;       // 1 on a move (2 on a launch), decaying to 0
    float depth;       // how far the camera has pulled back: 0 a section, 1 the tabs, 2 quick settings
    vec4 uiRect;       // unused
    vec4 artRect;      // the backdrop picture, screen uv
    float morph;       // the cover: 1 the black hole owns, 0 it yields
    float wake;        // the gulp after the black hole lands: 0 → 1, linear; 1 none
    float hasArt;      // 1 while the picture is handed over here
    float engulf;      // 0 at rest, 1: it has grown over the whole screen (an app with no art opening)
    vec4 hole;         // placed: xy its centre (screen uv), z its radius (of the screen's height), w 1; w 0: at rest
    float eat;         // the mark falling in: 0 → 1; 1 none
    float markFall;    // how far it falls (of the screen's height)
    vec4 markRect;     // the mark's box, screen uv
    float hasMark;     // 1 while the mark is drawn here
};

layout(binding = 1) uniform sampler2D ui;
layout(binding = 2) uniform sampler2D art;
layout(binding = 3) uniform sampler2D mark;

const vec3 INK = vec3(0.0784);               // #141414
const vec3 RIM = vec3(0.949, 0.808, 0.522);  // #F2CE85

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

// screen uv (y down) → the shader's plane (y up, height 1, centred), and back
vec2 toPlane(vec2 s, float asp) { return vec2((s.x - 0.5) * asp, 0.5 - s.y); }
vec2 toScreen(vec2 p, float asp) { return vec2(p.x / asp + 0.5, 0.5 - p.y); }

void main() {
    vec2 s = qt_TexCoord0;
    float asp = resolution.x / resolution.y;
    float px = 1.0 / resolution.y;
    vec2 p = toPlane(s, asp);

    // the world, half off the right edge
    // depth: the camera pulls back, so the world shrinks into the right edge it
    // sits on (less of it shows each step); life: it floats (a slow drift) and
    // breathes (its size, ±0.6%, ~11 s)
    float zoom = 1.0 - 0.09 * depth;
    vec2 edgeMid = vec2(asp * 0.5, 0.0);
    vec2 c = edgeMid + (vec2(0.12, 0.02 + 0.006 * sin(time * 0.37))) * zoom;
    // the gulp: up to +7% in ~80 ms, then a long, heavy settle (no wobble)
    float wk = clamp(wake, 0.0, 1.0);
    float gulp = (1.0 - exp(-wk * 25.0)) * pow(1.0 - wk, 2.5) / 0.705;
    float R = 0.62 * zoom * (1.0 + 0.07 * gulp) * (1.0 + 0.006 * sin(time * 0.57));
    // engulf: it grows until its face covers the farthest corner
    float reach = max(length(toPlane(vec2(0.0, 0.0), asp) - c), length(toPlane(vec2(0.0, 1.0), asp) - c)) * 1.03;
    R = mix(R, reach, clamp(engulf, 0.0, 1.0));
    // placed by the boot or the picker
    if (hole.w > 0.5) {
        c = toPlane(hole.xy, asp);
        R = hole.z * (1.0 + 0.07 * gulp);
    }
    vec2 v = p - c;
    float d = length(v);
    float a = atan(v.y, v.x);
    float edge = d - R;

    float cover = clamp(morph, 0.0, 1.0);
    float presence = smoothstep(0.0, 1.0, cover);   // how much of the black hole shows
    float light = intro * presence;

    // the rim's light: gliding to and fro (±0.5 rad, ~18 s), leaning toward the focus
    float glide = 2.6 + 0.5 * sin(time * 0.35);
    vec2 fc = toPlane(focusRect.xy + focusRect.zw * 0.5, asp) - c;
    float toward = atan(fc.y, fc.x);
    float lean = clamp(atan(sin(toward - glide), cos(toward - glide)), -0.45, 0.45) * focusGlow * step(1e-4, focusRect.z);
    float sweep = 0.5 + 0.5 * cos(a - (glide + lean));
    sweep = sweep * sweep * sweep;
    float breathe = 1.0 + 0.06 * sin(time * 0.7);
    // feeding: the rim burns hotter while the mark crosses it
    float feed = hasMark > 0.5 ? sin(3.14159 * pow(clamp(eat, 0.0, 1.0), 1.4)) : 0.0;
    float lift = 1.0 + 0.15 * min(pulse, 1.0) + 1.2 * gulp + 1.6 * feed;

    // the rim: one thin line, sharp at any resolution; the corona: soft, no texture
    float lineW = max(1.1 * px, 0.0012);
    float rimLine = exp(-edge * edge / (lineW * lineW)) * (0.22 + 0.78 * sweep);
    float corona = exp(-max(edge, 0.0) * 10.0) * step(0.0, edge) * (0.05 + 0.95 * sweep) * 0.30 * breathe;
    float halo = exp(-max(edge, 0.0) * 3.0) * step(0.0, edge) * (0.3 + 0.7 * sweep) * 0.05 * breathe;

    // born from a point: no light until it has a size
    float born = smoothstep(0.0, 0.004, R);
    vec3 col = INK + mix(RIM, glow.rgb, sweep * 0.6) * (rimLine * 0.95 + corona + halo) * light * lift * born;

    // its face: a shade under the room (only where it shows)
    float inside = (1.0 - smoothstep(R - px, R + px, d)) * step(0.0005, R);
    float faceShade = mix(1.0, 0.55, presence * intro);
    col = mix(col, INK * faceShade, inside);

    // soft roll-off of the highlights
    vec3 base = INK * mix(1.0, faceShade, inside);
    col = base + (1.0 - exp(-max(col - base, vec3(0.0)) * 1.5)) * (vec3(1.0) - base);

    // ── the handover: the picture through the event horizon ──
    if (hasArt > 0.5) {
        // the horizon closes from beyond the farthest corner onto the rim
        float far = length(toPlane(vec2(0.0, 0.0), asp) - c) * 1.04;
        // as the animation drives it: no easing here, so the impact keeps its speed
        float k = cover;
        float Rh = mix(far, R, k);
        if (d < Rh) {
            // inside it, the picture: squeezed toward the sphere, spiralling as it falls
            float t = d / Rh;
            float swirl = 2.4 * k * (1.0 - t) * (1.0 - t);
            float cs = cos(swirl), sn = sin(swirl);
            vec2 w = vec2(cs * v.x - sn * v.y, sn * v.x + cs * v.y) * (far / Rh);
            // the picture rings like water near the moving horizon
            float hzIn = Rh - d;
            float ripple = sin(hzIn * 95.0 - k * 40.0) * exp(-hzIn * 4.5) * sin(3.14159 * k);
            w *= 1.0 + ripple * 0.05;
            vec2 src = toScreen(c + w, asp);
            vec2 uv = (src - artRect.xy) / artRect.zw;
            float inArt = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
            vec4 pic = texture(art, clamp(uv, 0.0, 1.0)) * inArt;      // premultiplied
            pic *= (1.0 - 0.55 * k) * (1.0 - smoothstep(0.82, 1.0, cover));
            // the picture over the room (the sphere's own face shows only once it's swallowed)
            col = pic.rgb + (inside > 0.5 ? col : INK) * (1.0 - pic.a);
        }
        // the horizon's line: brightest mid-way, a soft glow either side
        float hz = d - Rh;
        float bright = sin(3.14159 * k);
        float hzLine = exp(-hz * hz / (lineW * lineW * 2.5)) * 0.9 + exp(-abs(hz) * 60.0) * 0.18;
        // three echoes trailing it, each fainter and softer
        for (int i = 1; i <= 3; i++) {
            float off = hz - float(i) * 0.05;
            float ew = lineW * (2.0 + float(i) * 2.0);
            hzLine += exp(-off * off / (ew * ew)) * 0.7 / float(i);
        }
        col += mix(RIM, glow.rgb, 0.5) * hzLine * bright * intro;
    }

    // ── the mark, falling in ──
    // each pixel traced back to where its matter started: further out (it has
    // fallen), and a little behind in its orbit (the closer in, the faster it
    // turns); it heats near the edge, dissolves as it falls, and is gone
    // behind the edge
    if (hasMark > 0.5) {
        float e = clamp(eat, 0.0, 1.0);
        float ap = atan(v.y, v.x + 1e-5);
        float fallen = markFall * pow(e, 2.6);
        float r0 = d + fallen * (1.0 + 0.35 * e * exp(-d / 0.25));
        float spin = 1.6 * pow(e, 1.3) * pow(0.12 / max(d, 0.04), 0.9);
        float a0 = ap + spin;
        vec2 src = toScreen(c + r0 * vec2(cos(a0), sin(a0)), asp);
        vec2 muv = (src - markRect.xy) / markRect.zw;
        float inBox = step(0.0, muv.x) * step(muv.x, 1.0) * step(0.0, muv.y) * step(muv.y, 1.0);
        vec4 m = texture(mark, clamp(muv, 0.0, 1.0)) * inBox;     // premultiplied
        float near = exp(-max(edge, 0.0) / 0.045);
        float heat = clamp(smoothstep(0.1, 0.6, e) * near * 1.1, 0.0, 1.0);
        m.rgb = mix(m.rgb, vec3(1.0, 0.95, 0.86) * m.a * (1.15 + 0.6 * sweep), heat);
        m.rgb *= 1.0 + 0.5 * e;
        m *= 1.0 - smoothstep(0.2, 0.95, e);
        m *= smoothstep(R - 1.5 * px, R + px, d);
        col = col * (1.0 - m.a) + m.rgb;
        // the rim stays in front of what crosses it
        col += mix(RIM, glow.rgb, 0.6) * rimLine * light * lift * 0.8 * m.a;
    }

    // a whisper of grain, fixed per pixel (no banding; it never crawls)
    col += (hash(floor(s * resolution)) - 0.5) * 0.006;
    fragColor = vec4(max(col, vec3(0.0)), 1.0) * qt_Opacity;
}
