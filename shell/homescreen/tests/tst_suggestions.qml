// Word suggestions and the history of what was typed (plan Task 2)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/keyboard/keys.js" as K
import "../org.kde.bigscreen.homescreen/contents/ui/keyboard" as Kb

TestCase {
    name: "Suggestions"

    Kb.Suggestions { id: sugg; persist: false }

    function st(text, cursor, maxLength) {
        return { text: text, cursor: cursor, shift: 0, maxLength: maxLength || 30 };
    }

    function test_suggest_order() {
        compare(K.suggest("th", { "thorn": 3 }, ["the", "that", "thorn"], 4), ["thorn", "the", "that"]);
    }

    function test_suggest_limit() {
        compare(K.suggest("a", {}, ["a", "an", "and", "are", "as", "at"], 4), ["an", "and", "are", "as"]);
    }

    function test_suggest_keeps_capital() {
        compare(K.suggest("Th", {}, ["the"], 4), ["The"]);
    }

    function test_suggest_excludes_prefix() {
        compare(K.suggest("the", {}, ["the", "then"], 4), ["then"]);
        compare(K.suggest("", {}, ["the"], 4), []);
    }

    function test_apply() {
        const s = K.applySuggestion(st("I like th", 9), "the");
        compare(s.text, "I like the ");
        compare(s.cursor, 11);
    }

    function test_suggestion_respects_max_length() {
        const s = K.applySuggestion(st("I like th", 9, 10), "the");
        compare(s.text, "I like the");
        compare(s.cursor, 10);
    }

    function test_password_not_recorded() {
        sugg.history = {};
        sugg.record("secret words", "password");
        compare(Object.keys(sugg.history).length, 0);
        sugg.record("hello hello a", "text");
        compare(sugg.history["hello"], 2);
        compare(sugg.history["a"], undefined);
    }

    // review: keys, secrets and launch options (address) must not be learnt
    function test_address_not_recorded() {
        sugg.history = {};
        sugg.record("supersecretapikey", "address");
        compare(Object.keys(sugg.history).length, 0);
    }

    function test_for_prefix_by_kind() {
        sugg.history = { "thorn": 1 };
        verify(sugg.forPrefix("th", "text").length > 0);
        compare(sugg.forPrefix("th", "text")[0], "thorn");
        compare(sugg.forPrefix("th", "password"), []);
        compare(sugg.forPrefix("th", "address"), []);
    }

    function test_word_list_loaded() {
        verify(sugg.words.length === 20000, "words: " + sugg.words.length);
        compare(sugg.words[0], "you");
    }
}
