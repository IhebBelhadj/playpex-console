// Settings › Bluetooth, through BlueZ (BluezQt). Two parts:
//   Your devices   Bluetooth on / off; the paired ones (the connected first):
//                  A connects or disconnects, X forgets
//   Pair a device  looking for devices while it's open; A pairs one, then
//                  connects it and trusts it (it reconnects on its own)
// PIN codes, when a device asks for one, come from Plasma's Bluetooth agent.
// The same source shape as NetworkSource.

import QtQuick
import org.kde.bluezqt as BluezQt

Item {
    id: root

    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }
    property var askText: null
    signal message(string text)
    // the same, for what went wrong (a red dot before it)
    signal failed(string text)

    readonly property var categories: [
        { key: "devices", name: t("Your devices") },
        { key: "pair", name: t("Pair a device") }
    ]

    readonly property var manager: BluezQt.Manager
    readonly property var adapter: manager.usableAdapter || (manager.adapters.length > 0 ? manager.adapters[0] : null)
    readonly property bool available: manager.adapters.length > 0
    readonly property bool on: !!adapter && adapter.powered && !manager.bluetoothBlocked

    // device properties change without the lists changing: count the changes
    property int tick: 0
    Connections {
        target: root.manager
        function onDeviceChanged() { root.tick++; }
        function onDevicesChanged() { root.tick++; }
        function onAdapterChanged() { root.tick++; }
    }
    // a pairing under way (its address)
    property string pairing: ""

    readonly property var devices: {
        root.tick;
        return Array.prototype.slice.call(manager.devices || []);
    }
    readonly property var connected: devices.filter(d => d.connected)
    readonly property string status: !available ? t("Not on this console")
        : !on ? t("Off")
        : connected.length === 1 ? connected[0].name
        : connected.length > 1 ? t("%1 connected").replace("%1", connected.length)
        : t("On")

    // looking for devices only while "Pair a device" is open
    property string openCategory: ""
    function shown(key) {
        root.openCategory = key;
        root.discover(key === "pair");
    }
    function hidden() {
        root.openCategory = "";
        root.discover(false);
    }
    function discover(want) {
        if (!root.adapter || !root.on) return;
        if (want && !root.adapter.discovering) root.adapter.startDiscovery();
        else if (!want && root.adapter.discovering) root.adapter.stopDiscovery();
    }
    onOnChanged: if (on && openCategory === "pair") discover(true)

    function kindName(d) {
        const ty = d.type;
        // BluezQt::Device::Type, in its order
        return [t("Phone"), t("Modem"), t("Computer"), t("Network"), t("Headset"), t("Headphones"),
                t("Audio"), t("Keyboard"), t("Mouse"), t("Controller"), t("Graphics tablet"), t("Device"),
                t("Camera"), t("Printer"), t("Device"), t("Watch"), t("Toy"), t("Device")][ty] || t("Device");
    }
    function battery(d) {
        return d.battery ? ", " + t("battery %1%").replace("%1", d.battery.percentage) : "";
    }

    function rows(key) {
        if (!available) return [{ kind: "note", label: t("No Bluetooth on this console"),
            description: t("A Bluetooth adapter (built in or a USB one) adds it here.") }];
        if (key === "devices") {
            const list = [{ kind: "switch", key: "bluetooth", label: t("Bluetooth"),
                description: manager.bluetoothBlocked ? t("Blocked: turning it on unblocks it") : "", on: root.on }];
            if (!root.on) return list;
            const paired = root.devices.filter(d => d.paired)
                .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name));
            if (paired.length === 0) return list.concat([{ kind: "note", label: t("No paired devices yet"),
                description: t("Pair one in Pair a device.") }]);
            return list.concat(paired.map(d => ({ kind: "device", device: d, label: d.name || d.address,
                description: (d.connected ? t("Connected") : t("Paired")) + ", " + root.kindName(d).toLowerCase() + root.battery(d) })));
        }
        if (!root.on) return [{ kind: "note", label: t("Bluetooth is off"), description: t("Turn it on in Your devices.") }];
        const found = root.devices.filter(d => !d.paired && (d.name || "").length > 0)
            .sort((a, b) => (b.rssi || -999) - (a.rssi || -999));
        const head = { kind: "note", label: root.adapter && root.adapter.discovering ? t("Looking for devices…") : t("Not looking"),
            description: t("Put the device in pairing mode: it shows up below.") };
        return [head].concat(found.map(d => ({ kind: "found", device: d, label: d.name,
            description: root.pairing === d.address ? t("Pairing…") : root.kindName(d) })));
    }

    function activate(r) {
        if (r.kind === "switch") {
            if (!root.on) {
                if (manager.bluetoothBlocked) manager.bluetoothBlocked = false;
                if (root.adapter) root.adapter.powered = true;
            } else if (root.adapter) {
                root.adapter.powered = false;
            }
            return true;
        }
        if (r.kind === "device") {
            const d = r.device;
            const call = d.connected ? d.disconnectFromDevice() : d.connectToDevice();
            if (!d.connected) root.message(t("Connecting to %1…").replace("%1", d.name));
            if (call) call.finished.connect(c => { if (c.error) root.failed(c.errorText || t("That didn't work")); });
            return true;
        }
        if (r.kind === "found") {
            const d = r.device;
            root.pairing = d.address;
            root.message(t("Pairing with %1…").replace("%1", d.name));
            const call = d.pair();
            if (call) call.finished.connect(c => {
                root.pairing = "";
                if (c.error) { root.failed(c.errorText || t("Pairing didn't work")); return; }
                d.trusted = true;
                d.connectToDevice();
                root.message(t("Paired with %1").replace("%1", d.name));
            });
            return true;
        }
        return false;
    }
    function step(r, d) { return false; }
    function extra(r) {
        if (r.kind !== "device" || !root.adapter) return false;
        root.message(t("Forgot %1").replace("%1", r.device.name));
        root.adapter.removeDevice(r.device);
        return true;
    }
    function aLabel(r) {
        if (r.kind === "switch") return r.on ? t("Turn off") : t("Turn on");
        if (r.kind === "device") return r.device.connected ? t("Disconnect") : t("Connect");
        if (r.kind === "found") return t("Pair");
        return "";
    }
    function xLabel(r) {
        return r.kind === "device" ? t("Forget") : "";
    }
}
