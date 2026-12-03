// The part of a picture that covers its frame, as CSS's object-fit: cover:
// the picture scaled to fill, cut on the long side. For shaders/card.frag,
// which is handed the whole picture (an Image's fillMode doesn't reach a
// shader). In texture coordinates 0..1; `alignY` places the band kept when
// the height is cut (0 the top, 0.5 the middle, 1 the bottom).
.pragma library

function crop(srcW, srcH, dstW, dstH, alignY) {
    if (!(srcW > 0 && srcH > 0 && dstW > 0 && dstH > 0)) return { x: 0, y: 0, w: 1, h: 1 };
    const src = srcW / srcH, dst = dstW / dstH;
    if (src > dst) {
        const w = dst / src;
        return { x: (1 - w) / 2, y: 0, w: w, h: 1 };
    }
    const h = src / dst;
    const a = alignY === undefined ? 0.5 : Math.max(0, Math.min(1, alignY));
    return { x: 0, y: (1 - h) * a, w: 1, h: h };
}

// as a shader's vec4 (x, y, w, h)
function vec(srcW, srcH, dstW, dstH, alignY) {
    const c = crop(srcW, srcH, dstW, dstH, alignY);
    return Qt.vector4d(c.x, c.y, c.w, c.h);
}
