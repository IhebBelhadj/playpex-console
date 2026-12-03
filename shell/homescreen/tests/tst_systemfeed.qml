// notify/SystemFeed.qml: controllers, remotes, a screenshot (console
// notifications plan, Task 4)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/notify"

Item {
    SystemFeed { id: feed }

    TestCase {
        name: "SystemFeed"

        function init() {
            Notify.lifeScale = 0.01;
            Notify.ready = true;
            Notify.quiet = false;
            Notify.reset();
            feed.started = true;
        }

        function test_controller_added() {
            feed.controllerAdded("DualSense");
            compare(Notify.current.title, "Controller connected");
            compare(Notify.current.text, "DualSense");
            compare(Notify.current.kind, "info");
            compare(Notify.current.key, "pad:DualSense");
        }

        function test_controller_removed_is_important() {
            feed.controllerRemoved("DualSense");
            compare(Notify.current.title, "Controller disconnected");
            compare(Notify.current.kind, "error");
            verify(Notify.current.important);
        }

        function test_remote() {
            feed.remoteAdded("TV remote");
            compare(Notify.current.title, "Remote connected");
            feed.remoteRemoved("TV remote");
            compare(Notify.current.title, "Remote disconnected");
            compare(Notify.current.key, "remote:TV remote");
        }

        function test_boot_reports_are_silent() {
            feed.started = false;
            feed.controllerAdded("X");
            compare(Notify.current, null);
            compare(Notify.history.length, 0);
        }

        function test_screenshot() {
            feed.screenshotTaken();
            compare(Notify.current.title, "Screenshot taken");
            compare(Notify.current.kind, "success");
        }
    }
}
