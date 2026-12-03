// What Playpex tells: a download started, finished or gone wrong; the
// server lost and back; a plugin's news for this profile; a film playing on
// this console (Playpex TV, here: the server sees it from 127.0.0.1), which
// makes the console quiet until it ends.
//
// The server counts as lost only when it had answered for `grace` and then
// stops for `grace`: a restart, or the session's first seconds, say nothing.

import QtQuick
import QtWebSockets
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
        if (!isOnline) feed.setPlaying({});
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

    // the films playing here, by session id: session.started carries the
    // address, session.ended only the id. Quiet while any plays; the server
    // gone or the events' socket reopened forgets them (an "ended" may have
    // been missed meanwhile), so the console is never left quiet for good
    readonly property var here: ["127.0.0.1", "::1", "::ffff:127.0.0.1"]
    property var playingHere: ({})
    function setPlaying(map) {
        feed.playingHere = map;
        Notify.quiet = Object.keys(map).length > 0;
    }
    function socketReopened() { feed.setPlaying({}); }
    function event(topic, data) {
        if (topic === "session.started") {
            if (data && data.id && feed.here.indexOf(data.address) >= 0) {
                const m = Object.assign({}, feed.playingHere);
                m[data.id] = true;
                feed.setPlaying(m);
            }
        } else if (topic === "session.ended") {
            if (data && data.id && feed.playingHere[data.id]) {
                const m = Object.assign({}, feed.playingHere);
                delete m[data.id];
                feed.setPlaying(m);
            }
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
        feed.playingHere = ({});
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
    Connections {
        target: PlaypexClient.socket
        enabled: feed.wired
        function onStatusChanged() { if (PlaypexClient.socket.status === WebSocket.Open) feed.socketReopened(); }
    }
}
