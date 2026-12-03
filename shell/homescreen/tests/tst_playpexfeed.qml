// notify/PlaypexFeed.qml: downloads, the server, plugin news, a film playing
// here (console notifications plan, Task 5)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/notify"

Item {
    PlaypexFeed { id: feed; grace: 50; wired: false }

    TestCase {
        name: "PlaypexFeed"

        function init() {
            Notify.lifeScale = 0.01;
            Notify.ready = true;
            Notify.quiet = false;
            Notify.reset();
            feed.reset();
        }

        function test_download_finished() {
            feed.downloadFinished({ infoHash: "h", intent: "download", name: "Paddington 2" });
            compare(Notify.current.title, "Download finished");
            compare(Notify.current.text, "Paddington 2");
            compare(Notify.current.action, "downloads");
            compare(Notify.current.kind, "success");
        }

        function test_download_failed() {
            feed.downloadFailed({ infoHash: "h", intent: "download", name: "Paddington 2" });
            compare(Notify.current.title, "Download failed");
            verify(Notify.current.important);
        }

        function test_stream_ignored() {
            feed.downloadAdded({ infoHash: "h", intent: "stream", name: "X" });
            feed.downloadFinished({ infoHash: "h", intent: "stream", name: "X" });
            compare(Notify.history.length, 0);
        }

        function test_server_lost() {
            feed.onlineChanged(true);
            wait(60);
            feed.onlineChanged(false);
            tryVerify(() => Notify.history.length === 1, 500);
            compare(Notify.history[0].title, "Can't reach the Playpex server");
            verify(Notify.history[0].important);
            feed.onlineChanged(true);
            compare(Notify.history[0].title, "Playpex server is back");
        }

        function test_server_blip_is_silent() {
            feed.onlineChanged(true);
            wait(60);
            feed.onlineChanged(false);
            wait(10);
            feed.onlineChanged(true);
            wait(120);
            compare(Notify.history.length, 0);
        }

        function test_offline_at_start_is_silent() {
            feed.onlineChanged(false);
            wait(120);
            compare(Notify.history.length, 0);
        }

        // the server's real payloads: session.started carries the address,
        // session.ended only {id, deviceId, infoHash, ref}
        function test_playing_here_is_quiet() {
            feed.event("session.started", { id: "s1", address: "127.0.0.1" });
            verify(Notify.quiet);
            feed.event("session.ended", { id: "s1", deviceId: "d", infoHash: null, ref: "x" });
            verify(!Notify.quiet);
            feed.event("session.started", { id: "s2", address: "192.168.1.5" });
            verify(!Notify.quiet);
        }

        function test_overlapping_sessions() {
            feed.event("session.started", { id: "s1", address: "::1" });
            feed.event("session.started", { id: "s2", address: "::1" });
            feed.event("session.ended", { id: "s1" });
            verify(Notify.quiet, "the next episode still plays");
            feed.event("session.ended", { id: "s2" });
            verify(!Notify.quiet);
        }

        function test_server_gone_ends_quiet() {
            feed.event("session.started", { id: "s1", address: "127.0.0.1" });
            feed.onlineChanged(false);
            verify(!Notify.quiet);
        }

        function test_socket_reopen_ends_quiet() {
            feed.event("session.started", { id: "s1", address: "127.0.0.1" });
            feed.socketReopened();
            verify(!Notify.quiet);
        }

        function test_plugin_news() {
            feed.pluginNews([{ id: "a1", plugin: "p", name: "Trakt", text: "Synced 3 films", tone: "success" },
                             { id: "a2", plugin: "p", name: "Trakt", text: "Couldn't sign in", tone: "error" }]);
            compare(Notify.history.length, 2);
            compare(Notify.history[1].title, "Trakt");
            compare(Notify.history[1].kind, "success");
            verify(Notify.history[0].important);
        }
    }
}
