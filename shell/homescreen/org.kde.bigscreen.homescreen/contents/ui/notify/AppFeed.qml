// What apps tell (freedesktop notifications: any app, and KDE Connect's
// notifications from the phone): each new one as a console card. Holding
// KDE's notifications model is what makes the shell the session's
// notification server (plasmashell registers org.freedesktop.Notifications
// for it); if another program already is, this stays quiet and that program
// draws its own.

import QtQuick
import org.kde.notificationmanager as NotificationManager
import "notify.js" as Rules

Item {
    id: feed

    // the shell's own (it posts to Notify directly): never echoed
    readonly property string selfName: "Playpex Console"

    NotificationManager.Notifications {
        id: model
        showNotifications: true
        showJobs: false
        showExpired: false
        showDismissed: false
        expandUnread: false
        onRowsInserted: (parent, first, last) => {
            for (let i = first; i <= last; i++) feed.take(model.index(i, 0));
        }
    }

    function take(idx) {
        const N = NotificationManager.Notifications;
        const app = model.data(idx, N.ApplicationNameRole) || "";
        if (app === feed.selfName) return;
        Notify.post(Rules.fromApp({
            id: model.data(idx, N.IdRole),
            summary: model.data(idx, N.SummaryRole),
            body: model.data(idx, N.BodyRole),
            appName: app,
            appIcon: model.data(idx, N.ApplicationIconNameRole) || model.data(idx, N.IconNameRole) || "",
            critical: model.data(idx, N.UrgencyRole) === N.CriticalUrgency
        }));
    }
}
