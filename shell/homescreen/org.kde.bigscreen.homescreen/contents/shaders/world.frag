#version 440
// The console's world (docs/superpowers/specs/2026-11-30-console-world-design.md),
// "the lacquer": a dark room, and the home standing on a still, polished black
// floor. The room has one soft warm key light, high on the right, breathing
// slowly. The UI touches the floor: the row and its buttons are mirrored in
// it, the focused tile pools light on it, each move sends one ripple across
// it, a tab change glides the key light. At rest the only motion is a faint
// shimmer in the reflection, as on still water. Drawn at the window's own
// resolution, every frame. Compiled to world.frag.qsb with tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;        // seconds
    float intro;       // 0: the room dark, 1: lit
    vec2 resolution;   // pixels
    vec4 accent;       // the theme's accent (the focus pool's tint)
    vec4 glow;         // the key light's hottest colour
    vec4 focusRect;    // the focused item, screen uv (x, y, w, h), y down
    float focusGlow;   // 0..1
    vec2 pulseOrigin;  // screen uv, y down
    float pulse;       // 1 on a move (2 on a launch), decaying to 0
    float tab;         // the tab's index, eased
    vec4 uiRect;       // the home's content (row to buttons), screen uv; w 0: none
    vec4 artRect;      // the backdrop picture, screen uv
    float morph;       // 0..1
    float morphDir;    // 1: into the world, -1: out of it
    float hasArt;      // 1 when `art` holds a picture
};

layout(binding = 1) uniform sampler2D ui;
layout(binding = 2) uniform sampler2D art;

const vec3 INK = vec3(0.0784);            // #141414
const vec3 LACQUER = vec3(0.059, 0.059, 0.067);
const vec3 KEY = vec3(0.949, 0.808, 0.522); // #F2CE85

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

// the key light on the wall: a wide soft glow, high on the right, gliding with the tab
float keyLight(vec2 s, float asp) {
    vec2 at = vec2(0.86 - tab * 0.11, -0.08);
    vec2 d = (s - at) * vec2(asp, 1.0);
    float breathe = 1.0 + 0.07 * sin(time * 0.45);
    return exp(-dot(d, d) * 1.6) * breathe;
}

void main() {
    vec2 s = qt_TexCoord0;                         // screen uv, y down
    float asp = resolution.x / resolution.y;
    float px = 1.0 / resolution.y;
    bool hasUi = uiRect.z > 0.0;
    float foot = hasUi ? uiRect.y + uiRect.w : 0.70; // where the home stands
    float horizon = foot + 0.035;                  // where the floor begins

    float light = intro;
    vec3 tint = mix(vec3(1.0), accent.rgb, 0.25);
    vec2 fc = focusRect.xy + focusRect.zw * 0.5;   // the focused tile's centre

    vec3 col;
    if (s.y < horizon) {
        // ── the wall ──
        col = INK + KEY * keyLight(s, asp) * 0.075 * light;
        // a faint warmth behind the focused tile
        vec2 dh = (s - fc) * vec2(asp, 1.0);
        col += tint * exp(-dot(dh, dh) * 14.0) * 0.022 * focusGlow * light;
        // the floor's far edge catching the key light
        float edge = exp(-abs(s.y - horizon) / (2.5 * px)) * keyLight(vec2(s.x, 0.0), asp);
        col += mix(KEY, glow.rgb, 0.5) * edge * 0.10 * light;
    } else {
        // ── the floor: polished black, a still surface ──
        float depth = s.y - horizon;               // 0 at the edge, growing toward the viewer
        float fresnel = exp(-depth * 5.5);

        // the ripple: one ring from where the focused tile stands, flattened by perspective
        // pulse decays as (1 − t)² (OutQuad): its root is the time left, linear,
        // so the ring travels at a steady pace and fades as it goes
        float norm = sqrt(clamp(pulse > 1.0 ? pulse * 0.5 : pulse, 0.0, 1.0));
        float amp = pulse > 1.0 ? 1.8 : 1.0;
        vec2 o = vec2(pulseOrigin.x, horizon);
        vec2 q = vec2((s.x - o.x) * asp, depth * 3.4);
        float r = length(q);
        float radius = (1.0 - norm) * 0.9;
        float ring = exp(-pow((r - radius) / 0.05, 2.0)) * norm * amp;
        vec2 wave = (r > 1e-4 ? q / r : vec2(0.0)) * sin((r - radius) * 110.0) * ring * 0.010;

        // the shimmer of a still surface (slow, faint: alive, never a pattern)
        vec2 sh = vec2(vnoise(vec2(s.x * 14.0, depth * 60.0 + time * 0.45)),
                       vnoise(vec2(s.x * 14.0 + 7.3, depth * 60.0 - time * 0.36))) - 0.5;
        vec2 shimmer = sh * vec2(0.003, 0.0055) * min(1.0, depth * 25.0);

        vec2 disp = shimmer + vec2(wave.x / asp, wave.y);

        col = LACQUER;
        // the wall's light, mirrored
        vec2 mw = vec2(s.x + disp.x, horizon - depth * 1.1 + disp.y);
        col += KEY * keyLight(mw, asp) * 0.075 * fresnel * 0.9 * light;

        // the home, mirrored: softer as it goes, a few taps down the surface
        if (hasUi) {
            float my = foot - (s.y - foot);
            vec2 base = vec2((s.x + disp.x - uiRect.x) / uiRect.z, (my + disp.y - uiRect.y) / uiRect.w);
            float spread = 0.004 + depth * 0.05;
            vec3 refl = vec3(0.0);
            float wsum = 0.0;
            for (int i = -2; i <= 2; i++) {
                float w = 1.0 - abs(float(i)) * 0.3;
                vec2 uv = base + vec2(0.0, float(i) * spread);
                float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
                vec4 t = texture(ui, clamp(uv, 0.0, 1.0)) * inside;
                refl += t.rgb * w;                  // premultiplied
                wsum += w;
            }
            col += refl / wsum * 0.20 * fresnel * light;
        }

        // the focused tile's light, pooled on the floor below it
        vec2 dp = vec2((s.x - fc.x) * asp, depth * 2.6);
        col += tint * exp(-dot(dp, dp) * 9.0) * 0.065 * focusGlow * light;

        // the ripple's crest catches the light
        col += mix(KEY, glow.rgb, 0.6) * ring * max(0.0, sin((r - radius) * 110.0)) * 0.09 * light;
    }

    // a whisper of grain, fixed (no banding in the dark gradients; it never crawls)
    col += (hash(floor(s * resolution)) - 0.5) * 0.006;
    fragColor = vec4(max(col, vec3(0.0)), 1.0) * qt_Opacity;
}
