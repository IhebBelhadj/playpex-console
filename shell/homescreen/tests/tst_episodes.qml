// watch/episodes.js: "Next" is the episode after the one finished (live
// Watch plan, Task 3)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/watch/episodes.js" as E

TestCase {
    name: "Episodes"

    function test_next_in_season() { compare(E.nextEpisode(1, 2, { 1: 10 }), { season: 1, episode: 3 }); }
    function test_rolls_over()     { compare(E.nextEpisode(1, 10, { 1: 10, 2: 8 }), { season: 2, episode: 1 }); }
    function test_unknown_length() { compare(E.nextEpisode(3, 5, {}), { season: 3, episode: 6 }); }
    function test_last_of_show()   { compare(E.nextEpisode(2, 8, { 1: 10, 2: 8 }), { season: 2, episode: 9 }); }
}
