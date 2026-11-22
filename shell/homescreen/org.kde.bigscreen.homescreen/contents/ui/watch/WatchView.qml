// Watch (plan P4): the home's Watch tab, a native client of the Playpex
// server. The profile's rows of the server's Home (as Playpex TV's: Continue
// watching, For you, Because you watched…, My list, trending, plugins' rows).
// Above them, the focused title: its name, what it is, its story; behind it,
// its backdrop (PsHome draws it, from `backdrop`, with Playpex's slow drift).
// Top right, a shortcut to Media Manager (an app of Apps, `mediaManager`).
//
// Left / Right move in a row, Up / Down between rows; Up from the first: the
// Media Manager button, then the top bar (`exitUp`). A opens a title's page
// (`titleRequested`), or starts Media Manager (`appRequested`).

import QtQuick
import "../theme"
import "../playpex"

FocusScope {
    id: root

    property real u: 1
    property real leftMargin: 120 * u
    property var sounds: null
    // Media Manager's app entry (PsHome's), for its shortcut; null: none
    property var mediaManager: null
    property var translate: function (s) { return s; }

    signal exitUp()
    signal titleRequested(var title)
    signal appRequested(var app, rect rect)

    // the focus on the Media Manager button (above the rows)
    property bool onShortcut: false
    onActiveFocusChanged: if (!activeFocus) onShortcut = false
    function openMediaManager() {
        if (!mediaManager) return;
        play(sounds && sounds.select);
        root.appRequested(mediaManager, shortcut.mapToItem(root, 0, 0, shortcut.width, shortcut.height));
    }

    // what PsHome draws behind: the focused title's, once the focus rests
    // (moving along a row doesn't start a download per card)
    property url backdrop: ""
    readonly property url wantedBackdrop: current && current.backdrop ? current.backdrop : ""
    onWantedBackdropChanged: backdropRest.restart()
    Timer {
        id: backdropRest
        interval: 220
        onTriggered: root.backdrop = root.wantedBackdrop
    }
    readonly property color tint: current && current.tint ? current.tint : Qt.rgba(1, 1, 1, 0.2)
    // Back: to the first row's first card first
    readonly property bool canGoBack: onShortcut || railIndex > 0 || (rails.length > 0 && itemIndexOf(0) > 0)

    // another profile: its rows, from the start
    Connections {
        target: PlaypexClient
        function onProfileChanged() {
            root.touched = false;
            root.itemIndexes = {};
            root.railIndex = 0;
        }
    }

    // shown again (the tab chosen): where the profile is now
    onVisibleChanged: if (visible) PlaypexClient.watchSoon.restart()

    function play(s) {
        if (root.sounds && s) root.sounds.play(s);
    }

    // ── the rails ──

    function minutesLeft(positionS, durationS) {
        const m = Math.max(1, Math.round((durationS - positionS) / 60));
        return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60 ? (m % 60) + " min " : "") + "left" : m + " min left";
    }
    function episodeName(s, e) {
        return "S" + s + " E" + e;
    }

    // a server item as a card
    function entry(row, it) {
        if (row.kind === "progress") {
            const tv = it.mediaType === "tv";
            const at = tv ? episodeName(it.season, it.episode) : "";
            const subtitle = it.kind === "next" ? root.translate("Next") + ": " + at
                : (at ? at + " · " : "") + minutesLeft(it.positionS || 0, it.durationS || 0);
            return {
                key: row.id + ":" + it.mediaType + it.tmdbId, kind: "title", wide: true,
                mediaType: it.mediaType, tmdbId: it.tmdbId, title: it.title, item: it,
                image: PlaypexClient.tmdb(it.backdropPath || it.posterPath, "backdrop", 440 * root.u),
                backdrop: PlaypexClient.tmdb(it.backdropPath, "backdrop", 1920),
                subtitle: subtitle, meta: subtitle,
                progress: it.kind === "next" ? -1 : (it.ratio || 0),
                season: tv ? it.season : undefined, episode: tv ? it.episode : undefined
            };
        }
        if (row.kind === "cards") {
            // a plugin's card: one that is a TMDB title opens as one
            const intent = it.intent || {};
            const id = Number(intent.params && intent.params.id);
            const titled = (intent.screen === "core.movie" || intent.screen === "core.show") && id > 0;
            return {
                key: row.id + ":" + it.key, kind: titled ? "title" : "card", wide: row.variant === "landscape",
                mediaType: intent.screen === "core.movie" ? "movie" : "tv", tmdbId: id, title: it.title || "",
                image: it.image ? PlaypexClient.url(it.image) : "", backdrop: "",
                subtitle: it.subtitle || "", meta: it.subtitle || "", overview: "", progress: -1
            };
        }
        const year = it.year || (it.releaseDate || "").slice(0, 4);
        const meta = [year, it.mediaType === "tv" ? root.translate("Show") : root.translate("Movie")]
            .concat(it.voteAverage ? ["★ " + it.voteAverage.toFixed(1)] : []).filter(Boolean).join("  ·  ");
        return {
            key: row.id + ":" + it.mediaType + it.tmdbId, kind: "title", wide: false,
            mediaType: it.mediaType, tmdbId: it.tmdbId, title: it.title, item: it,
            image: PlaypexClient.tmdb(it.posterPath, "poster", 200 * root.u),
            backdrop: PlaypexClient.tmdb(it.backdropPath, "backdrop", 1920),
            subtitle: "", meta: meta, overview: it.overview || "", progress: -1
        };
    }

    readonly property var rails: {
        const out = [];
        for (const row of PlaypexClient.watchRows) {
            const items = (row.items || []).map(it => root.entry(row, it))
                .filter(e => e.kind !== "title" || (e.tmdbId > 0 && !!e.title));
            if (items.length > 0) {
                out.push({ id: row.id, title: row.title, wide: row.kind === "progress" || row.variant === "landscape", items: items });
            }
        }
        return out;
    }

    // ── the focus: a rail and a card in it, kept by key when the rows change ──
    property int railIndex: 0
    property var itemIndexes: ({})       // rail id → card index
    property string focusRail: ""
    property string focusKey: ""
    // moved since the rows came: until then the first row keeps the focus
    // (as the rows come in)
    property bool touched: false

    function itemIndexOf(r) {
        const rail = rails[r];
        return rail ? Math.min(itemIndexes[rail.id] || 0, rail.items.length - 1) : 0;
    }
    readonly property var currentRail: rails[Math.min(railIndex, rails.length - 1)] || null
    readonly property var current: currentRail ? currentRail.items[itemIndexOf(Math.min(railIndex, rails.length - 1))] || null : null

    onRailsChanged: {
        // the same rail and card as before, wherever they are now
        let r = touched ? rails.findIndex(x => x.id === focusRail) : 0;
        if (r < 0) r = Math.min(railIndex, Math.max(0, rails.length - 1));
        const rail = rails[r];
        if (rail) {
            const k = rail.items.findIndex(e => e.key === focusKey);
            if (k >= 0) {
                const m = Object.assign({}, itemIndexes);
                m[rail.id] = k;
                itemIndexes = m;
            }
        }
        railIndex = r;
    }
    onCurrentChanged: {
        if (current) {
            focusRail = currentRail.id;
            focusKey = current.key;
        }
        storyRest.restart();
    }

    // Continue watching's items come without their story: asked for once the
    // focus rests on one (kept for the session)
    property var stories: ({})
    function storyOf(e) {
        return !e ? "" : e.overview || stories[e.mediaType + ":" + e.tmdbId] || "";
    }
    Timer {
        id: storyRest
        interval: 350
        onTriggered: {
            const e = root.current;
            if (!e || e.kind !== "title" || e.overview || !(e.tmdbId > 0)) return;
            const k = e.mediaType + ":" + e.tmdbId;
            if (root.stories[k] !== undefined) return;
            PlaypexClient.title(e.mediaType, e.tmdbId).then(d => {
                const m = Object.assign({}, root.stories);
                m[k] = d.overview || "";
                root.stories = m;
            }).catch(() => {});
        }
    }

    function setItem(i) {
        const m = Object.assign({}, itemIndexes);
        m[currentRail.id] = i;
        itemIndexes = m;
    }

    function moveItem(step) {
        if (onShortcut) {
            play(sounds && sounds.edge);
            return;
        }
        if (!currentRail) return;
        const i = itemIndexOf(railIndex) + step;
        if (i < 0 || i >= currentRail.items.length) {
            play(sounds && sounds.edge);
            return;
        }
        play(sounds && sounds.move);
        touched = true;
        setItem(i);
    }
    function moveRail(step) {
        if (onShortcut) {
            play(sounds && sounds.row);
            if (step < 0) {
                onShortcut = false;
                root.exitUp();
            } else if (rails.length > 0) {
                onShortcut = false;
            }
            return;
        }
        const r = railIndex + step;
        if (r < 0) {
            play(sounds && sounds.row);
            if (mediaManager) onShortcut = true;
            else root.exitUp();
            return;
        }
        if (r >= rails.length) {
            play(sounds && sounds.edge);
            return;
        }
        play(sounds && sounds.row);
        touched = true;
        railIndex = r;
    }

    function back() {
        if (onShortcut) {
            onShortcut = false;
            return true;
        }
        if (railIndex > 0) {
            railIndex = 0;
            return true;
        }
        if (rails.length > 0 && itemIndexOf(0) > 0) {
            const m = Object.assign({}, itemIndexes);
            m[rails[0].id] = 0;
            itemIndexes = m;
            return true;
        }
        return false;
    }

    function activate() {
        if (onShortcut) {
            openMediaManager();
            return;
        }
        const e = current;
        if (!e) return;
        if (e.kind === "title") {
            play(sounds && sounds.select);
            root.titleRequested({
                mediaType: e.mediaType, tmdbId: e.tmdbId, title: e.title,
                posterPath: e.item ? e.item.posterPath : null, backdropPath: e.item ? e.item.backdropPath : null,
                overview: e.overview || "", year: e.item ? (e.item.year || (e.item.releaseDate || "").slice(0, 4)) : "",
                season: e.season, episode: e.episode, resume: e.item && e.item.kind ? e.item : null
            });
        } else {
            play(sounds && sounds.edge);
        }
    }

    Keys.onLeftPressed: moveItem(-1)
    Keys.onRightPressed: moveItem(1)
    Keys.onUpPressed: moveRail(-1)
    Keys.onDownPressed: moveRail(1)
    Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }
    Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }

    // ── the focused title, above the rows ──
    Item {
        id: hero
        x: root.leftMargin
        y: 168 * root.u
        width: Math.min(root.width - root.leftMargin * 2, 1100 * root.u)
        height: 330 * root.u

        property string shownKey: root.current ? root.current.key : ""
        onShownKeyChanged: heroAnim.restart()
        ParallelAnimation {
            id: heroAnim
            NumberAnimation { target: heroContent; property: "opacity"; from: 0; to: 1; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation { target: heroContent; property: "y"; from: 14 * root.u; to: 0; duration: 380; easing.type: Easing.OutCubic }
        }

        Column {
            id: heroContent
            width: parent.width
            spacing: 14 * root.u

            Image {
                id: heroLogo
                source: root.current && root.current.logo ? root.current.logo : ""
                visible: status === Image.Ready
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
                width: Math.min(520 * root.u, parent.width)
                height: Math.round(130 * root.u)
            }
            Text {
                visible: !heroLogo.visible
                width: parent.width
                text: root.current ? root.current.title : ""
                color: PlaypexTheme.white
                elide: Text.ElideRight
                font.family: ConsoleTheme.displayFont
                font.weight: Font.ExtraBold
                font.variableAxes: ({ "wght": 800 })
                font.pixelSize: Math.round(76 * root.u)
                font.letterSpacing: -0.035 * Math.round(76 * root.u)
            }
            Text {
                visible: text.length > 0
                text: root.current ? root.current.meta || "" : ""
                color: root.current && root.current.progress >= 0 ? PlaypexTheme.amber : PlaypexTheme.colorTextMuted
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(24 * root.u)
                font.features: { "tnum": 1 }
            }
            Text {
                width: Math.min(parent.width, 860 * root.u)
                visible: text.length > 0
                text: root.storyOf(root.current)
                color: PlaypexTheme.colorTextSecondary
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
                lineHeight: 1.15
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(24 * root.u)
            }
        }
    }

    // ── the Media Manager shortcut, top right: a pill with its clapperboard ──
    Rectangle {
        id: shortcut
        readonly property bool focused: root.activeFocus && root.onShortcut
        visible: !!root.mediaManager
        anchors.right: parent.right
        anchors.rightMargin: root.leftMargin
        y: 176 * root.u
        width: shortcutRow.width + 52 * root.u
        height: 64 * root.u
        radius: height / 2
        color: focused ? PlaypexTheme.white : Qt.rgba(1, 1, 1, 0.12)
        border.width: focused ? 0 : Math.max(1, Math.round(root.u))
        border.color: Qt.rgba(1, 1, 1, 0.18)
        scale: focused ? 1.04 : 1
        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // the focus ring, as the tabs' pill
        Rectangle {
            anchors.fill: parent
            anchors.margins: -8 * root.u
            radius: height / 2
            color: "transparent"
            border.width: Math.max(2, Math.round(4 * root.u))
            border.color: PlaypexTheme.white
            opacity: shortcut.focused ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }

        Row {
            id: shortcutRow
            anchors.centerIn: parent
            spacing: 14 * root.u
            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 34 * root.u
                height: Math.round(width * 58 / 64)
                sourceSize.width: 96
                source: ConsoleTheme.mediaManagerMark
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.translate("Media Manager")
                color: shortcut.focused ? PlaypexTheme.ink : PlaypexTheme.white
                font.family: ConsoleTheme.displayFont
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600 })
                font.pixelSize: Math.round(26 * root.u)
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.forceActiveFocus();
                root.onShortcut = true;
                root.openMediaManager();
            }
        }
    }

    // nothing yet: the server isn't answering, or no profile
    Text {
        x: root.leftMargin
        y: 560 * root.u
        visible: root.rails.length === 0
        text: !PlaypexClient.online ? root.translate("The Playpex server isn't answering")
            : !PlaypexClient.profile ? root.translate("Choose a profile to see what's on")
            : PlaypexClient.watchLoading ? "" : root.translate("Nothing to watch yet")
        color: PlaypexTheme.colorTextMuted
        font.family: PlaypexTheme.fontBook
        font.pixelSize: Math.round(28 * root.u)
    }

    // ── the rows: the focused one at the top of their area, the next below it ──
    Item {
        id: railView
        y: 540 * root.u
        width: root.width
        height: root.height - y

        readonly property real titleH: 52 * root.u
        readonly property real gap: 64 * root.u
        function railHeight(rail) {
            return titleH + (rail.wide ? 225 : 270) * root.u + gap;
        }
        readonly property var offsets: {
            const o = [];
            let y = 0;
            for (const rail of root.rails) {
                o.push(y);
                y += railHeight(rail);
            }
            return o;
        }
        function currentCard() {
            const r = railRepeater.itemAt(root.railIndex);
            return r ? r.cardAt(root.itemIndexOf(root.railIndex)) : null;
        }

        Item {
            id: railStack
            width: parent.width
            y: -(railView.offsets[root.railIndex] || 0)
            Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

            Repeater {
                id: railRepeater
                model: root.rails

                Item {
                    id: rail
                    required property var modelData
                    required property int index
                    readonly property bool focusedRail: index === root.railIndex
                    readonly property int currentItem: root.itemIndexOf(index)
                    readonly property real cardW: (modelData.wide ? 400 : 180) * root.u
                    readonly property real cardH: (modelData.wide ? 225 : 270) * root.u
                    readonly property real gap: (modelData.wide ? 22 : 18) * root.u
                    function cardAt(i) { return cards.itemAt(i); }

                    y: railView.offsets[index] || 0
                    width: railView.width
                    height: railView.railHeight(modelData)
                    // the rows above the focused one go under the title
                    opacity: index < root.railIndex ? 0 : index === root.railIndex ? 1 : 0.6
                    Behavior on opacity { NumberAnimation { duration: 260 } }

                    Text {
                        x: root.leftMargin
                        text: rail.modelData.title
                        color: PlaypexTheme.colorText
                        opacity: rail.focusedRail ? 1 : 0.7
                        font.family: PlaypexTheme.fontBold
                        font.weight: PlaypexTheme.fontBoldWeight
                        font.pixelSize: Math.round(28 * root.u)
                    }

                    // the focused card stays at the left margin; the one before peeks in
                    Item {
                        id: strip
                        y: railView.titleH
                        height: rail.cardH
                        x: root.leftMargin - rail.currentItem * (rail.cardW + rail.gap)
                        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                        Repeater {
                            id: cards
                            model: rail.modelData.items
                            WatchCard {
                                required property var modelData
                                required property int index
                                // only what can be on screen draws its picture
                                readonly property bool near: index >= rail.currentItem - 2 && index <= rail.currentItem + 12
                                u: root.u
                                x: index * (rail.cardW + rail.gap)
                                wide: rail.modelData.wide
                                width: rail.cardW
                                height: rail.cardH
                                image: near ? modelData.image : ""
                                iconSource: modelData.iconSource || ""
                                title: modelData.title
                                subtitle: modelData.subtitle || ""
                                progress: modelData.progress === undefined ? -1 : modelData.progress
                                focused: root.activeFocus && !root.onShortcut && rail.focusedRail && index === rail.currentItem
                                dimmed: !rail.focusedRail
                                opacity: index < rail.currentItem - 1 ? 0 : index === rail.currentItem - 1 ? 0.5 : 1
                                Behavior on opacity { NumberAnimation { duration: 200 } }
                                onClicked: {
                                    root.forceActiveFocus();
                                    if (rail.focusedRail && index === rail.currentItem) {
                                        root.activate();
                                    } else {
                                        root.railIndex = rail.index;
                                        root.setItem(index);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
