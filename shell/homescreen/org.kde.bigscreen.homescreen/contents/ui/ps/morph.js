// How the home's backdrop changes hands (ui/world): a picture leaving for
// nothing is taken into the black hole (the world takes the background back,
// 1000 ms, the bigger moment); a picture arriving where there was none emerges
// from it (800 ms); between two pictures, the usual fade, the world stays out.
// Reduced motion: a short fade.
.pragma library

const TAKE = 1000;
const YIELD = 800;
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
