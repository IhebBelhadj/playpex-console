// The kind of an app's text field, from what it tells the input method
// (zwp_text_input_v1 content purpose and hints), for the system keyboard
// (shell/ime, keyboard/ImeKeyboard.qml).
.pragma library

const PURPOSE = { normal: 0, alpha: 1, digits: 2, number: 3, phone: 4, url: 5, email: 6, name: 7, password: 8 };
const HINT = { autoCapitalization: 0x2, hiddenText: 0x40, sensitiveData: 0x80, multiline: 0x200 };

function kindFor(purpose, hints) {
    if (purpose === PURPOSE.password || (hints & (HINT.hiddenText | HINT.sensitiveData))) return "password";
    if ([PURPOSE.url, PURPOSE.email, PURPOSE.digits, PURPOSE.number, PURPOSE.phone].indexOf(purpose) >= 0) return "address";
    if (purpose === PURPOSE.name) return "name";
    return (hints & HINT.autoCapitalization) ? "text" : "search";
}

// numbers open on the digits page
function startPageFor(purpose) {
    return [PURPOSE.digits, PURPOSE.number, PURPOSE.phone].indexOf(purpose) >= 0 ? 1 : 0;
}

function doneLabelFor(purpose) {
    return purpose === PURPOSE.url ? "Go" : "Done";
}

function isMultiline(hints) {
    return (hints & HINT.multiline) !== 0;
}
