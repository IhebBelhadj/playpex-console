// A title's page in Watch (plan P4): its backdrop drifting behind (Playpex's
// moving backdrop), its name, what it is, its story; Resume or Play, My list,
// Open in Media Manager; a show's seasons and episodes (where you are in each).
//
// Until the console's player (P3), playing opens Media Manager (Playpex TV) at the movie or
// the episode (`playpexRequested(link)`, a `playpex:` link).
//
//   open(title)   {mediaType, tmdbId, title, posterPath, backdropPath,
//                  overview, year, season?, episode?, resume?} (a row's card)
//   done()        Back: it closed

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"
import "../playpex"
import "../profiles" as Profiles
import "../ps" as Ps
import "episodes.js" as Episodes

FocusScope {
    id: root

    property bool soundsEnabled: true
    property bool active: false
    property var translate: function (s) { return s; }

    signal done()
    signal playpexRequested(string link)

    readonly property real u: height / 1080
    readonly property real side: 120 * u

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    // the title: what the card knew at once, then its page
    property var title: null
    property var details: null
    property var movieProgress: null
    property var episodesProgress: []
    property bool inList: false
    property int request: 0
    // the profile's progress asked since the page opened: the card's
    // snapshot (title.resume) no longer decides
    property bool freshProgress: false

    readonly property bool isShow: !!title && title.mediaType === "tv"
    // Playpex TV starting at this title: a word over the page until it's up
    property bool launching: false
    // back from Playpex TV (focus returns): where it was left, again
    onActiveFocusChanged: if (activeFocus) {
        launching = false;
        if (root.active && root.title) root.refreshProgress();
    }
    // Playpex recorded progress on this title
    Connections {
        target: PlaypexClient
        function onProgressChanged(data) {
            const t = root.title;
            if (root.active && t && data.mediaType === t.mediaType && Number(data.tmdbId) === Number(t.tmdbId))
                root.refreshProgress();
        }
    }
    onActiveChanged: PlaypexClient.titleShown = root.active

    function refreshProgress() {
        const t = root.title;
        if (!t) return;
        const r = root.request;
        const mine = () => r === root.request && root.title === t;
        if (t.mediaType === "movie") {
            PlaypexClient.movieProgress(t.tmdbId, true).then(p => {
                if (!mine()) return;
                root.movieProgress = p;
                root.freshProgress = true;
            }).catch(() => {});     // no answer: what it showed stays
        } else {
            PlaypexClient.episodesProgress(t.tmdbId, true).then(list => {
                if (!mine()) return;
                root.episodesProgress = list || [];
                root.freshProgress = true;
            }).catch(() => {});     // no answer: what it showed stays
        }
    }
    Timer { running: root.launching; interval: 15000; onTriggered: root.launching = false }

    function open(t) {
        const r = ++root.request;
        root.title = t;
        root.details = null;
        root.movieProgress = null;
        root.episodesProgress = [];
        root.inList = false;
        root.freshProgress = false;
        root.seasons = [];
        root.episodes = [];
        root.zone = 0;
        root.buttonIndex = 0;
        root.active = true;
        entrance.restart();
        main.forceActiveFocus();

        const mine = () => r === root.request;
        PlaypexClient.title(t.mediaType, t.tmdbId).then(d => {
            if (!mine()) return;
            root.details = d;
            if (root.isShow) {
                root.seasons = (d.seasons || []).filter(s => s.seasonNumber > 0 && s.episodeCount > 0)
                    .concat((d.seasons || []).filter(s => s.seasonNumber === 0 && s.episodeCount > 0));
                root.pickSeason();
            }
        }).catch(() => {});
        PlaypexClient.inWatchlist(t.mediaType, t.tmdbId).then(on => { if (mine()) root.inList = on; });
        if (t.mediaType === "movie") {
            PlaypexClient.movieProgress(t.tmdbId, true).then(p => { if (mine()) { root.movieProgress = p; root.freshProgress = true; } }).catch(() => {});
        } else {
            PlaypexClient.episodesProgress(t.tmdbId, true).then(list => {
                if (!mine()) return;
                root.episodesProgress = list || [];
                root.freshProgress = true;
                root.pickSeason();
            }).catch(() => {});
        }
    }

    function close() {
        root.active = false;
        root.done();
    }

    // ── what to play: where the profile is ──

    function progressOf(s, e) {
        return root.episodesProgress.find(p => p.season === s && p.episode === e) || null;
    }
    function episodeCount(s) {
        const season = root.seasons.find(x => x.seasonNumber === s);
        return season ? season.episodeCount : 0;
    }

    // {season, episode, resume: bool} for a show; {resume} for a movie
    readonly property var next: {
        const t = root.title;
        if (!t) return null;
        if (t.mediaType === "movie") {
            const p = root.freshProgress ? root.movieProgress
                : root.movieProgress || (t.resume && t.resume.kind === "resume" ? t.resume : null);
            return { resume: !!p && p.positionS > 0 && !p.finished, progress: p };
        }
        if (t.resume && !root.freshProgress) {
            if (t.resume.kind === "next") {
                // the server names the finished episode: the one after it
                const lengths = {};
                for (const s of root.seasons) lengths[s.seasonNumber] = s.episodeCount;
                const n = Episodes.nextEpisode(t.resume.season, t.resume.episode, lengths);
                return { season: n.season, episode: n.episode, resume: false };
            }
            return { season: t.resume.season, episode: t.resume.episode, resume: true, progress: t.resume };
        }
        const list = root.episodesProgress.slice().sort((a, b) => (b.updatedAt || "").localeCompare(a.updatedAt || ""));
        const last = list.find(p => p.season > 0);
        if (!last) {
            const first = root.seasons.find(s => s.seasonNumber > 0);
            return { season: first ? first.seasonNumber : 1, episode: 1, resume: false };
        }
        if (!last.finished) {
            return { season: last.season, episode: last.episode, resume: true, progress: last };
        }
        if (last.episode < episodeCount(last.season)) {
            return { season: last.season, episode: last.episode + 1, resume: false };
        }
        if (episodeCount(last.season + 1) > 0) {
            return { season: last.season + 1, episode: 1, resume: false };
        }
        return { season: last.season, episode: last.episode, resume: false };
    }

    readonly property string primaryLabel: {
        const n = root.next;
        if (!n) return root.translate("Play");
        const at = root.isShow ? " S" + n.season + " E" + n.episode : "";
        return (n.resume ? root.translate("Resume") : root.translate("Play")) + at;
    }

    // Resume / Play: Media Manager plays it at once (Playpex's player);
    // fromStart: Start over (the More menu)
    function playNext(fromStart) {
        const n = root.next;
        const how = n && n.resume && !fromStart ? "resume" : "start";
        root.playpexRequested(root.isShow && n ? PlaypexClient.playpexLink(root.title, n.season, n.episode, how)
                                               : PlaypexClient.playpexLink(root.title, undefined, undefined, how));
    }
    function playEpisode(e) {
        const seen = root.progressOf(e.seasonNumber, e.episodeNumber);
        root.playpexRequested(PlaypexClient.playpexLink(root.title, e.seasonNumber, e.episodeNumber,
            seen && !seen.finished && seen.positionS > 0 ? "resume" : "start"));
    }

    // ── seasons and episodes ──
    property var seasons: []
    property int seasonIndex: 0
    property var episodes: []
    property int episodeIndex: 0
    property int seasonRequest: 0

    function pickSeason() {
        if (root.seasons.length === 0) return;
        const n = root.next;
        const i = n ? root.seasons.findIndex(s => s.seasonNumber === n.season) : -1;
        showSeason(i >= 0 ? i : 0, n ? n.episode - 1 : 0);
    }
    function showSeason(i, focusEpisode) {
        root.seasonIndex = i;
        const s = root.seasons[i];
        const r = ++root.seasonRequest;
        root.episodes = [];
        root.episodeIndex = Math.max(0, focusEpisode || 0);
        PlaypexClient.season(root.title.tmdbId, s.seasonNumber).then(season => {
            if (r !== root.seasonRequest) return;
            root.episodes = season.episodes || [];
            root.episodeIndex = Math.min(root.episodeIndex, Math.max(0, root.episodes.length - 1));
        }).catch(() => {});
    }

    // ── the focus: the buttons (0), the seasons (1), the episodes (2) ──
    property int zone: 0
    property int buttonIndex: 0
    // one main action and More (a context menu with the rest), not a row of
    // buttons: Play / Resume, then My list, Start over, Open in Media Manager
    readonly property var buttons: [
        { key: "play", label: root.primaryLabel, icon: "play" },
        { key: "more", label: "", icon: "more" }
    ]
    readonly property var moreItems: [
        { key: "list", label: root.inList ? root.translate("Remove from my list") : root.translate("Add to my list"),
          icon: root.inList ? "check" : "plus" }
    ].concat(root.next && root.next.resume ? [{ key: "start", label: root.translate("Start over"), icon: "restart" }] : [])
     .concat([{ key: "playpex", label: root.translate("Open in Media Manager"), icon: "sys-media" }])
    readonly property int zones: root.isShow && root.seasons.length > 0 ? 3 : 1

    function press(key) {
        if (key === "play") {
            sounds.play(sounds.launch);
            root.playNext();
        } else if (key === "start") {
            sounds.play(sounds.launch);
            root.playNext(true);
        } else if (key === "more") {
            moreMenu.open(actionRow.children[1] || actionRow, root.moreItems);
        } else if (key === "list") {
            sounds.play(sounds.select);
            const on = !root.inList;
            root.inList = on;
            const t = Object.assign({}, root.title, root.details || {});
            PlaypexClient.setWatchlist(t, on).catch(() => { root.inList = !on; });
        } else if (key === "playpex") {
            sounds.play(sounds.launch);
            root.playpexRequested(PlaypexClient.playpexLink(root.title));
        }
    }

    // what the controller's buttons do now (HomeScreen's HintBar)
    readonly property var hints: moreMenu.shown ? moreMenu.hints : [
        { button: "A", label: root.zone === 0 ? ((root.buttons[root.buttonIndex] || {}).label || root.translate("More"))
            : root.zone === 1 ? root.translate("Episodes") : root.translate("Play episode") },
        { button: "B", label: root.translate("Back") },
        { button: "X", label: root.inList ? root.translate("Remove from my list") : root.translate("Add to my list") }
    ]

    property double lastBack: 0
    function back() {
        const now = Date.now();
        if (now - lastBack < 300) return true;
        lastBack = now;
        sounds.play(sounds.back);
        if (root.zone > 0) {
            root.zone = 0;
        } else {
            root.close();
        }
        return true;
    }

    FocusScope {
        id: main
        anchors.fill: parent
        focus: true

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back || event.key === Qt.Key_Backspace || event.key === Qt.Key_Cancel) {
                root.back();
                event.accepted = true;
            } else if (InputMode.isX(event.key)) {
                // X: in or out of My list, wherever the focus is
                root.press("list");
                event.accepted = true;
            }
        }
        Keys.onLeftPressed: {
            if (root.zone === 0) {
                if (root.buttonIndex > 0) { sounds.play(sounds.move); root.buttonIndex--; } else sounds.play(sounds.edge);
            } else if (root.zone === 1) {
                if (root.seasonIndex > 0) { sounds.play(sounds.move); root.showSeason(root.seasonIndex - 1, 0); } else sounds.play(sounds.edge);
            } else {
                if (root.episodeIndex > 0) { sounds.play(sounds.move); root.episodeIndex--; } else sounds.play(sounds.edge);
            }
        }
        Keys.onRightPressed: {
            if (root.zone === 0) {
                if (root.buttonIndex < root.buttons.length - 1) { sounds.play(sounds.move); root.buttonIndex++; } else sounds.play(sounds.edge);
            } else if (root.zone === 1) {
                if (root.seasonIndex < root.seasons.length - 1) { sounds.play(sounds.move); root.showSeason(root.seasonIndex + 1, 0); } else sounds.play(sounds.edge);
            } else {
                if (root.episodeIndex < root.episodes.length - 1) { sounds.play(sounds.move); root.episodeIndex++; } else sounds.play(sounds.edge);
            }
        }
        Keys.onUpPressed: {
            if (root.zone > 0) { sounds.play(sounds.row); root.zone--; } else sounds.play(sounds.edge);
        }
        Keys.onDownPressed: {
            if (root.zone < root.zones - 1 && !(root.zone === 1 && root.episodes.length === 0)) {
                sounds.play(sounds.row);
                root.zone++;
            } else {
                sounds.play(sounds.edge);
            }
        }
        Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) activate(); }
        Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) activate(); }
        function activate() {
            if (root.zone === 0) {
                root.press(root.buttons[root.buttonIndex].key);
            } else if (root.zone === 1) {
                sounds.play(sounds.row);
                root.zone = 2;
            } else {
                const e = root.episodes[root.episodeIndex];
                if (e) {
                    sounds.play(sounds.launch);
                    root.playEpisode(e);
                }
            }
        }
    }

    // ── the ground and the backdrop ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
    }
    Item {
        id: backdropArea
        anchors.right: parent.right
        width: parent.width * 0.78
        height: parent.height * (root.isShow ? 0.72 : 0.86)
        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        Ps.PlaypexBackdrop {
            anchors.fill: parent
            source: root.active && root.title
                ? PlaypexClient.tmdb((root.details && root.details.backdropPath) || root.title.backdropPath, "backdrop", 1920) : ""
            mask: fadeMask
        }
        Canvas {
            id: fadeMask
            anchors.fill: parent
            visible: false
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const h = ctx.createLinearGradient(0, 0, width, 0);
                h.addColorStop(0, "rgba(255,255,255,0)");
                h.addColorStop(0.4, "rgba(255,255,255,0.8)");
                h.addColorStop(1, "rgba(255,255,255,1)");
                ctx.fillStyle = h;
                ctx.fillRect(0, 0, width, height);
                ctx.globalCompositeOperation = "destination-in";
                const v = ctx.createLinearGradient(0, 0, 0, height);
                v.addColorStop(0, "rgba(255,255,255,1)");
                v.addColorStop(0.6, "rgba(255,255,255,0.85)");
                v.addColorStop(1, "rgba(255,255,255,0)");
                ctx.fillStyle = v;
                ctx.fillRect(0, 0, width, height);
            }
        }
    }

    // ── Playpex starting ──
    Rectangle {
        anchors.fill: parent
        z: 5
        color: PlaypexTheme.scrimStrong
        opacity: root.launching ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
        Column {
            anchors.centerIn: parent
            spacing: 28 * root.u
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 104 * root.u
                height: width
                source: ConsoleTheme.mediaManagerMark
                sourceSize.width: Math.ceil(width * 2)
                fillMode: Image.PreserveAspectFit
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: root.launching
                    NumberAnimation { to: 0.45; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.translate("Opening Media Manager")
                color: PlaypexTheme.colorTextSecondary
                font.family: PlaypexTheme.fontBook
                font.pixelSize: Math.round(26 * root.u)
            }
        }
    }

    // ── the words and the buttons ──
    Item {
        id: content
        anchors.fill: parent
        property real shown: 1
        opacity: shown
        transform: Translate { id: rise }

        ParallelAnimation {
            id: entrance
            NumberAnimation { target: content; property: "shown"; from: 0; to: 1; duration: 360; easing.type: Easing.OutCubic }
            NumberAnimation { target: rise; property: "y"; from: 20 * root.u; to: 0; duration: 420; easing.type: Easing.OutCubic }
        }

        Column {
            id: words
            x: root.side
            y: (root.isShow ? 120 : 220) * root.u
            width: Math.min(root.width * 0.55, 1000 * root.u)
            spacing: 16 * root.u

            Text {
                width: parent.width
                text: root.title ? root.title.title : ""
                color: PlaypexTheme.white
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font.family: ConsoleTheme.displayFont
                font.weight: Font.ExtraBold
                font.variableAxes: ({ "wght": 800 })
                font.pixelSize: Math.round((root.isShow ? 72 : 88) * root.u)
                font.letterSpacing: -0.035 * Math.round((root.isShow ? 72 : 88) * root.u)
                lineHeight: 0.95
            }
            Text {
                width: parent.width
                text: {
                    const d = root.details || root.title || {};
                    const parts = [];
                    if (d.year) parts.push(d.year);
                    if (root.isShow) {
                        if (d.seasonCount) parts.push(d.seasonCount === 1 ? root.translate("1 season") : d.seasonCount + " " + root.translate("seasons"));
                    } else if (d.runtime) {
                        parts.push(d.runtime >= 60 ? Math.floor(d.runtime / 60) + " h " + (d.runtime % 60) + " min" : d.runtime + " min");
                    }
                    if (d.genres && d.genres.length) parts.push(d.genres.slice(0, 3).map(g => g.name).join(", "));
                    if (d.voteAverage) parts.push("★ " + d.voteAverage.toFixed(1));
                    return parts.join("  ·  ");
                }
                color: PlaypexTheme.colorTextMuted
                elide: Text.ElideRight
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(24 * root.u)
                font.features: { "tnum": 1 }
            }
            Text {
                width: Math.min(parent.width, 900 * root.u)
                text: (root.details && root.details.overview) || (root.title ? root.title.overview || "" : "")
                visible: text.length > 0
                color: PlaypexTheme.colorTextSecondary
                wrapMode: Text.WordWrap
                maximumLineCount: root.isShow ? 3 : 5
                elide: Text.ElideRight
                lineHeight: 1.18
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(25 * root.u)
            }

            // where you are: the amber line and the time left
            Row {
                spacing: 18 * root.u
                visible: !!root.next && root.next.resume && !!root.next.progress && root.next.progress.durationS > 0
                topPadding: 6 * root.u
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 320 * root.u
                    height: Math.max(2, 5 * root.u)
                    Rectangle { anchors.fill: parent; radius: height / 2; color: PlaypexTheme.colorProgressTrack }
                    Rectangle {
                        width: parent.width * (root.next && root.next.progress ? Math.min(1, root.next.progress.positionS / root.next.progress.durationS) : 0)
                        height: parent.height
                        radius: height / 2
                        color: PlaypexTheme.colorProgress
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        const p = root.next && root.next.progress;
                        if (!p || !p.durationS) return "";
                        const m = Math.max(1, Math.round((p.durationS - p.positionS) / 60));
                        return (m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min") + " " + root.translate("left");
                    }
                    color: PlaypexTheme.colorTextMuted
                    font.family: PlaypexTheme.fontBook
                    font.pixelSize: Math.round(22 * root.u)
                    font.features: { "tnum": 1 }
                }
            }

            Item { width: 1; height: 14 * root.u }

            Row {
                id: actionRow
                spacing: 22 * root.u
                Repeater {
                    model: root.buttons
                    Ps.PsPill {
                        required property var modelData
                        required property int index
                        u: root.u
                        text: modelData.label
                        icon: modelData.icon
                        large: true
                        focused: main.activeFocus && root.zone === 0 && root.buttonIndex === index
                        onClicked: {
                            root.zone = 0;
                            root.buttonIndex = index;
                            root.press(modelData.key);
                        }
                    }
                }
            }
        }

        // ── a show's seasons and episodes ──
        Item {
            id: showPart
            visible: root.isShow && root.seasons.length > 0
            y: 650 * root.u
            width: root.width
            height: root.height - y

            // the seasons: words, the shown one white
            Item {
                id: seasonStrip
                x: root.side
                height: 48 * root.u
                width: root.width - root.side
                clip: true

                Row {
                    id: seasonRow
                    spacing: 36 * root.u
                    x: {
                        const item = seasonRepeater.itemAt(root.seasonIndex);
                        if (!item) return 0;
                        const right = item.x + item.width;
                        return right > seasonStrip.width - root.side ? seasonStrip.width - root.side - right : 0;
                    }
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                    Repeater {
                        id: seasonRepeater
                        model: root.seasons
                        Item {
                            required property var modelData
                            required property int index
                            readonly property bool shown: index === root.seasonIndex
                            readonly property bool focused: root.activeFocus && root.zone === 1 && shown
                            width: seasonWord.implicitWidth
                            height: seasonStrip.height
                            Text {
                                id: seasonWord
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name || (root.translate("Season") + " " + modelData.seasonNumber)
                                color: PlaypexTheme.colorText
                                opacity: parent.shown ? 1 : 0.5
                                font.family: PlaypexTheme.fontBold
                                font.weight: PlaypexTheme.fontBoldWeight
                                font.pixelSize: Math.round(26 * root.u)
                            }
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.max(2, Math.round(3 * root.u))
                                radius: height / 2
                                color: parent.focused ? PlaypexTheme.colorFocus : PlaypexTheme.colorProgress
                                visible: parent.shown
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { root.zone = 1; root.showSeason(index, 0); }
                            }
                        }
                    }
                }
            }

            // the episodes: stills, where you are in each
            Item {
                y: seasonStrip.height + 26 * root.u
                width: root.width
                height: 225 * root.u * PlaypexTheme.zoomCard

                Item {
                    y: (parent.height - 225 * root.u) / 2
                    x: root.side - root.episodeIndex * (400 + 22) * root.u
                    Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                    Repeater {
                        model: root.episodes
                        WatchCard {
                            required property var modelData
                            required property int index
                            readonly property var seen: root.progressOf(modelData.seasonNumber, modelData.episodeNumber)
                            u: root.u
                            wide: true
                            x: index * (400 + 22) * root.u
                            image: index >= root.episodeIndex - 2 && index <= root.episodeIndex + 6
                                ? PlaypexClient.tmdb(modelData.stillPath, "still", 400 * root.u) : ""
                            title: modelData.episodeNumber + ". " + (modelData.name || "")
                            subtitle: modelData.runtime ? modelData.runtime + " min" : ""
                            watched: !!seen && seen.finished
                            progress: seen && !seen.finished && seen.ratio > 0 ? seen.ratio : -1
                            focused: root.activeFocus && root.zone === 2 && index === root.episodeIndex
                            dimmed: root.zone !== 2
                            opacity: index < root.episodeIndex - 1 ? 0 : index === root.episodeIndex - 1 ? 0.5 : 1
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                            onClicked: {
                                if (root.zone === 2 && index === root.episodeIndex) {
                                    root.playEpisode(modelData);
                                } else {
                                    root.zone = 2;
                                    root.episodeIndex = index;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // More: the actions that aren't the main one
    Ps.PsContextMenu {
        id: moreMenu
        u: root.u
        sounds: sounds
        onChosen: (key) => root.press(key)
    }
}
