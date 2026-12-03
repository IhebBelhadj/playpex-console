// notify/NotifyBanner.qml and NotifyLevel.qml: the card at the top right and
// the volume level (console notifications plan, Task 3)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/notify" as N
import "../org.kde.bigscreen.homescreen/contents/ui/theme"

Item {
    id: stage
    width: 1920
    height: 1080

    Component { id: bannerC; N.NotifyBanner { u: 1 } }
    Component { id: levelC; N.NotifyLevel { u: 1; showing: true } }

    TestCase {
        name: "NotifyViews"
        when: windowShown

        function banner(n) {
            const b = createTemporaryObject(bannerC, stage);
            b.notification = n;
            return b;
        }

        function test_kinds_color_the_tile() {
            compare(findChild(banner({ kind: "success", title: "A" }), "iconTile").color, ConsoleTheme.accent);
            compare(findChild(banner({ kind: "error", title: "A" }), "iconTile").color, PlaypexTheme.red);
            compare(findChild(banner({ kind: "info", title: "A" }), "iconTile").color, PlaypexTheme.surface3);
        }

        function test_source_only_for_apps() {
            verify(findChild(banner({ kind: "app", title: "A", source: "KDE Connect" }), "source").visible);
            verify(!findChild(banner({ kind: "info", title: "A", source: "x" }), "source").visible);
        }

        function test_long_text_stays_in_card() {
            const b = banner({ kind: "app", title: "T".repeat(80), text: "word ".repeat(60), source: "App" });
            waitForRendering(b);
            compare(findChild(b, "card").width, 560);
            verify(findChild(b, "title").truncated);
            verify(findChild(b, "body").lineCount <= 2, "lines " + findChild(b, "body").lineCount);
        }

        function test_no_body_centres_title() {
            const b = banner({ kind: "success", title: "Screenshot taken" });
            waitForRendering(b);
            const body = findChild(b, "body"), title = findChild(b, "title"), tile = findChild(b, "iconTile");
            verify(!body.visible);
            const tc = title.mapToItem(b, 0, title.height / 2).y, ic = tile.mapToItem(b, 0, tile.height / 2).y;
            fuzzyCompare(tc, ic, 2);
        }

        function test_level_value() {
            const l = createTemporaryObject(levelC, stage, { value: 0.45 });
            compare(findChild(l, "levelValue").text, "45");
            fuzzyCompare(findChild(l, "levelFill").width, 90, 0.5);
            l.muted = true;
            compare(findChild(l, "levelValue").text, "Muted");
            compare(findChild(l, "levelBar").opacity, 0.4);
        }
    
        // Task 9: the control center's list makes them with their notification
        function test_still_shows_at_creation() {
            const b = createTemporaryObject(bannerC, stage, { still: true, notification: { key: "k", kind: "info", title: "Kept" } });
            compare(findChild(b, "card").opacity, 1);
            compare(findChild(b, "title").text, "Kept");
        }
}
}
