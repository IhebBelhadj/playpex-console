// Playpex home for Plasma Bigscreen, in the manner of a games console:
//
//   three categories (Games, Watch, Apps), each a space of its own: its
//   shelf has its own shape (Games: square cover art; Watch: wide cards with
//   the app's art, like a TV shelf; Apps: compact icon tiles). The switcher,
//   top left, is a capsule of tabs (the chosen one a pill); the shoulder
//   buttons (Tab / Shift+Tab) or Up then Left / Right switch, and the shelf
//   slides in from the side you went. Top right: Search, Settings, the time
//   one row of the category's apps; the focused one is bigger, at the start of
//   the row, its name beside it; the one before it peeks in at the left edge
//   below the row: the app's logo or name, its description, Open / Close
//   the background takes the focused app's art or colour
//   the row's last tile opens the library on that category
//
// It knows nothing of Plasma: HomeScreen.qml feeds it `apps` and handles
// `launchRequested` / `closeRequested`, so it can be tried on its own.

import QtQuick
import "../theme"
import "../profiles" as Profiles
import "../watch" as WatchUi
import QtQuick.Effects
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

FocusScope {
    id: root

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    // the rows by category, {games: [...], watch: [...], apps: [...]}, each app
    // {id, name, icon, comment, category, running, favourite, poster?,
    // backdrop?, logo?} (poster: the tile's art, backdrop: the wide art
    // behind the home, logo: shown instead of the name)
    property var rows: ({})
    property string category: "games"
    readonly property var categories: [
        { key: "games", name: translate("Games"), all: translate("Every game on this TV, A to Z") },
        { key: "watch", name: translate("Watch"), all: translate("Everything for films and shows, A to Z") },
        { key: "apps", name: translate("Apps"), all: translate("Every app on this TV, A to Z") }
    ]
    readonly property int categoryIndex: categories.findIndex(c => c.key === category)
    readonly property var apps: rows[category] || []
    // every app for the library, A to Z
    property var library: []
    property bool soundsEnabled: true
    // where Up goes from the row (the top bar), if anywhere
    property Item navigationUp: null
    property real topInset: 0
    property var translate: function (s) { return s; }
    // Escape / Back handled here; off when the shell's own Back handler calls back()
    property bool handleBackKeys: true

    signal launchRequested(string id)
    // Watch (the Watch tab, ui/watch/): a title's page, Search for films and shows
    signal titleRequested(var title)
    signal watchSearchRequested()
    readonly property bool watching: category === "watch"
    // the hidden row never keeps the keys (nor Watch, hidden)
    onWatchingChanged: if (row.activeFocus || watch.activeFocus) Qt.callLater(focusMain)
    // the main thing of the tab: the row of apps, or Watch's rows
    function focusMain() {
        if (watching) watch.forceActiveFocus();
        else row.forceActiveFocus();
    }
    signal closeRequested(string id)
    signal searchRequested()
    // a game added on the console (playpex-custom-<slug>.desktop): its form
    signal editGameRequested(string id)
    // More (beside Open), the Library's X: how an app looks, off the home,
    // added to its row
    signal lookRequested(var app)
    signal hideRequested(string id)
    signal pinRequested(string id)
    property var hiddenApps: []
    // the games database is being read: placeholders where the games go
    property bool gamesLoading: false
    readonly property bool loadingRow: gamesLoading && category === "games"

    // the More menu of an app (the focused tile's, or the Library's)
    function moreFor(app, inLibrary) {
        if (!app || app.id === "playpex-add-game" || app.id === root.libraryId) return [];
        const o = [{ key: "look", label: root.translate("Edit how it looks"), icon: "image" }];
        if (String(app.id).indexOf("playpex-custom-") === 0) o.push({ key: "game", label: root.translate("Edit the game"), icon: "edit" });
        if (inLibrary) {
            const onHome = (root.rows[app.category] || []).some(a => a.id === app.id);
            if (!onHome) o.unshift({ key: "pin", label: root.hiddenApps.indexOf(app.id) >= 0 ? root.translate("Show on the home again")
                : app.category === "games" ? root.translate("Add to Games") : app.category === "watch" ? root.translate("Add to Watch") : root.translate("Add to Apps"), icon: "plus" });
        } else {
            o.push({ key: "hide", label: root.translate("Remove from the home"), icon: "trash" });
        }
        return o;
    }
    function openMore(app, anchor, inLibrary) {
        const items = moreFor(app, inLibrary);
        if (items.length === 0) { sounds.play(sounds.edge); return; }
        moreMenu.app = app;
        moreMenu.open(anchor, items);
    }
    signal settingsRequested()

    // quick settings (Up from the tabs): the values (-1: none) and what's asked
    property real volume: -1
    property bool muted: false
    property var outputs: []
    property real brightness: -1
    property string network: ""
    property bool bluetoothAvailable: false
    property bool bluetoothOn: false
    property var bluetoothDevices: []
    signal bluetoothRequested()
    signal volumeRequested(real value)
    signal muteRequested(bool muted)
    signal outputRequested(string id)
    signal brightnessRequested(real value)
    signal networkRequested()
    signal powerRequested(string action)

    // the home pulled down under quick settings
    property bool quickOpen: false
    // with the tabs focused, a tab at the top edge says quick settings are
    // up there (Up opens them); the home stays where it is
    readonly property bool quickPeek: tabs.activeFocus && !quickOpen
    property real quickDrop: quickOpen ? 300 * u : 0
    Behavior on quickDrop {
        NumberAnimation { duration: root.motion(root.quickOpen ? 560 : 380); easing.type: Easing.OutQuint }
    }
    function openQuick() {
        sounds.play(sounds.open);
        root.quickOpen = true;
        quick.open();
    }
    function closeQuick() {
        root.quickOpen = false;
        tabs.forceActiveFocus();
    }
    // the profile on the console (its picture top right): A opens "Choose a profile"
    property string profileName: ""
    property string profileAvatar: ""
    signal profileRequested()
    // the downloads chip (top right, only while something downloads)
    property int downloadCount: 0
    property real downloadProgress: 0
    signal downloadsRequested()

    // each category's shelf: the size of the focused tile and of the others
    // (design pixels), and which art fills them
    readonly property var shapes: ({
        games: { bigW: 196, bigH: 196, smallW: 128, smallH: 128, art: "poster" },
        watch: { bigW: 368, bigH: 207, smallW: 224, smallH: 126, art: "card" },
        apps: { bigW: 196, bigH: 196, smallW: 128, smallH: 128, art: "poster" }
    })
    readonly property var shape: shapes[category] || shapes.games

    // the console's own apps: frosted glass and a white line icon on the row
    // (PsTile.glyph; a look set on one, its own picture, wins)
    readonly property var glyphs: ({
        "playpex-tv.desktop": "media", "playpex-downloads": "downloads", "playpex-files": "files",
        "playpex-add-game": "add-game", "__library__": "library"
    })
    function glyphOf(app) {
        if (!app || app.customLook) return "";
        if (root.category === "apps") return app.id === root.libraryId ? "grid" : (root.glyphs[app.id] || root.appGlyph(app));
        return root.glyphs[app.id] || "";
    }
    // Apps: every app is glass and a white line icon (no colours, no art),
    // the icon found from what the app is; one that isn't known, a window
    readonly property var appGlyphs: [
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
    ]
    function appGlyph(app) {
        const text = (String(app.id || "") + " " + String(app.icon || "") + " " + String(app.name || "")).toLowerCase();
        const hit = root.appGlyphs.find(g => g.words.some(w => text.indexOf(w) >= 0));
        return hit ? hit.glyph : "app";
    }

    readonly property real u: height / 1080
    readonly property real leftMargin: 120 * u
    readonly property string libraryId: "__library__"
    readonly property var tiles: apps.concat([{
        id: libraryId,
        name: translate("Library"),
        icon: "view-app-grid-symbolic",
        comment: categories[Math.max(0, categoryIndex)].all,
        running: false,
        favourite: false
    }])

    // the focused app's colour. Apps with art bring theirs (art/index.js);
    // the others' comes from their icon, read by one reader that is never
    // destroyed, and only once the focus has rested: Kirigami's ImageColors
    // crashes the shell when reads overlap (switching tabs swaps the whole row)
    Kirigami.ImageColors {
        id: currentColours
    }
    Timer {
        id: colourRest
        interval: 250
        onTriggered: {
            const icon = root.current && !root.current.tint ? (root.current.icon || "") : "";
            if (icon && currentColours.source !== icon) {
                currentColours.source = icon;
            }
        }
    }
    onCurrentChanged: colourRest.restart()
    readonly property color currentTint: watching ? watch.tint
        // the console's own apps: no colour (their glass is neutral)
        : glyphOf(root.current) ? "transparent"
        : root.current && root.current.tint ? root.current.tint
        : currentColours.dominant.a > 0 && currentColours.source === (root.current ? root.current.icon : "")
            ? currentColours.dominant : Qt.rgba(1, 1, 1, 0.2)

    // the display face: Jost, as on playpex.pages.dev. A variable font: Qt
    // ignores font.weight for it, so each Jost text also sets
    // font.variableAxes: ({ "wght": <weight> })
    readonly property string displayFont: ConsoleTheme.displayFont

    // each category remembers where its row was
    property var positions: ({})

    function setCategory(i) {
        if (i < 0 || i >= categories.length) {
            sounds.play(sounds.edge);
            return;
        }
        if (i === categoryIndex) {
            return;
        }
        sounds.play(sounds.row);
        const dir = i > categoryIndex ? 1 : -1;
        pill.dir = dir;
        // the new tab's page arrives from that side: the row a tile at a
        // time, the hero after it, the backdrop gliding in (PsTile's enter,
        // heroAnim, PlaypexBackdrop.travel)
        root.arriving = dir;
        root.heroFrom = dir * 80 * u;
        art.travel = dir;
        Qt.callLater(() => { root.arriving = 0; });
        rowSlide.from = dir * 36 * u;
        positions[category] = currentIndex;
        currentId = "";
        category = categories[i].key;
        currentIndex = Math.min(positions[category] || 0, tiles.length - 1);
        currentId = current ? current.id : "";
        rowSwap.restart();
        if (watching) watchSwap.restart();
    }
    // a tab switch under way: the way it went (1 right, -1 left), for the
    // arriving row and hero; 0 otherwise
    property int arriving: 0
    property real heroFrom: 0
    property int currentIndex: 0
    readonly property var current: tiles[Math.min(currentIndex, tiles.length - 1)]
    readonly property bool isLibraryTile: current && current.id === libraryId

    // what the controller's buttons do now (HomeScreen's HintBar)
    readonly property var hints: {
        if (launchScreen.open) return [];
        if (moreMenu.shown) return moreMenu.hints;
        if (quick.activeFocus) return quick.hints;
        let a = "";
        if (library.open) a = translate("Open");
        else if (tabs.activeFocus) a = "";
        else if (utilities.activeFocus) a = utilities.items[utilities.index] ? utilities.items[utilities.index].name : "";
        else if (watching) {
            const c = watch.current;
            a = !c ? "" : c.kind === "title" ? translate("Details") : translate("Open");
        } else if (actions.activeFocus) a = closeButton.activeFocus ? translate("Close") : editButton.activeFocus ? translate("More") : openButton.text;
        else a = isLibraryTile ? translate("Open") : current && current.running ? translate("Switch to") : translate("Open");
        const h = [];
        if (a) h.push({ button: "A", label: a });
        if (canGoBack) h.push({ button: "B", label: translate("Back") });
        if (!library.open) h.push({ button: "X", label: translate("Search") });
        else h.push({ button: "X", label: translate("Options") });
        if (!library.open) h.push({ button: "LB RB", label: translate("Switch tab") });
        if (tabs.activeFocus) h.push({ button: "↑", label: translate("Quick settings") });
        return h;
    }

    // Back steps back inside the home before Bigscreen's own Back (its overlay)
    readonly property bool libraryOpen: library.open
    readonly property bool launchOpen: launchScreen.open
    readonly property bool canGoBack: quickOpen || moreMenu.shown || launchScreen.open || library.open || tabs.activeFocus || utilities.activeFocus || actions.activeFocus
        || (watching ? watch.canGoBack : currentIndex > 0)

    // one press can reach back() twice (the shell's Back handler and the keys)
    property double lastBack: 0

    function back() {
        const now = Date.now();
        if (now - lastBack < 150) {
            return true;
        }
        const handled = root.stepBack();
        if (handled) {
            lastBack = now;
        }
        return handled;
    }

    function stepBack() {
        // quick settings first: their menu, then them (the keys see Back too)
        if (quickOpen) {
            if (quick.menuShown) quick.closeMenu();
            else if (quick.activeFocus) quick.back();
            else closeQuick();
            return true;
        }
        // the More menu first (Bigscreen's Back handler reaches it here)
        if (moreMenu.shown) {
            sounds.play(sounds.back);
            moreMenu.close();
            return true;
        }
        if (launchScreen.open) {
            sounds.play(sounds.back);
            root.closeLaunch();
            return true;
        }
        if (library.open) {
            sounds.play(sounds.back);
            library.hide();
            root.focusMain();
            return true;
        }
        if (tabs.activeFocus || utilities.activeFocus) {
            sounds.play(sounds.back);
            root.focusMain();
            return true;
        }
        if (actions.activeFocus) {
            sounds.play(sounds.back);
            root.focusMain();
            return true;
        }
        if (watching) {
            if (watch.back()) {
                sounds.play(sounds.back);
                return true;
            }
            return false;
        }
        if (currentIndex > 0) {
            sounds.play(sounds.back);
            currentIndex = 0;
            return true;
        }
        return false;
    }

    function activate() {
        if (!current) {
            return;
        }
        if (current.id === libraryId) {
            sounds.play(sounds.select);
            library.show(category);
            return;
        }
        // an app makes its own sound in launch(): starting it, or going to it
        const tile = tileRepeater.itemAt(currentIndex);
        root.launch(current, tile ? tile.mapToItem(root, 0, 0, tile.width, tile.height) : null);
    }

    // a running app is switched to at once; another opens through the launch screen
    function launch(app, rect) {
        // the console's own apps (Downloads, Files) are screens of the home
        if (app.builtin) {
            sounds.play(sounds.select);
            root.launchRequested(app.id);
            return;
        }
        sounds.play(app.running ? sounds.swap : sounds.launch);
        if (!app.running) {
            const size = 200 * u;
            launchScreen.start(app, rect || Qt.rect((width - size) / 2, (height - size) / 2, size, size));
        }
        root.launchRequested(app.id);
    }

    // an app started by someone else (Watch opening Playpex TV at a title):
    // the launch screen only
    function showLaunch(app) {
        sounds.play(sounds.launch);
        const size = 200 * u;
        launchScreen.start(app, Qt.rect((width - size) / 2, (height - size) / 2, size, size));
    }

    // the app is up (or Back was pressed): the home is back
    function closeLaunch() {
        if (launchScreen.open) {
            launchScreen.close();
            root.focusMain();
        }
    }

    // keep the focused app when the lists change (an app starts, a favourite moves)
    property string currentId: ""
    onCurrentIndexChanged: currentId = current ? current.id : ""
    onTilesChanged: {
        const i = tiles.findIndex(t => t.id === currentId);
        currentIndex = i >= 0 ? i : Math.min(currentIndex, tiles.length - 1);
    }

    onActiveFocusChanged: {
        if (activeFocus && !row.activeFocus && !watch.activeFocus && !tabs.activeFocus && !utilities.activeFocus && !actions.activeFocus && !library.activeFocus && !launchScreen.activeFocus) {
            root.focusMain();
        }
    }

    Keys.onPressed: (event) => {
        if (root.handleBackKeys && (event.key === Qt.Key_Escape || event.key === Qt.Key_Back || event.key === Qt.Key_Backspace || event.key === Qt.Key_Cancel)) {
            event.accepted = root.back();
            return;
        }
        // X (the Menu key): Search (films and shows on Watch)
        if (InputMode.isX(event.key) && !library.open && !launchScreen.open) {
            sounds.play(sounds.select);
            root.watching ? root.watchSearchRequested() : root.searchRequested();
            event.accepted = true;
            return;
        }
        // the shoulder buttons (RB = Tab, LB = Shift+Tab): the next / previous category
        if (!library.open && !launchScreen.open && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
            root.setCategory(root.categoryIndex + (event.key === Qt.Key_Tab ? 1 : -1));
            event.accepted = true;
        }
    }

    PsSounds {
        id: sounds
        enabled: root.soundsEnabled
    }

    // ── the ambience: the focused app's colour, soft, from the top right ──
    Item {
        id: ambience
        anchors.fill: parent
        property color tint: root.currentTint
        Behavior on tint { ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: ambience.width * 0.82; centerY: ambience.height * 0.05
                    centerRadius: ambience.width * 0.75
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0; color: Qt.rgba(ambience.tint.r, ambience.tint.g, ambience.tint.b, 0.34) }
                    GradientStop { position: 0.55; color: Qt.rgba(ambience.tint.r, ambience.tint.g, ambience.tint.b, 0.08) }
                    GradientStop { position: 1; color: "transparent" }
                }
                startX: 0; startY: 0
                PathLine { x: ambience.width; y: 0 }
                PathLine { x: ambience.width; y: ambience.height }
                PathLine { x: 0; y: ambience.height }
                PathLine { x: 0; y: 0 }
            }
        }
    }

    // ── the focused app's wide art, behind the top of the home ──
    // It moves as Playpex's backdrop does (PlaypexBackdrop: a 20 s zoom, a 1 s
    // fade, Playpex's grade).
    // It fades out to the left (where the row and the name are) and below,
    // through the fade below (drawn by the backdrop's shader, with the grade),
    // so it blends into whatever is behind the home.
    Item {
        id: backdrop
        width: root.width
        height: Math.round(root.width * 620 / 1920)
        // (Apps: none, the plain dark ground)
        readonly property url source: root.watching ? watch.backdrop
            : root.category === "apps" ? ""
            : root.current && root.current.backdrop ? root.current.backdrop : ""
        opacity: library.open ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 200 } }

        // Playpex's moving backdrop: a slow zoom, the old art fading out on top
        PlaypexBackdrop {
            id: art
            anchors.fill: parent
            source: backdrop.source
            mask: fade
        }

        // the fade: a left-to-right ramp, cut by a top-to-bottom one
        Canvas {
            id: fade
            anchors.fill: parent
            visible: false
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const h = ctx.createLinearGradient(0, 0, width, 0);
                h.addColorStop(0, "rgba(255,255,255,0.28)");
                h.addColorStop(0.45, "rgba(255,255,255,0.75)");
                h.addColorStop(1, "rgba(255,255,255,1)");
                ctx.fillStyle = h;
                ctx.fillRect(0, 0, width, height);
                ctx.globalCompositeOperation = "destination-in";
                const v = ctx.createLinearGradient(0, 0, 0, height);
                v.addColorStop(0, "rgba(255,255,255,1)");
                v.addColorStop(0.45, "rgba(255,255,255,0.85)");
                v.addColorStop(1, "rgba(255,255,255,0)");
                ctx.fillStyle = v;
                ctx.fillRect(0, 0, width, height);
            }
        }

    }

    // the glass's view of the backdrop: one small copy (1/6 size, so already
    // soft) that every frosted pane reads its own part of (GlassPane). Made
    // again only while the backdrop changes (its zoom, a fade).
    Component.onCompleted: {
        GlassContext.source = glassSource;
        GlassContext.behind = backdrop;
        GlassContext.scope = root;
    }
    ShaderEffectSource {
        id: glassSource
        sourceItem: backdrop
        hideSource: false
        live: true
        visible: false
        smooth: true
        textureSize: Qt.size(Math.max(1, Math.round(backdrop.width / 6)), Math.max(1, Math.round(backdrop.height / 6)))
    }

    // ── the categories, top left: one dark capsule of tabs, the chosen one a
    // white pill, its word in ink (no ring). The words never change size, so
    // nothing jumps as you switch; the pill stretches to its tab. ──
    //
    // Playpex's mark leads it. The two are one group with its own depth of
    // field, the shelf's opposite: full size while you choose a tab, smaller
    // and quieter (from the left edge) while you are in a section.
    Item {
        id: brandBar
        readonly property bool front: tabs.activeFocus
        x: root.leftMargin
        y: 52 * root.u
        width: tabs.x + tabs.width
        height: tabs.height
        opacity: library.open ? 0 : front ? 1 : 0.78
        scale: front ? 1 : 0.8
        transformOrigin: Item.Left
        transform: Translate { y: root.quickDrop }
        Behavior on opacity { NumberAnimation { duration: root.motion(260); easing.type: Easing.OutCubic } }
        // forward with a small overshoot, as if lifted towards you; back plainly
        Behavior on scale {
            NumberAnimation {
                duration: root.motion(brandBar.front ? 460 : 300)
                easing.type: brandBar.front ? Easing.OutBack : Easing.OutCubic
                easing.overshoot: 1.6
            }
        }

        Image {
            id: brandMark
            anchors.verticalCenter: parent.verticalCenter
            width: 52 * root.u
            height: Math.round(width * 677 / 762)
            source: ConsoleTheme.mark
            sourceSize.width: 128
            fillMode: Image.PreserveAspectFit
        }

        FocusScope {
            id: tabs
            x: brandMark.width + 30 * root.u
            width: track.width
            height: track.height

            Keys.onLeftPressed: root.setCategory(root.categoryIndex - 1)
            Keys.onRightPressed: {
                if (root.categoryIndex === root.categories.length - 1) {
                    sounds.play(sounds.move);
                    utilities.forceActiveFocus();
                } else {
                    root.setCategory(root.categoryIndex + 1);
                }
            }
            Keys.onDownPressed: {
                sounds.play(sounds.row);
                root.focusMain();
            }
            Keys.onUpPressed: root.openQuick()
            Keys.onReturnPressed: {
                sounds.play(sounds.row);
                root.focusMain();
            }

            // the capsule
            Rectangle {
                id: track
                readonly property real pad: 7 * root.u
                width: tabRow.width + pad * 2
                height: 62 * root.u + pad * 2
                radius: height / 2
                color: Qt.rgba(0.078, 0.078, 0.078, 0.55)
                border.width: Math.max(1, Math.round(root.u))
                border.color: Qt.rgba(1, 1, 1, 0.12)

                // the pill, under the chosen tab
                Rectangle {
                    id: pill
                    readonly property Item at: tabRepeater.count > 0 ? tabRepeater.itemAt(Math.max(0, root.categoryIndex)) : null
                    // it stretches to the next tab: the edge in front races there,
                    // the one behind follows (`dir`: the way it goes)
                    property int dir: 1
                    readonly property real toLeft: track.pad + (at ? at.x : 0)
                    readonly property real toRight: toLeft + (at ? at.width : 0)
                    property real leftEdge: toLeft
                    property real rightEdge: toRight
                    Behavior on leftEdge { NumberAnimation { duration: root.motion(pill.dir > 0 ? 440 : 230); easing.type: Easing.OutQuint } }
                    Behavior on rightEdge { NumberAnimation { duration: root.motion(pill.dir > 0 ? 230 : 440); easing.type: Easing.OutQuint } }
                    x: leftEdge
                    y: track.pad
                    width: Math.max(height, rightEdge - leftEdge)
                    height: 62 * root.u
                    radius: height / 2
                    // always white (the tabs having the focus shows in their size)
                    color: PlaypexTheme.white
                }

                Row {
                    id: tabRow
                    x: track.pad
                    y: track.pad
                    height: 62 * root.u
                    spacing: 6 * root.u

                    Repeater {
                        id: tabRepeater
                        model: root.categories

                        Item {
                            id: tab
                            required property var modelData
                            required property int index
                            readonly property bool selected: index === root.categoryIndex
                            // on the white pill: ink
                            readonly property bool lit: selected
                            width: tabContent.width + 56 * root.u
                            height: tabRow.height

                            Row {
                                id: tabContent
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: -4 * root.u
                                spacing: 14 * root.u
                                // white, or ink on the white pill
                                Image {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 30 * root.u
                                    height: width
                                    sourceSize.width: 64
                                    sourceSize.height: 64
                                    source: Qt.resolvedUrl("../../icons/" + tab.modelData.key + (tab.lit ? "-ink" : "") + ".svg")
                                    opacity: tab.lit || tab.selected ? 1 : 0.62
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tab.modelData.name
                                    color: tab.lit ? PlaypexTheme.ink : PlaypexTheme.white
                                    opacity: tab.lit || tab.selected ? 1 : 0.62
                                    font.family: root.displayFont
                                    font.weight: tab.selected ? Font.DemiBold : Font.Medium
                                    font.variableAxes: ({ "wght": tab.selected ? 600 : 500 })
                                    font.pixelSize: Math.round(28 * root.u)
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.setCategory(tab.index)
                            }
                        }
                    }
                }
            }
        }
    }

    // ── top right: Search, Settings, the profile, the time ──
    FocusScope {
        id: utilities
        transform: Translate { y: root.quickDrop }
        anchors.right: parent.right
        anchors.rightMargin: root.leftMargin
        y: 58 * root.u
        width: utilityRow.width
        height: 64 * root.u
        opacity: library.open ? 0 : 1

        property int index: 0
        readonly property var items: (root.downloadCount > 0 ? [
            { key: "downloads", icon: Qt.resolvedUrl("../../icons/download.svg"), name: root.translate("Downloads") }
        ] : []).concat([
            { key: "search", icon: "system-search-symbolic", name: root.translate("Search") },
            { key: "settings", icon: "settings-configure-symbolic", name: root.translate("Settings") },
            { key: "profile", icon: "system-switch-user-symbolic", name: root.profileName || root.translate("Choose a profile"), avatar: root.profileAvatar }
        ])
        // the chip coming or going keeps the focus on the same control
        property string focusedKey: "search"
        onIndexChanged: focusedKey = items[index] ? items[index].key : focusedKey
        onItemsChanged: {
            const i = items.findIndex(c => c.key === focusedKey);
            index = i >= 0 ? i : Math.min(index, items.length - 1);
        }
        function activate(key) {
            if (key === "downloads") root.downloadsRequested();
            else if (key === "search") (root.watching ? root.watchSearchRequested() : root.searchRequested());
            else if (key === "settings") root.settingsRequested();
            else root.profileRequested();
        }

        Keys.onLeftPressed: {
            if (index === 0) {
                sounds.play(sounds.move);
                tabs.forceActiveFocus();
            } else {
                sounds.play(sounds.move);
                index--;
            }
        }
        Keys.onRightPressed: {
            if (index < items.length - 1) {
                sounds.play(sounds.move);
                index++;
            } else {
                sounds.play(sounds.edge);
            }
        }
        Keys.onDownPressed: {
            sounds.play(sounds.row);
            root.focusMain();
        }
        Keys.onUpPressed: sounds.play(sounds.edge)
        Keys.onReturnPressed: (event) => {
            if (event.isAutoRepeat) return;
            sounds.play(sounds.select);
            activate(items[index].key);
        }

        Row {
            id: utilityRow
            height: parent.height
            spacing: 18 * root.u

            Repeater {
                model: utilities.items

                Rectangle {
                    id: utility
                    required property var modelData
                    required property int index
                    readonly property bool focused: utilities.activeFocus && utilities.index === index
                    readonly property bool chip: modelData.key === "downloads"
                    anchors.verticalCenter: parent.verticalCenter
                    width: chip ? chipRow.width + 40 * root.u : 56 * root.u
                    height: 56 * root.u
                    radius: height / 2
                    color: focused ? PlaypexTheme.white : PlaypexTheme.surface1
                    Behavior on color { ColorAnimation { duration: 160 } }

                    // the downloads chip: its icon and how far it all is, an amber line under
                    Row {
                        id: chipRow
                        visible: utility.chip
                        anchors.centerIn: parent
                        spacing: 10 * root.u
                        Kirigami.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24 * root.u
                            height: width
                            source: utility.modelData.icon
                            isMask: true
                            color: utility.focused ? PlaypexTheme.ink : PlaypexTheme.white
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Math.floor(root.downloadProgress * 100) + "%"
                                + (root.downloadCount > 1 ? "  ·  " + root.downloadCount : "")
                            color: utility.focused ? PlaypexTheme.ink : PlaypexTheme.white
                            font.family: root.displayFont
                            font.weight: Font.DemiBold
                            font.variableAxes: ({ "wght": 600 })
                            font.pixelSize: Math.round(24 * root.u)
                            font.features: { "tnum": 1 }
                        }
                    }
                    Rectangle {
                        visible: utility.chip
                        x: 24 * root.u
                        y: parent.height - 9 * root.u
                        width: Math.max(height, (parent.width - 48 * root.u) * root.downloadProgress)
                        height: 3 * root.u
                        radius: height / 2
                        color: PlaypexTheme.amber
                        Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        visible: !utility.modelData.avatar && !utility.chip
                        width: 26 * root.u
                        height: width
                        source: utility.modelData.icon
                        isMask: true
                        color: utility.focused ? PlaypexTheme.ink : PlaypexTheme.white
                    }
                    // the profile's picture, round; white around it when focused
                    Profiles.ProfileAvatar {
                        anchors.fill: parent
                        anchors.margins: utility.focused ? 4 * root.u : 0
                        visible: !!utility.modelData.avatar
                        avatar: utility.modelData.avatar || ""
                        radius: width / 2
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: utilities.activate(utility.modelData.key)
                    }
                }
            }

            Text {
                id: clock
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 16 * root.u
                color: Qt.rgba(1, 1, 1, 0.85)
                font.family: root.displayFont
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600 })
                font.pixelSize: Math.round(32 * root.u)
                function tick() { text = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat)); }
                Component.onCompleted: tick()
                Timer { interval: 10000; running: true; repeat: true; onTriggered: clock.tick() }
            }

        }
    }

    // ── depth of field: a rack focus, as a camera pulls focus from the
    // shelf to the top bar (the tabs, Search, Settings…). The shelf, its
    // details and Watch recede: they sink a little and shrink towards the
    // tabs, and only then go soft (the blur follows the move, as a lens
    // racks); a veil of ink rises from the bottom, so the further from the
    // tabs, the darker; a light comes up behind the tabs. Stepping back is
    // slow and deep, coming forward quick and sharp. `recede` drives the
    // move, `defocus` the blur (its layer only while there is blur) ──
    function motion(ms) { return PlaypexTheme.reduceMotion ? 0 : ms; }
    Item {
        id: depth
        readonly property bool back: tabs.activeFocus || utilities.activeFocus || root.quickOpen
        property real recede: 0
        property real defocus: 0
        width: root.width
        height: root.height
        opacity: 1 - 0.16 * recede
        scale: 1 - 0.035 * recede
        transformOrigin: Item.Top
        transform: Translate { y: 26 * root.u * depth.recede + root.quickDrop }
        states: State {
            name: "back"
            when: depth.back
            PropertyChanges { target: depth; recede: 1; defocus: 1 }
        }
        transitions: [
            Transition {
                to: "back"
                ParallelAnimation {
                    NumberAnimation { target: depth; property: "recede"; duration: root.motion(560); easing.type: Easing.OutQuint }
                    SequentialAnimation {
                        PauseAnimation { duration: root.motion(90) }
                        NumberAnimation { target: depth; property: "defocus"; duration: root.motion(460); easing.type: Easing.InOutSine }
                    }
                }
            },
            Transition {
                from: "back"
                ParallelAnimation {
                    NumberAnimation { target: depth; property: "defocus"; duration: root.motion(170); easing.type: Easing.OutCubic }
                    NumberAnimation { target: depth; property: "recede"; duration: root.motion(300); easing.type: Easing.OutCubic }
                }
            }
        ]
        layer.enabled: defocus > 0.01
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 0.62 * depth.defocus
            blurMax: 48
            autoPaddingEnabled: false
        }

        // ── the row ──
        FocusScope {
            id: row
            focus: true
            visible: !root.watching
            opacity: library.open || root.loadingRow ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
            x: 0
            y: 180 * root.u
            width: root.width
            height: bigH

            readonly property real bigW: Math.round(root.shape.bigW * root.u)
            readonly property real bigH: Math.round(root.shape.bigH * root.u)
            readonly property real smallW: Math.round(root.shape.smallW * root.u)
            readonly property real smallH: Math.round(root.shape.smallH * root.u)
            readonly property real gap: Math.round(26 * root.u)
            readonly property real labelGap: Math.round(30 * root.u)
            readonly property real labelWidth: nameLabel.visible ? Math.min(nameLabel.implicitWidth, 420 * root.u) : -labelGap
            // where the tiles after the current one start
            readonly property real afterX: root.leftMargin + bigW + labelGap + labelWidth + labelGap * 1.6
            Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            function move(step) {
                const i = root.currentIndex + step;
                if (i < 0 || i >= root.tiles.length) {
                    sounds.play(sounds.edge);
                    const t = tileRepeater.itemAt(root.currentIndex);
                    if (t) t.bump(step);
                    return;
                }
                sounds.play(sounds.move);
                art.travel = step;      // the next backdrop arrives from that side
                root.currentIndex = i;
            }

            Keys.onLeftPressed: move(-1)
            Keys.onRightPressed: move(1)
            Keys.onDownPressed: {
                sounds.play(sounds.row);
                openButton.forceActiveFocus();
            }
            Keys.onUpPressed: {
                sounds.play(sounds.row);
                tabs.forceActiveFocus();
            }

            // the shelf slides in from the side you switched to
            ParallelAnimation {
                id: rowSwap
                NumberAnimation { id: rowSlide; target: row; property: "x"; to: 0; duration: 380; easing.type: Easing.OutQuint }
                NumberAnimation { target: row; property: "opacity"; from: 0; to: 1; duration: 280; easing.type: Easing.OutCubic }
            }
            Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }
            Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }

            Repeater {
                id: tileRepeater
                model: root.tiles

                PsTile {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property int offset: index - root.currentIndex
                    u: root.u
                    iconSource: modelData.icon
                    glyph: root.glyphOf(modelData)
                    label: modelData.name || ""
                    // Apps: the icon alone, centred; its name beside the tile
                    labelled: offset === 0 && root.category !== "apps"
                    poster: glyph ? "" : (modelData[root.shape.art] || modelData.poster || "")
                    glassSource: glassSource
                    glassBehind: backdrop
                    glassRemap: x + y + row.x + row.y + root.quickDrop + depth.recede
                    running: !!modelData.running
                    current: offset === 0 && row.activeFocus
                    tint: offset === 0 ? root.currentTint : Qt.rgba(1, 1, 1, 0.2)

                    width: offset === 0 ? row.bigW : row.smallW
                    height: offset === 0 ? row.bigH : row.smallH
                    y: (row.bigH - height) / 2
                    x: offset === 0 ? root.leftMargin
                       : offset > 0 ? row.afterX + (offset - 1) * (row.smallW + row.gap)
                       : root.leftMargin + offset * (row.smallW + row.gap) - row.gap
                    // the one before the current peeks in at the left edge: more that way
                    opacity: enterFade * (offset < -1 ? 0 : offset === -1 ? 0.42 : (offset === 0 || row.activeFocus ? 1 : 0.55))
                    z: offset === 0 ? 2 : 1

                    // arriving with a tab switch: from that side, the further
                    // ones a little later and from further
                    property real enterFade: 1
                    transform: Translate { id: enter }
                    Component.onCompleted: {
                        if (root.arriving === 0 || PlaypexTheme.reduceMotion) return;
                        const k = Math.max(0, tile.offset);
                        enter.x = root.arriving * (64 + k * 26) * root.u;
                        tile.enterFade = 0;
                        enterPause.duration = 40 + k * 32;
                        enterAnim.restart();
                    }
                    SequentialAnimation {
                        id: enterAnim
                        PauseAnimation { id: enterPause }
                        ParallelAnimation {
                            NumberAnimation { target: enter; property: "x"; to: 0; duration: 520; easing.type: Easing.OutQuint }
                            NumberAnimation { target: tile; property: "enterFade"; to: 1; duration: 300; easing.type: Easing.OutCubic }
                        }
                    }

                    Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 220 } }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            row.forceActiveFocus();
                            if (tile.offset === 0) {
                                root.activate();
                            } else {
                                sounds.play(sounds.move);
                                root.currentIndex = tile.index;
                            }
                        }
                    }
                }
            }

            // the current app's name, beside its tile
            Text {
                id: nameLabel
                x: root.leftMargin + row.bigW + row.labelGap
                anchors.verticalCenter: parent.verticalCenter
                width: row.labelWidth
                text: root.current ? root.current.name : ""
                elide: Text.ElideRight
                color: PlaypexTheme.white
                // a console app's name is on its tile (not in Apps: beside it)
                visible: !root.glyphOf(root.current) || root.category === "apps"
                opacity: row.activeFocus ? 1 : 0.6
                font.family: PlaypexTheme.fontBook
                font.weight: Font.Medium
                font.pixelSize: Math.round(30 * root.u)
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
        }

        // ── below the row: the focused app, large ──
        Item {
            id: hero
            visible: !root.watching
            opacity: library.open || root.loadingRow ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
            x: root.leftMargin
            y: row.y + row.height + 150 * root.u
            width: root.width - root.leftMargin * 2
            height: root.height - y

            // a short fade and rise each time the focused app changes
            property string shownId: root.currentId
            onShownIdChanged: {
                if (shownId === "") return;      // between two tabs
                // a tab switch: from that side (taken once)
                const side = root.heroFrom;
                root.heroFrom = 0;
                heroFade.duration = side !== 0 ? 420 : 360;
                heroRise.from = side !== 0 ? 0 : 18 * root.u;
                heroSlide.from = side;
                heroAnim.restart();
            }
            // (with a tab switch: from that side instead, after the row)
            ParallelAnimation {
                id: heroAnim
                NumberAnimation { id: heroFade; target: heroContent; property: "opacity"; from: 0; to: 1; duration: 360; easing.type: Easing.OutCubic }
                NumberAnimation { id: heroRise; target: heroContent; property: "y"; from: 18 * root.u; to: 0; duration: 420; easing.type: Easing.OutCubic }
                NumberAnimation { id: heroSlide; target: heroContent; property: "x"; from: 0; to: 0; duration: root.motion(560); easing.type: Easing.OutQuint }
            }

            Column {
                id: heroContent
                width: parent.width
                spacing: 18 * root.u

                Item {
                    width: Math.min(parent.width, 1300 * root.u)
                    height: logo.visible ? logo.height : title.height

                    // the app's logo, when it has one, instead of its name
                    Image {
                        id: logo
                        source: root.current && root.current.logo && !root.glyphOf(root.current) ? root.current.logo : ""
                        visible: status === Image.Ready
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                        horizontalAlignment: Image.AlignLeft
                        width: Math.min(560 * root.u, parent.width)
                        height: Math.round(150 * root.u)
                    }
                    // a console app: its white icon before its name
                    Image {
                        id: heroGlyph
                        readonly property string glyph: root.glyphOf(root.current)
                        visible: !logo.visible && glyph !== "" && root.category !== "apps"
                        anchors.verticalCenter: title.verticalCenter
                        width: Math.round(84 * root.u)
                        height: width
                        sourceSize.width: 168
                        sourceSize.height: 168
                        source: glyph ? Qt.resolvedUrl("../../icons/ui/sys-" + glyph + ".svg") : ""
                    }
                    Text {
                        id: title
                        visible: !logo.visible
                        x: heroGlyph.visible ? heroGlyph.width + 30 * root.u : 0
                        width: parent.width - x
                        text: root.current ? root.current.name : ""
                        color: PlaypexTheme.white
                        elide: Text.ElideRight
                        font.family: root.displayFont
                        font.weight: Font.ExtraBold
                        font.variableAxes: ({ "wght": 800 })
                        font.pixelSize: Math.round(88 * root.u)
                        font.letterSpacing: -0.035 * Math.round(88 * root.u)
                    }
                }

                Row {
                    spacing: 18 * root.u
                    visible: statusLine.text.length > 0
                    Rectangle {
                        visible: root.current && root.current.running
                        width: 10 * root.u; height: width; radius: width / 2
                        color: PlaypexTheme.amber
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        id: statusLine
                        text: !root.current ? ""
                            : root.current.running ? root.translate("Running")
                            : root.current.favourite && root.category !== "apps" ? root.translate("Favourite") : ""
                        color: root.current && root.current.running ? PlaypexTheme.amber : PlaypexTheme.colorTextMuted
                        font.family: PlaypexTheme.fontBook
                        font.pixelSize: Math.round(22 * root.u)
                    }
                }

                Text {
                    width: Math.min(parent.width, 900 * root.u)
                    text: root.current ? (root.current.comment || "") : ""
                    // Apps: the name and Open, nothing else
                    visible: text.length > 0 && root.category !== "apps"
                    color: PlaypexTheme.colorTextSecondary
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.family: PlaypexTheme.fontBook
                    font.pixelSize: Math.round(26 * root.u)
                    lineHeight: 1.15
                }

                Item { width: 1; height: 16 * root.u }

                FocusScope {
                    id: actions
                    width: buttons.width
                    height: buttons.height

                    Keys.onUpPressed: {
                        sounds.play(sounds.row);
                        root.focusMain();
                    }
                    Keys.onDownPressed: sounds.play(sounds.edge)

                    Row {
                        id: buttons
                        spacing: 20 * root.u

                        PsButton {
                            id: openButton
                            u: root.u
                            focus: true
                            text: root.isLibraryTile ? root.translate("Open")
                                : root.current && root.current.running ? root.translate("Switch to") : root.translate("Open")
                            onClicked: root.activate()
                            Keys.onRightPressed: (event) => {
                                if (closeButton.visible) {
                                    sounds.play(sounds.move);
                                    closeButton.forceActiveFocus();
                                } else if (editButton.visible) {
                                    sounds.play(sounds.move);
                                    editButton.forceActiveFocus();
                                } else {
                                    sounds.play(sounds.edge);
                                }
                            }
                            Keys.onLeftPressed: sounds.play(sounds.edge)
                        }

                        PsButton {
                            id: closeButton
                            u: root.u
                            visible: !root.isLibraryTile && root.current && root.current.running
                            text: root.translate("Close")
                            onClicked: {
                                sounds.play(sounds.back);
                                root.closeRequested(root.current.id);
                                root.focusMain();
                            }
                            Keys.onLeftPressed: {
                                sounds.play(sounds.move);
                                openButton.forceActiveFocus();
                            }
                            Keys.onRightPressed: {
                                if (editButton.visible) {
                                    sounds.play(sounds.move);
                                    editButton.forceActiveFocus();
                                } else {
                                    sounds.play(sounds.edge);
                                }
                            }
                            onVisibleChanged: if (!visible && activeFocus) openButton.forceActiveFocus()
                        }

                        // More: how it looks, off the home, a game added here's form
                        PsButton {
                            id: editButton
                            u: root.u
                            visible: root.moreFor(root.current, false).length > 0
                            icon: "more"
                            Accessible.name: root.translate("More")
                            onClicked: {
                                sounds.play(sounds.select);
                                root.openMore(root.current, editButton, false);
                            }
                            Keys.onLeftPressed: {
                                sounds.play(sounds.move);
                                (closeButton.visible ? closeButton : openButton).forceActiveFocus();
                            }
                            Keys.onRightPressed: sounds.play(sounds.edge)
                            onVisibleChanged: if (!visible && activeFocus) openButton.forceActiveFocus()
                        }
                    }
                }
            }
        }

        // ── loading: where the games go, a wave of light across the tiles and
        // the title lines until the games database is read ──
        Item {
            id: placeholders
            anchors.fill: parent
            visible: opacity > 0
            opacity: root.loadingRow && !root.watching && !library.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
            readonly property var shapes: [
                // x, y, w, h, radius (the big tile, five small ones, the title, a line)
                [0, 0, row.bigW, row.bigH, 26],
                [row.bigW + 60, (row.bigH - row.smallH) / 2, row.smallW, row.smallH, 20],
                [row.bigW + 60 + (row.smallW + row.gap), (row.bigH - row.smallH) / 2, row.smallW, row.smallH, 20],
                [row.bigW + 60 + 2 * (row.smallW + row.gap), (row.bigH - row.smallH) / 2, row.smallW, row.smallH, 20],
                [row.bigW + 60 + 3 * (row.smallW + row.gap), (row.bigH - row.smallH) / 2, row.smallW, row.smallH, 20],
                [row.bigW + 60 + 4 * (row.smallW + row.gap), (row.bigH - row.smallH) / 2, row.smallW, row.smallH, 20],
                [0, row.bigH + 150 * root.u, 560 * root.u, 84 * root.u, 18],
                [0, row.bigH + 260 * root.u, 400 * root.u, 26 * root.u, 13]
            ]
            Repeater {
                model: placeholders.shapes
                Rectangle {
                    required property var modelData
                    required property int index
                    x: root.leftMargin + modelData[0]
                    y: row.y + modelData[1]
                    width: modelData[2]
                    height: modelData[3]
                    radius: modelData[4] * root.u
                    color: Qt.rgba(1, 1, 1, 0.07)
                    // the wave: each a beat after the one before
                    SequentialAnimation on opacity {
                        running: placeholders.visible && !PlaypexTheme.reduceMotion
                        loops: Animation.Infinite
                        PauseAnimation { duration: index * 90 }
                        NumberAnimation { from: 0.45; to: 1; duration: 520; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1; to: 0.45; duration: 520; easing.type: Easing.InOutSine }
                        PauseAnimation { duration: (8 - index) * 90 }
                    }
                }
            }
        }

        // ── Watch: the server's rows, the focused title above them ──
        WatchUi.WatchView {
            id: watch
            width: root.width
            height: root.height
            visible: root.watching
            opacity: library.open ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
            u: root.u
            leftMargin: root.leftMargin
            sounds: sounds
            translate: root.translate
            onExitUp: tabs.forceActiveFocus()
            onTitleRequested: (t) => root.titleRequested(t)

            ParallelAnimation {
                id: watchSwap
                NumberAnimation { target: watch; property: "x"; from: rowSlide.from; to: 0; duration: 380; easing.type: Easing.OutQuint }
                NumberAnimation { target: watch; property: "opacity"; from: 0; to: 1; duration: 280; easing.type: Easing.OutCubic }
            }
        }
    }

    // the veil of the rack focus: ink rising from the bottom while the shelf
    // is out of focus, so the further from the tabs, the darker
    Rectangle {
        y: brandBar.y + brandBar.height + 40 * root.u
        width: root.width
        height: root.height - y
        opacity: depth.recede
        visible: opacity > 0.01
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(PlaypexTheme.ink, 0) }
            GradientStop { position: 0.55; color: Qt.alpha(PlaypexTheme.ink, 0.35) }
            GradientStop { position: 1; color: Qt.alpha(PlaypexTheme.ink, 0.72) }
        }
    }

    // ── quick settings, above the tabs (Up from them) ──
    PsQuickSettings {
        id: quick
        anchors.fill: parent
        visible: reveal > 0.001 || peek > 0.001
        reveal: root.quickOpen ? 1 : 0
        Behavior on reveal { NumberAnimation { duration: root.motion(root.quickOpen ? 520 : 300); easing.type: Easing.OutQuint } }
        peek: root.quickPeek ? 1 : 0
        Behavior on peek { NumberAnimation { duration: root.motion(root.quickPeek ? 460 : 240); easing.type: Easing.OutQuint } }
        u: root.u
        sounds: sounds
        translate: root.translate
        glassSource: glassSource
        glassBehind: backdrop
        volume: root.volume
        muted: root.muted
        outputs: root.outputs
        brightness: root.brightness
        network: root.network
        bluetoothAvailable: root.bluetoothAvailable
        bluetoothOn: root.bluetoothOn
        bluetoothDevices: root.bluetoothDevices
        onBluetoothRequested: root.bluetoothRequested()
        peeking: root.quickPeek
        onVolumeRequested: (v) => root.volumeRequested(v)
        onMuteRequested: (m) => root.muteRequested(m)
        onOutputRequested: (id) => root.outputRequested(id)
        onBrightnessRequested: (v) => root.brightnessRequested(v)
        onNetworkRequested: root.networkRequested()
        onPowerRequested: (a) => root.powerRequested(a)
        onClosed: root.closeQuick()
    }

    // ── the library, over everything ──
    PsLibrary {
        id: library
        anchors.fill: parent
        z: 10
        u: root.u
        sounds: sounds
        translate: root.translate
        displayFont: root.displayFont
        apps: root.library
        onOptionsRequested: (app, item) => root.openMore(app, item, true)
        onLaunchRequested: (id) => {
            const app = root.library.find(a => a.id === id) || { id: id, name: "", icon: "" };
            const rect = library.currentRect(root);
            library.hide();
            root.focusMain();
            root.launch(app, rect);
        }
    }

    // ── the launch screen, over everything ──
    PsLaunch {
        id: launchScreen
        anchors.fill: parent
        z: 20
        u: root.u
        translate: root.translate
        displayFont: root.displayFont
    }

    // More: how an app looks, off the home, added to its row
    PsContextMenu {
        id: moreMenu
        property var app: null
        z: 20
        u: root.u
        sounds: sounds
        translate: root.translate
        onChosen: (key) => {
            const app = moreMenu.app;
            if (!app) return;
            if (key === "look") root.lookRequested(app);
            else if (key === "game") root.editGameRequested(app.id);
            else if (key === "hide") { root.hideRequested(app.id); root.focusMain(); }
            else if (key === "pin") root.pinRequested(app.id);
        }
    }
}
