// Console themes (docs/themes.md): what a theme is. A theme is a folder with
// a theme.json; this checks one and fills in what it leaves out, from the
// built-in Classic. Pure functions: the folders are listed by the
// playpex-themes helper, which applies the same rules.
.pragma library

const VERSION = 1;
const ID = /^[a-z0-9][a-z0-9-]{0,62}$/;
// set by the console itself, never by a theme
const KINDS = ["shader", "image", "video"];
const RESERVED = ["time", "intro", "resolution", "focusAt", "tab", "pulse", "source"];
// a ShaderEffect's own properties: a uniform of that name would set them (the
// helper, shell/themes/playpex-themes, keeps the same list)
const ITEM_NAMES = ["x", "y", "z", "width", "height", "opacity", "visible", "enabled", "scale", "rotation",
    "clip", "smooth", "antialiasing", "focus", "activeFocus", "parent", "children", "data",
    "resources", "state", "states", "transitions", "transform", "transformOrigin", "layer",
    "anchors", "baselineOffset", "implicitWidth", "implicitHeight", "objectName",
    "fragmentShader", "vertexShader", "mesh", "blending", "cullMode", "status", "log",
    "supportsAtlasTextures", "containmentMask", "activeFocusOnTab", "visibleChildren"];

// Classic: the console as it was, the fallback for anything broken
const CLASSIC = {
    id: "classic", name: "Classic", author: "Playpex", dir: "", origin: "builtin",
    colors: { ground: "#141414", accent: "#FFC107", glow: "#FFFFFF", glass: "#FFFFFF" },
    ground: null, morph: null, sounds: {}, music: "", icons: [], preview: "", warnings: []
};

function fail(reason) {
    return { ok: false, reason: reason, theme: null };
}

// a path inside the theme's folder, as a URL; "" when it leaves it
function inside(dir, path) {
    const p = String(path || "");
    if (!p || p.charAt(0) === "/" || p.indexOf("\\") >= 0 || /^[a-z]+:/i.test(p)) return "";
    if (p.split("/").some(part => part === ".." || part === "")) return "";
    return dir + p;
}

function isColor(v) {
    return typeof v === "string" && /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(v);
}

// WCAG's contrast ratio between two #rrggbb colours (alpha ignored)
function luminance(hex) {
    const h = hex.length === 9 ? hex.slice(3) : hex.slice(1);
    const ch = i => {
        const v = parseInt(h.substr(i, 2), 16) / 255;
        return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * ch(0) + 0.7152 * ch(2) + 0.0722 * ch(4);
}
function contrast(a, b) {
    const la = luminance(a), lb = luminance(b);
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
}

function normalize(manifest, dir) {
    if (!manifest || typeof manifest !== "object" || Array.isArray(manifest)) return fail("theme.json is not an object");
    if (manifest.version !== VERSION) return fail("unknown version " + manifest.version + " (this console reads version " + VERSION + ")");
    if (typeof manifest.id !== "string" || !ID.test(manifest.id)) return fail("id must be lower-case letters, digits and dashes");
    const base = String(dir || "");
    const folder = base && base.charAt(base.length - 1) !== "/" ? base + "/" : base;
    const theme = {
        id: manifest.id,
        name: typeof manifest.name === "string" && manifest.name ? manifest.name : manifest.id,
        author: typeof manifest.author === "string" ? manifest.author : "",
        dir: folder,
        origin: typeof manifest.origin === "string" ? manifest.origin : "builtin",
        colors: Object.assign({}, CLASSIC.colors),
        ground: null, morph: null, sounds: {}, music: "", icons: [], preview: "", warnings: []
    };
    const colors = manifest.colors || {};
    for (const k of Object.keys(CLASSIC.colors)) {
        if (colors[k] === undefined) continue;
        if (!isColor(colors[k])) return fail("colors." + k + " is not a #rrggbb colour");
        theme.colors[k] = colors[k];
    }
    // an accent that can't be told from the ground: the console's amber
    if (contrast(theme.colors.accent, theme.colors.ground) < 3) {
        theme.warnings.push("colors.accent " + theme.colors.accent + " is too close to colors.ground (under 3:1): the console's amber is used");
        theme.colors.accent = CLASSIC.colors.accent;
    }
    const g = manifest.ground;
    if (g !== undefined && g !== null) {
        if (typeof g !== "object") return fail("ground must be an object or null");
        const kind = g.kind || (g.shader ? "shader" : "");
        if (KINDS.indexOf(kind) < 0) return fail("ground.kind must be \"shader\", \"image\" or \"video\"");
        // the kind's own file: the shader, the picture, the video
        const file = inside(folder, g[kind === "shader" ? "shader" : kind]);
        if (!file) return fail("ground." + (kind === "shader" ? "shader" : kind) + " must be a file inside the theme's folder");
        let poster = "";
        if (kind === "video" && g.poster !== undefined) {
            poster = inside(folder, g.poster);
            if (!poster) return fail("ground.poster must be a file inside the theme's folder");
        }
        const uniforms = [];
        const given = g.uniforms || {};
        for (const name of Object.keys(given)) {
            if (RESERVED.indexOf(name) >= 0 || name.indexOf("qt_") === 0) return fail("uniform " + name + " is the console's own");
            if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(name)) return fail("uniform " + name + " is not a GLSL name");
            if (ITEM_NAMES.indexOf(name) >= 0) return fail("uniform " + name + " is the name of one of the ground's own properties");
            const v = given[name];
            if (isColor(v)) uniforms.push({ name: name, value: v, type: "color" });
            else if (typeof v === "number" && isFinite(v)) uniforms.push({ name: name, value: v, type: "float" });
            else return fail("uniform " + name + " must be a #rrggbb colour or a number");
        }
        if (g.speed !== undefined && !(typeof g.speed === "number" && isFinite(g.speed))) return fail("ground.speed must be a number");
        const speed = typeof g.speed === "number" ? g.speed : 1;
        theme.ground = { kind: kind, shader: kind === "shader" ? file : "", image: kind === "image" ? file : "",
                         video: kind === "video" ? file : "", poster: poster, speed: speed, uniforms: uniforms };
    }
    const m = manifest.morph;
    if (m !== undefined && m !== null) {
        const ok = ["x", "y", "radius"].every(k => typeof m[k] === "number" && m[k] >= 0 && m[k] <= 1);
        if (!ok) return fail("morph needs x, y and radius between 0 and 1");
        theme.morph = { x: m.x, y: m.y, radius: m.radius };
    }
    if (manifest.music !== undefined && manifest.music !== null && manifest.music !== "") {
        theme.music = inside(folder, manifest.music);
        if (!theme.music) return fail("music must be a file inside the theme's folder");
    }
    // its card in Settings (preview.png; the helper names it when it's there)
    if (typeof manifest.preview === "string" && manifest.preview) {
        theme.preview = inside(folder, manifest.preview);
        if (!theme.preview) return fail("preview must be a file inside the theme's folder");
    }
    // the icons it brings (icons/<name>.svg; the helper lists them): plain names only
    if (Array.isArray(manifest.icons))
        theme.icons = manifest.icons.filter(n => typeof n === "string" && /^[a-z0-9][a-z0-9-]*$/.test(n));
    const sounds = manifest.sounds || {};
    for (const k of Object.keys(sounds)) {
        const url = inside(folder, sounds[k]);
        if (!url) return fail("sounds." + k + " must be a file inside the theme's folder");
        theme.sounds[k] = url;
    }
    return { ok: true, reason: "", theme: theme };
}

// later lists win an id, keeping the first one's place
function merge(lists) {
    const out = [];
    for (const list of lists || []) {
        for (const t of list || []) {
            const i = out.findIndex(x => x.id === t.id);
            if (i >= 0) out[i] = t;
            else out.push(t);
        }
    }
    return out;
}

function pick(themes, id) {
    const list = themes || [];
    return list.find(t => t.id === id) || list.find(t => t.id === "classic") || CLASSIC;
}
