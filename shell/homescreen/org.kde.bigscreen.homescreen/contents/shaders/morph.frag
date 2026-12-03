#version 440
// The backdrop's picture pulled into a point (the theme's morph point: the
// eclipse's sphere) as progress goes 0 to 1: it shrinks toward the point, its
// light dims and warms to the accent, a circle closes on it, and it is gone.
// Run backwards, it grows out of the point. Compiled with tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;   // 0: the picture, 1: gone into the point
    vec2 point;       // the point, in the item (0 to 1, y down)
    float radius;     // the circle it closes to, in item heights
    float aspect;     // width / height
    vec4 accent;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    float t = clamp(progress, 0.0, 1.0);
    float e = t * t * (3.0 - 2.0 * t);
    // shrink toward the point
    float s = mix(1.0, 0.12, e);
    vec2 uv = point + (qt_TexCoord0 - point) / s;
    vec4 c = texture(source, uv);
    // the picture's own edges feather as it shrinks: no rectangle, a patch of light
    float border = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
    c *= smoothstep(0.0, 0.02 + 0.45 * e, border);
    // a circle closing on the point
    vec2 d = (qt_TexCoord0 - point) * vec2(aspect, 1.0);
    float far = length(vec2(aspect, 1.0)) * 1.2;
    float r = mix(far, radius, e);
    float soft = mix(0.25, 0.04, e);
    c *= 1.0 - smoothstep(r - soft, r, length(d));
    // its light dims and warms toward the accent, then it's gone
    float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    vec3 warm = accent.rgb * lum * 1.4;
    c.rgb = mix(c.rgb, warm, smoothstep(0.45, 1.0, t)) * (1.0 - 0.6 * e);
    c *= 1.0 - smoothstep(0.8, 1.0, t);
    fragColor = c * qt_Opacity;
}
