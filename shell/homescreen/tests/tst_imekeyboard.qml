// keyboard/ImeKeyboard.qml: the keyboard typing into an app through the input
// method's bridge (system keyboard plan, Task 3), against a stand-in bridge
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/keyboard" as Kb

Item {
    id: stage
    width: 1920
    height: 1080

    Kb.Suggestions { id: sugg; persist: false; words: ["the", "that", "this"] }

    // what shell/ime's ImeBridge gives QML, recording what is sent to the app
    Component {
        id: fakeBridge
        QtObject {
            property bool active: false
            property string surroundingText: ""
            property int cursor: 0
            property int purpose: 0
            property int hints: 0
            property bool hasSurroundingText: false
            property var log: []
            signal reset()
            function commit(text) { log.push("commit:" + text); }
            function erase(n) { log.push("erase:" + n); }
            function moveCursor(n) { log.push("move:" + n); }
            function submit() { log.push("submit"); }
        }
    }

    Component {
        id: imeComponent
        Kb.ImeKeyboard { anchors.fill: parent }
    }

    TestCase {
        name: "ImeKeyboard"
        when: windowShown

        // an app's field gets focus: the bridge becomes active
        function open(fields) {
            const bridge = createTemporaryObject(fakeBridge, stage, fields || {});
            const ime = createTemporaryObject(imeComponent, stage, { bridge: bridge });
            ime.keyboard.suggestions = sugg;
            bridge.active = true;
            verify(ime.shown);
            return ime;
        }
        function press(ime, k) {
            const used = ime.imeKeyPressed(k, "", false);
            ime.imeKeyReleased(k, false);
            return used;
        }
        function typeKey(ime, id) {
            verify(ime.keyboard.focusKey(id), id);
            press(ime, Qt.Key_Return);
        }

        function test_typing_reaches_app() {
            const ime = open({ hints: 0x4 });
            typeKey(ime, "h");
            typeKey(ime, "i");
            compare(ime.bridge.log, ["commit:H", "commit:i"]);
        }

        function test_backspace_reaches_app() {
            const ime = open({});
            typeKey(ime, "a");
            press(ime, Qt.Key_MenuKB);
            compare(ime.bridge.log, ["commit:a", "erase:1"]);
        }

        function test_cursor_reaches_app() {
            const ime = open({});
            typeKey(ime, "a");
            press(ime, Qt.Key_Backtab);
            compare(ime.bridge.log, ["commit:a", "move:-1"]);
        }

        // over apps there are no suggestions (the app's own completions show)
        function test_no_suggestions_in_apps() {
            const ime = open({});
            typeKey(ime, "t");
            typeKey(ime, "h");
            compare(ime.keyboard.suggestionWords.length, 0);
            ime.keyboard.focusSuggestions();
            verify(ime.keyboard.focusedId().indexOf("suggestion:") !== 0);
            compare(ime.bridge.log, ["commit:t", "commit:h"]);
        }

        function test_done_submits_and_hides() {
            const ime = open({});
            typeKey(ime, "a");
            press(ime, Qt.Key_Forward);
            compare(ime.bridge.log, ["commit:a", "submit"]);
            verify(!ime.shown);
        }

        function test_done_multiline_only_hides() {
            const ime = open({ hints: 0x200 });
            press(ime, Qt.Key_Forward);
            compare(ime.bridge.log, []);
            verify(!ime.shown);
        }

        function test_b_on_empty_hides() {
            const ime = open({});
            press(ime, Qt.Key_Escape);
            verify(!ime.shown);
            compare(ime.bridge.log, []);
        }

        function test_hidden_forwards_keys() {
            const ime = open({});
            press(ime, Qt.Key_Escape);
            verify(!ime.shown);
            verify(!ime.imeKeyPressed(Qt.Key_Down, "", false), "the d-pad goes to the app");
            verify(!ime.imeKeyPressed(Qt.Key_Escape, "", false), "B goes to the app");
            verify(!ime.imeKeyPressed(Qt.Key_Forward, "", false));
            verify(ime.imeKeyPressed(Qt.Key_Return, "", false), "A on the field opens it again");
            verify(ime.shown);
        }

        function test_sync_from_app() {
            const ime = open({ hasSurroundingText: true });
            ime.bridge.surroundingText = "hello";
            ime.bridge.cursor = 5;
            compare(ime.keyboard.value, "hello");
            compare(ime.keyboard.cursor, 5);
            compare(ime.bridge.log, []);
        }

        function test_opens_on_app_text() {
            const bridge = createTemporaryObject(fakeBridge, stage, { hasSurroundingText: true, surroundingText: "abc", cursor: 1 });
            const ime = createTemporaryObject(imeComponent, stage, { bridge: bridge });
            bridge.active = true;
            compare(ime.keyboard.value, "abc");
            compare(ime.keyboard.cursor, 1);
        }

        function test_no_surrounding_text() {
            const ime = open({});
            typeKey(ime, "a");
            typeKey(ime, "b");
            for (let i = 0; i < 5; i++) press(ime, Qt.Key_Escape);
            compare(ime.bridge.log.filter(e => e === "erase:1").length, 2);
        }

        function test_password_field() {
            const ime = open({ purpose: 8 });
            compare(ime.keyboard.effectiveKind, "password");
            typeKey(ime, "t");
            typeKey(ime, "h");
            compare(ime.keyboard.suggestionWords.length, 0);
            press(ime, Qt.Key_Forward);
            verify(!sugg.history["th"]);
        }

        function test_field_kind() {
            let ime = open({ purpose: 5 });
            compare(ime.keyboard.effectiveKind, "address");
            compare(ime.keyboard.doneLabel, "Go");
            ime = open({ purpose: 3 });
            compare(ime.keyboard.page, 1);
        }

        function test_held_b_in_app() {
            const ime = open({});
            typeKey(ime, "a");
            typeKey(ime, "b");
            ime.imeKeyPressed(Qt.Key_Escape, "", false);
            for (let i = 0; i < 4; i++) verify(ime.imeKeyPressed(Qt.Key_Escape, "", true), "repeats stay in the keyboard");
            compare(ime.bridge.log.filter(e => e === "erase:1").length, 2);
            verify(ime.shown);
        }

        function test_new_field_opens_again() {
            const ime = open({});
            press(ime, Qt.Key_Escape);
            verify(!ime.shown);
            ime.bridge.active = false;
            ime.bridge.active = true;
            verify(ime.shown);
        }

        // review: an app's reset (its text set by code) isn't a new field
        function test_reset_does_not_reopen() {
            const ime = open({});
            press(ime, Qt.Key_Escape);
            verify(!ime.shown);
            ime.bridge.reset();
            verify(!ime.shown);
        }

        // review: a press the keyboard took whose release never came (RT
        // submitted, the field lost focus) must not swallow a later release
        function test_taken_cleared_when_hidden() {
            const ime = open({});
            ime.imeKeyPressed(Qt.Key_Forward, "", false);
            verify(!ime.shown);
            verify(!ime.imeKeyPressed(Qt.Key_Forward, "", false), "forwarded press");
            verify(!ime.imeKeyReleased(Qt.Key_Forward, false), "its release goes to the app too");
        }

        // review: the repeats of the B that closed the keyboard stay with it
        function test_repeats_of_closing_key_kept() {
            const ime = open({});
            verify(ime.imeKeyPressed(Qt.Key_Escape, "", false));
            verify(!ime.shown);
            verify(ime.imeKeyPressed(Qt.Key_Escape, "", true), "a repeat of our B");
            verify(ime.imeKeyReleased(Qt.Key_Escape, false), "and its release");
            verify(!ime.imeKeyPressed(Qt.Key_Escape, "", false), "a fresh B goes to the app");
        }

        // review: a new context forgets keys held in the old one
        function test_new_context_forgets_keys() {
            const ime = open({});
            ime.imeKeyPressed(Qt.Key_MenuKB, "", false);
            ime.bridge.active = false;
            ime.bridge.active = true;
            verify(!ime.imeKeyReleased(Qt.Key_MenuKB, false));
        }

        // review: KWin sends the purpose after activating; numbers still open on digits
        function test_digits_page_after_content_type() {
            const ime = open({});
            compare(ime.keyboard.page, 0);
            ime.bridge.purpose = 3;
            compare(ime.keyboard.page, 1);
        }

        // review: KWin leaves repeating to the input method for most apps
        function test_held_b_repeats_on_its_own() {
            const ime = open({ hasSurroundingText: true, surroundingText: "abcdefghij", cursor: 10 });
            ime.bridge.surroundingText = "abcdefghij";
            ime.bridge.cursor = 10;
            ime.imeKeyPressed(Qt.Key_Escape, "", false);
            wait(800);
            const erased = ime.bridge.log.filter(e => e === "erase:1").length;
            verify(erased >= 4, "held B erased " + erased);
            ime.imeKeyReleased(Qt.Key_Escape, false);
            wait(200);
            compare(ime.bridge.log.filter(e => e === "erase:1").length, erased);
            verify(ime.shown);
        }

        function test_compositor_repeats_not_doubled() {
            const ime = open({ hasSurroundingText: true, surroundingText: "abcdefghij", cursor: 10 });
            ime.bridge.surroundingText = "abcdefghij";
            ime.bridge.cursor = 10;
            ime.imeKeyPressed(Qt.Key_Escape, "", false);
            ime.imeKeyPressed(Qt.Key_Escape, "", true);
            wait(800);
            compare(ime.bridge.log.filter(e => e === "erase:1").length, 2);
            ime.imeKeyReleased(Qt.Key_Escape, false);
        }
    }
}
