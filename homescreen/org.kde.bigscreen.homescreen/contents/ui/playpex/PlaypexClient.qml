// The console's link to the Playpex Media Server on this machine
// (docs/api in the Playpex repo). Loopback clients are trusted (no pairing);
// the console still names itself (X-Playpex-Client, X-Playpex-Device) so its
// leases and events are its own.
//
//   PlaypexClient.get("/profiles").then(r => …)   requests: Promises of JSON
//   PlaypexClient.online, .server                 whether it answers, and what it is
//   PlaypexClient.profiles, .lastUsedId           "Who's playing?"
//   PlaypexClient.profile                         the profile on the console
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
    // the profile on the console: chosen at start (P1); until then the last used
    property var profile: null

    property bool eventsEnabled: true

    signal event(string topic, var data)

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
        }).catch(() => {
            client.online = false;
        });
    }

    function refreshProfiles() {
        return get("/profiles").then(r => {
            client.profiles = r.profiles || [];
            client.lastUsedId = r.lastUsedId || "";
            const keep = client.profile && client.profiles.find(p => p.id === client.profile.id);
            client.profile = keep || client.profiles.find(p => p.id === client.lastUsedId) || client.profiles[0] || null;
            return client.profiles;
        });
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
                client.attempt = 0;
                client.refreshProfiles();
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

    // what the client keeps up to date itself. The server has no profile
    // events yet (P1 adds host.profile.changed): profiles are asked again
    // whenever the socket (re)opens, so a restart of the server is caught up
    function handle(topic, data) {
    }

    Component.onCompleted: connect()
}
