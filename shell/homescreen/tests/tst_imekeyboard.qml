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

        function test_suggestion_reaches_app() {
            const ime = open({});
            typeKey(ime, "t");
            typeKey(ime, "h");
            ime.keyboard.focusSuggestions();
            compare(ime.keyboard.suggestionWords[0], "the");
            press(ime, Qt.Key_Return);
            compare(ime.bridge.log, ["commit:t", "commit:h", "commit:e "]);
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
            ime.bridge.reset();
            verify(ime.shown);
        }
    }
}
