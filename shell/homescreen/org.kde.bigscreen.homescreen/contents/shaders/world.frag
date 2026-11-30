#version 440
// The console's world (docs/superpowers/specs/2026-11-30-console-world-design.md):
// a dark sphere half off the right edge of an ink room. Its corona is alive:
// light flows round the rim, filaments lift off it and fall back, dust drifts
// in two depths. Drawn at the window's own resolution, every frame.
// The UI's uniforms (focus, pulse, tab, ui, art, morph) are declared here once
// and used from the console world plan's Tasks 2 and 3.
// Compiled to world.frag.qsb with tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;        // seconds
    float intro;       // 0: the room dark, 1: the world lit
    vec2 resolution;   // pixels
    vec4 accent;       // the theme's accent (embers, the focus light's tint)
    vec4 glow;         // the rim's hottest light
    vec4 focusRect;    // the focused item, screen uv (x, y, w, h), y down
    float focusGlow;   // 0..1
    vec2 pulseOrigin;  // screen uv, y down
    float pulse;       // 1 on a move (2 on a launch), decaying to 0
    float tab;         // the tab's index, eased
    vec4 uiRect;       // the row, screen uv
    vec4 artRect;      // the backdrop picture, screen uv
    float morph;       // 0..1
    float morphDir;    // 1: into the world, -1: out of it
    float hasArt;      // 1 when `art` holds a picture
};

layout(binding = 1) uniform sampler2D ui;
layout(binding = 2) uniform sampler2D art;

const vec3 INK = vec3(0.0784);
const vec3 RIM = vec3(0.949, 0.808, 0.522);   // #F2CE85

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {   // 4 octaves
    float s = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
    return s;
}

// one layer of dust: sparse soft points drifting
float dust(vec2 p, float scale, vec2 drift, float seed) {
    vec2 q = p * scale + drift;
    vec2 cell = floor(q), f = fract(q) - 0.5;
    float h = hash(cell + seed);
    if (h < 0.86) return 0.0;
    vec2 o = vec2(hash(cell + seed + 3.1), hash(cell + seed + 7.7)) - 0.5;
    float d = length(f - o * 0.6);
    float twinkle = 0.6 + 0.4 * sin(time * (0.7 + h * 1.3) + h * 40.0);
    return smoothstep(0.08, 0.0, d) * twinkle * (h - 0.86) * 7.0;
}

void main() {
    vec2 frag = vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y) * resolution;
    vec2 p = (frag - 0.5 * resolution) / resolution.y;
    float asp = resolution.x / resolution.y;
    float px = 1.0 / resolution.y;

    // the world, half off the right edge
    vec2 c = vec2(asp * 0.5 + 0.12, 0.02);
    float R = 0.5;
    vec2 v = p - c;
    float d = length(v);
    float a = atan(v.y, v.x);
    float edge = d - R;
    vec2 dir = v / max(d, 1e-4);

    // a direction-vector noise domain round the rim (no seam where atan wraps)
    float spin = time * 0.25 + tab * 0.8;
    vec2 ring = vec2(cos(a - spin), sin(a - spin));

    // the light source behind it, travelling slowly: where the rim is brightest
    float lightA = 2.55 + 0.6 * sin(time * 0.11);
    float sweep = 0.5 + 0.5 * cos(a - lightA);
    sweep = sweep * sweep;

    // the corona: warped noise flowing round the rim and out from it
    float out_ = max(edge, 0.0);
    vec2 cp = ring * 2.4 + vec2(out_ * 9.0 - time * 0.35, out_ * 3.0);
    vec2 warp = vec2(fbm(cp + time * 0.1), fbm(cp + vec2(5.2, 1.3) - time * 0.08));
    float flow = fbm(cp + warp * 1.6);
    float corona = exp(-out_ * 7.5) * step(0.0, edge) * (0.25 + 0.75 * sweep) * (0.45 + 1.1 * flow);

    // filaments: tongues of light that lift off the rim and fall back (2-4 s)
    float fa = fbm(ring * 5.0 + vec2(time * 0.12, 0.0));
    float rise = 0.5 + 0.5 * sin(time * (1.6 + fa * 1.4) + fa * 12.0);
    float reach = smoothstep(0.52, 0.78, fa) * (0.05 + 0.11 * rise);
    float strand = smoothstep(0.35, 0.9, vnoise(vec2(a * 70.0, out_ * 4.0 - time * 0.6)));
    float filament = exp(-out_ / max(reach, 0.004)) * step(0.0, edge) * strand * (0.3 + 0.7 * sweep);

    // the rim: one thin line, sharp at any resolution
    float lineW = max(1.2 * px, 0.0015);
    float rimLine = exp(-edge * edge / (lineW * lineW)) * (0.3 + 0.7 * sweep) * (0.85 + 0.3 * flow);

    float light = intro;
    vec3 hot = glow.rgb;
    vec3 col = INK;
    col += mix(RIM, hot, sweep * 0.5) * corona * 0.34 * light;
    col += mix(RIM, hot, 0.6) * filament * 0.5 * light;
    col += mix(RIM, hot, sweep) * rimLine * 1.1 * light;

    // dust in two depths, faint, sliding with the tab (parallax)
    float dl = dust(p + vec2(tab * 0.04, 0.0), 26.0, vec2(time * 0.010, time * 0.004), 1.0)
             + 0.7 * dust(p + vec2(tab * 0.024, 0.0), 44.0, vec2(time * 0.006, time * 0.002), 9.0);
    col += RIM * dl * 0.09 * light * (1.0 - smoothstep(R - 0.02, R, d));

    // the world's face: a shade under the room, its limb catching a little light
    float inside = 1.0 - smoothstep(R - px, R + px, d);
    float limb = smoothstep(R - 0.08, R, d) * inside * (0.3 + 0.7 * sweep);
    vec3 face = INK * mix(1.0, 0.5, light) + RIM * limb * 0.05 * light;
    col = mix(col, face, inside);

    // soft roll-off of the highlights (never a hard clip), and a whisper of grain
    vec3 base = mix(INK, face, inside);
    col = base + (1.0 - exp(-max(col - base, vec3(0.0)) * 1.6)) * (vec3(1.0) - base) * 0.95;
    col += (hash(frag + fract(time) * 91.0) - 0.5) * 0.006;
    fragColor = vec4(max(col, vec3(0.0)), 1.0) * qt_Opacity;
}
