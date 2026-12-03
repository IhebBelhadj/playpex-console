// What Playpex tells: a download started, finished or gone wrong; the
// server lost and back; a plugin's news for this profile; a film playing on
// this console (Playpex TV, here: the server sees it from 127.0.0.1), which
// makes the console quiet until it ends.
//
// The server counts as lost only when it had answered for `grace` and then
// stops for `grace`: a restart, or the session's first seconds, say nothing.

import QtQuick
import "../playpex"

Item {
    id: feed

    property var translate: function (s) { return s; }
    property int grace: 10000
    // listens to PlaypexClient itself (tests call the functions directly)
    property bool wired: true

    property real onlineSince: 0
    property bool answering: false
    property bool lostSaid: false

    function t(s) { return feed.translate(s); }

    function downloadAdded(d) {
        if (!d || d.intent !== "download") return;
        Notify.post({ key: "dl:" + d.infoHash, kind: "info", icon: "sys-downloads", action: "downloads",
                      title: t("Downloading"), text: PlaypexClient.downloadTitle(d) });
    }
    function downloadFinished(d) {
        if (!d || d.intent !== "download") return;
        Notify.post({ key: "dl:" + d.infoHash, kind: "success", icon: "sys-downloads", action: "downloads", group: "dl-done",
                      title: t("Download finished"), text: PlaypexClient.downloadTitle(d) });
    }
    function downloadFailed(d) {
        if (!d || d.intent !== "download") return;
        Notify.post({ key: "dl:" + d.infoHash, kind: "error", important: true, icon: "sys-downloads", action: "downloads",
                      title: t("Download failed"), text: PlaypexClient.downloadTitle(d) });
    }

    function onlineChanged(isOnline) {
        feed.answering = isOnline;
        if (isOnline) {
            lost.stop();
            feed.onlineSince = Date.now();
            if (feed.lostSaid) {
                feed.lostSaid = false;
                Notify.post({ key: "server", kind: "success", icon: "sys-media", title: t("Playpex server is back") });
            }
        } else if (feed.onlineSince > 0 && Date.now() - feed.onlineSince >= feed.grace) {
            lost.interval = feed.grace;
            lost.restart();
        }
    }
    Timer {
        id: lost
        onTriggered: {
            if (feed.answering) return;
            feed.lostSaid = true;
            Notify.post({ key: "server", kind: "error", important: true, icon: "sys-media",
                          title: feed.t("Can't reach the Playpex server"), text: feed.t("Films and shows come back when it does") });
        }
    }

    readonly property var here: ["127.0.0.1", "::1", "::ffff:127.0.0.1"]
    function event(topic, data) {
        if (topic === "session.started" || topic === "session.ended") {
            if (data && feed.here.indexOf(data.address) >= 0) Notify.quiet = topic === "session.started";
        } else if (topic === "plugin.notification") {
            const p = PlaypexClient.profile;
            if (!p || !data || data.profileId !== p.id) return;
            PlaypexClient.get("/plugins/notifications?profile=" + encodeURIComponent(p.id))
                .then(r => feed.pluginNews((r && r.notifications) || []))
                .catch(() => {});
        }
    }
    function pluginNews(list) {
        list.forEach(n => Notify.post({
            key: "plugin:" + n.id, kind: n.tone === "error" || n.tone === "success" ? n.tone : "info",
            important: n.tone === "error", icon: "sys-plugins", title: n.name, text: n.text
        }));
    }

    function reset() {
        lost.stop();
        feed.onlineSince = 0;
        feed.answering = false;
        feed.lostSaid = false;
    }

    Connections {
        target: PlaypexClient
        enabled: feed.wired
        function onDownloadAdded(d) { feed.downloadAdded(d); }
        function onDownloadFinished(d) { feed.downloadFinished(d); }
        function onDownloadFailed(d) { feed.downloadFailed(d); }
        function onOnlineChanged() { feed.onlineChanged(PlaypexClient.online); }
        function onEvent(topic, data) { feed.event(topic, data); }
    }
}
