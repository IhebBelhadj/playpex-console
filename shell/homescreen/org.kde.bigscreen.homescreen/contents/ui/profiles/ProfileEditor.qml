// Add Profile, as Playpex's profile editor (apps/tv/src/app/profile-editor):
// the picture (A: choose another), the name (A: the on-screen keyboard), Kids
// profile, Profile Lock (a PIN), Save / Cancel. Saves on the Playpex server,
// where every profile of the console lives.

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"
import "../playpex"
import "../keyboard" as Kb

FocusScope {
    id: root

    property var sounds: null
    property var existingNames: []

    signal created(var profile)
    signal cancelled()

    readonly property var avatars: ["avatar-01", "avatar-02", "avatar-03", "avatar-04", "avatar-05", "avatar-06",
        "avatar-07", "avatar-08", "avatar-09", "avatar-10", "avatar-11", "avatar-12"]

    property string avatar: avatars[Math.floor(Math.random() * avatars.length)]
    property string name: ""
    property bool isKid: false
    property string pin: ""
    property string error: ""
    property bool saving: false
    // keyboard | avatars | pin | ""
    property string panel: ""
    property string field: "name"

    function play(effect) {
        if (root.sounds) root.sounds.play(effect);
    }

    function reset() {
        root.avatar = avatars[Math.floor(Math.random() * avatars.length)];
        root.name = "";
        root.isKid = false;
        root.pin = "";
        root.error = "";
        root.saving = false;
        root.panel = "";
        root.field = "name";
    }

    // the focus on the form (not on a panel left focused inside)
    function focusIn() {
        body.forceActiveFocus();
    }

    function open(which) {
        root.panel = which;
        Qt.callLater(() => {
            const item = which === "keyboard" ? keyboard : which === "avatars" ? chooser : pinPad;
            item.forceActiveFocus();
        });
    }

    function closePanel() {
        root.panel = "";
        body.forceActiveFocus();
    }

    function activate(f) {
        switch (f) {
        case "avatar": open("avatars"); break;
        case "name": keyboard.value = root.name; open("keyboard"); break;
        case "kid": root.isKid = !root.isKid; break;
        case "pin":
            if (root.pin) { root.pin = ""; } else { pinPad.reset(); open("pin"); }
            break;
        case "save": save(); break;
        case "cancel": root.cancelled(); break;
        }
    }

    function save() {
        const name = root.name.trim();
        if (!name) {
            root.error = "Enter a name";
            root.field = "name";
            return;
        }
        if (root.existingNames.some(n => n.toLowerCase() === name.toLowerCase())) {
            root.error = "A profile is already called " + name;
            root.field = "name";
            return;
        }
        root.saving = true;
        root.error = "";
        PlaypexClient.post("/profiles", { name: name, avatar: root.avatar, isKid: root.isKid }).then(profile => {
            return root.pin ? PlaypexClient.put("/profiles/" + profile.id + "/pin", { pin: root.pin }) : profile;
        }).then(profile => {
            return PlaypexClient.refreshProfiles().then(() => profile);
        }).then(profile => {
            root.saving = false;
            root.created(profile);
        }).catch(err => {
            root.saving = false;
            root.error = err.status === 409 ? "That name is taken, or there are already 8 profiles"
                : err.status === 0 ? "The Playpex server isn't answering" : "Couldn't save the profile";
        });
    }

    // where each field goes with the arrows
    readonly property var moves: ({
        avatar: { right: "name", down: "save" },
        name: { left: "avatar", down: "kid" },
        kid: { left: "avatar", up: "name", down: "pin" },
        pin: { left: "avatar", up: "kid", down: "save" },
        save: { up: "pin", right: "cancel" },
        cancel: { up: "pin", left: "save" }
    })

    function go(dir) {
        const next = root.moves[root.field][dir];
        if (!next) {
            play(sounds && sounds.edge);
            return;
        }
        play(sounds && sounds.move);
        root.field = next;
    }

    Rectangle {
        anchors.fill: parent
        color: PlaypexTheme.surfaceBg
    }

    FocusScope {
        id: body
        anchors.fill: parent
        focus: true
        opacity: root.panel ? 0.3 : 1
        Behavior on opacity { NumberAnimation { duration: PlaypexTheme.dur } }

        Keys.onLeftPressed: root.go("left")
        Keys.onRightPressed: root.go("right")
        Keys.onUpPressed: root.go("up")
        Keys.onDownPressed: root.go("down")
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Select) {
                if (!event.isAutoRepeat && !root.saving) {
                    root.play(root.sounds && root.sounds.select);
                    root.activate(root.field);
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
                root.play(root.sounds && root.sounds.back);
                root.cancelled();
                event.accepted = true;
            }
        }

        Column {
            anchors.centerIn: parent
            width: PlaypexTheme.dp(760)

            Text {
                text: "Add Profile"
                color: PlaypexTheme.colorText
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: PlaypexTheme.textDisplay
            }
            Text {
                topPadding: PlaypexTheme.dp(6)
                text: "Add a profile for someone else using this console. Each one keeps its own games, shows and progress."
                width: parent.width
                wrapMode: Text.WordWrap
                color: PlaypexTheme.colorTextMuted
                font.family: PlaypexTheme.fontLight
                font.weight: PlaypexTheme.fontLightWeight
                font.pixelSize: PlaypexTheme.textLead
            }
            Item { width: 1; height: PlaypexTheme.dp(28) }

            Row {
                spacing: PlaypexTheme.dp(36)

                Item {
                    width: PlaypexTheme.dp(150)
                    height: width
                    scale: root.field === "avatar" && body.activeFocus ? PlaypexTheme.zoomTile : 1
                    Behavior on scale { NumberAnimation { duration: PlaypexTheme.dur } }

                    ProfileAvatar {
                        anchors.fill: parent
                        avatar: root.avatar
                        ringWidth: root.field === "avatar" && body.activeFocus ? PlaypexTheme.dp(4) : 0
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: PlaypexTheme.dp(8)
                        width: PlaypexTheme.dp(34)
                        height: width
                        radius: width / 2
                        color: PlaypexTheme.surfaceBadge
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: PlaypexTheme.dp(18)
                            height: width
                            source: Qt.resolvedUrl("../../icons/edit.svg")
                            isMask: true
                            color: PlaypexTheme.white
                        }
                    }
                }

                Column {
                    width: PlaypexTheme.dp(760) - PlaypexTheme.dp(150) - PlaypexTheme.dp(36)
                    spacing: PlaypexTheme.dp(10)

                    Field {
                        width: parent.width
                        focused: root.field === "name" && body.activeFocus
                        text: root.name || "Name"
                        placeholder: !root.name
                        big: true
                    }
                    Text {
                        text: root.error
                        height: PlaypexTheme.dp(22)
                        color: PlaypexTheme.colorError
                        font.family: PlaypexTheme.fontBook
                        font.weight: PlaypexTheme.fontBookWeight
                        font.pixelSize: PlaypexTheme.textLabel
                    }

                    Setting { title: "Kids Profile"; hint: "Only what's right for kids, in games and in what's on." }
                    Field {
                        width: parent.width
                        focused: root.field === "kid" && body.activeFocus
                        text: "This profile is for a kid"
                        switchOn: root.isKid
                        hasSwitch: true
                    }

                    Setting {
                        title: "Profile Lock"
                        hint: root.pin ? "A PIN is needed to open this profile." : "Anyone can open this profile."
                    }
                    Field {
                        width: parent.width
                        focused: root.field === "pin" && body.activeFocus
                        icon: "lock"
                        text: root.pin ? "Remove the PIN" : "Lock with a PIN"
                    }
                }
            }

            Item { width: 1; height: PlaypexTheme.dp(40) }
            Row {
                spacing: PlaypexTheme.dp(18)
                PxButton {
                    label: root.saving ? "Saving…" : "Save"
                    variant: "filled"
                    focused: root.field === "save" && body.activeFocus
                    onClicked: root.activate("save")
                }
                PxButton {
                    label: "Cancel"
                    focused: root.field === "cancel" && body.activeFocus
                    onClicked: root.activate("cancel")
                }
            }
        }
    }

    // ── panels ──

    Kb.PsKeyboard {
        id: keyboard
        anchors.fill: parent
        visible: root.panel === "keyboard"
        kind: "name"
        title: "Profile name"
        placeholder: "Name"
        maxLength: 32
        sounds: root.sounds
        onDone: (value) => { root.name = value; root.error = ""; root.closePanel(); }
        onCancelled: root.closePanel()
    }

    FocusScope {
        id: chooser
        anchors.fill: parent
        visible: root.panel === "avatars"
        property int index: Math.max(0, root.avatars.indexOf(root.avatar))
        readonly property int columns: 6

        Rectangle { anchors.fill: parent; color: PlaypexTheme.scrimPanel }

        Keys.onLeftPressed: step(-1)
        Keys.onRightPressed: step(1)
        Keys.onUpPressed: step(-columns)
        Keys.onDownPressed: step(columns)
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Select) {
                root.play(root.sounds && root.sounds.select);
                root.avatar = root.avatars[chooser.index];
                root.closePanel();
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
                root.play(root.sounds && root.sounds.back);
                root.closePanel();
                event.accepted = true;
            }
        }
        function step(d) {
            const i = chooser.index + d;
            if (i < 0 || i >= root.avatars.length || (Math.abs(d) === 1 && Math.floor(i / columns) !== Math.floor(chooser.index / columns))) {
                root.play(root.sounds && root.sounds.edge);
                return;
            }
            root.play(root.sounds && root.sounds.move);
            chooser.index = i;
        }

        Column {
            anchors.centerIn: parent
            spacing: PlaypexTheme.dp(26)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Choose a profile icon"
                color: PlaypexTheme.colorText
                font.family: PlaypexTheme.fontBold
                font.weight: PlaypexTheme.fontBoldWeight
                font.pixelSize: PlaypexTheme.textTitle
            }
            Grid {
                columns: chooser.columns
                spacing: PlaypexTheme.dp(22)
                Repeater {
                    model: root.avatars
                    ProfileAvatar {
                        required property string modelData
                        required property int index
                        readonly property bool focused: chooser.activeFocus && chooser.index === index
                        width: PlaypexTheme.dp(120)
                        height: width
                        avatar: modelData
                        scale: focused ? PlaypexTheme.zoomCard : 1
                        ringWidth: focused ? PlaypexTheme.dp(4) : modelData === root.avatar ? PlaypexTheme.dp(2) : 0
                        ringColor: focused ? PlaypexTheme.colorFocus : PlaypexTheme.colorLineStrong
                        Behavior on scale { NumberAnimation { duration: PlaypexTheme.dur } }
                    }
                }
            }
        }
    }

    PinPad {
        id: pinPad
        anchors.fill: parent
        visible: root.panel === "pin"
        avatar: root.avatar
        title: "Lock this profile"
        subtitle: "Choose a 4-digit PIN."
        sounds: root.sounds
        onCompleted: (pin) => { root.pin = pin; root.closePanel(); }
        onCancelled: root.closePanel()
    }

    // ── pieces ──

    component Setting: Column {
        property string title: ""
        property string hint: ""
        topPadding: PlaypexTheme.dp(14)
        spacing: PlaypexTheme.dp(4)
        Text {
            text: parent.title
            color: PlaypexTheme.colorText
            font.family: PlaypexTheme.fontBold
            font.weight: PlaypexTheme.fontBoldWeight
            font.pixelSize: PlaypexTheme.textBody
        }
        Text {
            text: parent.hint
            color: PlaypexTheme.colorTextMuted
            font.family: PlaypexTheme.fontBook
            font.weight: PlaypexTheme.fontBookWeight
            font.pixelSize: PlaypexTheme.textLabel
        }
    }

    component Field: Rectangle {
        id: field
        property bool focused: false
        property string text: ""
        property bool placeholder: false
        property bool big: false
        property string icon: ""
        property bool hasSwitch: false
        property bool switchOn: false
        height: big ? PlaypexTheme.dp(60) : PlaypexTheme.dp(52)
        radius: PlaypexTheme.radiusS
        color: focused ? PlaypexTheme.colorFocus : PlaypexTheme.surfaceField
        Behavior on color { ColorAnimation { duration: PlaypexTheme.durFast } }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: PlaypexTheme.dp(18)
            spacing: PlaypexTheme.dp(12)
            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: field.icon !== ""
                width: PlaypexTheme.dp(18)
                height: width
                source: field.icon ? Qt.resolvedUrl("../../icons/" + field.icon + ".svg") : ""
                isMask: true
                color: field.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorText
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: field.text
                color: field.focused ? PlaypexTheme.colorOnFocus
                    : field.placeholder ? PlaypexTheme.colorTextFaint : PlaypexTheme.colorText
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: field.big ? PlaypexTheme.textHeading : PlaypexTheme.textLead
            }
        }

        // Playpex's switch: a pill, mint when on
        Rectangle {
            visible: field.hasSwitch
            anchors.right: parent.right
            anchors.rightMargin: PlaypexTheme.dp(18)
            anchors.verticalCenter: parent.verticalCenter
            width: PlaypexTheme.dp(44)
            height: PlaypexTheme.dp(24)
            radius: height / 2
            color: field.switchOn ? PlaypexTheme.colorPositive : (field.focused ? PlaypexTheme.colorOnFocusTrack : PlaypexTheme.surface3)
            Behavior on color { ColorAnimation { duration: PlaypexTheme.durFast } }
            Rectangle {
                width: parent.height - PlaypexTheme.dp(6)
                height: width
                radius: width / 2
                y: PlaypexTheme.dp(3)
                x: field.switchOn ? parent.width - width - PlaypexTheme.dp(3) : PlaypexTheme.dp(3)
                color: PlaypexTheme.white
                Behavior on x { NumberAnimation { duration: PlaypexTheme.durFast } }
            }
        }
    }
}
