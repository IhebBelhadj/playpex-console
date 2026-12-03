// notify/notify.js: one card per key, finished downloads in one, quiet while
// watching (console notifications plan, Task 1)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/notify/notify.js" as Rules

TestCase {
    name: "NotifyRules"

    function test_normalize_defaults() {
        const a = Rules.normalize({ title: "A" }), b = Rules.normalize({ title: "A" });
        compare(a.kind, "info");
        compare(a.important, false);
        verify(a.key.indexOf("n:") === 0, a.key);
        verify(a.key !== b.key);
    }

    function test_same_key_replaces() {
        const q = Rules.enqueue([{ key: "dl:1", title: "Downloading" }], { key: "dl:1", title: "Download finished" });
        compare(q.length, 1);
        compare(q[0].title, "Download finished");
    }

    function test_coalesce_group() {
        const t = { groupTitle: (g, c) => c + " downloads finished" };
        const q = Rules.coalesce([
            { key: "1", group: "dl-done", title: "A" },
            { key: "x", group: "", title: "Other" },
            { key: "2", group: "dl-done", title: "B" },
            { key: "3", group: "dl-done", title: "C" }
        ], t);
        compare(q.length, 2);
        compare(q[0].title, "3 downloads finished");
        compare(q[0].text, "A, B, C");
        compare(q[1].title, "Other");
    }

    function test_life() {
        compare(Rules.life({ kind: "error" }), 8000);
        compare(Rules.life({ kind: "success" }), 5000);
    }

    function test_quiet() {
        compare(Rules.shows({ important: false }, true), false);
        compare(Rules.shows({ important: true }, true), true);
        compare(Rules.shows({ important: false }, false), true);
    }

    function test_remember_caps_and_dedupes() {
        let h = [];
        for (let i = 0; i < 35; i++) h = Rules.remember(h, { key: "k" + i, title: "" + i }, 30);
        compare(h.length, 30);
        compare(h[0].key, "k34");
        verify(h[0].unread);
        let g = Rules.remember([], { key: "k" }, 30);
        g = Rules.remember(g, { key: "k" }, 30);
        compare(g.length, 1);
    }

    // Task 7: an app's notification (freedesktop: apps, KDE Connect)
    function test_from_app_strips_markup() {
        const n = Rules.fromApp({ id: 7, summary: "Mum", body: "<b>Mum</b>: dinner &amp; film?", appName: "KDE Connect", appIcon: "kdeconnect", critical: false });
        compare(n.text, "Mum: dinner & film?");
        compare(n.kind, "app");
        compare(n.key, "app:7");
        compare(n.source, "KDE Connect");
        compare(n.icon, "kdeconnect");
    }
    function test_from_app_critical_is_important() {
        verify(Rules.fromApp({ id: 1, summary: "A", critical: true }).important);
        verify(!Rules.fromApp({ id: 1, summary: "A", critical: false }).important);
    }
    function test_from_app_falls_back_to_app_name() {
        compare(Rules.fromApp({ id: 1, summary: "", appName: "KDE Connect" }).title, "KDE Connect");
    }
    function test_from_app_trims() {
        compare(Rules.fromApp({ id: 1, summary: "A", body: "No room left\n" }).text, "No room left");
    }
}
