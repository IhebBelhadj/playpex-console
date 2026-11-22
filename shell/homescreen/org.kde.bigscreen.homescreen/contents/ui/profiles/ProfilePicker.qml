// "Choose a profile": the console's profiles at start and from the Home
// overlay, in the manner of a console's user screen: round pictures in a
// row, the focused one large and ringed with its name and what's particular
// about it, lit from below in its own colour; Playpex's ink and type. The profiles
// are the Playpex server's: choosing one signs it in on the console
// (PlaypexClient.signIn: the server checks the PIN), so Playpex TV and every
// part of the console open with it.
//
//   open()            shows it, focused on the profile on the console or the last used
//   done(profile)     a profile signed in; null: going on without one (no server)

import QtQuick
import QtQuick.Shapes
import "../theme"
import "../playpex"
import "../ps" as Ps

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
    Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

    Ps.PsSounds { id: sounds; enabled: root.soundsEnabled }

    function open() {
        root.active = true;
        root.panel = "";
        root.choosingId = "";
        root.waitedLong = false;
        offlineTimer.restart();
        PlaypexClient.refreshProfiles().catch(() => {});
        root.focusDefault();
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
            leave.profile = profile;
            leave.restart();
        }).catch(err => {
            root.choosingId = "";
            if (root.panel === "pin") {
                pinPad.fail(err.status === 429 ? "Too many tries. Wait 30 seconds." : err.status === 403 ? "Wrong PIN. Try again." : "The Playpex server isn't answering.");
            }
        });
    }

    function goOnWithout() {
        sounds.play(sounds.select);
        leave.profile = null;
        leave.restart();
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
            leave.profile = PlaypexClient.profile;
            leave.restart();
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

    // ── the ground: Playpex's ink, lit from below by the focused profile ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
    }

    // the focused profile's colour, a wide soft light rising behind the row
    // and following the focus (the one bold thing here; it breathes slowly)
    readonly property var focusedProfile: root.index < root.profiles.length ? root.profiles[root.index] : null
    Item {
        id: aura
        anchors.fill: parent
        property color tint: root.state_ === "offline" ? PlaypexTheme.grey4
            : root.focusedProfile ? ConsoleTheme.avatarColor(root.focusedProfile.avatar) : PlaypexTheme.amber
        Behavior on tint { ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }
        property real centerX: {
            const t = tileRepeater.count >= 0 ? root.tileAt(root.index) : null;
            return t ? tiles.x + t.x + t.width / 2 : root.width / 2;
        }
        Behavior on centerX { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        property real breath: 1
        SequentialAnimation on breath {
            running: root.visible && !PlaypexTheme.reduceMotion
            loops: Animation.Infinite
            NumberAnimation { to: 1.08; duration: 5200; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 5200; easing.type: Easing.InOutSine }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: aura.centerX
                    centerY: root.height * 0.78
                    centerRadius: root.width * 0.42 * aura.breath
                    focalX: centerX
                    focalY: centerY
                    GradientStop { position: 0; color: Qt.rgba(aura.tint.r, aura.tint.g, aura.tint.b, 0.42) }
                    GradientStop { position: 0.45; color: Qt.rgba(aura.tint.r, aura.tint.g, aura.tint.b, 0.12) }
                    GradientStop { position: 1; color: "transparent" }
                }
                startX: 0; startY: 0
                PathLine { x: root.width; y: 0 }
                PathLine { x: root.width; y: root.height }
                PathLine { x: 0; y: root.height }
                PathLine { x: 0; y: 0 }
            }
        }
        // the top stays ink, so the words read
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: PlaypexTheme.surfaceBg }
                GradientStop { position: 0.35; color: Qt.rgba(0.078, 0.078, 0.078, 0.6) }
                GradientStop { position: 0.6; color: "transparent" }
            }
        }
    }

    // ── top: the mark, the clock ──
    Image {
        id: mark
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

        // what the controller's buttons do here, bottom right
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 120 * root.u
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 72 * root.u
            spacing: 40 * root.u
            visible: root.state_ === "profiles" || root.state_ === "empty"
            Hint { key: "A"; label: root.index === root.profiles.length ? "Add" : "Choose" }
            Hint { key: "B"; label: "Back"; visible: !!PlaypexClient.profile }
        }
    }

    component Hint: Row {
        property string key: ""
        property string label: ""
        spacing: 14 * root.u
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 38 * root.u
            height: width
            radius: width / 2
            color: "transparent"
            border.width: Math.max(1, 2 * root.u)
            border.color: Qt.rgba(1, 1, 1, 0.6)
            Text {
                anchors.centerIn: parent
                text: parent.parent.key
                color: PlaypexTheme.white
                font.family: PlaypexTheme.fontBold
                font.weight: PlaypexTheme.fontBoldWeight
                font.pixelSize: Math.round(19 * root.u)
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.label
            color: PlaypexTheme.colorTextSecondary
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: Math.round(24 * root.u)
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
        opacity: root.choosingId !== "" && !choosing ? 0.25 : 1
        Behavior on opacity { NumberAnimation { duration: 260 } }

        Item {
            id: picture
            anchors.horizontalCenter: parent.horizontalCenter
            y: (tile.big - height) / 2
            width: tile.size
            height: width
            scale: tile.choosing ? 1.1 : 1
            Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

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
                color: PlaypexTheme.amber
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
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
                color: tile.signedIn && !tile.locked && !tile.kid ? PlaypexTheme.amber : PlaypexTheme.colorTextSecondary
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(24 * root.u)
            }
        }

        MouseArea {
            anchors.fill: parent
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
        NumberAnimation { target: aura; property: "opacity"; from: 0; to: 1; duration: 1200; easing.type: Easing.OutCubic }
    }
    // out: the chosen picture grows (Tile.choosing), then everything fades
    SequentialAnimation {
        id: leave
        property var profile: null
        PauseAnimation { duration: 420 }
        ScriptAction {
            script: {
                root.active = false;
                root.choosingId = "";
                root.done(leave.profile);
            }
        }
    }
}
