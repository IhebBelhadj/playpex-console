#version 440
// The boot sequence's mark: drawn in from left to right behind a soft edge
// of light (reveal), then lit by a diagonal sheen (sheen). Compiled to
// mark.frag.qsb by tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float reveal;     // 0 → nothing, 1 → all of it (the edge goes a little past)
    float sheen;      // where the sheen's centre is, along the diagonal (-0.3 … 1.3)
    float glow;       // how bright the light at the edge is
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 p = texture(source, qt_TexCoord0);
    float x = qt_TexCoord0.x;
    const float soft = 0.08;
    // what has been drawn: left of the edge, fading in over `soft`
    float drawn = smoothstep(reveal, reveal - soft, x);
    // the light at the edge: a narrow band just behind it
    float edge = exp(-pow((x - (reveal - soft * 0.5)) / (soft * 0.45), 2.0)) * glow;
    // the sheen: a diagonal band
    float d = x * 0.8 + qt_TexCoord0.y * 0.35;
    float band = exp(-pow((d - sheen) / 0.09, 2.0)) * 0.55;
    vec3 light = vec3(1.0, 0.97, 0.88) * (edge + band) * p.a;
    float a = p.a * drawn;
    fragColor = vec4(p.rgb * drawn + light * drawn, a) * qt_Opacity;
}
