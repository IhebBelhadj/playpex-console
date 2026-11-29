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
// text and search their first letter, addresses and passwords nothing
function startShift(kind, state) {
    const before = state.text.charAt(state.cursor - 1);
    if (kind === "name") return state.cursor === 0 || isSpace(before) ? 1 : 0;
    if (kind === "text" || kind === "search") return state.cursor === 0 && state.text.length === 0 ? 1 : 0;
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
