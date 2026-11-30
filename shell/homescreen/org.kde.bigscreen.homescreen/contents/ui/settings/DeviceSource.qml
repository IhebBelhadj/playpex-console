// Settings › Display and sound: what quick settings change, here with room,
// and Bigscreen's own pages for the rest (the screen's resolution and scale,
// controllers and remotes, KDE Connect). `system` is HomeScreen's quickSys
// (the sound through plasma-pa, the brightness through PowerDevil).
// The same source shape as NetworkSource.

import QtQuick
import "../theme"

Item {
    id: root

    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }
    property var askText: null
    property var system: null
    signal message(string text)
    // one of Bigscreen's settings pages (kcm_mediacenter_*)
    signal pageRequested(string kcm)
    // the Theme row's A: the gallery of themes (ThemeGallery)
    signal galleryRequested()

    readonly property var categories: [
        { key: "sound", name: t("Sound") },
        { key: "display", name: t("Display") },
        { key: "devices", name: t("Controllers and phone") }
    ]

    readonly property bool hasOutput: !!system && system.hasOutput
    readonly property real volume: hasOutput ? system.sink.volume / 65536 : -1
    readonly property bool muted: hasOutput && system.sink.muted
    readonly property var outputs: system ? system.outputs : []
    readonly property var output: outputs.find(o => o.current) || null
    readonly property real brightness: system ? system.brightness : -1

    readonly property string status: !hasOutput ? t("No sound output")
        : (muted ? t("Muted") : t("Volume %1").replace("%1", Math.round(volume * 100))) + (output ? ", " + output.name : "")

    function shown(key) {}

    function rows(key) {
        if (key === "sound") {
            if (!root.hasOutput) return [{ kind: "note", label: t("No sound output"), description: t("Plug in the TV's HDMI or speakers") },
                                         { kind: "page", kcm: "kcm_mediacenter_audiodevice", label: t("Sound devices"), description: t("Every output and input, their profiles") }];
            return [
                { kind: "level", key: "volume", label: t("Volume"), value: String(Math.round(root.volume * 100)), stepper: true },
                { kind: "dswitch", key: "mute", label: t("Mute"), on: root.muted },
                { kind: "dchoice", key: "output", label: t("Sound output"), description: t("Where the sound goes"),
                  value: root.output ? root.output.name : t("None"), stepper: root.outputs.length > 1 },
                { kind: "page", kcm: "kcm_mediacenter_audiodevice", label: t("Sound devices"), description: t("Every output and input, their profiles") }
            ];
        }
        if (key === "display") {
            const list = [];
            if (root.brightness >= 0) list.push({ kind: "level", key: "brightness", label: t("Brightness"),
                value: String(Math.round(root.brightness * 100)), stepper: true });
            else list.push({ kind: "note", label: t("Brightness"), description: t("This screen sets its own: use the TV's remote") });
            return list.concat([
                { kind: "page", kcm: "kcm_mediacenter_display", label: t("Resolution and scale"), description: t("The picture's size, how big everything is") },
                { kind: "dchoice", key: "theme", label: t("Theme"), description: t("The home's look, its sounds and its start"),
                  value: Themes.current.name, stepper: Themes.available.length > 1 }
            ]).concat(Themes.current.music ? [
                { kind: "dswitch", key: "themeMusic", label: t("Theme music"), description: t("Played on the home, never over a game or an app"), on: Themes.musicOn },
                { kind: "level", key: "musicVolume", label: t("Music volume"), value: String(Math.round(Themes.musicVolume * 100)), stepper: true }
            ] : []).concat([
                { kind: "page", kcm: "kcm_mediacenter_wallpaper", label: t("Wallpaper"), description: t("Behind the home, with the Classic theme") }
            ]);
        }
        return [
            { kind: "page", kcm: "kcm_mediacenter_input", label: t("Controllers and remotes"), description: t("A controller's buttons, the TV remote (CEC)") },
            { kind: "page", kcm: "kcm_mediacenter_kdeconnect", label: t("Your phone"), description: t("KDE Connect: a remote, sharing, notifications") }
        ];
    }

    function activate(r) {
        if (r.kind === "page") { root.pageRequested(r.kcm); return true; }
        if (r.kind === "dchoice" && r.key === "theme") { root.galleryRequested(); return true; }
        if (r.kind === "dswitch" && r.key === "themeMusic") { Themes.musicOn = !r.on; return true; }
        if (r.kind === "dswitch") { root.system.sink.muted = !r.on; return true; }
        if (r.kind === "dchoice" || r.kind === "level") return root.step(r, 1);
        return false;
    }
    function step(r, d) {
        if (r.kind === "level" && r.key === "musicVolume") {
            const v = Math.max(0, Math.min(1, Math.round(Themes.musicVolume * 10 + d) / 10));
            if (v === Themes.musicVolume) return false;
            Themes.musicVolume = v;
            return true;
        }
        if (r.kind === "level") {
            const from = r.key === "volume" ? (root.muted ? 0 : root.volume) : root.brightness;
            const v = Math.max(0, Math.min(1, Math.round(from * 20 + d) / 20));
            if (v === from) return false;
            if (r.key === "volume") root.system.setVolume(v); else root.system.setBrightness(v);
            return true;
        }
        if (r.kind === "dchoice" && r.key === "theme") {
            const list = Themes.available;
            if (list.length < 2) return false;
            const i = Math.max(0, list.findIndex(x => x.id === Themes.current.id));
            Themes.choose(list[(i + d + list.length) % list.length].id);
            return true;
        }
        if (r.kind === "dchoice" && root.outputs.length > 1) {
            const i = Math.max(0, root.outputs.findIndex(o => o.current));
            root.system.setOutput(root.outputs[(i + d + root.outputs.length) % root.outputs.length].id);
            return true;
        }
        return false;
    }
    function extra(r) { return false; }
    function aLabel(r) {
        if (r.kind === "page") return t("Open");
        if (r.kind === "dswitch" && r.key === "themeMusic") return r.on ? t("Turn off") : t("Turn on");
        if (r.kind === "dswitch") return r.on ? t("Unmute") : t("Mute");
        if (r.kind === "dchoice" && r.key === "theme") return t("Themes");
        if (r.kind === "level" || r.kind === "dchoice") return t("Change");
        return "";
    }
    function xLabel(r) { return ""; }
}
