import QtQuick
import QtQuick.Window
import QtTest
import "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#0e0e0f"
    function art(d) { return { card: "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/art/" + d + "/card.jpg", poster: "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/art/" + d + "/poster.jpg", backdrop: "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/art/" + d + "/backdrop.jpg", logo: "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/art/" + d + "/logo.png" }; }
    function app(id, name, icon, comment, cat, extra) { return Object.assign({ id: id, name: name, icon: icon, comment: comment, category: cat, running: false, favourite: true }, extra || {}); }
    readonly property var everything: [
        app("gow", "God of War", "applications-games", "Kratos and Atreus set out across the Norse realms", "games", art("playpex-game-god-of-war")),
        app("rdr2", "Red Dead Redemption 2", "applications-games", "America, 1899. Arthur Morgan and the Van der Linde gang", "games", Object.assign(art("playpex-game-rdr2"), { running: true })),
        app("steam", "Steam", "steam", "Play your games", "games"),
        app("ptv", "Playpex TV", "playpex-tv", "Your library. Every screen.", "watch", Object.assign(art("playpex-tv"), { running: true })),
        app("vlc", "VLC media player", "vlc", "Read, capture, broadcast your multimedia streams", "watch"),
        app("elisa", "Elisa", "elisa", "Play your music", "watch"),
        app("firefox", "Firefox", "firefox", "Browse the World Wide Web", "apps"),
        app("dolphin", "Dolphin", "system-file-manager", "File manager", "apps"),
        app("kdeconnect", "KDE Connect", "kdeconnect", "Your phone and this TV", "apps"),
        app("konsole", "Konsole", "utilities-terminal", "Terminal", "apps"),
        app("discover", "Discover", "plasmadiscover", "Install apps", "apps"),
        app("settings", "System Settings", "systemsettings", "Settings", "apps"),
        app("spectacle", "Spectacle", "spectacle", "Screenshots", "apps")
    ]
    Item { id: stage; anchors.fill: parent
        Image { anchors.fill: parent; source: "file:///home/iheb/projects/playpex-bigscreen/wallpaper/3840x2160.jpg"; sourceSize.width: 1920 }
        Ps.PsHome {
            id: home
            anchors.fill: parent
            soundsEnabled: false
            rows: ({ games: w.everything.filter(a => a.category === "games"), watch: w.everything.filter(a => a.category === "watch"), apps: w.everything.filter(a => a.category === "apps").slice(0, 6) })
            library: w.everything.slice().sort((a, b) => a.name.localeCompare(b.name))
            onLaunchRequested: (id) => console.warn("LAUNCH", id)
        }
        Ps.PsControlCenter {
            id: cc
            anchors.fill: parent
            soundsEnabled: false
            cards: [{ key: "home", name: "Home", icon: "go-home-symbolic" },
                    { key: "task:0", name: "Red Dead Redemption 2", icon: "applications-games", running: true, poster: "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/art/playpex-game-rdr2/poster.jpg", backdrop: "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/art/playpex-game-rdr2/backdrop.jpg" },
                    { key: "task:1", name: "Playpex TV", icon: "playpex-tv", running: true, poster: "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/art/playpex-tv/poster.jpg", backdrop: "file:///home/iheb/projects/playpex-bigscreen/homescreen/org.kde.bigscreen.homescreen/contents/art/playpex-tv/backdrop.jpg" },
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
    TestEvent { id: ev }
    function key(k) { ev.keyClick(k, Qt.NoModifier, -1); }
    function shot(name, next) { stage.grabToImage(r => { r.saveToFile("/tmp/claude-1000/-home-iheb-projects-Playpex/ee9034bc-51c1-4428-84ca-bf95319b7478/scratchpad/shots/" + name + ".png"); next(); }); }
    property var steps: [
        () => home.forceActiveFocus(),
        () => shot("1-games", go),
        () => key(Qt.Key_Tab),
        () => shot("2-watch", go),
        () => { key(Qt.Key_Right); },
        () => shot("3-watch-peek", go),
        () => key(Qt.Key_Tab),
        () => shot("4-apps", go),
        () => { key(Qt.Key_Up); key(Qt.Key_Right); },
        () => shot("5-utilities", go),
        () => { key(Qt.Key_Down); for (let i = 0; i < 9; i++) key(Qt.Key_Right); key(Qt.Key_Return); },
        () => { console.warn("library open", home.libraryOpen, "canGoBack", home.canGoBack); key(Qt.Key_Cancel); key(Qt.Key_Escape); },
        () => console.warn("after B (Cancel+Escape): library open", home.libraryOpen),
        () => { cc.open(); cc.forceActiveFocus(); },
        () => { t.interval = 900; },
        () => shot("6-menu", go),
        () => { t.interval = 700; key(Qt.Key_Down); },
        () => shot("7-menu-options", go),
        () => { key(Qt.Key_Up); key(Qt.Key_Left); },
        () => shot("8-menu-home", go),
        () => Qt.quit()
    ]
    property int step: 0
    function go() { t.restart(); }
    Timer { id: t; interval: 700; running: true; onTriggered: { const f = w.steps[w.step++]; f(); if (!String(f).includes("shot(")) t.restart(); } }
}
