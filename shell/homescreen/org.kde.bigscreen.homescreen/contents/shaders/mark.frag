#version 440
// The boot sequence's mark as it strikes: white-hot as it lands, cooling to
// its gold (hot: 1 → 0), then a sheen crossing it once (sheen: where the
// band's centre is along the diagonal, -0.25 … 1.25; outside it, none).
// Compiled to mark.frag.qsb by tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float hot;
    float sheen;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 p = texture(source, qt_TexCoord0);                 // premultiplied
    float d = (qt_TexCoord0.x + qt_TexCoord0.y) * 0.5;
    float band = exp(-pow((d - sheen) / 0.07, 2.0)) * 0.75 * step(-0.2, sheen) * step(sheen, 1.2);
    vec3 c = p.rgb + vec3(1.0) * band * p.a;
    c = mix(c, vec3(1.0, 0.965, 0.902) * p.a, clamp(hot, 0.0, 1.0));
    fragColor = vec4(c, p.a) * qt_Opacity;
}
