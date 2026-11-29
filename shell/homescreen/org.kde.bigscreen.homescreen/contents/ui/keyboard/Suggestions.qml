// The keyboard's suggestions: a word list (words-en.js) and the words typed
// before, counted (kept with QtCore Settings in ~/.config/playpex-keyboard.conf,
// at most 500; never a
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

    // the history's own file (~/.config/playpex-keyboard.conf): not tied to
    // the application's name, made only when persisting
    property Settings store: null
    property Component storeComponent: Component {
        Settings {
            location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/playpex-keyboard.conf"
            category: "playpex-keyboard"
            property string history: "{}"
        }
    }

    Component.onCompleted: {
        if (!persist) return;
        store = storeComponent.createObject(root);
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

    // Counts each word of `text` (2 letters or more); never a password's, nor
    // an address's (keys, secrets, links, launch options)
    function record(text, kind) {
        if (kind === "password" || kind === "address") return;
        const next = Object.assign({}, history);
        String(text).toLowerCase().split(/[^a-zÀ-ɏ']+/).forEach(word => {
            if (word.length >= 2) next[word] = (next[word] || 0) + 1;
        });
        const kept = Object.keys(next).sort((a, b) => next[b] - next[a]).slice(0, maxHistory);
        const trimmed = {};
        kept.forEach(word => { trimmed[word] = next[word]; });
        history = trimmed;
        if (persist && store) store.history = JSON.stringify(trimmed);
    }
}
