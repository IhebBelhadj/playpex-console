// The white line icons apps get on the home's Apps row and in the Home
// overlay: the console's own apps have theirs; every other app's is found
// from what it is (its id, icon and name), or a plain window.
.pragma library

const OWN = {
    "playpex-tv.desktop": "media", "playpex-tv": "media", "playpex-downloads": "downloads",
    "playpex-files": "files", "playpex-add-game": "add-game", "__library__": "library"
};

const APP_GLYPHS = [
    { glyph: "video", words: ["youtube", "vacuumtube", "vlc", "mpv", "haruna", "kodi", "celluloid", "totem", "smplayer", "player", "video", "netflix", "twitch"] },
    { glyph: "music", words: ["elisa", "music", "spotify", "audio", "rhythmbox", "strawberry", "amarok", "lollypop"] },
    { glyph: "globe", words: ["firefox", "chrom", "brave", "browser", "falkon", "vivaldi", "opera", "epiphany", "web", "konqueror"] },
    { glyph: "terminal", words: ["konsole", "terminal", "kitty", "alacritty", "xterm", "yakuake", "foot", "wezterm"] },
    { glyph: "sliders", words: ["systemsettings", "settings", "kcm", "control"] },
    { glyph: "folder", words: ["dolphin", "nautilus", "thunar", "nemo", "file", "folder"] },
    { glyph: "store", words: ["discover", "store", "flathub", "software"] },
    { glyph: "phone", words: ["kdeconnect", "phone"] },
    { glyph: "image", words: ["spectacle", "screenshot", "gwenview", "image", "photo", "camera", "picture"] },
    { glyph: "gamepad", words: ["steam", "heroic", "lutris", "game"] }
];

// the console's own app's glyph, or ""
function own(id) {
    return OWN[id] || "";
}

function appGlyph(app) {
    const text = (String(app.id || "") + " " + String(app.icon || "") + " " + String(app.name || "")).toLowerCase();
    const hit = APP_GLYPHS.find(g => g.words.some(w => text.indexOf(w) >= 0));
    return hit ? hit.glyph : "app";
}

// own first, else found from what it is
function glyphFor(app) {
    return own(app.id) || appGlyph(app);
}

// what an app's tile shows outside the home's rows (the Library, the Home
// overlay): a game, or a look the user chose, its picture; any other app its
// line icon, as on the Apps row (an app's built-in art is an old picture with
// its name drawn in it, the name already written beside the tile)
function face(app) {
    const picture = !!app.poster && (!!app.customLook || (app.category !== "apps" && !own(app.id)));
    return picture ? { poster: app.poster, glyph: "" } : { poster: "", glyph: glyphFor(app) };
}
