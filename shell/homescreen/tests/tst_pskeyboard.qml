// keyboard/PsKeyboard.qml driven by the input handler's keys (plan Task 3)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/keyboard" as Kb

Item {
    id: stage
    width: 1920
    height: 1080

    Kb.Suggestions { id: sugg; persist: false; words: ["the", "that", "this", "thorn"] }

    Component {
        id: kbComponent
        Kb.PsKeyboard {
            anchors.fill: parent
            suggestions: sugg
        }
    }

    // a stand-in for GamepadExtras.qml (Playpex.Gamepad's buttons)
    Component {
        id: fakeExtras
        QtObject { signal button(string name); property point rightStick: Qt.point(0, 0) }
    }

    Component {
        id: plainComponent
        Kb.PsKeyboard { anchors.fill: parent }
    }

    SignalSpy { id: doneSpy; signalName: "done" }
    SignalSpy { id: cancelSpy; signalName: "cancelled" }

    TestCase {
        name: "PsKeyboard"
        when: windowShown

        function open(props) {
            const kb = createTemporaryObject(kbComponent, stage, props || {});
            verify(kb);
            kb.visible = true;
            kb.forceActiveFocus();
            doneSpy.clear();
            cancelSpy.clear();
            doneSpy.target = kb;
            cancelSpy.target = kb;
            return kb;
        }

        function test_type_and_done() {
            const kb = open({ kind: "name" });
            verify(kb.focusKey("h"));
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Forward);
            compare(doneSpy.count, 1);
            compare(doneSpy.signalArguments[0][0], "H");
        }

        function test_arrows_move_focus() {
            const kb = open({});
            compare(kb.focusedId(), "q");
            keyClick(Qt.Key_Right);
            compare(kb.focusedId(), "w");
            keyClick(Qt.Key_Down);
            compare(kb.focusedId(), "s");
        }

        function test_b_deletes_then_cancels() {
            const kb = open({ value: "Ann" });
            keyClick(Qt.Key_Escape);
            compare(kb.value, "An");
            keyClick(Qt.Key_Escape);
            keyClick(Qt.Key_Escape);
            compare(kb.value, "");
            compare(cancelSpy.count, 0);
            keyClick(Qt.Key_Escape);
            compare(cancelSpy.count, 1);
        }

        function test_cursor_starts_at_end() {
            const kb = open({ value: "Ann", kind: "text" });
            compare(kb.cursor, 3);
        }

        function test_x_deletes() {
            const kb = open({ value: "ab" });
            keyClick(Qt.Key_MenuKB);
            compare(kb.value, "a");
        }

        function test_shoulders_move_cursor() {
            const kb = open({ value: "abc", kind: "text" });
            keyClick(Qt.Key_Backtab);
            compare(kb.cursor, 2);
            keyClick(Qt.Key_Tab);
            compare(kb.cursor, 3);
        }

        function test_shift_lock() {
            const kb = open({ kind: "address" });
            keyClick(Qt.Key_Back);
            keyClick(Qt.Key_Back);
            compare(kb.shift, 2);
            verify(kb.focusKey("a"));
            keyClick(Qt.Key_Return);
            verify(kb.focusKey("b"));
            keyClick(Qt.Key_Return);
            compare(kb.value, "AB");
        }

        function test_accent_hold() {
            const kb = open({ kind: "address" });
            verify(kb.focusKey("e"));
            keyPress(Qt.Key_Return);
            wait(650);
            verify(kb.accentsOpen);
            keyRelease(Qt.Key_Return);
            verify(kb.accentsOpen, "the strip stays after the release");
            keyClick(Qt.Key_Right);
            keyClick(Qt.Key_Return);
            verify(!kb.accentsOpen);
            compare(kb.value, "é");
        }

        function test_hold_on_non_letter_acts_once() {
            const kb = open({ kind: "address" });
            verify(kb.focusKey("space"));
            keyPress(Qt.Key_Return);
            wait(650);
            keyRelease(Qt.Key_Return);
            compare(kb.value, " ");
            verify(!kb.accentsOpen);
        }

        function test_suggestions_and_password() {
            let kb = open({ kind: "text" });
            verify(kb.focusKey("t"));
            keyClick(Qt.Key_Return);
            verify(kb.focusKey("h"));
            keyClick(Qt.Key_Return);
            verify(kb.suggestionWords.length > 0);
            compare(kb.suggestionWords[0], "The");
            kb.focusSuggestions();
            keyClick(Qt.Key_Return);
            compare(kb.value, "The ");

            kb = open({ password: true });
            verify(kb.focusKey("t"));
            keyClick(Qt.Key_Return);
            verify(kb.focusKey("h"));
            keyClick(Qt.Key_Return);
            compare(kb.suggestionWords.length, 0);
        }

        function test_actions_for_the_gamepad() {
            const kb = open({ kind: "address" });
            kb.space();
            compare(kb.value, " ");
            compare(kb.page, 0);
            kb.togglePage();
            compare(kb.page, 1);
            kb.togglePage();
            compare(kb.page, 0);
        }

        function test_extras_buttons() {
            const kb = open({ kind: "text" });
            const fake = createTemporaryObject(fakeExtras, stage);
            kb.extras = fake;
            verify(kb.gamepadExtras);
            fake.button("y");
            compare(kb.value, " ");
            fake.button("leftstick");
            compare(kb.page, 1);
            fake.button("leftstick");
            compare(kb.page, 0);
            verify(kb.focusKey("t"));
            keyClick(Qt.Key_Return);
            verify(kb.focusKey("h"));
            keyClick(Qt.Key_Return);
            verify(kb.suggestionWords.length > 0);
            fake.button("rightstick");
            verify(kb.focusedId().indexOf("suggestion:") === 0);
        }

        function test_works_without_plugin() {
            const kb = open({ kind: "address", extrasSource: Qt.resolvedUrl("NoSuchExtras.qml") });
            verify(!kb.gamepadExtras);
            verify(kb.focusKey("space"));
            keyClick(Qt.Key_Return);
            compare(kb.value, " ");
            verify(kb.focusKey("page"));
            keyClick(Qt.Key_Return);
            compare(kb.page, 1);
        }

        // review: suggestions reached no real screen (none passed one)
        function test_shared_suggestions_by_default() {
            const a = createTemporaryObject(plainComponent, stage);
            const b = createTemporaryObject(plainComponent, stage);
            verify(a.suggestions, "a keyboard with no suggestions given has the shared ones");
            verify(a.suggestions === b.suggestions, "one history for every keyboard");
        }

        // review: holding B to clear cancelled, and its repeats left the screen
        function test_held_b_clears_but_does_not_cancel() {
            const kb = open({ value: "ab" });
            kb.handleKey(Qt.Key_Escape, "", false);
            kb.handleKey(Qt.Key_Escape, "", true);
            compare(kb.value, "");
            kb.handleKey(Qt.Key_Escape, "", true);
            kb.handleKey(Qt.Key_Escape, "", true);
            compare(cancelSpy.count, 0);
            kb.handleKey(Qt.Key_Escape, "", false);
            compare(cancelSpy.count, 1);
        }

        // review: an existing value longer than maxLength was cut on save
        function test_long_value_is_kept() {
            const kb = open({ kind: "address", maxLength: 3, value: "abcdef" });
            compare(kb.value, "abcdef");
            verify(kb.focusKey("x"));
            keyClick(Qt.Key_Return);
            compare(kb.value, "abcdef");
            keyClick(Qt.Key_Forward);
            compare(doneSpy.signalArguments[0][0], "abcdef");
        }

        // system keyboard plan, Task 2
        function test_edited_signal() {
            const kb = open({ kind: "address" });
            const seen = [];
            kb.edited.connect((b, a) => seen.push([b.text, b.cursor, a.text, a.cursor]));
            verify(kb.focusKey("a"));
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Backtab);
            compare(seen, [["", 0, "a", 1], ["a", 1, "a", 0]]);
        }

        function test_set_text_is_quiet() {
            const kb = open({ kind: "address" });
            let n = 0;
            kb.edited.connect(() => n++);
            kb.setText("hello", 2);
            compare(kb.value, "hello");
            compare(kb.cursor, 2);
            compare(n, 0);
        }

        function test_start_page() {
            const kb = open({ kind: "address", startPage: 1 });
            compare(kb.page, 1);
        }

        function test_docked() {
            const kb = open({ kind: "text", docked: true });
            verify(kb.dockRect.height > 0 && kb.dockRect.height < stage.height * 0.45, "dock height " + kb.dockRect.height);
            compare(kb.dockRect.y + kb.dockRect.height + kb.dockMargin, stage.height);
        }

        function key(kb, id) {
            for (const row of kb.rows) for (const k of row) if (k.id === id) return k;
            return null;
        }

        // the buttons' hints are on the keys they stand for
        function test_badges_on_keys() {
            const kb = open({ kind: "text" });
            kb.extras = createTemporaryObject(fakeExtras, stage);
            compare(key(kb, "del").badge, "X");
            compare(key(kb, "done").badge, "RT");
            compare(key(kb, "shift").badge, "LT");
            compare(key(kb, "space").badge, "Y");
            compare(key(kb, "page").badge, "L3");
        }

        function test_no_badges_without_the_plugin() {
            const kb = open({ kind: "text", extrasSource: Qt.resolvedUrl("NoSuchExtras.qml") });
            compare(key(kb, "space").badge || "", "");
            compare(key(kb, "page").badge || "", "");
            compare(key(kb, "del").badge, "X");
        }

        // docked: the app's own field shows the text; no legend
        function test_docked_has_no_field_or_legend() {
            const kb = open({ kind: "text", docked: true });
            verify(!findChild(kb, "field").visible);
            verify(!findChild(kb, "legend").visible);
            const home = open({ kind: "text" });
            verify(findChild(home, "field").visible);
            verify(findChild(home, "legend").visible);
        }

        // the right stick moves the docked keyboard, to see what is under it
        function test_docked_moves_with_stick() {
            const kb = open({ kind: "text", docked: true });
            const fake = createTemporaryObject(fakeExtras, stage);
            kb.extras = fake;
            const y0 = kb.dockRect.y;
            fake.rightStick = Qt.point(0, -1);
            wait(300);
            verify(kb.dockRect.y < y0 - 50, "moved up: " + y0 + " -> " + kb.dockRect.y);
            fake.rightStick = Qt.point(0, 0);
            const y1 = kb.dockRect.y;
            wait(150);
            compare(kb.dockRect.y, y1);
        }

        function test_dock_stays_on_screen() {
            const kb = open({ kind: "text", docked: true });
            kb.nudge(-100000, -100000);
            verify(kb.dockRect.x >= 0 && kb.dockRect.y >= 0, JSON.stringify(kb.dockRect));
            kb.nudge(100000, 100000);
            verify(kb.dockRect.x + kb.dockRect.width <= stage.width, JSON.stringify(kb.dockRect) + " " + kb.width);
            verify(kb.dockRect.y + kb.dockRect.height <= stage.height);
        }

        function test_home_keyboard_doesnt_move() {
            const kb = open({ kind: "text" });
            const fake = createTemporaryObject(fakeExtras, stage);
            kb.extras = fake;
            fake.rightStick = Qt.point(1, 1);
            wait(150);
            compare(kb.dockOffset, Qt.point(0, 0));
        }

        function test_real_keyboard() {
            const kb = open({ kind: "address" });
            keyClick("a");
            compare(kb.value, "a");
            keyClick(Qt.Key_Backspace);
            compare(kb.value, "");
        }

        function test_max_length() {
            const kb = open({ kind: "address", maxLength: 2, value: "ab" });
            verify(kb.focusKey("c"));
            keyClick(Qt.Key_Return);
            compare(kb.value, "ab");
        }
    }
}
