// The console's link to the Playpex Media Server on this machine
// (docs/api in the Playpex repo). Loopback clients are trusted (no pairing);
// the console still names itself (X-Playpex-Client, X-Playpex-Device) so its
// leases and events are its own.
//
//   PlaypexClient.get("/profiles").then(r => …)   requests: Promises of JSON
//   PlaypexClient.online, .server                 whether it answers, and what it is
//   PlaypexClient.profiles, .lastUsedId           "Who's playing?"
//   PlaypexClient.profile                         the profile on the console (null: nobody)
//   PlaypexClient.signIn(id, pin), .signOut()     set it (the server checks the PIN)
//   PlaypexClient.downloads, .downloading         the torrents the server keeps, live
//   PlaypexClient.pauseDownload(h), …             what the Downloads screen does
//   PlaypexClient.event(topic, data)              the events WebSocket
//
// Offline, it asks again every few seconds; the events socket reconnects
// with back-off (1, 2, 5, 10, 30 s), as docs/api/events.md asks.

pragma Singleton
import QtQuick
import QtWebSockets

QtObject {
    id: client

    property string baseUrl: "http://127.0.0.1:28470"
    readonly property string api: baseUrl + "/api/v1"
    property string deviceId: "playpex-console"
    readonly property string clientName: "playpex-console/0.1; api=1"

    property bool online: false
    property var server: null
    property var profiles: []
    property string lastUsedId: ""
    readonly property int maxProfiles: 8
    // the profile on the console, as the server has it (GET /console/profile):
    // Playpex TV on the console opens this one. Null: nobody signed in
    property var profile: null

    property bool eventsEnabled: true

    // the torrents the server keeps (GET /downloads), kept live by the events
    // download.added / updated / removed (updates come at most every 2 s)
    property var downloads: []
    // the ones running to the end on their own (intent download), not the
    // streams Playpex TV holds while it plays: what the chip and the card show
    readonly property var downloading: downloads.filter(d => d.intent === "download"
        && (d.state === "downloading" || d.state === "checking" || d.state === "queued"))
    readonly property real downloadingProgress: {
        let size = 0, done = 0;
        for (const d of downloading) {
            if (d.sizeBytes) {
                size += d.sizeBytes;
                done += Math.min(d.doneBytes, d.sizeBytes);
            }
        }
        return size > 0 ? done / size : 0;
    }
    readonly property real downloadSpeed: downloading.reduce((sum, d) => sum + (d.downloadSpeed || 0), 0)

    signal event(string topic, var data)
    // a download added (a magnet opened anywhere), one finished
    signal downloadAdded(var download)
    signal downloadFinished(var download)
    // a download went wrong (its state became "error")
    signal downloadFailed(var download)

    // ── requests ──

    function request(method, path, body) {
        return new Promise((resolve, reject) => {
            const xhr = new XMLHttpRequest();
            xhr.open(method, path.indexOf("http") === 0 ? path : client.api + path);
            xhr.setRequestHeader("X-Playpex-Client", client.clientName);
            xhr.setRequestHeader("X-Playpex-Device", client.deviceId);
            xhr.setRequestHeader("Accept", "application/json");
            if (body !== undefined) {
                xhr.setRequestHeader("Content-Type", "application/json");
            }
            xhr.onreadystatechange = () => {
                if (xhr.readyState !== XMLHttpRequest.DONE) {
                    return;
                }
                let data = null;
                try {
                    data = xhr.responseText ? JSON.parse(xhr.responseText) : null;
                } catch (e) {
                    data = xhr.responseText;
                }
                if (xhr.status >= 200 && xhr.status < 300) {
                    resolve(data);
                } else {
                    if (xhr.status === 0) {
                        client.online = false;
                    }
                    const err = new Error(method + " " + path + ": " + (xhr.status || "no answer"));
                    err.status = xhr.status;
                    err.body = data;
                    reject(err);
                }
            };
            xhr.send(body === undefined ? null : JSON.stringify(body));
        });
    }
    function get(path) { return request("GET", path); }
    function post(path, body) { return request("POST", path, body === undefined ? {} : body); }
    function put(path, body) { return request("PUT", path, body === undefined ? {} : body); }
    function patch(path, body) { return request("PATCH", path, body === undefined ? {} : body); }
    function del(path) { return request("DELETE", path); }

    // a server image (a plugin's, a TMDB path through the server) as a URL
    function url(path) {
        return path.indexOf("http") === 0 ? path : client.api + path;
    }

    // ── state ──

    function connect() {
        get("/server").then(info => {
            client.server = info;
            client.online = true;
            refreshProfiles();
            refreshDownloads();
        }).catch(() => {
            client.online = false;
        });
    }

    function refreshProfiles() {
        // (a server from before the console's routes answers 404 there: nobody)
        const onConsole = get("/console/profile").catch(() => ({ profile: null }));
        return Promise.all([get("/profiles"), onConsole]).then(r => {
            client.profiles = r[0].profiles || [];
            client.lastUsedId = r[0].lastUsedId || "";
            client.profile = r[1].profile || null;
            return client.profiles;
        });
    }

    // the console's picker: sign a profile in (its PIN if it has one: the
    // server answers 403 for a wrong one, 429 after too many) or out
    function signIn(profileId, pin) {
        const body = { profileId: profileId };
        if (pin) {
            body.pin = pin;
        }
        return put("/console/profile", body).then(r => {
            client.profile = r.profile;
            client.lastUsedId = r.profile ? r.profile.id : client.lastUsedId;
            return r.profile;
        });
    }
    function signOut() {
        return put("/console/profile", { profileId: null }).then(r => {
            client.profile = null;
            return null;
        });
    }

    function createProfile(fields) {
        return post("/profiles", fields).then(p => {
            return refreshProfiles().then(() => p);
        });
    }

    // ── downloads ──

    function refreshDownloads() {
        return get("/downloads").then(list => {
            client.downloads = list || [];
            return client.downloads;
        });
    }

    // a download's title: the one a player said it is, else the torrent's name
    function downloadTitle(d) {
        if (!d) {
            return "";
        }
        if (d.title && d.title.title) {
            return d.title.title;
        }
        return d.name || "Getting the torrent's details…";
    }

    function addDownload(link) {
        return post("/downloads", { link: link });
    }
    function pauseDownload(infoHash) {
        return post("/downloads/" + infoHash + "/pause").then(d => { merge(d); return d; });
    }
    function startDownload(infoHash) {
        return post("/downloads/" + infoHash + "/start").then(d => { merge(d); return d; });
    }
    // the console removes as the admin (from this machine): its data kept or deleted
    function removeDownload(infoHash, deleteData) {
        return del("/console/downloads/" + infoHash + "?data=" + (deleteData ? "delete" : "keep")).then(r => {
            client.downloads = client.downloads.filter(d => d.infoHash !== infoHash);
            return r;
        });
    }

    // the Downloads app (the dashboard's torrent client's actions): one
    // download's files; its peers and trackers (admin: the console's
    // "Settings on Playpex Console"); force, recheck, announce, the queue
    function downloadDetail(infoHash) { return get("/downloads/" + infoHash); }
    function downloadPeers(infoHash) { return get("/downloads/" + infoHash + "/peers"); }
    function downloadTrackers(infoHash) { return get("/downloads/" + infoHash + "/trackers"); }
    function setDownloadFiles(infoHash, paths) {
        return put("/downloads/" + infoHash + "/files", { files: paths });
    }
    function changeDownload(infoHash, body) {
        return patch("/downloads/" + infoHash, body).then(d => { if (d && d.infoHash) merge(d); return d; });
    }
    function recheckDownload(infoHash) { return post("/downloads/" + infoHash + "/recheck"); }
    function reannounceDownload(infoHash) { return post("/downloads/" + infoHash + "/reannounce"); }
    function addDownloadPaused(link, paused) { return post("/downloads", { link: link, paused: !!paused }); }

    function merge(d) {
        const before = client.downloads.find(x => x.infoHash === d.infoHash);
        if (!before) {
            client.downloads = client.downloads.concat([d]);
            return;
        }
        client.downloads = client.downloads.map(x => x.infoHash === d.infoHash ? d : x);
        if (!before.completedAt && d.completedAt) {
            client.downloadFinished(d);
        }
        if (before.state !== "error" && d.state === "error") {
            client.downloadFailed(d);
        }
    }

    // ── Watch ──
    //
    // The profile's rows of the server's `home` section (the ones Playpex
    // TV's Home shows: Continue watching, For you, Because you watched…, My
    // list, trending, plugins' rows), each {id, title, kind, items, last}.
    // Rows that don't come with their items are filled in the background.

    property var watchRows: []
    property bool watchLoading: false
    // anything that changes them: asked again (a little later, once)
    signal watchChanged()
    // the current profile's progress on a title changed (Playpex recorded it):
    // { profileId, mediaType, tmdbId, season, episode, positionS, durationS,
    // ratio, finished, removed }; an open title page refreshes on it
    signal progressChanged(var data)
    // Watch or a title page is showing (polled while the events socket is down)
    property bool watchViewShown: false
    property bool titleShown: false
    property bool watchVisible: watchViewShown || titleShown
    // progress changed while Watch was hidden: its rows asked once it shows
    property bool watchDirty: false
    onWatchVisibleChanged: if (watchVisible && watchDirty) {
        watchDirty = false;
        watchSoon.restart();
    }

    // which of the server's sections Watch shows: "home" (For you),
    // "movies" or "shows"; another one asks again (the rows stay meanwhile)
    property string watchSection: "home"
    onWatchSectionChanged: watchSoon.restart()

    function rowsPath(section, profileId) {
        return "/sections/" + section + "/rows?profile=" + encodeURIComponent(profileId);
    }
    function itemsPath(section, rowId, profileId) {
        return "/sections/" + section + "/rows/" + rowId + "/items?profile=" + encodeURIComponent(profileId);
    }

    // a rows reply, taken unless it's late (another profile, another section)
    function takeRows(section, profileId, r) {
        if (!client.profile || client.profile.id !== profileId || section !== client.watchSection) {
            return false;
        }
        const rows = (r.rows || []).filter(row => row.kind !== "cards" || (row.items || []).length > 0);
        // a row we had keeps its items while it is asked again (no flash)
        const before = {};
        for (const row of client.watchRows) before[row.id] = row;
        client.watchRows = rows.map(row => Object.assign({}, row, {
            items: row.items || (before[row.id] ? before[row.id].items : [])
        }));
        client.watchLoading = false;
        for (const row of rows) {
            if (!row.items) {
                fillRow(row.id, profileId, section);
            }
        }
        return true;
    }

    function refreshWatch() {
        const p = client.profile;
        if (!p) {
            client.watchRows = [];
            return Promise.resolve([]);
        }
        const s = client.watchSection;
        client.watchLoading = true;
        return get(rowsPath(s, p.id)).then(r => {
            client.takeRows(s, p.id, r);
            return client.watchRows;
        }).catch(e => {
            client.watchLoading = false;
            throw e;
        });
    }

    function fillRow(rowId, profileId, section) {
        const s = section || client.watchSection;
        get(itemsPath(s, rowId, profileId)).then(page => {
            if (s !== client.watchSection) return;
            client.watchRows = client.watchRows.map(row => row.id === rowId
                ? Object.assign({}, row, { items: page.items || [], last: page.last })
                : row);
        }).catch(() => {
            if (s !== client.watchSection) return;
            // a row whose source failed (TMDB down, a plugin gone): left out
            client.watchRows = client.watchRows.filter(row => row.id !== rowId || (row.items || []).length > 0);
        });
    }

    readonly property Timer watchSoon: Timer {
        interval: 800
        onTriggered: {
            client.refreshWatch().catch(() => {});
            client.watchChanged();
        }
    }
    // another profile: its rows, For you first; the same one read again (the
    // events socket reopening, a profile edited) keeps Watch where it is
    readonly property string profileId: profile ? profile.id : ""
    onProfileIdChanged: {
        client.watchRows = [];
        client.watchSection = "home";
    }
    onProfileChanged: watchSoon.restart()
    // without the events socket (the server restarting, an older one): Watch
    // asked again every 30 s while it shows
    readonly property Timer watchPoll: Timer {
        interval: 30000
        repeat: true
        running: client.online && client.socket.status !== WebSocket.Open && client.watchVisible
        onTriggered: client.watchSoon.restart()
    }

    // TMDB's pictures, at a size that covers `width` pixels (never the
    // original: a 4K original takes seconds to arrive and decode on the TV)
    function tmdb(path, kind, width) {
        if (!path) {
            return "";
        }
        if (path.indexOf("http") === 0) {
            return path;
        }
        const sizes = kind === "backdrop" ? [300, 780, 1280]
            : kind === "still" ? [185, 300]
            : [154, 185, 342, 500, 780];
        const w = sizes.find(s => s >= width) || sizes[sizes.length - 1];
        return "https://image.tmdb.org/t/p/w" + w + path;
    }

    function title(mediaType, tmdbId) {
        return get("/catalog/titles/" + mediaType + "/" + tmdbId);
    }
    // a title's IMDb rating ({id, rating, votes}; rating null when unrated)
    function imdb(imdbId) {
        return get("/imdb/" + imdbId);
    }
    function season(tmdbId, number) {
        return get("/catalog/titles/tv/" + tmdbId + "/seasons/" + number);
    }
    function search(query) {
        return get("/catalog/search/multi?q=" + encodeURIComponent(query)).then(r =>
            (r.results || []).filter(t => t.mediaType === "movie" || t.mediaType === "tv"));
    }
    // where the profile is in a movie ({positionS, durationS, ratio, finished}
    // or null), in a show's episodes (a list)
    // strict: only "not found" means no progress; a server that doesn't
    // answer rejects (the caller keeps what it had)
    function movieProgress(tmdbId, strict) {
        if (!client.profile) return Promise.resolve(null);
        return get("/profiles/" + client.profile.id + "/progress/movie/" + tmdbId)
            .catch(e => { if (strict && e.status !== 404) throw e; return null; });
    }
    function episodesProgress(tmdbId, strict) {
        if (!client.profile) return Promise.resolve([]);
        return get("/profiles/" + client.profile.id + "/progress/tv/" + tmdbId + "/episodes")
            .catch(e => { if (strict && e.status !== 404) throw e; return []; });
    }
    function inWatchlist(mediaType, tmdbId) {
        if (!client.profile) return Promise.resolve(false);
        return get("/profiles/" + client.profile.id + "/watchlist/" + mediaType + "/" + tmdbId)
            .then(r => !!r.inWatchlist).catch(() => false);
    }
    function setWatchlist(t, on) {
        const path = "/profiles/" + client.profile.id + "/watchlist/" + t.mediaType + "/" + t.tmdbId;
        const done = on ? put(path, { title: t.title, posterPath: t.posterPath || null, backdropPath: t.backdropPath || null })
                        : del(path);
        return done.then(r => {
            client.watchSoon.restart();
            return on;
        });
    }

    // Media Manager (Playpex TV) at a title (its `playpex:` links,
    // apps/tv/electron/intents.js); `play` ("resume" / "start"): and it plays
    // at once, in Playpex's player (playpex-player)
    function playpexLink(t, season, episode, play) {
        if (!t) return "playpex://home";
        const q = play === "resume" || play === "start" ? "?play=" + play : "";
        if (t.mediaType === "movie") return "playpex://movie/" + t.tmdbId + q;
        if (season !== undefined && episode !== undefined) return "playpex://episode/" + t.tmdbId + "/" + season + "/" + episode + q;
        return "playpex://show/" + t.tmdbId;
    }

    // without the events socket (an older server, a stand-in), it asks
    // instead, while something runs or the Downloads screen shows
    property bool downloadsWatched: false
    readonly property Timer downloadsPoll: Timer {
        interval: 2000
        repeat: true
        running: client.online && client.socket.status !== WebSocket.Open
            && (client.downloadsWatched || client.downloading.length > 0)
        onTriggered: {
            const before = client.downloads;
            client.refreshDownloads().then(list => {
                for (const d of list) {
                    const was = before.find(x => x.infoHash === d.infoHash);
                    if (!was) {
                        client.downloadAdded(d);
                    } else if (!was.completedAt && d.completedAt) {
                        client.downloadFinished(d);
                    }
                }
            }).catch(() => {});
        }
    }

    onOnlineChanged: {
        if (!online) {
            client.server = null;
        }
    }

    readonly property Timer probe: Timer {
        interval: 5000
        repeat: true
        running: !client.online
        triggeredOnStart: true
        onTriggered: client.connect()
    }

    // ── events ──

    readonly property var backoff: [1000, 2000, 5000, 10000, 30000]
    property int attempt: 0

    readonly property WebSocket socket: WebSocket {
        url: client.api.replace(/^http/, "ws") + "/events?device=" + encodeURIComponent(client.deviceId)
        active: false
        onTextMessageReceived: message => {
            let msg;
            try {
                msg = JSON.parse(message);
            } catch (e) {
                return;
            }
            client.handle(msg.topic, msg.data);
            client.event(msg.topic, msg.data);
        }
        onStatusChanged: status => {
            if (status === WebSocket.Open) {
                client.socketOpened();
            } else if (status === WebSocket.Closed || status === WebSocket.Error) {
                client.socket.active = false;
                if (client.online && client.eventsEnabled) {
                    client.reconnect.interval = client.backoff[Math.min(client.attempt, client.backoff.length - 1)];
                    client.attempt++;
                    client.reconnect.restart();
                }
            }
        }
    }

    readonly property Timer reconnect: Timer {
        onTriggered: client.socket.active = client.online && client.eventsEnabled
    }

    readonly property bool socketWanted: online && eventsEnabled
    onSocketWantedChanged: {
        attempt = 0;
        socket.active = socketWanted;
    }

    // the socket (re)opened: what may have changed while it was down, again
    function socketOpened() {
        client.attempt = 0;
        client.refreshProfiles();
        client.refreshDownloads();
        client.watchSoon.restart();
    }

    // what the client keeps up to date itself. Profiles are also asked again
    // whenever the socket (re)opens, so a restart of the server is caught up
    function handle(topic, data) {
        if (topic === "console.profile.changed") {
            refreshProfiles();
        } else if (topic === "download.added") {
            if (!client.downloads.some(d => d.infoHash === data.infoHash)) {
                client.downloads = client.downloads.concat([data]);
            }
            client.downloadAdded(data);
        } else if (topic === "download.updated") {
            merge(data);
        } else if (topic === "download.removed") {
            client.downloads = client.downloads.filter(d => d.infoHash !== data.infoHash);
        } else if (topic === "progress.changed") {
            // played, marked watched or forgotten: this profile's Watch again
            if (data && client.profile && data.profileId === client.profile.id) {
                // while playing this comes every 15 s: the rows only when they show
                if (client.watchVisible) client.watchSoon.restart();
                else client.watchDirty = true;
                client.progressChanged(data);
            }
        } else if (topic === "rows.changed" || topic === "session.ended" || topic === "plugin.changed"
                   || topic === "library.changed") {
            // something watched, a row edited, a plugin on or off: Watch's rows again
            client.watchSoon.restart();
        }
    }

    // later: whoever made it may set baseUrl first (the harnesses do)
    Component.onCompleted: Qt.callLater(connect)
}
