// Settings › Playpex: how films and shows play, the settings Playpex TV and
// the console's player read from the server (@playpex/protocol settings.js).
// The profile's own (autoplay, sources, languages) go to
// PATCH /profiles/{id}/settings; this console's (quality, subtitle size) to
// PATCH /settings/device. Left / Right change a choice, A a switch.
// The same source shape as NetworkSource.

import QtQuick
import "../playpex"

Item {
    id: root

    property var translate: function (s) { return s; }
    function t(s) { return root.translate(s); }
    property var askText: null
    signal message(string text)
    // the same, for what went wrong (a red dot before it)
    signal failed(string text)

    readonly property var categories: [
        { key: "playback", name: t("Playback") },
        { key: "languages", name: t("Languages and subtitles") }
    ]

    // { device: {...}, profile: {...} | null }
    property var values: null
    readonly property var profile: PlaypexClient.profile
    onProfileChanged: load()

    function load() {
        const pid = root.profile ? root.profile.id : "";
        PlaypexClient.get("/settings" + (pid ? "?profile=" + encodeURIComponent(pid) : ""))
            .then(r => root.values = r)
            .catch(() => root.values = null);
    }
    function shown(key) { root.load(); }

    function value(key) {
        if (!root.values) return undefined;
        const v = root.values.profile && key in root.values.profile ? root.values.profile[key] : root.values.device ? root.values.device[key] : undefined;
        return v;
    }

    readonly property var languages: [
        { value: "en", label: "English" }, { value: "fr", label: "Français" }, { value: "ar", label: "العربية" },
        { value: "es", label: "Español" }, { value: "de", label: "Deutsch" }, { value: "it", label: "Italiano" },
        { value: "pt", label: "Português" }, { value: "tr", label: "Türkçe" }, { value: "ja", label: "日本語" },
        { value: "ko", label: "한국어" }, { value: "zh", label: "中文" }, { value: "hi", label: "हिन्दी" },
        { value: "ru", label: "Русский" }, { value: "nl", label: "Nederlands" }
    ]
    // key: [scope, label, description, choices?]
    readonly property var defs: ({
        "player.autoplayNext": { scope: "profile", label: t("Play the next episode"), description: t("When an episode ends, the next one starts") },
        "player.preferLocalFiles": { scope: "profile", label: t("Prefer files on the server"), description: t("A film or episode in your library plays before a stream") },
        "player.autoplayKind": { scope: "profile", label: t("When there are several sources"), description: t("Which one plays without asking"),
            choices: [{ value: "ask", label: t("Ask me") }, { value: "server", label: t("The server's best") }, { value: "stream", label: t("The best stream") }] },
        "player.streamQuality": { scope: "device", label: t("Stream quality"), description: t("On this console"),
            choices: [{ value: "auto", label: t("Automatic") }, { value: "2160p", label: "4K" }, { value: "1080p", label: "1080p" },
                      { value: "720p", label: "720p" }, { value: "480p", label: "480p" }] },
        "player.audioLanguage": { scope: "profile", label: t("Audio"), description: t("The language a film starts in"),
            choices: [{ value: "original", label: t("Original") }].concat(languages) },
        "player.subtitleLanguage": { scope: "profile", label: t("Subtitles"), description: t("Turned on in this language when there are some"),
            choices: [{ value: "off", label: t("Off") }].concat(languages) },
        "player.subtitleForcedOnly": { scope: "profile", label: t("Only for foreign parts"), description: t("Subtitles only where the film speaks another language") },
        "subtitles.size": { scope: "device", label: t("Subtitle size"), description: t("On this console"),
            choices: [{ value: "small", label: t("Small") }, { value: "medium", label: t("Medium") },
                      { value: "large", label: t("Large") }, { value: "largest", label: t("Largest") }] }
    })
    readonly property var layout: ({
        playback: ["player.autoplayNext", "player.preferLocalFiles", "player.autoplayKind", "player.streamQuality"],
        languages: ["player.audioLanguage", "player.subtitleLanguage", "player.subtitleForcedOnly", "subtitles.size"]
    })

    function choiceLabel(def, v) {
        const c = (def.choices || []).find(c => c.value === v);
        return c ? c.label : (v ?? "");
    }

    readonly property string status: {
        if (!root.values) return t("Server not answering");
        const a = value("player.audioLanguage"), s = value("player.subtitleLanguage");
        const audio = a === "original" ? t("Original audio") : choiceLabel(defs["player.audioLanguage"], a);
        const subs = s === "off" ? t("no subtitles") : t("%1 subtitles").replace("%1", choiceLabel(defs["player.subtitleLanguage"], s));
        return audio + ", " + subs;
    }

    function rows(key) {
        if (!root.values) return [{ kind: "note", label: t("The Playpex server isn't answering"),
            description: t("These settings live on it: they come back with it.") }];
        return (root.layout[key] || root.layout.playback).map(k => {
            const def = root.defs[k];
            const needsProfile = def.scope === "profile" && !root.values.profile;
            if (needsProfile) return { kind: "note", label: def.label, description: t("Choose a profile first: it's set for each one") };
            const v = value(k);
            return def.choices
                ? { kind: "pchoice", key: k, label: def.label, description: def.description, value: choiceLabel(def, v), stepper: true }
                : { kind: "pswitch", key: k, label: def.label, description: def.description, on: !!v };
        });
    }

    function save(key, v) {
        const def = root.defs[key];
        const body = {};
        body[key] = v;
        const path = def.scope === "profile" ? "/profiles/" + encodeURIComponent(root.profile.id) + "/settings" : "/settings/device";
        // shown at once, then as the server has it
        const copy = JSON.parse(JSON.stringify(root.values));
        if (def.scope === "profile") copy.profile[key] = v; else copy.device[key] = v;
        root.values = copy;
        PlaypexClient.patch(path, body).then(() => root.load())
            .catch(() => { root.failed(t("The server didn't take that")); root.load(); });
    }

    function activate(r) {
        if (r.kind === "pswitch") { root.save(r.key, !r.on); return true; }
        if (r.kind === "pchoice") return root.step(r, 1);
        return false;
    }
    function step(r, d) {
        if (r.kind !== "pchoice") return false;
        const def = root.defs[r.key], c = def.choices, v = value(r.key);
        const i = Math.max(0, c.findIndex(x => x.value === v));
        root.save(r.key, c[(i + d + c.length) % c.length].value);
        return true;
    }
    function extra(r) { return false; }
    function aLabel(r) {
        if (r.kind === "pswitch") return r.on ? t("Turn off") : t("Turn on");
        if (r.kind === "pchoice") return t("Change");
        return "";
    }
    function xLabel(r) { return ""; }
}
