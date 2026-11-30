// "Choose a profile": the console's profiles at start and from the Home
// overlay, in the manner of a console's user screen: round pictures in a
// row, the focused one large and ringed with its name and what's particular
// about it; Playpex's type. It stands on the console's world (ui/world): the
// black hole sits behind the focused profile, wider than it, and slides
// sideways with the focus (never up or down); choosing a profile, it swallows
// it, swells, and leans back to its place at the right edge, where the home
// has it, so the home comes in on the same picture. The profiles
// are the Playpex server's: choosing one signs it in on the console
// (PlaypexClient.signIn: the server checks the PIN), so Playpex TV and every
// part of the console open with it.
//
//   open(from)        shows it, focused on the profile on the console or the last used;
//                     from: the boot's black hole ({ x, y, r, wake }, px), taken
//                     where it is; none: it comes from its place at the right edge
//   done(profile)     a profile signed in; null: going on without one (no server)

import QtQuick
import "../theme"
import "../playpex"
import "../ps" as Ps
import "../world" as World

FocusScope {
    id: root

    property bool soundsEnabled: true
    readonly property bool shown: opacity > 0
    property bool active: false

    signal done(var profile)

    readonly property var profiles: PlaypexClient.profiles
    readonly property bool canAdd: profiles.length < PlaypexClient.maxProfiles
    readonly property int count: profiles.length + (canAdd ? 1 : 0)
    property int index: 0
    // "", "pin", "editor"
    property string panel: ""
    property var pinProfile: null
    property string choosingId: ""
    // offline for a while: say so, offer to go on without a profile
    property bool waitedLong: false

    readonly property real u: height / 1080
    readonly property string state_: !PlaypexClient.online ? (waitedLong ? "offline" : "connecting")
        : profiles.length === 0 ? "empty" : "profiles"

    visible: opacity > 0
    opacity: active ? 1 : 0
    // from the boot it is there at once: the same picture
    property bool instant: false
    Behavior on opacity { enabled: !root.instant; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    function open(from) {
        root.instant = !!from;
        root.active = true;
        root.instant = false;
        root.panel = "";
        root.choosingId = "";
        root.waitedLong = false;
        offlineTimer.restart();
        PlaypexClient.refreshProfiles().catch(() => {});
        root.focusDefault();
        root.arrive(from);
        entrance.restart();
        main.forceActiveFocus();
    }

    function focusDefault() {
        const want = PlaypexClient.profile ? PlaypexClient.profile.id : PlaypexClient.lastUsedId;
        const i = root.profiles.findIndex(p => p.id === want);
        root.index = i >= 0 ? i : 0;
    }

    onProfilesChanged: if (root.choosingId === "" && root.panel === "") focusDefault()

    Timer {
        id: offlineTimer
        interval: 6000
        onTriggered: root.waitedLong = true
    }

    function choose(i) {
        if (i === root.profiles.length) {
            sounds.play(sounds.select);
            editor.existingNames = root.profiles.map(p => p.name);
            editor.reset();
            root.panel = "editor";
            Qt.callLater(() => editor.focusIn());
            return;
        }
        const p = root.profiles[i];
        if (!p) {
            return;
        }
        sounds.play(sounds.select);
        if (p.hasPin) {
            root.pinProfile = p;
            pinPad.reset();
            root.panel = "pin";
            Qt.callLater(() => pinPad.forceActiveFocus());
        } else {
            signIn(p, null);
        }
    }

    function signIn(p, pin) {
        root.choosingId = p.id;
        PlaypexClient.signIn(p.id, pin).then(profile => {
            root.panel = "";
            sounds.play(sounds.open);
            root.leaveWith(profile, root.profiles.findIndex(q => q.id === profile.id));
        }).catch(err => {
            root.choosingId = "";
            if (root.panel === "pin") {
                pinPad.fail(err.status === 429 ? "Too many tries. Wait 30 seconds." : err.status === 403 ? "Wrong PIN. Try again." : "The Playpex server isn't answering.");
            }
        });
    }

    function goOnWithout() {
        sounds.play(sounds.select);
        root.leaveWith(null, -1);
    }

    // Back (B, Escape). Nothing behind it at start; opened from the overlay,
    // back to the home with the profile already signed in. A press that
    // repeats within 300 ms is one press
    property double lastBack: 0
    function back() {
        const now = Date.now();
        if (now - root.lastBack < 300 || root.panel !== "" || root.choosingId !== "") {
            return;
        }
        root.lastBack = now;
        if (PlaypexClient.profile) {
            sounds.play(sounds.back);
            root.leaveWith(PlaypexClient.profile, -1);
        } else {
            sounds.play(sounds.edge);
        }
    }

    function step(d) {
        if (root.state_ === "offline") {
            actionsRow.move(d);
            return;
        }
        const i = root.index + d;
        if (i < 0 || i >= root.count) {
            sounds.play(sounds.edge);
            return;
        }
        sounds.play(sounds.move);
        root.index = i;
    }

    // ── the black hole ──
    // the line of the pictures' centres (tiles at 430, the large picture 250
    // high; the boot's black hole is born on it)
    readonly property real lineY: (430 + 125) * root.u
    readonly property real bigTile: 250 * root.u
    readonly property real smallTile: 150 * root.u
    readonly property real gap: 56 * root.u
    readonly property real pickR: 0.34 * root.height
    // where profile i's picture centre is once the row has settled with i focused
    function tileCentreX(i) {
        const n = Math.max(1, root.count);
        const w = j => j === root.index ? root.bigTile : root.smallTile;
        let x = (root.width - (root.bigTile + (n - 1) * root.smallTile + (n - 1) * root.gap)) / 2;
        for (let j = 0; j < i; j++) x += w(j) + root.gap;
        return x + w(i) / 2;
    }
    // the home's black hole, at rest half off the right edge (world.frag at depth 0)
    function restHole() {
        const t = world.time, H = root.height;
        return {
            x: root.width / 2 + (root.width / H * 0.5 + 0.12) * H,
            y: H / 2 - (0.02 + 0.006 * Math.sin(t * 0.37)) * H,
            r: 0.62 * H * (1 + 0.006 * Math.sin(t * 0.57))
        };
    }

    property real holeX: width / 2
    property real holeY: lineY
    property real holeR: pickR
    property real holeWake: 1
    // it glides to each pick, easing out of where it was and into where it goes
    NumberAnimation { id: glide; target: root; property: "holeX"; duration: 550; easing.type: Easing.InOutCubic }
    function follow() {
        if (root.leaving || arriving.running) return;
        const x = root.tileCentreX(root.index);
        if (PlaypexTheme.reduceMotion || !root.visible) { glide.stop(); root.holeX = x; return; }
        glide.stop();
        glide.to = x;
        glide.start();
    }
    onIndexChanged: follow()
    onCountChanged: follow()
    onWidthChanged: if (!root.leaving) { glide.stop(); root.holeX = root.tileCentreX(root.index); }

    // in: from the boot, where it left it, opening out to frame the row; from
    // the home, back from its place at the right edge
    ParallelAnimation {
        id: arriving
        property real fromX
        property real fromY
        property real fromR
        NumberAnimation { target: root; property: "holeX"; from: arriving.fromX; to: root.tileCentreX(root.index); duration: 700; easing.type: Easing.InOutCubic }
        NumberAnimation { target: root; property: "holeY"; from: arriving.fromY; to: root.lineY; duration: 700; easing.type: Easing.InOutCubic }
        NumberAnimation { target: root; property: "holeR"; from: arriving.fromR; to: root.pickR; duration: 600; easing.type: Easing.OutCubic }
    }
    NumberAnimation { id: settle; target: root; property: "holeWake"; to: 1; easing.type: Easing.Linear }
    function arrive(from) {
        goAway.stop();
        root.leaving = false;
        root.leaveT = 0;
        root.chosenIndex = -1;
        glide.stop();
        settle.stop();
        const rest = from || root.restHole();
        root.holeX = rest.x; root.holeY = from ? root.lineY : rest.y; root.holeR = rest.r;
        root.holeWake = from ? from.wake : 1;
        if (from && from.wake < 1) {
            settle.from = from.wake;
            settle.duration = 900 * (1 - from.wake);
            settle.start();
        }
        if (PlaypexTheme.reduceMotion) {
            root.holeX = root.tileCentreX(root.index); root.holeY = root.lineY; root.holeR = root.pickR;
            return;
        }
        arriving.fromX = rest.x; arriving.fromY = root.holeY; arriving.fromR = rest.r;
        arriving.restart();
    }

    // out: the chosen profile falls into the black hole (it turns, shrinks,
    // goes), the rest fades; the black hole swells and gulps, then leans back
    // to its place at the right edge, and the home comes in on it
    property bool leaving: false
    property real leaveT: 0
    property int chosenIndex: -1
    property var leavingProfile: null
    function clamp01(x) { return Math.max(0, Math.min(1, x)); }
    function seg(a, d) { return root.clamp01((root.leaveT - a) / d); }
    function inQuart(x) { return x * x * x * x; }
    function outCubic(x) { return 1 - Math.pow(1 - x, 3); }
    function inOutCubic(x) { return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2; }
    readonly property real chosenScale: leaving ? 1 - inQuart(seg(0.05, 0.45)) : 1
    readonly property real leaveFade: leaving ? outCubic(seg(0, 0.35)) : 0
    readonly property real travel: leaving ? inOutCubic(seg(0.62, 1.0)) : 0
    property var leaveFrom: ({ x: 0, y: 0, r: 0 })
    readonly property var leaveHole: {
        if (!root.leaving) return null;
        const rest = root.restHole(), f = root.leaveFrom;
        const r0 = f.r * (1 + 0.12 * root.outCubic(root.seg(0.2, 0.35)));
        return {
            x: f.x + (rest.x - f.x) * root.travel,
            y: f.y + (rest.y - f.y) * root.travel,
            r: r0 * Math.pow(rest.r / r0, root.travel),
            wake: root.leaveT >= 0.5 ? root.seg(0.5, 0.7) : 1
        };
    }
    function leaveWith(profile, tileIndex) {
        glide.stop(); arriving.stop(); settle.stop();
        root.leavingProfile = profile;
        root.chosenIndex = tileIndex;
        root.leaveFrom = { x: root.holeX, y: root.holeY, r: root.holeR };
        root.leaveT = 0;
        root.leaving = true;
        if (PlaypexTheme.reduceMotion) { root.leaveT = 1.62; root.finishLeave(); return; }
        leave.restart();
    }
    NumberAnimation { id: leave; target: root; property: "leaveT"; from: 0; to: 1.62; duration: 1620; onFinished: root.finishLeave() }
    // the home comes in over the same picture, then this goes
    function finishLeave() {
        const h = root.leaveHole;
        root.holeX = h.x; root.holeY = h.y; root.holeR = h.r;
        root.done(root.leavingProfile);
        goAway.restart();
    }
    Timer {
        id: goAway
        interval: PlaypexTheme.reduceMotion ? 0 : 400
        // (what left stays gone while this fades: open() resets it)
        onTriggered: root.active = false
    }

    // the keys of the screen itself; a panel (PIN pad, editor) takes the
    // focus while open and gives it back here
    FocusScope {
        id: main
        anchors.fill: parent
        focus: true
        Keys.onLeftPressed: step(-1)
        Keys.onRightPressed: step(1)
        Keys.onUpPressed: sounds.play(sounds.edge)
        Keys.onDownPressed: sounds.play(sounds.edge)
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Select) {
                if (!event.isAutoRepeat && root.choosingId === "") {
                    if (root.state_ === "offline") {
                        actionsRow.activate();
                    } else if (root.state_ === "profiles" || root.state_ === "empty") {
                        root.choose(root.index);
                    }
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
                root.back();
                event.accepted = true;
            }
        }
    }

    // ── the ground: the console's world, its black hole placed here ──
    readonly property var focusedProfile: root.index < root.profiles.length ? root.profiles[root.index] : null
    World.World {
        id: world
        objectName: "pickerWorld"
        anchors.fill: parent
        running: root.visible
        placed: true
        holeCentre: root.leaveHole ? Qt.point(root.leaveHole.x, root.leaveHole.y) : Qt.point(root.holeX, root.holeY)
        holeRadius: root.leaveHole ? root.leaveHole.r : root.holeR
        wake: root.leaveHole ? root.leaveHole.wake : root.holeWake
    }

    // ── top: the mark, the clock ──
    Image {
        id: mark
        opacity: 1 - root.leaveFade
        x: 120 * root.u
        y: 64 * root.u
        height: 40 * root.u
        width: height * 1.15
        source: ConsoleTheme.mark
        sourceSize.height: Math.ceil(height * 2)
        fillMode: Image.PreserveAspectFit
    }
    Text {
        id: clock
        opacity: 1 - root.leaveFade
        anchors.right: parent.right
        anchors.rightMargin: 120 * root.u
        anchors.verticalCenter: mark.verticalCenter
        color: Qt.rgba(1, 1, 1, 0.85)
        font.family: ConsoleTheme.displayFont
        font.weight: Font.DemiBold
        font.variableAxes: ({ "wght": 600 })
        font.pixelSize: Math.round(32 * root.u)
        function tick() { text = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat)); }
        Component.onCompleted: tick()
        Timer { interval: 10000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: clock.tick() }
    }

    function tileAt(i) {
        return i < root.profiles.length ? tileRepeater.itemAt(i) : addTile;
    }

    // ── the words and the profiles ──
    Item {
        id: content
        anchors.fill: parent
        opacity: root.panel ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: PlaypexTheme.dur } }
        transform: Translate { id: rise }

        Column {
            id: heading
            opacity: 1 - root.leaveFade
            anchors.horizontalCenter: parent.horizontalCenter
            y: 210 * root.u
            spacing: 18 * root.u

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.state_ === "offline" ? "Playpex isn't answering"
                    : root.state_ === "connecting" ? "Starting Playpex…" : "Choose a profile"
                color: PlaypexTheme.white
                font.family: ConsoleTheme.displayFont
                font.weight: Font.ExtraBold
                font.variableAxes: ({ "wght": 800 })
                font.pixelSize: Math.round(64 * root.u)
                font.letterSpacing: -0.03 * Math.round(64 * root.u)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, 760 * root.u)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                visible: text !== ""
                text: root.state_ === "offline" ? "Profiles live on the Playpex server on this console. Try again, or go on without a profile: games and apps still work."
                    : root.state_ === "empty" ? "Make a profile for everyone who uses this console. Each keeps its own games, shows and progress."
                    : ""
                color: PlaypexTheme.colorTextMuted
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(26 * root.u)
                lineHeight: 1.2
            }
        }

        // the row: the focused profile large, the others small, centred as a group
        Row {
            id: tiles
            anchors.horizontalCenter: parent.horizontalCenter
            y: 430 * root.u
            spacing: 56 * root.u
            visible: root.state_ === "profiles" || root.state_ === "empty"

            Repeater {
                id: tileRepeater
                model: root.profiles
                Tile {
                    required property var modelData
                    required property int index
                    tileIndex: index
                    name: modelData.name
                    avatar: modelData.avatar
                    kid: modelData.isKid
                    locked: modelData.hasPin
                    signedIn: !!PlaypexClient.profile && PlaypexClient.profile.id === modelData.id
                    choosing: root.choosingId === modelData.id
                }
            }
            Tile {
                id: addTile
                visible: root.canAdd
                tileIndex: root.profiles.length
                name: "Add a profile"
                adding: true
            }
        }

        Row {
            id: actionsRow
            anchors.horizontalCenter: parent.horizontalCenter
            y: 520 * root.u
            spacing: PlaypexTheme.dp(18)
            visible: root.state_ === "offline"
            property int index: 0
            function move(d) {
                const i = index + d;
                if (i < 0 || i > 1) { sounds.play(sounds.edge); return; }
                sounds.play(sounds.move);
                index = i;
            }
            function activate() {
                if (index === 0) {
                    sounds.play(sounds.select);
                    root.waitedLong = false;
                    offlineTimer.restart();
                    PlaypexClient.connect();
                } else {
                    root.goOnWithout();
                }
            }
            PxButton { label: "Try again"; large: true; variant: "filled"; focused: main.activeFocus && actionsRow.index === 0; onClicked: { actionsRow.index = 0; actionsRow.activate(); } }
            PxButton { label: "Go on without a profile"; large: true; focused: main.activeFocus && actionsRow.index === 1; onClicked: { actionsRow.index = 1; actionsRow.activate(); } }
        }
    }

    // a profile: its picture in a circle (large and ringed when focused), its
    // name under it; focused, the name large and what's particular about it
    component Tile: Item {
        id: tile
        property int tileIndex: 0
        property string name: ""
        property string avatar: ""
        property bool kid: false
        property bool locked: false
        property bool adding: false
        property bool signedIn: false
        property bool choosing: false
        // the one being chosen stays large while it signs in (the PIN pad had the focus)
        readonly property bool focused: choosing || (main.activeFocus && root.index === tileIndex)

        readonly property real big: 250 * root.u
        readonly property real small: 150 * root.u
        readonly property real size: focused ? big : small
        readonly property string status: adding ? "Its own games, shows and progress"
            : locked ? "Locked with a PIN"
            : kid ? "Kids profile"
            : signedIn ? "On this console now" : ""

        width: size
        height: big + 150 * root.u
        Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        readonly property bool chosen: root.leaving && root.chosenIndex === tileIndex
        opacity: root.leaving && !chosen ? 0.25 * (1 - root.leaveFade)
            : root.choosingId !== "" && !choosing ? 0.25 : 1
        Behavior on opacity { enabled: !root.leaving; NumberAnimation { duration: 260 } }

        Item {
            id: picture
            anchors.horizontalCenter: parent.horizontalCenter
            y: (tile.big - height) / 2
            width: tile.size
            height: width
            // chosen: it falls into the black hole, turning as it goes
            scale: tile.chosen ? 1.1 * root.chosenScale : tile.choosing ? 1.1 : 1
            rotation: tile.chosen ? -120 * (1 - root.chosenScale) : 0
            opacity: tile.chosen ? 1 - Math.pow(1 - root.chosenScale, 2) : 1
            Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
            Behavior on scale { enabled: !root.leaving; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

            // the ring: white, a little away from the picture
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 22 * root.u
                height: width
                radius: width / 2
                color: "transparent"
                border.width: Math.max(2, Math.round(4 * root.u))
                border.color: PlaypexTheme.white
                opacity: tile.focused ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            ProfileAvatar {
                anchors.fill: parent
                visible: !tile.adding
                avatar: tile.avatar || "avatar-01"
                opacity: tile.focused ? 1 : 0.7
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            Rectangle {
                anchors.fill: parent
                visible: tile.adding
                radius: width / 2
                color: tile.focused ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                border.width: Math.max(1, Math.round(2 * root.u))
                border.color: Qt.rgba(1, 1, 1, tile.focused ? 0 : 0.3)
                Image {
                    anchors.centerIn: parent
                    width: parent.width * 0.32
                    height: width
                    source: Qt.resolvedUrl("../../icons/plus.svg")
                    sourceSize.width: 160
                    opacity: tile.focused ? 1 : 0.6
                }
            }
            // the one on the console now: an amber dot, when not focused
            Rectangle {
                visible: tile.signedIn && !tile.focused
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.bottom
                anchors.topMargin: 14 * root.u
                width: 10 * root.u
                height: width
                radius: width / 2
                color: ConsoleTheme.accent
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: tile.chosen ? 1 - root.outCubic(root.seg(0, 0.2)) : 1
            y: tile.big + 36 * root.u
            spacing: 10 * root.u

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12 * root.u
                Text {
                    id: nameText
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, (tile.focused ? 520 : 170) * root.u)
                    elide: Text.ElideRight
                    text: tile.name
                    color: tile.focused ? PlaypexTheme.white : PlaypexTheme.colorTextMuted
                    font.family: tile.focused ? PlaypexTheme.fontBold : PlaypexTheme.fontBook
                    font.weight: tile.focused ? PlaypexTheme.fontBoldWeight : PlaypexTheme.fontBookWeight
                    font.pixelSize: Math.round((tile.focused ? 40 : 24) * root.u)
                }
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: tile.locked
                    width: (tile.focused ? 26 : 18) * root.u
                    height: width
                    source: Qt.resolvedUrl("../../icons/lock.svg")
                    sourceSize.width: 64
                    opacity: tile.focused ? 0.9 : 0.5
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: tile.focused && text !== ""
                text: tile.status
                color: tile.signedIn && !tile.locked && !tile.kid ? ConsoleTheme.accent : PlaypexTheme.colorTextSecondary
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(24 * root.u)
            }
        }

        MouseArea {
            anchors.fill: parent
            // the pointer picks as the arrows do
            hoverEnabled: true
            onEntered: {
                if (root.leaving || root.choosingId !== "" || root.panel !== "" || root.index === tile.tileIndex) return;
                sounds.play(sounds.move);
                root.index = tile.tileIndex;
            }
            onClicked: {
                main.forceActiveFocus();
                if (root.index === tile.tileIndex) root.choose(tile.tileIndex);
                else { sounds.play(sounds.move); root.index = tile.tileIndex; }
            }
        }
    }

    // ── panels ──
    PinPad {
        id: pinPad
        anchors.fill: parent
        visible: root.panel === "pin"
        avatar: root.pinProfile ? root.pinProfile.avatar : ""
        title: "Profile Lock is on."
        subtitle: root.pinProfile ? "Enter your PIN to open " + root.pinProfile.name + "." : ""
        sounds: sounds
        onCompleted: (pin) => root.signIn(root.pinProfile, pin)
        onCancelled: { root.panel = ""; main.forceActiveFocus(); }
    }

    ProfileEditor {
        id: editor
        anchors.fill: parent
        visible: root.panel === "editor"
        sounds: sounds
        onCreated: (profile) => {
            root.panel = "";
            main.forceActiveFocus();
            const i = root.profiles.findIndex(p => p.id === profile.id);
            if (i >= 0) root.index = i;
        }
        onCancelled: { root.panel = ""; main.forceActiveFocus(); }
    }

    // ── motion ──
    // in: the content rises a little as it fades in
    ParallelAnimation {
        id: entrance
        NumberAnimation { target: rise; property: "y"; from: 30 * root.u; to: 0; duration: 600; easing.type: Easing.OutCubic }
        NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: 500; easing.type: Easing.OutCubic }
    }
}
