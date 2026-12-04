// Watch (plan P4; laid out as a TV home since the Watch as a TV home plan):
// the home's Watch tab, a native client of the Playpex server. From the top:
// the server's sections as chips (For you, Movies, Shows); the spotlight, a
// few titles on a large banner that turns by itself; then the section's rows
// (Continue watching, For you, Because you watched…, trending, plugins'
// rows) as landscape tiles: the focused one grows and rings. Going down into
// the rows, the chips and the spotlight leave upward and the focused title is
// told at the top left (WatchHeader: its name, what it is, its genres, its
// story, as Playpex TV's title info), the rows below it. A title's score is
// IMDb's once the server has told it (its logo, as Playpex TV), TMDB's
// star until then.
// Behind the header, the title's backdrop (PsHome draws it); on the chips and
// the spotlight, the home's plain ground.
//
// Up / Down between the chips, the spotlight and the rows; Left / Right in
// them; Up from the chips: the top bar (`exitUp`). A opens a title's page
// (`titleRequested`).

import QtQuick
import "../theme"
import "../playpex"
import "episodes.js" as Episodes
import "featured.js" as Featured
import "scroll.js" as Scroll
import "header.js" as Header

FocusScope {
    id: root

    property real u: 1
    property real leftMargin: 120 * u
    property var sounds: null
    property var translate: function (s) { return s; }
    // seen (PsHome: its window active, the Library closed): the spotlight turns only then
    property bool awake: true

    signal exitUp()
    signal titleRequested(var title)

    // behind the header in the rows: the focused title's backdrop (PsHome draws it)
    readonly property url backdrop: headerShown && current && current.backdrop ? current.backdrop : ""
    readonly property color tint: current && current.tint ? current.tint : Qt.rgba(1, 1, 1, 0.2)
    // Back: from the rows to the spotlight, the spotlight to its first page
    readonly property bool canGoBack: area === "rows"
        ? hasSpotlight || railIndex > 0 || (rails.length > 0 && itemIndexOf(0) > 0)
        : area === "spotlight" && spotlight.page > 0

    // another profile: its rows, from the start
    Connections {
        target: PlaypexClient
        function onProfileIdChanged() { root.restart(); }
        function onWatchSectionChanged() { root.restart(); }
    }

    // shown again (the tab chosen): where the profile is now
    onVisibleChanged: {
        PlaypexClient.watchViewShown = visible;
        if (visible) PlaypexClient.watchSoon.restart();
    }

    // another profile or section: from the top
    function restart() {
        touched = false;
        itemIndexes = {};
        railIndex = 0;
        if (area !== "chips") area = hasSpotlight ? "spotlight" : "rows";
    }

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
            // "next": the server names the finished episode; the card, the one after
            const ep = tv && it.kind === "next" ? Episodes.nextEpisode(it.season, it.episode, {}) : { season: it.season, episode: it.episode };
            const at = tv ? episodeName(ep.season, ep.episode) : "";
            const subtitle = it.kind === "next" ? root.translate("Next") + ": " + at
                : (at ? at + " · " : "") + minutesLeft(it.positionS || 0, it.durationS || 0);
            return {
                key: row.id + ":" + it.mediaType + it.tmdbId, kind: "title", wide: true,
                mediaType: it.mediaType, tmdbId: it.tmdbId, title: it.title, item: it,
                image: PlaypexClient.tmdb(it.backdropPath, "backdrop", 400 * root.u),
                fallbackImage: PlaypexClient.tmdb(it.posterPath, "poster", 342 * root.u),
                backdrop: PlaypexClient.tmdb(it.backdropPath, "backdrop", 1280),
                subtitle: subtitle, meta: subtitle, vote: 0,
                progress: it.kind === "next" ? -1 : (it.ratio || 0),
                season: tv ? ep.season : undefined, episode: tv ? ep.episode : undefined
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
                image: it.image ? PlaypexClient.url(it.image) : "", fallbackImage: "", backdrop: "",
                subtitle: it.subtitle || "", meta: it.subtitle || "", vote: 0, overview: "", progress: -1
            };
        }
        const year = it.year || (it.releaseDate || "").slice(0, 4);
        // the score apart (header.js score): IMDb's replaces it once known
        const meta = [year, it.mediaType === "tv" ? root.translate("Show") : root.translate("Movie")]
            .filter(Boolean).join("  ·  ");
        return {
            key: row.id + ":" + it.mediaType + it.tmdbId, kind: "title", wide: true,
            mediaType: it.mediaType, tmdbId: it.tmdbId, title: it.title, item: it,
            image: PlaypexClient.tmdb(it.backdropPath, "backdrop", 400 * root.u),
            fallbackImage: PlaypexClient.tmdb(it.posterPath, "poster", 342 * root.u),
            backdrop: PlaypexClient.tmdb(it.backdropPath, "backdrop", 1280),
            subtitle: "", meta: meta, vote: it.voteAverage || 0, overview: it.overview || "", progress: -1
        };
    }

    readonly property var rails: {
        const out = [];
        for (const row of PlaypexClient.watchRows) {
            const items = (row.items || []).map(it => root.entry(row, it))
                .filter(e => e.kind !== "title" || (e.tmdbId > 0 && !!e.title));
            if (items.length > 0) {
                out.push({ id: row.id, title: row.title, kind: row.kind, wide: true, items: items });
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
        detailsRest.restart();
    }

    // the title being told: the focused one in the rows, else the spotlight's page
    readonly property var told: area === "rows" ? current : spotlight.current
    onToldChanged: detailsRest.restart()

    // the header's details (its story when the row has none, its genres, its
    // runtime, its IMDb id), then its IMDb rating: asked for once the focus
    // rests on a title, kept by title for the session, so a late answer is
    // only ever shown for its own title
    property var details: ({})
    property var ratings: ({})
    function detailsKey(e) { return Header.key(e); }
    function detailsOf(e) {
        return e && e.kind === "title" ? details[detailsKey(e)] || null : null;
    }
    function ratingOf(e) {
        return e && e.kind === "title" ? ratings[detailsKey(e)] || null : null;
    }
    // asked: null in the map, so not again; unanswered (the server starting,
    // away): out of it, asked again at the next rest
    function ask(map, k, request, keep) {
        const m0 = Object.assign({}, root[map]);
        m0[k] = null;
        root[map] = m0;
        request.then(a => {
            const m = Object.assign({}, root[map]);
            m[k] = keep(a);
            root[map] = m;
            lookup();
        }).catch(() => {
            const m = Object.assign({}, root[map]);
            delete m[k];
            root[map] = m;
        });
    }
    function lookup() {
        const e = root.told;
        if (!e || e.kind !== "title" || !(e.tmdbId > 0)) return;
        const k = detailsKey(e);
        const next = Header.nextLookup(root.details, root.ratings, k);
        if (next === "details") {
            ask("details", k, PlaypexClient.title(e.mediaType, e.tmdbId),
                d => ({ overview: d.overview || "", genres: d.genres || [], runtime: d.runtime || null, imdbId: d.imdbId || "" }));
        } else if (next === "rating") {
            ask("ratings", k, PlaypexClient.imdb(root.details[k].imdbId),
                r => ({ rating: r && typeof r.rating === "number" ? r.rating : null }));
        }
    }
    Timer {
        id: detailsRest
        interval: 350
        onTriggered: root.lookup()
    }

    function setItem(i) {
        const m = Object.assign({}, itemIndexes);
        m[currentRail.id] = i;
        itemIndexes = m;
    }

    function moveItem(step) {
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
        const r = railIndex + step;
        if (r < 0) {
            play(sounds && sounds.row);
            area = hasSpotlight ? "spotlight" : "chips";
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
        if (area === "rows") {
            if (hasSpotlight) {
                area = "spotlight";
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
        if (area === "spotlight" && spotlight.page > 0) {
            spotlight.setPage(0);
            return true;
        }
        return false;
    }

    function activate() {
        spotlight.restartTimer();
        if (area === "spotlight") spotlight.activate();
        else if (area === "rows") openEntry(current);
    }
    function openEntry(e) {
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

    // ── where the focus is: "chips", "spotlight" or "rows" ──
    property string area: "spotlight"
    readonly property var featured: Featured.pick(rails, 6)
    readonly property bool hasSpotlight: featured.length > 0
    // no spotlight (yet): the rows; one coming before anyone moved: the spotlight
    onHasSpotlightChanged: {
        if (!hasSpotlight && area === "spotlight") area = "rows";
        else if (hasSpotlight && area === "rows" && !touched) area = "spotlight";
    }
    Component.onCompleted: if (!hasSpotlight && area === "spotlight") area = "rows"

    function ms(d) { return PlaypexTheme.reduceMotion ? 0 : d; }

    function down() {
        spotlight.restartTimer();
        if (area === "chips") {
            if (hasSpotlight) area = "spotlight";
            else if (rails.length > 0) area = "rows";
            else { play(sounds && sounds.edge); return; }
            play(sounds && sounds.row);
        } else if (area === "spotlight") {
            if (rails.length === 0) { play(sounds && sounds.edge); return; }
            play(sounds && sounds.row);
            touched = true;
            area = "rows";
            railIndex = 0;
        } else {
            moveRail(1);
        }
    }
    function up() {
        spotlight.restartTimer();
        if (area === "chips") {
            play(sounds && sounds.row);
            root.exitUp();
        } else if (area === "spotlight") {
            play(sounds && sounds.row);
            area = "chips";
        } else {
            moveRail(-1);
        }
    }
    function sideways(step) {
        if (area === "chips") {
            if (chips.move(step)) play(sounds && sounds.move);
            else play(sounds && sounds.edge);
        } else if (area === "spotlight") {
            play(sounds && sounds.move);
            if (step > 0) spotlight.next(); else spotlight.previous();
        } else {
            moveItem(step);
        }
    }

    Keys.onLeftPressed: sideways(-1)
    Keys.onRightPressed: sideways(1)
    Keys.onUpPressed: up()
    Keys.onDownPressed: down()
    Keys.onReturnPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }
    Keys.onEnterPressed: (event) => { if (!event.isAutoRepeat) root.activate(); }

    // in the rows, the focused title is told at the top left
    readonly property bool headerShown: area === "rows" && current !== null

    function currentTile() {
        const r = railRepeater.itemAt(root.railIndex);
        return r ? r.cardAt(root.itemIndexOf(root.railIndex)) : null;
    }

    // ── the page: one column that scrolls to the focused row ──
    // a row's title, when focused: below the header
    readonly property real anchorY: 440 * u
    readonly property real rowsTop: (hasSpotlight ? 214 + 500 + 48 : 214) * u
    readonly property real rowH: (52 + 180 + 48) * u
    readonly property var rowTops: rails.map((r, i) => i * rowH)

    readonly property real scrolled: Scroll.offset({ area: root.area, row: root.railIndex }, root.rowTops, root.rowsTop, root.anchorY)

    Item {
        id: column
        objectName: "column"
        width: root.width
        height: root.height
        y: -root.scrolled
        Behavior on y { NumberAnimation { duration: root.ms(360); easing.type: Easing.OutCubic } }

        // the sections
        WatchChips {
            id: chips
            objectName: "chips"
            x: root.leftMargin
            y: 150 * root.u
            u: root.u
            chips: [
                { key: "home", label: root.translate("For you") },
                { key: "movies", label: root.translate("Movies") },
                { key: "shows", label: root.translate("Shows") }
            ]
            current: PlaypexClient.watchSection
            focused: root.activeFocus && root.area === "chips"
            // in the rows they leave, the header in their place
            opacity: root.area === "rows" ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: root.ms(250) } }
            onChosen: (key) => {
                root.forceActiveFocus();
                root.area = "chips";
                PlaypexClient.watchSection = key;
            }
        }

        // the spotlight
        WatchSpotlight {
            id: spotlight
            objectName: "spotlight"
            x: root.leftMargin
            y: 214 * root.u
            width: root.width - root.leftMargin * 2
            height: 500 * root.u
            u: root.u
            translate: root.translate
            items: root.featured
            ratings: root.ratings
            focused: root.activeFocus && root.area === "spotlight"
            running: root.visible && root.awake && !PlaypexClient.titleShown && !PlaypexTheme.reduceMotion
            opacity: root.area === "rows" ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: root.ms(250) } }
            onActivated: (entry) => {
                root.forceActiveFocus();
                root.area = "spotlight";
                root.openEntry(entry);
            }
        }

        // nothing yet: the server isn't answering, or no profile
        Text {
            x: root.leftMargin
            y: root.rowsTop
            visible: root.rails.length === 0
            text: !PlaypexClient.online ? root.translate("The Playpex server isn't answering")
                : !PlaypexClient.profile ? root.translate("Choose a profile to see what's on")
                : PlaypexClient.watchLoading ? "" : root.translate("Nothing to watch yet")
            color: PlaypexTheme.colorTextMuted
            font.family: PlaypexTheme.fontBook
            font.pixelSize: Math.round(28 * root.u)
        }

        // ── the rows ──
        Repeater {
            id: railRepeater
            model: root.rails

            Item {
                id: rail
                required property var modelData
                required property int index
                readonly property bool focusedRail: index === root.railIndex
                readonly property int currentItem: root.itemIndexOf(index)
                readonly property real cardW: 320 * root.u
                readonly property real cardH: 180 * root.u
                readonly property real gap: 24 * root.u
                function cardAt(i) { return cards.itemAt(i); }

                y: root.rowsTop + (root.rowTops[index] || 0)
                width: root.width
                height: root.rowH
                // the rows above the focused one have gone up
                opacity: root.area === "rows" && index < root.railIndex ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: root.ms(260) } }

                Text {
                    x: root.leftMargin
                    text: rail.modelData.title
                    color: PlaypexTheme.colorText
                    font.family: PlaypexTheme.fontBold
                    font.weight: PlaypexTheme.fontBoldWeight
                    font.pixelSize: Math.round(28 * root.u)
                }

                // the focused tile stays at the left margin; the one before peeks in
                Item {
                    id: strip
                    y: 52 * root.u
                    height: rail.cardH
                    x: root.leftMargin - rail.currentItem * (rail.cardW + rail.gap)
                    Behavior on x { NumberAnimation { duration: root.ms(260); easing.type: Easing.OutCubic } }

                    Repeater {
                        id: cards
                        model: rail.modelData.items
                        WatchTile {
                            required property var modelData
                            required property int index
                            // only what can be on screen draws its picture
                            readonly property bool near: index >= rail.currentItem - 2 && index <= rail.currentItem + 8
                            u: root.u
                            x: index * (rail.cardW + rail.gap)
                            image: near ? modelData.image : ""
                            fallbackImage: near ? modelData.fallbackImage || "" : ""
                            title: modelData.title
                            subtitle: modelData.subtitle || modelData.meta || ""
                            progress: modelData.progress === undefined ? -1 : modelData.progress
                            focused: root.activeFocus && root.area === "rows" && rail.focusedRail && index === rail.currentItem
                            opacity: index < rail.currentItem - 1 ? 0 : index === rail.currentItem - 1 ? 0.5 : 1
                            Behavior on opacity { NumberAnimation { duration: root.ms(200) } }
                            onClicked: {
                                root.forceActiveFocus();
                                if (root.area === "rows" && rail.focusedRail && index === rail.currentItem) {
                                    root.activate();
                                } else {
                                    root.touched = true;
                                    root.area = "rows";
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

    // ── the focused title, at the top left while in the rows ──
    WatchHeader {
        id: header
        objectName: "watchHeader"
        x: root.leftMargin
        y: 150 * root.u
        u: root.u
        translate: root.translate
        // kept while it fades out, so its words go with it
        entry: root.current
        details: root.detailsOf(root.current)
        imdb: root.ratingOf(root.current)
        opacity: root.headerShown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.ms(250) } }
    }
}
