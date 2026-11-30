// theme/Themes.qml: the console's chosen theme, its Settings row and its
// sounds (console themes plan, Task 3)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/theme"
import "../org.kde.bigscreen.homescreen/contents/ui/settings" as Settings
import "../org.kde.bigscreen.homescreen/contents/ui/ps" as Ps

Item {
    id: stage
    width: 800
    height: 600

    readonly property var reply: ({
        themes: [
            { dir: "file:///t/classic/", origin: "builtin", manifest: { version: 1, id: "classic", name: "Classic" } },
            { dir: "file:///t/eclipse/", origin: "builtin", manifest: { version: 1, id: "eclipse", name: "Eclipse",
                ground: { shader: "ground.frag.qsb" }, sounds: { move: "sounds/move.wav" } } },
            { dir: "file:///u/mine/", origin: "user", manifest: { version: 1, id: "mine", name: "Mine" } },
            { dir: "file:///u/bad/", origin: "user", manifest: { version: 1, id: "../bad" } }
        ],
        invalid: [{ dir: "file:///u/broken/", reason: "theme.json is not JSON" }]
    })

    Component { id: deviceComponent; Settings.DeviceSource {} }
    Component { id: soundsComponent; Ps.PsSounds {} }
    SignalSpy { id: changedSpy; target: Themes; signalName: "changed" }

    TestCase {
        name: "ThemesSingleton"

        function init() {
            Themes.load(stage.reply);
            Themes.consoleId = "eclipse";
            changedSpy.clear();
        }

        function test_load_and_current() {
            compare(Themes.available.map(t => t.id), ["classic", "eclipse", "mine"]);
            compare(Themes.current.id, "eclipse");
            compare(Themes.invalid.length, 2, "the helper's invalid one and the one the model refused");
        }

        function test_broken_choice_falls_back() {
            Themes.consoleId = "gone";
            compare(Themes.current.id, "classic");
            Themes.load({ themes: [stage.reply.themes[0]], invalid: [{ dir: "file:///t/eclipse/", reason: "missing shader" }] });
            Themes.consoleId = "eclipse";
            compare(Themes.current.id, "classic");
        }

        function test_switch_applies_now() {
            Themes.consoleId = "classic";
            compare(changedSpy.count, 1);
            compare(Themes.current.ground, null);
        }

        function test_settings_row_steps() {
            const d = createTemporaryObject(deviceComponent, stage);
            const row = d.rows("display").find(r => r.key === "theme");
            verify(row, "a Theme row in Display");
            compare(row.value, "Eclipse");
            verify(d.step(row, 1));
            compare(Themes.chosenId, "mine");
            d.step(d.rows("display").find(r => r.key === "theme"), 1);
            compare(Themes.chosenId, "classic", "wraps round");
        }

        function test_theme_sounds() {
            const s = createTemporaryObject(soundsComponent, stage);
            compare(String(s.move.source), "file:///t/eclipse/sounds/move.wav");
            verify(String(s.back.source).endsWith("sounds/back.wav"));
            Themes.consoleId = "classic";
            verify(String(s.move.source).endsWith("sounds/moving.wav"));
        }
    
        function test_music_rows() {
            const src = createTemporaryObject(deviceComponent, stage);
            verify(!src.rows("display").some(r => r.key === "themeMusic"), "no music, no rows");
            Themes.load({ themes: stage.reply.themes.concat([{ dir: "file:///t/tune/", origin: "user", manifest: { version: 1, id: "tune", name: "Tune", music: "music.ogg" } }]), invalid: [] });
            Themes.consoleId = "tune";
            const rows = src.rows("display");
            const sw = rows.find(r => r.key === "themeMusic");
            const lv = rows.find(r => r.key === "musicVolume");
            verify(sw && lv);
            compare(lv.value, "40");
            verify(src.step(lv, 1));
            fuzzyCompare(Themes.musicVolume, 0.5, 0.001);
            verify(src.activate(sw));
            compare(Themes.musicOn, false);
            Themes.musicOn = true;
            Themes.musicVolume = 0.4;
        }

        function test_icon_override() {
            Themes.load({ themes: stage.reply.themes.concat([{ dir: "file:///t/ico/", origin: "user",
                manifest: { version: 1, id: "ico", name: "Icons", icons: ["games", "sys-globe", "../evil", "Bad Name"] } }]), invalid: [] });
            Themes.consoleId = "ico";
            compare(Themes.icon("games", "file:///x/games.svg"), "file:///t/ico/icons/games.svg");
            compare(Themes.icon("sys-globe", "file:///x/g.svg"), "file:///t/ico/icons/sys-globe.svg");
            compare(Themes.icon("watch", "file:///x/watch.svg"), "file:///x/watch.svg");
            compare(Themes.current.icons, ["games", "sys-globe"], "names that aren't plain are dropped");
            Themes.consoleId = "eclipse";
            compare(Themes.icon("games", "file:///x/games.svg"), "file:///x/games.svg");
        }

        function test_profile_theme_wins() {
            Themes.consoleId = "eclipse";
            Themes.profileId = "mine";
            compare(Themes.current.id, "mine");
            Themes.profileId = "";
        }

        function test_no_profile_theme() {
            Themes.consoleId = "eclipse";
            Themes.profileId = "";
            compare(Themes.current.id, "eclipse");
        }

        function test_choose_while_signed_in() {
            Themes.consoleId = "eclipse";
            const written = [];
            Themes.profileWriter = (id) => written.push(id);
            Themes.choose("classic");
            compare(written, ["classic"]);
            compare(Themes.profileId, "classic");
            compare(Themes.consoleId, "eclipse", "the console's own choice stays");
            compare(Themes.current.id, "classic");
            Themes.profileWriter = null;
            Themes.profileId = "";
            Themes.choose("mine");
            compare(Themes.consoleId, "mine", "nobody signed in: the console's");
            Themes.consoleId = "eclipse";
        }

        function test_classic_is_always_the_consoles() {
            Themes.load({ themes: stage.reply.themes.concat([{ dir: "file:///u/fake/", origin: "user",
                manifest: { version: 1, id: "classic", name: "Fake", colors: { accent: "#00FF00" } } }]), invalid: [] });
            const c = Themes.available.find(t => t.id === "classic");
            compare(c.name, "Classic");
            compare(c.origin, "builtin");
            Themes.load(stage.reply);
        }

        function test_broken_theme_falls_back() {
            Themes.consoleId = "eclipse";
            compare(Themes.current.id, "eclipse");
            Themes.markBroken("eclipse", "the shader didn't load");
            compare(Themes.current.id, "classic");
            verify(Themes.invalid.some(i => i.reason.indexOf("the shader didn't load") >= 0));
            Themes.load(stage.reply);
            compare(Themes.current.id, "classic", "still broken after a reload");
            Themes.broken = ({});
            compare(Themes.current.id, "eclipse");
        }

        function test_nudge_decays() {
            Themes.nudge();
            compare(Themes.pulse, 1);
            wait(300);
            verify(Themes.pulse < 0.5, "pulse " + Themes.pulse);
            tryVerify(() => Themes.pulse === 0, 500, "0 by 700 ms");
        }

        function test_reduced_motion_no_pulse() {
            PlaypexTheme.reduceMotion = true;
            Themes.nudge();
            compare(Themes.pulse, 0);
            PlaypexTheme.reduceMotion = false;
        }

        function test_focus_and_tab_defaults() {
            compare(Themes.focusAt, Qt.point(0.5, 0.5));
            Themes.tab = 2;
            compare(Themes.tab, 2);
            Themes.tab = 0;
        }
    }
}
