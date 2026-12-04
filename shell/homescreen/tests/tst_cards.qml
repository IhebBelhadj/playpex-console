// homeoverlay/cards.js: each window's card in the Home overlay shows what the
// home shows for it (console polish plan, Task 2)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/homeoverlay/cards.js" as Cards
import "../org.kde.bigscreen.homescreen/contents/ui/ps/glyphs.js" as Glyphs

TestCase {
    name: "Cards"

    readonly property var entries: [
        { id: "playpex-custom-hollow-knight", name: "Hollow Knight", poster: "file:///g/hk/poster.jpg" },
        { id: "playpex-custom-celeste", name: "Celeste", poster: "file:///g/ce/poster.jpg" },
        { id: "google-chrome", name: "Chrome", icon: "google-chrome", poster: "" },
        { id: "playpex-tv.desktop", name: "Playpex TV", icon: "playpex-tv", poster: "" }
    ]

    function test_game_by_slug() {
        compare(Cards.cardFor({ appId: "steam_app_0", name: "wine", pid: 10 }, entries, "celeste").poster, "file:///g/ce/poster.jpg");
        compare(Cards.cardFor({ appId: "steam_app_0", name: "wine", pid: 11 }, entries, "hollow-knight").name, "Hollow Knight");
    }

    // real entries: "playpex-custom-<slug>.desktop"; a launch scope adds a
    // random suffix ("celeste-1234"); the longest matching slug wins
    function test_game_by_slug_real_ids() {
        const real = [
            { id: "playpex-custom-dead.desktop", name: "Dead", poster: "file:///d.jpg" },
            { id: "playpex-custom-dead-cells.desktop", name: "Dead Cells", poster: "file:///dc.jpg" }
        ];
        compare(Cards.cardFor({ appId: "wine", name: "wine", pid: 1 }, real, "dead-cells").name, "Dead Cells");
        compare(Cards.cardFor({ appId: "wine", name: "wine", pid: 1 }, real, "dead-cells-1234").name, "Dead Cells");
        compare(Cards.cardFor({ appId: "wine", name: "wine", pid: 1 }, real, "dead").name, "Dead");
    }

    function test_app_by_id() {
        const c = Cards.cardFor({ appId: "Google-Chrome.desktop", name: "Google Chrome", pid: 3 }, entries, "");
        compare(c.poster, "");
        compare(c.glyph, "globe");
        compare(c.name, "Chrome");
    }

    function test_console_app_keeps_its_glyph() {
        compare(Cards.cardFor({ appId: "playpex-tv", name: "Playpex TV", pid: 6 }, entries, "").glyph, "media");
    }

    // apps show their line icon as on the home's Apps row, not the old art
    // with the name drawn in it; a look the user chose, and games, keep theirs
    function test_apps_never_show_their_old_poster() {
        const art = [
            { id: "playpex-tv.desktop", name: "Media Manager", category: "apps", poster: "file:///art/playpex-tv/poster.jpg" },
            { id: "playpex-files", name: "Files", category: "apps", poster: "file:///art/playpex-files/poster.jpg" },
            { id: "vacuumtube.desktop", name: "YouTube", category: "apps", poster: "file:///art/vacuumtube/poster.jpg" },
            { id: "steam.desktop", name: "Steam", category: "games", poster: "file:///art/steam/poster.jpg" },
            { id: "my-app.desktop", name: "Mine", category: "apps", poster: "file:///mine.jpg", customLook: true }
        ];
        let c = Cards.cardFor({ appId: "playpex-tv", name: "Playpex TV", pid: 1 }, art, "");
        compare(c.poster, "");
        compare(c.glyph, "media");
        compare(c.name, "Media Manager");
        c = Cards.cardFor({ appId: "playpex-files", name: "Files", pid: 2 }, art, "");
        compare(c.poster, "");
        compare(c.glyph, "files");
        c = Cards.cardFor({ appId: "vacuumtube", name: "VacuumTube", pid: 3 }, art, "");
        compare(c.poster, "");
        compare(c.glyph, "video");
        compare(Cards.cardFor({ appId: "steam", name: "Steam", pid: 4 }, art, "").poster, "file:///art/steam/poster.jpg");
        compare(Cards.cardFor({ appId: "my-app", name: "Mine", pid: 5 }, art, "").poster, "file:///mine.jpg");
    }

    // the Library's tiles and the overlay's cards share it (ps/glyphs.js face)
    function test_face_app_icon_game_picture() {
        compare(Glyphs.face({ id: "playpex-downloads", category: "apps", poster: "file:///p.jpg" }), { poster: "", glyph: "downloads" });
        compare(Glyphs.face({ id: "org.kde.dolphin.desktop", name: "Dolphin", category: "apps", poster: "" }), { poster: "", glyph: "folder" });
        compare(Glyphs.face({ id: "celeste", category: "games", poster: "file:///c.jpg" }), { poster: "file:///c.jpg", glyph: "" });
        compare(Glyphs.face({ id: "playpex-tv.desktop", category: "apps", poster: "file:///m.jpg", customLook: true }), { poster: "file:///m.jpg", glyph: "" });
    }

    function test_unknown_app_gets_glyph() {
        const c = Cards.cardFor({ appId: "org.kde.konsole", name: "Konsole", pid: 4 }, entries, "");
        compare(c.glyph, "terminal");
        compare(c.poster, "");
        compare(Cards.cardFor({ appId: "xyz", name: "Thing", pid: 5 }, entries, "").glyph, "app");
    }

    function test_hidden_helpers_left_out() {
        verify(Cards.skip({ appId: "playpex-keyboard", name: "Playpex Keyboard" }));
        verify(!Cards.skip({ appId: "google-chrome", name: "Chrome" }));
    }
}
