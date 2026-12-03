// notify/Notify.qml: posts, queues, remembers, keeps the volume level
// (console notifications plan, Task 2)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/notify"

TestCase {
    name: "Notify"

    SignalSpy { id: shownSpy; target: Notify; signalName: "shown" }

    function init() {
        Notify.lifeScale = 0.01;
        Notify.ready = true;
        Notify.quiet = false;
        Notify.reset();
        shownSpy.clear();
    }

    function test_post_shows_then_ends() {
        Notify.post({ title: "A" });
        compare(Notify.current.title, "A");
        compare(shownSpy.count, 1);
        tryCompare(Notify, "current", null, 500);
    }

    function test_queue_in_order() {
        Notify.post({ title: "A" });
        Notify.post({ title: "B" });
        compare(Notify.current.title, "A");
        tryVerify(() => Notify.current && Notify.current.title === "B", 500);
        tryCompare(Notify, "current", null, 500);
    }

    function test_same_key_updates_current() {
        Notify.post({ key: "dl:1", title: "Downloading" });
        wait(30);
        Notify.post({ key: "dl:1", title: "Download finished" });
        compare(Notify.current.title, "Download finished");
        compare(Notify.queue.length, 0);
        wait(30);
        verify(Notify.current !== null, "its life started again");
    }

    function test_holds_until_ready() {
        Notify.ready = false;
        Notify.post({ title: "A" });
        compare(Notify.current, null);
        compare(Notify.history.length, 1);
        compare(Notify.unread, 1);
    }

    function test_quiet_goes_to_history() {
        Notify.quiet = true;
        Notify.post({ title: "A" });
        compare(Notify.current, null);
        Notify.post({ title: "B", important: true });
        compare(Notify.current.title, "B");
    }

    function test_level_restarts_life() {
        for (let i = 0; i < 20; i++) {
            Notify.level(0.4, false);
            verify(Notify.levelShown);
            wait(5);
        }
        compare(Notify.levelValue, 0.4);
        tryCompare(Notify, "levelShown", false, 500);
        compare(shownSpy.count, 0);
    }

    function test_mark_read() {
        Notify.post({ title: "A" });
        Notify.post({ title: "B" });
        compare(Notify.unread, 2);
        Notify.markAllRead();
        compare(Notify.unread, 0);
    }

    // review I1: finished downloads coming one by one while a card shows
    function test_group_grows_one_by_one() {
        Notify.post({ title: "Busy" });
        for (const t of ["A", "B", "C", "D"])
            Notify.post({ key: "dl:" + t, group: "dl-done", title: "Download finished", text: t });
        compare(Notify.queue.length, 1);
        compare(Notify.queue[0].title, "4 downloads finished");
        compare(Notify.queue[0].text, "A, B, C, D");
    }
}
