// How the home's backdrop changes picture (docs/themes.md): a picture leaving
// for the theme's ground is pulled into the theme's point (its morph: the
// eclipse's sphere), one coming back grows out of it; between two pictures,
// and with Classic, the usual fade. Reduced motion: a short fade.
.pragma library

const MORPH = 900;
const FADE = 1000;
const QUICK = 300;

function plan(fromUrl, toUrl, theme, reducedMotion) {
    const from = String(fromUrl || ""), to = String(toUrl || "");
    if (!from && !to) return { kind: "none", duration: 0 };
    if (reducedMotion) return { kind: "fade", duration: QUICK };
    const morphs = !!(theme && theme.morph);
    if (morphs && from && !to) return { kind: "morph-out", duration: MORPH };
    if (morphs && !from && to) return { kind: "morph-in", duration: MORPH };
    return { kind: "fade", duration: FADE };
}
