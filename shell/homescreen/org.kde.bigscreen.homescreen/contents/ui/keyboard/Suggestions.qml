// The keyboard's suggestions: a word list (words-en.js) and the words typed
// before, counted (kept with QtCore Settings, at most 500; never a
// password's). No suggestions for passwords and addresses.
import QtQuick
import QtCore
import "keys.js" as K
import "words-en.js" as W

QtObject {
    id: root

    // false: nothing read or written (tests)
    property bool persist: true
    property int limit: 4
    readonly property int maxHistory: 500
    property var words: W.WORDS
    property var history: ({})

    property Settings store: Settings {
        category: "playpex-keyboard"
        property string history: "{}"
    }

    Component.onCompleted: {
        if (!persist) return;
        try {
            history = JSON.parse(store.history || "{}");
        } catch (e) {
            history = {};
        }
    }

    function forPrefix(prefix, kind) {
        if (kind === "password" || kind === "address") return [];
        return K.suggest(prefix, history, words, limit);
    }

    // Counts each word of `text` (2 letters or more); passwords never
    function record(text, kind) {
        if (kind === "password") return;
        const next = Object.assign({}, history);
        String(text).toLowerCase().split(/[^a-zÀ-ɏ']+/).forEach(word => {
            if (word.length >= 2) next[word] = (next[word] || 0) + 1;
        });
        const kept = Object.keys(next).sort((a, b) => next[b] - next[a]).slice(0, maxHistory);
        const trimmed = {};
        kept.forEach(word => { trimmed[word] = next[word]; });
        history = trimmed;
        if (persist) store.history = JSON.stringify(trimmed);
    }
}
