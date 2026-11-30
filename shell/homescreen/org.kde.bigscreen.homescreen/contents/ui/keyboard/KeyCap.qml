// One key of the on-screen keyboard: a quiet surface at rest, white on ink
// when focused (the home's focused tile), lifted a little. `bump()` is the
// press: a short dip and a settle. `lamp`: shift's light, 1 a dim dot (once),
// 2 an amber one (caps lock).
import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"

Rectangle {
    id: key

    property string label: ""
    property string icon: ""
    property bool focused: false
    property bool primary: false
    property int lamp: 0
    // the key whose accents are open: outlined, not filled (one focus at a time)
    property bool held: false
    // the controller button that does this key, in its top-left corner
    property string badge: ""
    // etched into the docked keyboard's smoked glass: see-through, the text
    // shadowed to read over whatever is under it
    property bool glass: false
    property real textSize: PlaypexTheme.dp(26)
    // the dip of a press (1 at rest)
    property real press: 1

    function motion(ms) { return PlaypexTheme.reduceMotion ? 0 : ms; }
    function bump() {
        if (PlaypexTheme.reduceMotion) return;
        bumpAnimation.restart();
    }

    radius: PlaypexTheme.radiusL
    color: focused ? PlaypexTheme.colorFocus
        : glass ? Qt.rgba(1, 1, 1, primary || label.length > 1 ? 0.14 : 0.08)
        : primary ? PlaypexTheme.surface3 : PlaypexTheme.surface2
    border.width: held ? PlaypexTheme.dp(3) : 0
    border.color: PlaypexTheme.colorFocus
    scale: (focused ? PlaypexTheme.zoomKey : 1) * press
    z: focused ? 2 : 0
    Behavior on color { ColorAnimation { duration: key.motion(120); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: key.motion(120); easing.type: Easing.OutCubic } }

    SequentialAnimation {
        id: bumpAnimation
        NumberAnimation { target: key; property: "press"; to: 0.93; duration: 60; easing.type: Easing.OutQuad }
        NumberAnimation { target: key; property: "press"; to: 1; duration: 150; easing.type: Easing.OutBack }
    }

    // the label, after the button's name when a button does this key (inline:
    // nothing overlaps, however small the key)
    Row {
        anchors.centerIn: parent
        visible: key.icon === ""
        spacing: PlaypexTheme.dp(8)
        Rectangle {
            visible: key.badge !== ""
            anchors.verticalCenter: parent.verticalCenter
            height: PlaypexTheme.dp(22)
            width: Math.max(height, badgeText.implicitWidth + PlaypexTheme.dp(10))
            radius: height / 2
            color: "transparent"
            border.width: PlaypexTheme.dp(1.5)
            border.color: key.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSoft
            opacity: 0.75
            Text {
                id: badgeText
                anchors.centerIn: parent
                text: key.badge
                color: key.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSoft
                font.family: PlaypexTheme.fontBold
                font.weight: PlaypexTheme.fontBoldWeight
                font.pixelSize: PlaypexTheme.dp(13)
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: key.label
            color: key.focused ? PlaypexTheme.colorOnFocus : key.glass ? PlaypexTheme.colorText : PlaypexTheme.colorTextSoft
            font.family: PlaypexTheme.fontBook
            font.weight: key.primary ? PlaypexTheme.fontBoldWeight : PlaypexTheme.fontBookWeight
            font.pixelSize: key.textSize
            style: key.glass && !key.focused ? Text.Raised : Text.Normal
            styleColor: Qt.rgba(0, 0, 0, 0.6)
            Behavior on color { ColorAnimation { duration: key.motion(120) } }
        }
    }
    // how wide the label and its badge are (the suggestion chips size to it)
    readonly property real contentWidth: (badge !== "" ? Math.max(PlaypexTheme.dp(22), badgeText.implicitWidth + PlaypexTheme.dp(10)) + PlaypexTheme.dp(8) : 0)
        + labelMetrics.advanceWidth
    TextMetrics { id: labelMetrics; text: key.label; font.family: PlaypexTheme.fontBook; font.pixelSize: key.textSize }

    Kirigami.Icon {
        anchors.centerIn: parent
        visible: key.icon !== ""
        height: PlaypexTheme.dp(26)
        width: height * 2
        source: key.icon ? Qt.resolvedUrl("../../icons/" + key.icon + ".svg") : ""
        isMask: true
        color: key.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSoft
    }

    // the main action (Done): a thin amber line under its label
    Rectangle {
        visible: key.primary
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: PlaypexTheme.dp(12)
        width: PlaypexTheme.dp(28)
        height: PlaypexTheme.dp(3)
        radius: height / 2
        color: ConsoleTheme.accent
    }

    // caps lock: an amber bar along the key's foot
    Rectangle {
        visible: key.lamp === 2
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: PlaypexTheme.dp(6)
        height: PlaypexTheme.dp(4)
        radius: height / 2
        color: ConsoleTheme.accent
    }

    // shift's light: dim for once, amber for caps lock
    Rectangle {
        visible: key.lamp > 0
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: PlaypexTheme.dp(10)
        width: PlaypexTheme.dp(16)
        height: width
        radius: width / 2
        color: key.lamp === 2 ? ConsoleTheme.accent : key.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorTextSoft
        opacity: key.lamp === 2 ? 1 : 0.7
    }
}
