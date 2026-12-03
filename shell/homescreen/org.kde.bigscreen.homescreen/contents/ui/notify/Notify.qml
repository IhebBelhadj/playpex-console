// The console's notifications: everything that tells you something changed
// goes through here (the feeds beside this file), and NotifyWindow.qml draws
// it at the top right, over whatever runs. As on a PS5: one card at a time,
// a few seconds each; what came while a film played here waits in the list
// (the control center's Notifications).
//
//   post({title, text?, kind?: info|success|error|app, key?, important?,
//         group?, source?, icon?, action?})
//   level(value 0..1.5, muted)   the volume, beside the card
//   current, queue, history, unread
//   ready     nothing shows before "Choose a profile" has closed
//   quiet     a film plays here: only what's important shows
//   activate(n) -> activated(action)   a card chosen in the list

pragma Singleton
import QtQuick
import "notify.js" as Rules

QtObject {
    id: notify

    property var current: null
    property var queue: []
    property var history: []
    readonly property int unread: history.filter(h => h.unread).length

    property bool ready: false
    property bool quiet: false
    property var groupTitle: (group, count) => count + " downloads finished"
    // tests run the lives faster
    property real lifeScale: 1

    property real levelValue: 0
    property bool levelMuted: false
    property bool levelShown: false

    signal shown(var n)
    signal activated(string action)

    readonly property int gap: 220      // the card's way out before the next

    function post(raw) {
        const n = Rules.normalize(raw);
        history = Rules.remember(history, n, 30);
        if (!ready || !Rules.shows(n, quiet)) return;
        if (current && current.key === n.key) {
            current = n;
            life.interval = Math.max(1, Rules.life(n) * lifeScale);
            life.restart();
            return;
        }
        queue = Rules.coalesce(Rules.enqueue(queue, n), { groupTitle: notify.groupTitle });
        if (!current && !between.running) next();
    }

    function next() {
        if (queue.length === 0) return;
        current = queue[0];
        queue = queue.slice(1);
        life.interval = Math.max(1, Rules.life(current) * lifeScale);
        life.restart();
        shown(current);
    }

    function dismiss() {
        if (!current) return;
        life.stop();
        current = null;
        between.interval = Math.max(1, gap * lifeScale);
        between.restart();
    }

    function level(value, muted) {
        levelValue = value;
        levelMuted = !!muted;
        levelShown = true;
        levelLife.interval = Math.max(1, 1500 * lifeScale);
        levelLife.restart();
    }

    function markAllRead() {
        history = history.map(h => Object.assign({}, h, { unread: false }));
    }
    function clear() { history = []; }
    function activate(n) { if (n && n.action) activated(n.action); }

    // everything back to nothing (tests)
    function reset() {
        life.stop(); between.stop(); levelLife.stop();
        current = null; queue = []; history = []; levelShown = false;
    }

    readonly property Timer life: Timer { onTriggered: notify.dismiss() }
    readonly property Timer between: Timer { onTriggered: notify.next() }
    readonly property Timer levelLife: Timer { onTriggered: notify.levelShown = false }
}
