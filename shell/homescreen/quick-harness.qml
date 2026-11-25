import QtQuick
import QtQuick.Window
import QtTest
import "org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
import "org.kde.bigscreen.homescreen/contents/ui/theme"
// Tries the console apps' glass tiles, the tab switch and quick settings,
// without Plasma:
//   qml quick-harness.qml -- <dir for screenshots>   (default: ./shots)
Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#0e0e0f"
    readonly property string pkg: Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/")
    readonly property string shots: {
        const a = Qt.application.arguments, i = a.indexOf("--");
        return i >= 0 && a[i + 1] ? a[i + 1] : "shots";
    }
    function art(d) { return { card: w.pkg + "art/" + d + "/card.jpg", poster: w.pkg + "art/" + d + "/poster.jpg", backdrop: w.pkg + "art/" + d + "/backdrop.jpg", logo: w.pkg + "art/" + d + "/logo.png" }; }
    function app(id, name, icon, comment, cat, extra) { return Object.assign({ id: id, name: name, icon: icon, comment: comment, category: cat, running: false, favourite: true }, extra || {}); }
    readonly property var everything: [
        app("bo2", "Call of Duty: Black Ops II", "applications-games", "A near-future Cold War, from the 1980s to 2025", "games", art("playpex-game-black-ops-2")),
        app("gow", "God of War", "applications-games", "Kratos and Atreus set out across the Norse realms", "games", art("playpex-game-god-of-war")),
        app("rdr2", "Red Dead Redemption 2", "applications-games", "America, 1899. Arthur Morgan and the Van der Linde gang", "games", Object.assign(art("playpex-game-rdr2"), { running: true })),
        app("steam", "Steam", "steam", "Play your games", "games"),
        Object.assign(app("playpex-add-game", "Add a game", "list-add", "A game on this console that isn't here yet", "games", art("playpex-add-game")), { builtin: true }),
        Object.assign(app("playpex-files", "Files", "system-file-manager", "The folders and disks of this console", "apps", art("playpex-files")), { builtin: true }),
        Object.assign(app("playpex-downloads", "Downloads", "folder-download", "Torrents on your Playpex server", "apps", art("playpex-downloads")), { builtin: true }),
        app("playpex-tv.desktop", "Media Manager", "playpex-tv", "Films and shows from your Playpex server", "apps", Object.assign(art("playpex-tv"), { running: true })),
        app("vacuumtube.desktop", "YouTube", "playpex-youtube", "YouTube on the TV", "apps", Object.assign(art("vacuumtube"), { tint: "#ff0033" })),
        app("vlc", "VLC media player", "vlc", "Read, capture, broadcast your multimedia streams", "apps"),
        app("elisa", "Elisa", "elisa", "Play your music", "apps"),
        app("firefox", "Firefox", "firefox", "Browse the World Wide Web", "apps"),
        app("dolphin", "Dolphin", "system-file-manager", "File manager", "apps"),
        app("kdeconnect", "KDE Connect", "kdeconnect", "Your phone and this TV", "apps"),
        app("konsole", "Konsole", "utilities-terminal", "Terminal", "apps"),
        app("discover", "Discover", "plasmadiscover", "Install apps", "apps"),
        app("settings", "System Settings", "systemsettings", "Settings", "apps"),
        app("spectacle", "Spectacle", "spectacle", "Screenshots", "apps")
    ]
    Item { id: stage; anchors.fill: parent
        Keys.onShortcutOverride: (event) => { InputMode.key(event.key); event.accepted = false; }
        Image { anchors.fill: parent; source: Qt.resolvedUrl("../wallpaper/3840x2160.jpg"); sourceSize.width: 1920 }
        Ps.InputWatcher {}
        Ps.PsHome {
            id: home
            anchors.fill: parent
            soundsEnabled: false
            profileName: "Sam"
            profileAvatar: "avatar-07"
            downloadCount: 2
            downloadProgress: 0.62
            rows: ({ games: w.everything.filter(a => a.category === "games"), watch: w.everything.filter(a => a.category === "watch"), apps: w.everything.filter(a => a.category === "apps").sort((a, b) => (b.id === "playpex-tv.desktop") - (a.id === "playpex-tv.desktop") || (b.id === "playpex-downloads") - (a.id === "playpex-downloads") || (b.id === "vacuumtube.desktop") - (a.id === "vacuumtube.desktop")).slice(0, 6) })
            library: w.everything.slice().sort((a, b) => a.name.localeCompare(b.name))
            onLaunchRequested: (id) => console.warn("LAUNCH", id)
            onLookRequested: (app) => console.warn("LOOK", app.id)
            gamesLoading: w.loadingGames
            volume: w.volume
            muted: w.muted
            outputs: [{ id: "hdmi", name: "TV speakers (HDMI)", current: w.output === "hdmi" }, { id: "bt", name: "Headphones", current: w.output === "bt" }]
            brightness: w.bright
            network: "Home 5G"
            bluetoothAvailable: true
            bluetoothOn: true
            bluetoothDevices: ["DualSense"]
            onBluetoothRequested: console.warn("BLUETOOTH")
            onVolumeRequested: (v) => { w.volume = v; console.warn("VOLUME", v); }
            onMuteRequested: (m) => { w.muted = m; console.warn("MUTED", m); }
            onOutputRequested: (id) => { w.output = id; console.warn("OUTPUT", id); }
            onBrightnessRequested: (v) => { w.bright = v; console.warn("BRIGHTNESS", v); }
            onNetworkRequested: console.warn("NETWORK")
            onPowerRequested: (a) => console.warn("POWER", a)
        }
        Ps.PsControlCenter {
            id: cc
            anchors.fill: parent
            soundsEnabled: false
            downloadCount: 2
            downloadProgress: 0.62
            downloadTitle: "Dune: Part Two"
            downloadStatus: "and 1 more  ·  8.5 MB/s"
            cards: [{ key: "home", name: "Home", icon: "go-home-symbolic" },
                    { key: "task:0", name: "Red Dead Redemption 2", icon: "applications-games", running: true, poster: w.pkg + "art/playpex-game-rdr2/poster.jpg", backdrop: w.pkg + "art/playpex-game-rdr2/backdrop.jpg" },
                    { key: "task:1", name: "Media Manager", icon: "playpex-tv", running: true, poster: w.pkg + "art/playpex-tv/poster.jpg", backdrop: w.pkg + "art/playpex-tv/backdrop.jpg" },
                    { key: "task:2", name: "Firefox", icon: "firefox", running: true }]
            controls: [{ key: "search", name: "Search", icon: "system-search-symbolic" },
                       { key: "controller", name: "Controller", icon: "input-gamepad-symbolic", on: true },
                       { key: "keyboard", name: "Keyboard", icon: "input-keyboard-virtual-symbolic", on: false },
                       { key: "sound", name: "Sound", icon: "audio-volume-high-symbolic" },
                       { key: "wifi", name: "Wi-Fi", icon: "network-wireless-symbolic" },
                       { key: "settings", name: "Settings", icon: "settings-configure-symbolic" },
                       { key: "screenshot", name: "Screenshot", icon: "view-fullscreen-symbolic" },
                       { key: "power", name: "Power", icon: "system-shutdown-symbolic" }]
            onCardActivated: (k) => console.warn("CARD", k)
            onControlActivated: (k) => console.warn("CONTROL", k)
            onCardCloseRequested: (k) => console.warn("CLOSE", k)
            onCloseRequested: { console.warn("CC CLOSE"); cc.close(); }
        }
    }
    property real volume: 0.62
    property bool muted: false
    property string output: "hdmi"
    property real bright: 0.8
    // the games database being read for the first moments
    property bool loadingGames: true
    Timer { interval: 300; running: true; onTriggered: w.loadingGames = false }
    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { stage.grabToImage(r => { r.saveToFile(w.shots + "/" + name + ".png"); next(); }); }
    property var steps: [
        () => home.forceActiveFocus(),
        () => { for (let i = 0; i < 4; i++) key(Qt.Key_Right); },
        () => shot("1-games-add-game", go),
        () => key(Qt.Key_Right),
        () => shot("1b-games-library", go),
        // a tab switch to Apps, caught mid-way, then settled
        () => { key(Qt.Key_Up); key(Qt.Key_Right); },
        () => { key(Qt.Key_Right); t.interval = 140; },
        () => shot("2a-switch-140ms", go),
        () => { t.interval = 900; },
        () => shot("2b-apps-tabs", go),
        () => { key(Qt.Key_Down); t.interval = 900; },
        () => shot("2c-apps", go),
        () => { key(Qt.Key_Right); },
        () => shot("2d-apps-downloads", go),
        // quick settings: the tab at the top edge, then them
        () => { key(Qt.Key_Up); t.interval = 1400; },
        () => shot("3-quick-folded", go),
        () => { t.interval = 700; },
        () => { key(Qt.Key_Up); console.warn("quick open:", home.quickOpen); },
        () => shot("3a-quick", go),
        () => { key(Qt.Key_Return); key(Qt.Key_Right); key(Qt.Key_Right); },
        () => shot("3b-quick-volume", go),
        () => { key(Qt.Key_Return); key(Qt.Key_Right); key(Qt.Key_Return); },
        () => shot("3c-quick-output", go),
        () => { key(Qt.Key_Down); key(Qt.Key_Return); },
        () => { for (let i = 0; i < 4; i++) key(Qt.Key_Right); key(Qt.Key_Return); },
        () => shot("3d-quick-power", go),
        () => { key(Qt.Key_Escape); },
        () => { key(Qt.Key_Down); console.warn("quick open after Down:", home.quickOpen); },
        () => shot("3e-closed", go),
        () => Qt.quit()
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 700; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
