#version 440
// A backdrop in depth (PlaypexBackdrop's slots): the picture moved by its
// depth map (playpex-depth: white near, black far), so the near parts travel
// and grow more than the far ones as the camera drifts and pushes in.
//
//   crop      the part of the picture shown (PreserveAspectCrop): xy its
//             top-left, zw its size, in the picture's uv
//   zoom      the slow push-in, 0 → 0.13 (Playpex's 1 → 1.13)
//   shift     the camera, sideways, in the shown part's uv: what is at the
//             depth `focal` stays, nearer goes with it, farther against it
//   dolly     how much more the near grows than the far as it zooms
//   depthMix  0 = flat (no depth map yet: the plain zoom), 1 = full depth
//
// Each pixel looks up where it comes from, refined a few times (the source's
// depth decides how far it moved). Five small texture reads a pixel.
// Compiled to depth.frag.qsb with tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 crop;
    vec2 shift;
    float zoom;
    float dolly;
    float focal;
    float depthMix;
};

layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D depthMap;

void main() {
    vec2 p = qt_TexCoord0 - 0.5;
    // with depth, a little extra zoom keeps the edges covered as it moves
    float base = 1.0 + zoom + 0.035 * depthMix;
    vec2 uv = qt_TexCoord0;
    for (int i = 0; i < 4; i++) {
        // the very nearest (a hand, a gun barrel) held back: they'd smear
        float d = min(texture(depthMap, crop.xy + clamp(uv, 0.0, 1.0) * crop.zw).r, 0.85);
        float k = (d - focal) * depthMix;
        uv = 0.5 + p / (base + zoom * dolly * k) - shift * k;
    }
    fragColor = texture(source, crop.xy + clamp(uv, 0.0, 1.0) * crop.zw) * qt_Opacity;
}
