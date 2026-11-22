// playpex-games (shell/games/), from QML: Plasma's executable engine runs it,
// its one line of JSON comes back to the callback (or { error }).
//
//   helper.call(["guess", path], v => …)
//   helper.call(["add", helper.b64(spec)], v => …)

import QtQuick
import org.kde.plasma.plasma5support as P5Support

Item {
    id: helper

    property string program: "/usr/local/bin/playpex-games"
    property var pending: ({})
    property int serial: 0
    readonly property bool busy: Object.keys(pending).length > 0

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            const cb = helper.pending[source];
            const p = Object.assign({}, helper.pending);
            delete p[source];
            helper.pending = p;
            exec.disconnectSource(source);
            if (!cb) return;
            let value = null;
            try {
                value = JSON.parse(String(data.stdout || "").trim().split("\n").pop());
            } catch (e) {
                value = { error: String(data.stderr || "").trim() || "playpex-games didn't answer" };
            }
            cb(value);
        }
    }

    function quote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }
    function call(args, cb) {
        // a serial makes each command its own source (the same twice would merge)
        const cmd = helper.program + " " + args.map(quote).join(" ") + " #" + (++helper.serial);
        const p = Object.assign({}, helper.pending);
        p[cmd] = cb;
        helper.pending = p;
        exec.connectSource(cmd);
    }
    function b64(value) {
        return Qt.btoa(encodeURIComponent(JSON.stringify(value)));
    }
}
