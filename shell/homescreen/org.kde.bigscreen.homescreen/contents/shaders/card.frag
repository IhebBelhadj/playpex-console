#version 440
// A Watch card's picture (ui/watch/WatchCard.qml), as Playpex TV's px-card:
// saturate(saturation) (CSS filter formula), with rounded corners of `radius`
// pixels on a `size` pixel card. `crop` (x, y, w, h in texture coordinates)
// is the part of the picture that covers the card (ui/watch/cover.js). Compiled to card.frag.qsb with
// tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float saturation;
    float radius;
    vec2 size;
    vec4 crop;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 p = texture(source, crop.xy + qt_TexCoord0 * crop.zw);
    vec3 c = p.a > 0.0 ? p.rgb / p.a : vec3(0.0);
    float s = saturation;
    mat3 sat = mat3(
        0.213 + 0.787 * s, 0.213 - 0.213 * s, 0.213 - 0.213 * s,
        0.715 - 0.715 * s, 0.715 + 0.285 * s, 0.715 - 0.715 * s,
        0.072 - 0.072 * s, 0.072 - 0.072 * s, 0.072 + 0.928 * s);
    c = clamp(sat * c, 0.0, 1.0);
    // the rounded corners, antialiased over a pixel
    vec2 pos = qt_TexCoord0 * size;
    vec2 q = abs(pos - size * 0.5) - (size * 0.5 - vec2(radius));
    float d = length(max(q, 0.0)) - radius;
    float a = clamp(0.5 - d, 0.0, 1.0);
    fragColor = vec4(c * p.a, p.a) * (qt_Opacity * a);
}
