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
        PlaypexClient.watchViewShown = false;
        PlaypexClient.titleShown = false;
        progressSpy.clear();
    }

    function test_progress_refetches_watch() {
        PlaypexClient.watchViewShown = true;
        PlaypexClient.watchSoon.stop();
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

    // review: while playing, Watch hidden: no refetch every 15 s, one when it shows
    function test_hidden_watch_refetches_when_shown() {
        PlaypexClient.handle("progress.changed", { profileId: "p1", mediaType: "tv", tmdbId: 1 });
        verify(!PlaypexClient.watchSoon.running, "Watch hidden: not now");
        compare(progressSpy.count, 1, "the title page still hears it");
        PlaypexClient.watchViewShown = true;
        verify(PlaypexClient.watchSoon.running, "shown: once");
    }

    // review: a failed fetch isn't "no progress"
    function test_strict_progress_rejects_on_failure() {
        let failed = false, value = "unset";
        PlaypexClient.movieProgress(550, true).then(v => { value = v; }, () => { failed = true; });
        tryVerify(() => failed || value !== "unset", 5000);
        verify(failed, "no answer: rejected, not null");
        let loose = "unset";
        PlaypexClient.movieProgress(550).then(v => { loose = v; });
        tryVerify(() => loose !== "unset", 5000);
        compare(loose, null);
    }

    function test_reconnect_refetches() {
        PlaypexClient.socketOpened();
        verify(PlaypexClient.watchSoon.running);
    }

    function test_polls_while_socket_down() {
        PlaypexClient.online = true;
        PlaypexClient.watchViewShown = true;
        verify(PlaypexClient.watchPoll.running);
        compare(PlaypexClient.watchPoll.interval, 30000);
        PlaypexClient.watchViewShown = false;
        PlaypexClient.titleShown = false;
        verify(!PlaypexClient.watchPoll.running);
        PlaypexClient.online = false;
    }

    function test_rows_path_has_the_section() {
        compare(PlaypexClient.rowsPath("movies", "p1"), "/sections/movies/rows?profile=p1");
        compare(PlaypexClient.itemsPath("shows", "r_x", "p 1"), "/sections/shows/rows/r_x/items?profile=p%201");
    }

    function test_section_change_asks_again() {
        PlaypexClient.watchSoon.stop();
        PlaypexClient.watchSection = "shows";
        verify(PlaypexClient.watchSoon.running);
        PlaypexClient.watchSection = "home";
    }

    function test_late_reply_for_old_section_dropped() {
        PlaypexClient.watchRows = [{ id: "keep", title: "Keep", kind: "titles", items: [{}] }];
        PlaypexClient.watchSection = "shows";
        verify(!PlaypexClient.takeRows("movies", "p1", { rows: [{ id: "m", kind: "titles", items: [] }] }));
        compare(PlaypexClient.watchRows[0].id, "keep");
        verify(PlaypexClient.takeRows("shows", "p1", { rows: [{ id: "s", kind: "titles", items: [{}] }] }));
        compare(PlaypexClient.watchRows[0].id, "s");
        PlaypexClient.watchSection = "home";
    }

    function test_profile_change_resets_section() {
        PlaypexClient.watchSection = "movies";
        PlaypexClient.profile = { id: "p2", name: "Other" };
        compare(PlaypexClient.watchSection, "home");
    }

    // a re-read of the same profile (the socket reopening) keeps Watch where it is
    function test_same_profile_again_keeps_section() {
        PlaypexClient.watchSection = "movies";
        PlaypexClient.watchRows = [{ id: "m", title: "M", kind: "titles", items: [{}] }];
        PlaypexClient.profile = { id: "p1", name: "Iheb again" };
        compare(PlaypexClient.watchSection, "movies");
        compare(PlaypexClient.watchRows.length, 1);
        PlaypexClient.watchSection = "home";
    }

    // console notifications plan, Task 5: a download gone wrong, said once
    SignalSpy { id: failedSpy; target: PlaypexClient; signalName: "downloadFailed" }
    function test_download_failed_signal() {
        failedSpy.clear();
        PlaypexClient.downloads = [];
        PlaypexClient.merge({ infoHash: "h1", state: "downloading" });
        PlaypexClient.merge({ infoHash: "h1", state: "error" });
        compare(failedSpy.count, 1);
        PlaypexClient.merge({ infoHash: "h1", state: "error" });
        compare(failedSpy.count, 1);
    }
}
