// theme/ThemeMusic.qml: a theme's music, faded in on the home, out over the
// rest (console themes plan, Task 10)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/theme"
import "../org.kde.bigscreen.homescreen/contents/ui/theme/themes.js" as T

Item {
    id: stage
    readonly property url tone: Qt.resolvedUrl("data/tone.ogg")

    Component { id: musicComponent; ThemeMusic { level: 0.4 } }

    TestCase {
        name: "ThemeMusic"
        when: windowShown

        function test_music_resolved() {
            const r = T.normalize({ version: 1, id: "m", name: "M", music: "music/loop.ogg" }, "file:///t/m/");
            verify(r.ok, r.reason);
            compare(r.theme.music, "file:///t/m/music/loop.ogg");
            verify(!T.normalize({ version: 1, id: "m", name: "M", music: "../loop.ogg" }, "file:///t/m/").ok);
        }

        function test_fades_in() {
            const m = createTemporaryObject(musicComponent, stage, { source: stage.tone });
            m.playing = true;
            compare(m.volume, 0, "starts silent");
            tryVerify(() => m.volume >= 0.39, 1600, "at its level by 1.6 s: " + m.volume);
            verify(m.audible);
        }

        function test_music_stops_for_apps() {
            const m = createTemporaryObject(musicComponent, stage, { source: stage.tone });
            m.playing = true;
            tryVerify(() => m.volume >= 0.39, 1600);
            m.playing = false;
            tryVerify(() => m.volume === 0, 900, "silent by 900 ms");
            tryVerify(() => !m.playerPlaying, 300, "and paused");
            verify(!m.audible);
        }

        function test_no_music_in_theme() {
            const m = createTemporaryObject(musicComponent, stage, { source: "" });
            m.playing = true;
            wait(200);
            verify(!m.audible);
            verify(!m.playerPlaying);
        }
    }
}
