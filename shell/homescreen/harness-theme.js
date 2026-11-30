// The harnesses' themes: the console's built-in ones read straight from
// contents/themes (run with QML_XHR_ALLOW_FILE_READ=1), so a harness shows
// a theme without the playpex-themes helper. harnessTheme(pkg, "eclipse").
function read(url) {
    const x = new XMLHttpRequest();
    x.open("GET", url, false);
    x.send();
    return x.responseText;
}
function load(Themes, pkg, id) {
    const themes = [];
    for (const t of ["classic", "eclipse"]) {
        try {
            const dir = pkg + "themes/" + t + "/";
            themes.push({ dir: dir, origin: "builtin", manifest: JSON.parse(read(dir + "theme.json")) });
        } catch (e) {
            console.warn("harness theme", t, e);
        }
    }
    Themes.load({ themes: themes, invalid: [] });
    Themes.consoleId = id || "eclipse";
}
