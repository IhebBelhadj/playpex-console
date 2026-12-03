#version 440
// Frosted glass (GlassPane): what's behind, blurred, under a faint film of
// the theme's glass colour (white by default), with a thin light edge, in a
// rounded rectangle.
//
// `source` is one small copy of the home's backdrop shared by every pane
// (PsHome's glassSource: 1/6 size, so already soft); each pane reads its own
// part of it (`area`, in the copy's uv) with a 9-tap blur on top. One cheap
// pass a pane, and the copy is made once a frame only while the backdrop moves.
// Compiled to glass.frag.qsb with tools/build-shaders.sh.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 area;      // xy: the pane's top-left in the source's uv, zw: its size
    vec2 size;      // the pane in pixels
    float radius;   // its corners, in pixels
    float tint;     // the white over it (0.04: barely there)
    float edge;     // the edge's white
    float spread;   // the blur, in the source's uv
    vec4 glassTint; // the theme's glass colour (docs/themes.md: colors.glass)
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = area.xy + qt_TexCoord0 * area.zw;
    vec4 c = vec4(0.0);
    for (int x = -1; x <= 1; x++)
        for (int y = -1; y <= 1; y++)
            c += texture(source, clamp(uv + vec2(x, y) * spread, 0.0, 1.0));
    c /= 9.0;
    // where the backdrop fades out, smoked glass over the dark (the home's
    // ground isn't in the copy)
    c += (1.0 - c.a) * vec4(0.078, 0.078, 0.078, 1.0) * 0.55;
    // a little brighter and less saturated than what's behind: glass, not a hole
    float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    c.rgb = mix(c.rgb, vec3(l) * c.a, 0.25) * 1.08;

    // the rounded rectangle, antialiased, and its 1 px edge
    vec2 p = qt_TexCoord0 * size;
    vec2 q = abs(p - size * 0.5) - (size * 0.5 - radius);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float inside = clamp(0.5 - d, 0.0, 1.0);
    float rim = clamp(1.0 - abs(d + 1.0), 0.0, 1.0);

    // the film in the glass's colour, and 6% of its colour through the light:
    // tinted glass, not painted
    vec4 film = vec4(glassTint.rgb, 1.0);
    vec4 glass = c * (1.0 - tint) + film * tint;      // premultiplied
    glass.rgb = mix(glass.rgb, glass.rgb * glassTint.rgb, 0.06);
    glass = mix(glass, film, rim * edge);
    fragColor = glass * inside * qt_Opacity;
}
