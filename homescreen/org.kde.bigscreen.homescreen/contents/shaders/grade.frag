#version 440
// Playpex's backdrop grade, as its CSS filter (apps/tv/src/app/app.component.scss):
// saturate(0.9) contrast(0.8) brightness(0.9), applied in that order with the
// CSS filter formulas (Filter Effects spec); then, when useMask is 1, its
// alpha multiplied by maskSource's (the item's fade). Compiled to grade.frag.qsb with
// tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float saturation;
    float contrast;
    float brightness;
    float useMask;
};

layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D maskSource;

void main() {
    vec4 p = texture(source, qt_TexCoord0);
    // premultiplied in, straight colour for the filter
    vec3 c = p.a > 0.0 ? p.rgb / p.a : vec3(0.0);
    float s = saturation;
    mat3 sat = mat3(
        0.213 + 0.787 * s, 0.213 - 0.213 * s, 0.213 - 0.213 * s,
        0.715 - 0.715 * s, 0.715 + 0.285 * s, 0.715 - 0.715 * s,
        0.072 - 0.072 * s, 0.072 - 0.072 * s, 0.072 + 0.928 * s);
    c = clamp(sat * c, 0.0, 1.0);
    c = clamp((c - 0.5) * contrast + 0.5, 0.0, 1.0);
    c = clamp(c * brightness, 0.0, 1.0);
    float m = useMask > 0.5 ? texture(maskSource, qt_TexCoord0).a : 1.0;
    fragColor = vec4(c * p.a, p.a) * (qt_Opacity * m);
}
