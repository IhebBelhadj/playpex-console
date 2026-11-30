// The console's world, live (the shader drawn every frame, as on the TV):
//
//   QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qml shell/homescreen/tools/world-live.qml
//
// Space: the world alone / the home over it. The arrows drive the home as on
// the TV (Up: the tabs, then quick settings; Down: back). Tab: the next tab.
// F: full screen. Esc: quit.
import QtQuick
import QtQuick.Window
import "../org.kde.bigscreen.homescreen/contents/ui/world" as World
import "../org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
import "../org.kde.bigscreen.homescreen/contents/ui/theme"
import "../harness-theme.js" as HarnessTheme

Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#141414"
    title: "Playpex Console: the world, live"
    visibility: Window.FullScreen
    readonly property string pkg: Qt.resolvedUrl("../org.kde.bigscreen.homescreen/contents/")
    property bool withHome: true
    Component.onCompleted: HarnessTheme.load(Themes, w.pkg, "eclipse")

    World.World { anchors.fill: parent; visible: !w.withHome }
    Loader {
        id: homeLoader
        anchors.fill: parent
        active: w.withHome
        focus: true
        sourceComponent: Ps.PsHome {
            id: home
            soundsEnabled: false
            rows: ({ games: [{ id: "x", name: "Red Dead Redemption 2", category: "games",
                               poster: w.pkg + "art/playpex-game-rdr2/poster.jpg", backdrop: w.pkg + "art/playpex-game-rdr2/backdrop.jpg", logo: w.pkg + "art/playpex-game-rdr2/logo.png" }],
                      watch: [],
                      apps: [{ id: "chrome", name: "Chrome", icon: "google-chrome", category: "apps" },
                             { id: "konsole", name: "Konsole", icon: "konsole", category: "apps" },
                             { id: "files", name: "Files", icon: "folder", category: "apps" },
                             { id: "library", name: "Library", icon: "folder", category: "apps" }] })
            focus: true
            Component.onCompleted: { setCategory(2); Qt.callLater(focusMain); }
        }
    }
    Shortcut { sequence: "Esc"; context: Qt.ApplicationShortcut; onActivated: Qt.quit() }
    Shortcut { sequence: "Space"; context: Qt.ApplicationShortcut; onActivated: w.withHome = !w.withHome }
    Shortcut { sequence: "F"; context: Qt.ApplicationShortcut; onActivated: w.visibility = w.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen }
    Shortcut { sequence: "Tab"; context: Qt.ApplicationShortcut; onActivated: if (homeLoader.item) homeLoader.item.setCategory((homeLoader.item.categoryIndex + 1) % 3) }
}
