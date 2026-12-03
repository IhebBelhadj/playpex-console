// The art behind the top of the home: the focused game's, or in Watch the
// focused title's while in the rows (WatchView.backdrop, behind its header;
// none on the chips and the spotlight), and nothing while the tabs have the
// focus, so moving from tab to tab the ground rests; Apps never have one.
.pragma library

// s: { watching, watchBackdrop, category, current: {backdrop?}, onTabs }
function sourceFor(s) {
    if (s.onTabs) return "";
    if (s.watching) return s.watchBackdrop || "";
    if (s.category === "apps") return "";
    return s.current && s.current.backdrop ? s.current.backdrop : "";
}

// the focused game's colour, washed from the top right: none on the tabs
function tintFor(s, tint) {
    return s.onTabs ? "transparent" : tint;
}
