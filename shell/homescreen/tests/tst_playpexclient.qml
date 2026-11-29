// playpex/PlaypexClient.qml follows a profile's progress as Playpex records
// it (live Watch plan, Task 2). No server: events are handed in directly.
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/playpex"

TestCase {
    name: "PlaypexClient"

    SignalSpy { id: progressSpy; target: PlaypexClient; signalName: "progressChanged" }

    function init() {
        PlaypexClient.eventsEnabled = false;
        PlaypexClient.baseUrl = "http://127.0.0.1:9";
        PlaypexClient.profile = { id: "p1", name: "Iheb" };
        PlaypexClient.watchSoon.stop();
        PlaypexClient.watchVisible = false;
        progressSpy.clear();
    }

    function test_progress_refetches_watch() {
        PlaypexClient.handle("progress.changed", { profileId: "p1", mediaType: "tv", tmdbId: 1 });
        verify(PlaypexClient.watchSoon.running);
        compare(progressSpy.count, 1);
        compare(progressSpy.signalArguments[0][0].tmdbId, 1);
    }

    function test_other_profile_ignored() {
        PlaypexClient.handle("progress.changed", { profileId: "p2", mediaType: "tv", tmdbId: 1 });
        verify(!PlaypexClient.watchSoon.running);
        compare(progressSpy.count, 0);
    }

    function test_reconnect_refetches() {
        PlaypexClient.socketOpened();
        verify(PlaypexClient.watchSoon.running);
    }

    function test_polls_while_socket_down() {
        PlaypexClient.online = true;
        PlaypexClient.watchVisible = true;
        verify(PlaypexClient.watchPoll.running);
        compare(PlaypexClient.watchPoll.interval, 30000);
        PlaypexClient.watchVisible = false;
        verify(!PlaypexClient.watchPoll.running);
        PlaypexClient.online = false;
    }
}
