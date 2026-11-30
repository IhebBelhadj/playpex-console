// Eclipse (docs/themes.md): a dark world half off the right edge, a thin line
// of warm light travelling slowly round its rim, a soft corona. The rim lights
// up as intro goes 0 to 1 (the start animation). The light leans toward the
// focused item (within half a radian of its own travel) and brightens a little
// on each move (pulse).
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float intro;
    vec2 resolution;
    vec2 focusAt;
    float tab;
    float pulse;
    vec4 rim;
    vec4 hot;
    float size;
    float glow;
};

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 grad(vec2 i) { float a = hash(i) * 6.28318; return vec2(cos(a), sin(a)); }
float gnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p), u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    return mix(mix(dot(grad(i), f), dot(grad(i + vec2(1, 0)), f - vec2(1, 0)), u.x),
               mix(dot(grad(i + vec2(0, 1)), f - vec2(0, 1)), dot(grad(i + vec2(1, 1)), f - vec2(1, 1)), u.x), u.y);
}

void main() {
    vec2 frag = vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y) * resolution;
    vec2 p = (frag - 0.5 * resolution) / resolution.y;
    float asp = resolution.x / resolution.y;
    vec3 ink = vec3(0.0784);
    // the world, just off the right edge
    vec2 c = vec2(asp * 0.5 + 0.12, 0.02);
    float R = 0.5 * size;
    vec2 v = p - c;
    float d = length(v);
    float a = atan(v.y, v.x);
    // the light behind it, travelling slowly round the rim, leaning toward the focus
    float travel = 2.6 + 0.35 * sin(time * 0.05);
    vec2 f = (vec2(focusAt.x, 1.0 - focusAt.y) - 0.5) * vec2(asp, 1.0) - c;
    float toward = atan(f.y, f.x);
    float lean = clamp(atan(sin(toward - travel), cos(toward - travel)), -0.5, 0.5);
    float sweep = 0.5 + 0.5 * cos(a - (travel + lean));
    sweep = sweep * sweep * sweep;
    float edge = d - R;
    float rimLine = exp(-edge * edge / 0.000012) * (0.25 + 0.75 * sweep) * (1.0 + 0.15 * pulse);
    float corona = exp(-max(edge, 0.0) * 11.0) * step(0.0, edge) * (0.05 + 0.95 * sweep) * 0.28;
    vec2 dir = v / max(d, 1e-4);
    float wisps = gnoise(dir * 2.2 + vec2(d * 5.0 - time * 0.04, 0.0)) * 0.5 + 0.5;
    corona *= 0.7 + 0.6 * wisps;
    float light = intro * glow;
    vec3 col = ink + mix(rim.rgb, hot.rgb, sweep * 0.6) * (rimLine * 0.9 + corona) * light;
    // the world's face: a shade under the room
    // a soft edge of about a pixel and a half (no stairs at half resolution)
    float px = 1.5 / resolution.y;
    float inside = 1.0 - smoothstep(R - px, R + px, d);
    col = mix(col, ink * 0.55, inside);
    vec3 base = ink * (1.0 - inside * 0.45);
    col = base + (1.0 - exp(-max(col - base, vec3(0.0)) * 1.5));
    col += (hash(frag + floor(time * 24.0)) - 0.5) * 0.012;
    fragColor = vec4(max(col, vec3(0.0)), 1.0) * qt_Opacity;
}
