// The new on-screen keyboard's text logic (docs/work-plan.md §5): pure
// functions over a state { text, cursor, shift: 0 off | 1 once | 2 caps lock,
// maxLength }. Each returns a new state; none changes the one it is given.
.pragma library

const PAGES = [
    ["qwertyuiop", "asdfghjkl'", "zxcvbnm,.?"],
    ["1234567890", "-/:;()$&@\"", ".,!?'#%*+="],
    ["[]{}<>^_\\|", "~`€£¥•§°«»", ".,!?'#%*+="]
];
const ADDRESS_ROW = ["@", ".", "/", ":", ".com"];
const ACCENTS = {
    a: "àáâäãåā", c: "ç", e: "èéêëē", i: "ìíîïī", n: "ñ",
    o: "òóôöõøō", s: "ß", u: "ùúûüū", y: "ÿý"
};
// a second press of shift this soon after the first: caps lock
const LOCK_MS = 400;

function copy(state, changes) {
    return Object.assign({}, state, changes);
}

// The rows of keys for a kind of field and a page (0 letters, 1 and 2 symbols)
function layout(kind, page) {
    const rows = PAGES[page] || PAGES[0];
    const out = rows.map(row => row.split(""));
    if (kind === "address") out.push(ADDRESS_ROW.slice());
    return out;
}

function shifted(text, shift) {
    if (!shift || !text) return text;
    return shift === 2 ? text.toUpperCase() : text.charAt(0).toUpperCase() + text.slice(1);
}

// Types `text` at the cursor (shift applied, cut to fit maxLength)
function insert(state, text) {
    const room = Math.max(0, state.maxLength - state.text.length);
    const typed = shifted(String(text), state.shift).slice(0, room);
    if (!typed) return copy(state, {});
    return copy(state, {
        text: state.text.slice(0, state.cursor) + typed + state.text.slice(state.cursor),
        cursor: state.cursor + typed.length,
        shift: state.shift === 1 ? 0 : state.shift
    });
}

function backspace(state) {
    if (state.cursor <= 0) return copy(state, {});
    return copy(state, {
        text: state.text.slice(0, state.cursor - 1) + state.text.slice(state.cursor),
        cursor: state.cursor - 1
    });
}

function isSpace(ch) {
    return /\s/.test(ch);
}

// Moves the cursor by a character, or by a word (to the start of the word
// before, or to the end of the word after)
function moveCursor(state, delta, byWord) {
    const text = state.text;
    let at = state.cursor;
    if (!byWord) {
        at += delta;
    } else if (delta < 0) {
        while (at > 0 && isSpace(text.charAt(at - 1))) at--;
        while (at > 0 && !isSpace(text.charAt(at - 1))) at--;
    } else {
        while (at < text.length && isSpace(text.charAt(at))) at++;
        while (at < text.length && !isSpace(text.charAt(at))) at++;
    }
    return copy(state, { cursor: Math.max(0, Math.min(text.length, at)) });
}

// Shift's next state when it is pressed `msSinceLast` after the previous press
function nextShift(shift, msSinceLast) {
    if (shift === 0) return 1;
    if (shift === 1) return msSinceLast <= LOCK_MS ? 2 : 0;
    return 0;
}

// Shift as a field opens or a word starts: names capitalise every word,
// text its first letter; search, addresses and passwords nothing
function startShift(kind, state) {
    const before = state.text.charAt(state.cursor - 1);
    if (kind === "name") return state.cursor === 0 || isSpace(before) ? 1 : 0;
    if (kind === "text") return state.cursor === 0 && state.text.length === 0 ? 1 : 0;
    return 0;
}

// The accented versions of a letter (capitals for a capital)
function accentsFor(ch) {
    const lower = String(ch).toLowerCase();
    const list = ACCENTS[lower];
    if (!list) return [];
    const accents = list.split("");
    if (ch === lower) return accents;
    return accents.map(a => a.toUpperCase()).filter(a => a.length === 1);
}

// The word being typed: letters, digits and ' just before the cursor
function currentWord(state) {
    let start = state.cursor;
    while (start > 0 && /[A-Za-z0-9'\u00C0-\u024F]/.test(state.text.charAt(start - 1))) start--;
    return { start: start, word: state.text.slice(start, state.cursor) };
}

// Words for what is being typed: the history first (most used first), then
// the word list in its order (most frequent first); never the prefix itself.
// A prefix typed with a capital gets capitalised suggestions.
function suggest(prefix, history, words, limit) {
    const p = String(prefix).toLowerCase();
    if (!p) return [];
    const out = [];
    const take = word => {
        if (out.length < limit && word !== p && word.indexOf(p) === 0 && out.indexOf(word) < 0) out.push(word);
    };
    Object.keys(history || {})
        .sort((a, b) => history[b] - history[a])
        .forEach(take);
    for (let i = 0; i < words.length && out.length < limit; i++) take(words[i]);
    const capital = prefix.charAt(0) !== prefix.charAt(0).toLowerCase();
    return capital ? out.map(w => w.charAt(0).toUpperCase() + w.slice(1)) : out;
}

// Replaces the word being typed with `word` and a space (cut to fit maxLength)
function applySuggestion(state, word) {
    const at = currentWord(state);
    const room = state.maxLength - (state.text.length - (state.cursor - at.start));
    const typed = (word + " ").slice(0, Math.max(0, room));
    return copy(state, {
        text: state.text.slice(0, at.start) + typed + state.text.slice(state.cursor),
        cursor: at.start + typed.length,
        shift: 0
    });
}

// What an app needs to go from `before` to `after` ({text, cursor}): erase
// `erase` characters before its cursor, type `commit`, then move the cursor
// by `move`. Every keyboard action leaves the text after the cursor as it is.
function edits(before, after) {
    const tail = before.text.length - before.cursor;
    const head = before.text.slice(0, before.cursor);
    const newHead = after.text.slice(0, after.text.length - tail);
    let p = 0;
    while (p < head.length && p < newHead.length && head.charAt(p) === newHead.charAt(p)) p++;
    const commit = newHead.slice(p);
    return { erase: before.cursor - p, commit: commit, move: after.cursor - (p + commit.length) };
}
