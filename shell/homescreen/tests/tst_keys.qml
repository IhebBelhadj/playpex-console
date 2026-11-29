// keyboard/keys.js: the new keyboard's text logic (docs/superpowers/plans/2026-11-29-ps-keyboard.md, Task 1)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/keyboard/keys.js" as K

TestCase {
    name: "Keys"

    function st(text, cursor, shift, maxLength) {
        return { text: text, cursor: cursor === undefined ? text.length : cursor, shift: shift || 0, maxLength: maxLength || 30 };
    }

    function test_layout_letters() {
        compare(K.layout("text", 0)[0].join(""), "qwertyuiop");
        compare(K.layout("text", 0).length, 3);
        const address = K.layout("address", 0);
        compare(address.length, 4);
        compare(address[3], ["@", ".", "/", ":", ".com"]);
        compare(K.layout("text", 1)[0].join(""), "1234567890");
        compare(K.layout("text", 2)[0].join(""), "[]{}<>^_\\|");
    }

    function test_insert_shift_once() {
        let s = K.insert(st("", 0, 1), "h");
        compare(s.text, "H");
        compare(s.shift, 0);
        s = K.insert(s, "i");
        compare(s.text, "Hi");
        compare(s.cursor, 2);
    }

    function test_insert_caps_lock_stays() {
        const s = K.insert(K.insert(st("", 0, 2), "a"), "b");
        compare(s.text, "AB");
        compare(s.shift, 2);
    }

    function test_insert_at_cursor() {
        const s = K.insert(st("ac", 1), "b");
        compare(s.text, "abc");
        compare(s.cursor, 2);
    }

    function test_insert_does_not_mutate() {
        const before = st("ab");
        K.insert(before, "c");
        compare(before.text, "ab");
    }

    function test_max_length_holds() {
        let s = K.insert(st("abcd", 4, 0, 5), ".com");
        compare(s.text, "abcd.");
        compare(s.cursor, 5);
        s = K.insert(s, "x");
        compare(s.text, "abcd.");
        compare(s.cursor, 5);
    }

    function test_backspace() {
        let s = K.backspace(st("abc", 1));
        compare(s.text, "bc");
        compare(s.cursor, 0);
        s = K.backspace(s);
        compare(s.text, "bc");
        compare(s.cursor, 0);
    }

    function test_move_by_word() {
        let s = K.moveCursor(st("hello big world", 15), -1, true);
        compare(s.cursor, 10);
        s = K.moveCursor(s, -1, true);
        compare(s.cursor, 6);
        s = K.moveCursor(s, 1, true);
        compare(s.cursor, 9);
        compare(K.moveCursor(st("abc", 0), -1, false).cursor, 0);
        compare(K.moveCursor(st("abc", 3), 1, false).cursor, 3);
        compare(K.moveCursor(st("abc", 1), 1, false).cursor, 2);
    }

    function test_shift_cycle() {
        compare(K.nextShift(0, 9999), 1);
        compare(K.nextShift(1, 300), 2);
        compare(K.nextShift(1, 900), 0);
        compare(K.nextShift(2, 100), 0);
    }

    function test_start_shift() {
        compare(K.startShift("name", st("jo ", 3)), 1);
        compare(K.startShift("name", st("jo", 2)), 0);
        compare(K.startShift("text", st("", 0)), 1);
        compare(K.startShift("text", st("hi ", 3)), 0);
        compare(K.startShift("address", st("", 0)), 0);
        compare(K.startShift("password", st("", 0)), 0);
    }

    function test_accents() {
        verify(K.accentsFor("e").indexOf("é") >= 0);
        verify(K.accentsFor("E").indexOf("É") >= 0);
        compare(K.accentsFor("1"), []);
        compare(K.accentsFor("s"), ["ß"]);
    }

    function test_current_word() {
        const w = K.currentWord(st("I like th", 9));
        compare(w.start, 7);
        compare(w.word, "th");
        compare(K.currentWord(st("don't", 5)).word, "don't");
        compare(K.currentWord(st("hi ", 3)).word, "");
    }

    // the edits an app needs for a change of the keyboard's text (system keyboard plan, Task 1)
    function test_edits() {
        compare(K.edits({text: "ab", cursor: 2}, {text: "abc", cursor: 3}), {erase: 0, commit: "c", move: 0});
        compare(K.edits({text: "abc", cursor: 3}, {text: "ab", cursor: 2}), {erase: 1, commit: "", move: 0});
        compare(K.edits({text: "hello", cursor: 3}, {text: "helllo", cursor: 4}), {erase: 0, commit: "l", move: 0});
        compare(K.edits({text: "go th", cursor: 5}, {text: "go the ", cursor: 7}), {erase: 0, commit: "e ", move: 0});
        // a suggestion that changes letters already typed: "go thw" -> "go the "
        compare(K.edits({text: "go thw", cursor: 6}, {text: "go the ", cursor: 7}), {erase: 1, commit: "e ", move: 0});
        // text after the cursor stays: "ab|cd" -> "abX|cd"
        compare(K.edits({text: "abcd", cursor: 2}, {text: "abXcd", cursor: 3}), {erase: 0, commit: "X", move: 0});
        compare(K.edits({text: "abc", cursor: 3}, {text: "abc", cursor: 1}), {erase: 0, commit: "", move: -2});
        compare(K.edits({text: "abc", cursor: 1}, {text: "abc", cursor: 1}), {erase: 0, commit: "", move: 0});
    }
}
