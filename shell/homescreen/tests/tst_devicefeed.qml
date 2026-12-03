// notify/DeviceFeed.qml: the volume, the sound output, the internet
// (console notifications plan, Task 6)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/notify"

Item {
    DeviceFeed { id: feed; grace: 50 }

    TestCase {
        name: "DeviceFeed"

        function init() {
            Notify.lifeScale = 0.01;
            Notify.ready = true;
            Notify.quiet = false;
            Notify.reset();
            feed.reset();
            feed.controlCenterOpen = false;
        }

        function test_volume_shows_level() {
            feed.volumeChanged(0.3, false);
            verify(Notify.levelShown);
            compare(Notify.levelValue, 0.3);
        }

        function test_volume_hidden_under_control_center() {
            feed.controlCenterOpen = true;
            feed.volumeChanged(0.3, false);
            verify(!Notify.levelShown);
        }

        function test_output_change() {
            feed.outputChanged("TV speakers");
            compare(Notify.current.title, "Sound output");
            compare(Notify.current.text, "TV speakers");
        }

        function test_network_lost_then_back() {
            feed.connectivityChanged(4);
            feed.connectivityChanged(1);
            tryVerify(() => Notify.history.length === 1, 500);
            compare(Notify.history[0].title, "No internet connection");
            verify(Notify.history[0].important);
            feed.connectivityChanged(4);
            compare(Notify.history[0].title, "Back online");
        }

        function test_network_blip_is_silent() {
            feed.connectivityChanged(4);
            feed.connectivityChanged(1);
            wait(10);
            feed.connectivityChanged(4);
            wait(100);
            compare(Notify.history.length, 0);
        }

        function test_never_online_is_silent() {
            feed.connectivityChanged(1);
            wait(100);
            compare(Notify.history.length, 0);
        }
    }
}
