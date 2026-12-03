// Tries the notifications without Plasma: qml notify-harness.qml -- <dir for screenshots>
// One of each: news, done, gone wrong, an app's with a long text, the volume,
// muted, a card under the volume; the control center's list of them.
import QtQuick
import QtQuick.Window
import "org.kde.bigscreen.homescreen/contents/ui/notify"
import "org.kde.bigscreen.homescreen/contents/ui/theme"
import "org.kde.bigscreen.homescreen/contents/ui/ps" as Ps
import "harness-theme.js" as HarnessTheme
Window {
    id: w
    width: 1920; height: 1080; visible: true; color: "#202020"
    readonly property string shots: { const a = Qt.application.arguments, i = a.indexOf("--"); return i >= 0 && a[i + 1] ? a[i + 1] : "shots"; }
    readonly property real u: height / 1080
    Image { anchors.fill: parent; source: "/usr/share/wallpapers/Playpex/contents/images/3840x2160.jpg"; fillMode: Image.PreserveAspectCrop; opacity: 0.6 }
    NotifyLevel { id: level; u: w.u; x: w.width - 72 * w.u - width; y: 56 * w.u; showing: false }
    NotifyBanner { id: banner; u: w.u; x: w.width - 72 * w.u - width; y: 56 * w.u + (level.onScreen ? 104 * w.u : 0) }
    readonly property var steps: [
        () => banner.notification = { key: "a", kind: "info", icon: "sys-gamepad", title: "Controller connected", text: "DualSense Wireless Controller" },
        () => banner.notification = { key: "b", kind: "success", icon: "sys-downloads", title: "Download finished", text: "The Grand Budapest Hotel (2014) 1080p BluRay x264" },
        () => banner.notification = { key: "c", kind: "error", icon: "sys-system", title: "Can't reach the Playpex server", text: "Films and shows come back when it does" },
        () => banner.notification = { key: "d", kind: "app", icon: "kdeconnect", source: "KDE Connect", title: "Mum", text: "Are you coming for dinner on Sunday? We could watch the film after, the one you said about last week, bring the controller ".repeat(2) },
        () => { banner.notification = null; level.showing = true; level.value = 0.45; },
        () => { level.muted = true; },
        () => { level.muted = false; level.value = 0.7; banner.notification = { key: "e", kind: "success", icon: "check", title: "Screenshot taken" }; },
        () => { level.showing = false; banner.notification = null; center.visible = true; center.open(); center.openNotifications(); }
    ]
    Ps.PsControlCenter {
        id: center
        anchors.fill: parent
        visible: false
        soundsEnabled: false
        cards: [{ key: "home", name: "Home", icon: "" }, { key: "task:0", name: "Dune", icon: "", glyph: "video", running: true }]
        controls: [{ key: "profile", name: "Switch profile", icon: "system-switch-user-symbolic" },
                   { key: "notifications", name: "Notifications", icon: "notifications-symbolic" },
                   { key: "settings", name: "Settings", icon: "settings-configure-symbolic" }]
        unread: 3
        notifications: [
            { key: "1", kind: "success", icon: "sys-downloads", title: "Download finished", text: "Dune: Part Two (2024) 2160p" },
            { key: "2", kind: "app", icon: "kdeconnect", source: "KDE Connect", title: "Mum", text: "Are you coming for dinner on Sunday?" },
            { key: "3", kind: "info", icon: "sys-gamepad", title: "Controller connected", text: "DualSense Wireless Controller" },
            { key: "4", kind: "error", icon: "sys-wifi", title: "No internet connection" },
            { key: "5", kind: "info", icon: "sys-speaker", title: "Sound output", text: "TV speakers" }
        ]
    }
    property int n: 0
    Component.onCompleted: HarnessTheme.load(Themes, Qt.resolvedUrl("org.kde.bigscreen.homescreen/contents/"), "classic")
    Timer { interval: 900; running: true; repeat: true
        onTriggered: {
            if (w.n > 0) { const k = w.n; w.contentItem.grabToImage(r => r.saveToFile(w.shots + "/" + k + ".png")); }
            if (w.n >= w.steps.length) { if (w.n > w.steps.length) Qt.quit(); w.n++; return; }
            w.steps[w.n++]();
        } }
}
