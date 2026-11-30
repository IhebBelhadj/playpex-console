// A theme's ground (docs/themes.md, "The shader contract"): the whole
// screen, opaque, drawn at half resolution every frame. This one: a soft
// light in `tint`, breathing slowly, lit up by the start animation (`intro`).
// Compile and check with tools/make-theme.sh <this folder>.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // set by the console, in this order
    float time;        // seconds, at the theme's speed; still with reduced motion
    float intro;       // 0 to 1 during the start animation, then 1
    vec2 resolution;   // pixels
    vec2 focusAt;      // the focused tile's centre, 0 to 1, y down
    float tab;         // the tab's index, eased
    float pulse;       // 1 on each focus move, back to 0 in 600 ms
    // the theme's own, in theme.json's order (colours as vec4, numbers as float)
    vec4 tint;
    float strength;
};

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = (vec2(uv.x, 1.0 - uv.y) - 0.5) * vec2(resolution.x / resolution.y, 1.0);
    float glow = exp(-dot(p - vec2(0.3, 0.1), p - vec2(0.3, 0.1)) * 3.0) * (0.15 + 0.05 * sin(time * 0.3));
    vec3 col = vec3(0.078) + tint.rgb * glow * strength * intro;
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
