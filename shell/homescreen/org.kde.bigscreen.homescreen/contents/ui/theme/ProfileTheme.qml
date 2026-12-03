// The signed-in profile's theme (docs/themes.md, "Each profile its own"): its
// Playpex setting client.console.theme, read when the profile signs in and
// when the server says it changed, written when Settings chooses a theme.
// `client` is PlaypexClient (get, patch, event); `profile` the profile's id.
import QtQuick

QtObject {
    id: root

    property var client: null
    property string profile: ""

    onProfileChanged: {
        // another profile (or nobody): its theme is unknown until read
        Themes.profileId = "";
        const id = root.profile;
        Themes.profileWriter = id ? (theme) => {
            const body = {};
            body["client.console.theme"] = theme;
            root.client.patch("/profiles/" + encodeURIComponent(id) + "/settings", body)
                .catch(e => console.warn("the profile's theme wasn't saved:", e.message));
        } : null;
        root.read();
    }

    // reads it again; the theme changes only if the value did (no flicker)
    function read() {
        const id = root.profile;
        if (!id || !root.client) return;
        root.client.get("/settings?profile=" + encodeURIComponent(id)).then(r => {
            if (root.profile !== id) return;
            const t = r && r.profile ? r.profile["client.console.theme"] : "";
            const v = typeof t === "string" ? t : "";
            if (v !== Themes.profileId) Themes.profileId = v;
        }).catch(() => {});
    }

    readonly property Connections events: Connections {
        target: root.client
        function onEvent(topic, data) {
            // this profile's theme changed (here, or on another device)
            if (topic === "settings.changed" && data && data.scope === "profile" && data.ownerId === root.profile
                && (data.keys || []).indexOf("client.console.theme") >= 0) root.read();
        }
    }
}
