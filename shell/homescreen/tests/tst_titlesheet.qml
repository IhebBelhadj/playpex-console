// watch/TitleSheet.qml: once fresh progress is in, the card's old snapshot
// (title.resume) no longer decides what Play does (live Watch plan, Task 2)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch" as WatchUi
import "../org.kde.bigscreen.homescreen/contents/ui/playpex"

Item {
    id: stage
    width: 1920
    height: 1080

    Component { id: sheetComponent; WatchUi.TitleSheet { anchors.fill: parent; soundsEnabled: false } }

    TestCase {
        name: "TitleSheet"
        when: windowShown

        function test_fresh_progress_beats_the_snapshot() {
            const ts = createTemporaryObject(sheetComponent, stage);
            ts.seasons = [{ seasonNumber: 1, episodeCount: 10 }];
            ts.title = { mediaType: "tv", tmdbId: 1, resume: { kind: "resume", season: 1, episode: 2, positionS: 100 } };
            compare(ts.next.episode, 2, "before: the card's snapshot");
            ts.episodesProgress = [{ season: 1, episode: 2, finished: true, positionS: 2900, updatedAt: "2026-11-29T20:00:00Z" }];
            ts.freshProgress = true;
            compare(ts.next.season, 1);
            compare(ts.next.episode, 3, "after: the episode after the one finished");
            compare(ts.next.resume, false);
        }

        // the card's snapshot of kind "next" names the finished episode
        function test_snapshot_next_is_the_one_after() {
            const ts = createTemporaryObject(sheetComponent, stage);
            ts.seasons = [{ seasonNumber: 1, episodeCount: 10 }, { seasonNumber: 2, episodeCount: 8 }];
            ts.title = { mediaType: "tv", tmdbId: 1, resume: { kind: "next", season: 1, episode: 10 } };
            compare(ts.next.season, 2);
            compare(ts.next.episode, 1);
            compare(ts.next.resume, false);
        }

        // review: the server not answering (back from Playpex TV during a
        // restart) leaves Resume as it was
        function test_failed_refresh_keeps_resume() {
            PlaypexClient.eventsEnabled = false;
            PlaypexClient.baseUrl = "http://127.0.0.1:9";
            PlaypexClient.profile = { id: "p1", name: "Iheb" };
            const ts = createTemporaryObject(sheetComponent, stage);
            ts.title = { mediaType: "movie", tmdbId: 550, resume: { kind: "resume", positionS: 600, durationS: 3000 } };
            ts.refreshProgress();
            wait(1500);
            verify(!ts.freshProgress);
            verify(ts.next.resume, "still Resume");
        }

        function test_movie_fresh_progress() {
            const ts = createTemporaryObject(sheetComponent, stage);
            ts.title = { mediaType: "movie", tmdbId: 550, resume: { kind: "resume", positionS: 600, durationS: 3000 } };
            verify(ts.next.resume);
            ts.movieProgress = null;
            ts.freshProgress = true;
            verify(!ts.next.resume, "finished or forgotten since: no Resume");
        }
    }
}
