// How the home's backdrop changes hands (ui/world): a picture leaving for
// nothing is taken into the black hole (the world takes the background back,
// 260 ms, pulled in hard; the hole swells as it swallows); a picture arriving where there
// was none bursts out of it (240 ms); between two pictures, the usual fade,
// the world stays out.
// Reduced motion: a short fade.
.pragma library

const TAKE = 260;
const YIELD = 240;
const FADE = 1000;
const QUICK = 300;

function plan(fromUrl, toUrl, reducedMotion) {
    const from = String(fromUrl || ""), to = String(toUrl || "");
    if (!from && !to) return { kind: "none", duration: 0 };
    if (reducedMotion) return { kind: "fade", duration: QUICK };
    if (from && !to) return { kind: "morph-out", duration: TAKE };
    if (!from && to) return { kind: "morph-in", duration: YIELD };
    return { kind: "fade", duration: FADE };
}
