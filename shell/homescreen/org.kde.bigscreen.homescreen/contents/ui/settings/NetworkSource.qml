// Settings › Network: Wi-Fi from the couch, through NetworkManager (the same
// models Plasma's network applet uses). Wi-Fi on / off, the networks around
// (the one in use first, then the saved ones, then the others by signal),
// A connects (a password on the on-screen keys when it's new and locked),
// A on the one in use disconnects, X forgets a saved one.
//
// A settings source, as SettingsScreen reads them: `categories`, `rows(key)`,
// `activate(row)`, `step(row, d)`, `extra(row)`, `aLabel(row)`, `xLabel(row)`,
// `status` (its tile's line on the hub), `shown(key)` when a category opens.

import QtQuick
import org.kde.plasma.networkmanagement as PlasmaNM

Item {
    id: root

    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }
    // asks for text on the screen's keys: askText({ title, password }, cb)
    property var askText: null
    signal message(string text)
    // the same, for what went wrong (a red dot before it)
    signal failed(string text)

    readonly property var categories: [{ key: "wifi", name: t("Wi-Fi") }]

    PlasmaNM.Handler {
        id: handler
        onConnectionActivationFailed: (path, msg) => root.failed(msg || root.t("Couldn't connect"))
    }
    PlasmaNM.EnabledConnections { id: enabled }
    PlasmaNM.NetworkModel { id: networkModel }
    PlasmaNM.AppletProxyModel { id: proxy; sourceModel: networkModel }

    // the Wi-Fi networks, re-read as the model changes
    property var networks: []
    Instantiator {
        id: items
        model: proxy
        delegate: QtObject {
            required property var model
            readonly property var entry: ({
                ssid: model.Ssid || model.ItemUniqueName || "",
                type: model.Type,
                state: model.ConnectionState,       // 1 connecting, 2 connected
                security: model.SecurityType,       // 0 open
                securityName: model.SecurityTypeString || "",
                signal: model.Signal || 0,
                path: model.ConnectionPath || "",   // saved when set
                device: model.DevicePath || "",
                specific: model.SpecificPath || ""
            })
            onEntryChanged: refresh.restart()
        }
        onObjectAdded: refresh.restart()
        onObjectRemoved: refresh.restart()
    }
    Timer {
        id: refresh
        interval: 120
        onTriggered: {
            const all = [];
            for (let i = 0; i < items.count; i++) {
                const o = items.objectAt(i);
                // 14: NetworkManager's Wireless; one row per name
                if (o && o.entry.type === 14 && o.entry.ssid && !all.some(e => e.ssid === o.entry.ssid)) all.push(o.entry);
            }
            const rank = e => e.state === 2 || e.state === 1 ? 0 : e.path ? 1 : 2;
            all.sort((a, b) => rank(a) - rank(b) || b.signal - a.signal);
            root.networks = all;
        }
    }

    readonly property var current: networks.find(n => n.state === 2) || null
    readonly property string status: !enabled.wirelessEnabled ? t("Wi-Fi off")
        : current ? current.ssid : t("Not connected")

    function shown(key) {
        if (enabled.wirelessEnabled) handler.requestScan();
    }

    function rows(key) {
        const list = [{ kind: "switch", key: "wifi", label: t("Wi-Fi"),
            description: enabled.wirelessHwEnabled ? "" : t("Switched off on the machine itself"),
            on: enabled.wirelessEnabled }];
        if (!enabled.wirelessEnabled) return list;
        if (root.networks.length === 0) {
            return list.concat([{ kind: "note", label: t("Looking for networks…") }]);
        }
        return list.concat(root.networks.map(n => ({
            kind: "network", net: n, label: n.ssid,
            description: n.state === 2 ? t("Connected")
                : n.state === 1 ? t("Connecting…")
                : (n.path ? t("Saved") + (n.security ? ", " : "") : "") + (n.security ? t("Locked") + " (" + n.securityName + ")" : n.path ? "" : t("Open")),
            bars: n.signal
        })));
    }

    function activate(r) {
        if (r.kind === "switch") {
            handler.enableWireless(!r.on);
            return true;
        }
        if (r.kind !== "network") return false;
        const n = r.net;
        if (n.state === 2 || n.state === 1) {
            handler.deactivateConnection(n.path, n.device);
        } else if (n.path) {
            handler.activateConnection(n.path, n.device, n.specific);
            root.message(t("Connecting to %1…").replace("%1", n.ssid));
        } else if (n.security === 0) {
            handler.addAndActivateConnection(n.device, n.specific, "");
            root.message(t("Connecting to %1…").replace("%1", n.ssid));
        } else if (root.askText) {
            root.askText({ title: t("Password for %1").replace("%1", n.ssid), password: true }, pw => {
                if (!pw) return;
                handler.addAndActivateConnection(n.device, n.specific, pw);
                root.message(t("Connecting to %1…").replace("%1", n.ssid));
            });
        }
        return true;
    }
    function step(r, d) { return false; }
    function extra(r) {
        if (r.kind !== "network" || !r.net.path) return false;
        handler.removeConnection(r.net.path);
        root.message(t("Forgot %1").replace("%1", r.net.ssid));
        return true;
    }
    function aLabel(r) {
        if (r.kind === "switch") return r.on ? t("Turn off") : t("Turn on");
        if (r.kind !== "network") return "";
        if (r.net.state === 2 || r.net.state === 1) return t("Disconnect");
        return r.net.path || r.net.security === 0 ? t("Connect") : t("Enter the password");
    }
    function xLabel(r) {
        return r.kind === "network" && r.net.path ? t("Forget") : "";
    }
}
