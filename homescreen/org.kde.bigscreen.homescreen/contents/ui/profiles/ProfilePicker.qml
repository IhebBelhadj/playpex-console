// "Choose a profile": the console's profiles at start and from the Home
// overlay, in Playpex's look (apps/tv/src/app/profile-picker). The profiles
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

    // ── the ground: Playpex's page ground and backdrop gradient ──
    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
    }
    Shape {
        anchors.fill: parent
        opacity: 0.9
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            // --px-gradient-backdrop: 38deg, black → rgb(52, 47, 43) at 85 %
            fillGradient: LinearGradient {
                readonly property real a: (PlaypexTheme.gradientBackdrop.angle - 90) * Math.PI / 180
                x1: root.width / 2 - Math.cos(a) * root.width / 2
                y1: root.height / 2 - Math.sin(a) * root.height / 2
                x2: root.width / 2 + Math.cos(a) * root.width / 2
                y2: root.height / 2 + Math.sin(a) * root.height / 2
                GradientStop { position: PlaypexTheme.gradientBackdrop.stops[0][0]; color: PlaypexTheme.gradientBackdrop.stops[0][1] }
                GradientStop { position: PlaypexTheme.gradientBackdrop.stops[1][0]; color: PlaypexTheme.gradientBackdrop.stops[1][1] }
            }
            startX: 0; startY: 0
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }
        }
    }

    // ── top: the mark, the clock ──
    Image {
        id: mark
        x: 120 * root.u
        y: 64 * root.u
        height: 44 * root.u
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

    // ── the profiles ──
    Column {
        id: content
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -20 * root.u
        opacity: root.panel ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: PlaypexTheme.dur } }
        transform: Translate { id: rise }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.state_ === "offline" ? "Playpex isn't answering"
                : root.state_ === "connecting" ? "Starting Playpex…" : "Choose a profile"
            color: PlaypexTheme.colorText
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: PlaypexTheme.textDisplay
        }
        Item { width: 1; height: PlaypexTheme.dp(12) }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, PlaypexTheme.dp(560))
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: text !== ""
            text: root.state_ === "offline" ? "Profiles live on the Playpex server on this console. You can try again, or go on without a profile: games and apps still work."
                : root.state_ === "empty" ? "Create a profile for everyone who uses this console. Each one keeps its own games, shows and progress."
                : ""
            color: PlaypexTheme.colorTextMuted
            font.family: PlaypexTheme.fontLight
            font.weight: PlaypexTheme.fontLightWeight
            font.pixelSize: PlaypexTheme.textLead
        }
        Item { width: 1; height: PlaypexTheme.dp(36) }

        Row {
            id: tiles
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: PlaypexTheme.dp(34)
            visible: root.state_ === "profiles" || root.state_ === "empty"

            Repeater {
                model: root.profiles
                Tile {
                    required property var modelData
                    required property int index
                    tileIndex: index
                    name: modelData.name
                    avatar: modelData.avatar
                    kid: modelData.isKid
                    locked: modelData.hasPin
                    signedIn: PlaypexClient.profile && PlaypexClient.profile.id === modelData.id
                    choosing: root.choosingId === modelData.id
                }
            }
            Tile {
                visible: root.canAdd
                tileIndex: root.profiles.length
                name: "Add Profile"
                adding: true
            }
        }

        Row {
            id: actionsRow
            anchors.horizontalCenter: parent.horizontalCenter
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

    // Playpex's tile: the picture (a white ring and a little zoom when
    // focused), the name under it, a lock, a KIDS badge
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
        readonly property bool focused: main.activeFocus && root.index === tileIndex

        width: PlaypexTheme.dp(160)
        height: PlaypexTheme.dp(160) + PlaypexTheme.dp(16) + nameText.height + PlaypexTheme.dp(34)
        scale: choosing ? 1.14 : focused ? 1.08 : 1
        opacity: root.choosingId !== "" && !choosing ? 0.3 : 1
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 260 } }
        transformOrigin: Item.Top

        Item {
            id: picture
            width: PlaypexTheme.dp(160)
            height: width

            ProfileAvatar {
                anchors.fill: parent
                visible: !tile.adding
                avatar: tile.avatar || "avatar-01"
                ringWidth: tile.focused ? PlaypexTheme.dp(4) : 0
            }
            Rectangle {
                anchors.fill: parent
                visible: tile.adding
                radius: PlaypexTheme.radiusL
                color: PlaypexTheme.surface1
                border.width: tile.focused ? PlaypexTheme.dp(4) : 0
                border.color: PlaypexTheme.colorFocus
                Image {
                    anchors.centerIn: parent
                    width: PlaypexTheme.dp(64)
                    height: width
                    source: Qt.resolvedUrl("../../icons/plus.svg")
                    sourceSize.width: width * 2
                    opacity: tile.focused ? 1 : 0.6
                }
            }
            Rectangle {
                visible: tile.kid
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: PlaypexTheme.dp(8)
                width: kidText.implicitWidth + PlaypexTheme.dp(20)
                height: kidText.implicitHeight + PlaypexTheme.dp(6)
                radius: PlaypexTheme.radiusS
                color: PlaypexTheme.surfaceBadge
                Text {
                    id: kidText
                    anchors.centerIn: parent
                    text: "KIDS"
                    color: PlaypexTheme.colorText
                    font.family: PlaypexTheme.fontBold
                    font.weight: PlaypexTheme.fontBoldWeight
                    font.pixelSize: PlaypexTheme.textSmall
                    font.letterSpacing: PlaypexTheme.dp(1)
                }
            }
            // the one on the console now (opened from the overlay)
            Rectangle {
                visible: tile.signedIn && !tile.focused
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.bottom
                anchors.topMargin: -height / 2
                width: PlaypexTheme.dp(10)
                height: width
                radius: width / 2
                color: PlaypexTheme.amber
            }
        }
        Text {
            id: nameText
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: picture.bottom
            anchors.topMargin: PlaypexTheme.dp(16)
            width: Math.min(implicitWidth, PlaypexTheme.dp(160))
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            text: tile.name
            color: tile.focused ? PlaypexTheme.colorText : PlaypexTheme.colorTextDim
            Behavior on color { ColorAnimation { duration: PlaypexTheme.dur } }
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: PlaypexTheme.textBody
        }
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: nameText.bottom
            anchors.topMargin: PlaypexTheme.dp(10)
            visible: tile.locked
            width: PlaypexTheme.dp(20)
            height: width
            source: Qt.resolvedUrl("../../icons/lock.svg")
            sourceSize.width: width * 2
            opacity: tile.focused ? 1 : 0.55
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
