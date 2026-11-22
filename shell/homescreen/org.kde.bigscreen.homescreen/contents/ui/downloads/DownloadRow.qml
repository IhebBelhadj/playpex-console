// One download in Downloads: its title and what it's doing, the percentage,
// Playpex's amber progress line along the bottom; focused, the card turns
// white (Playpex's focus) and shows its actions.

import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"
import "../profiles" as Profiles

Item {
    id: row

    property real u: 1
    property var download: null
    property string title: ""
    property string status: ""
    property bool focused: false
    property bool selected: false
    property var actions: []
    property int actionIndex: 0

    signal clicked()
    signal actionClicked(int index)

    readonly property bool done: !!download && (download.state === "completed" || download.state === "seeding")
    readonly property bool stopped: !!download && (download.state === "paused" || download.state === "error" || download.state === "queued")
    readonly property real progress: !download ? 0
        : download.state === "checking" && download.checking != null ? download.checking
        : Math.max(0, Math.min(1, download.progress || 0))

    height: 128 * u + 14 * u

    Rectangle {
        id: card
        width: parent.width
        height: 128 * row.u
        radius: PlaypexTheme.radiusM
        color: row.focused ? PlaypexTheme.colorFocus : PlaypexTheme.surfaceCard
        Behavior on color { ColorAnimation { duration: PlaypexTheme.durFast } }
        scale: row.focused ? 1.012 : 1
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: row.clicked()
        }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: 36 * row.u
            anchors.right: right.left
            anchors.rightMargin: 36 * row.u
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -4 * row.u
            spacing: 8 * row.u

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: row.title
                color: row.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorText
                opacity: row.stopped && !row.focused ? 0.7 : 1
                font.family: PlaypexTheme.fontBold
                font.weight: PlaypexTheme.fontBoldWeight
                font.pixelSize: Math.round(30 * row.u)
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: row.status
                color: row.download && row.download.state === "error"
                    ? (row.focused ? PlaypexTheme.colorDanger : PlaypexTheme.colorError)
                    : row.focused ? PlaypexTheme.colorOnFocusMuted : PlaypexTheme.colorTextMuted
                font.family: PlaypexTheme.fontBook
                font.weight: PlaypexTheme.fontBookWeight
                font.pixelSize: Math.round(22 * row.u)
                font.features: { "tnum": 1 }
            }
        }

        // the right: the actions (focused), the percentage or a tick
        Row {
            id: right
            anchors.right: parent.right
            anchors.rightMargin: 36 * row.u
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -4 * row.u
            spacing: 28 * row.u

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12 * row.u
                visible: row.focused
                Repeater {
                    model: row.actions
                    Profiles.PxButton {
                        required property var modelData
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        label: modelData.label
                        // on the white card: ink when chosen, an ink outline otherwise
                        focused: false
                        color: index === row.actionIndex ? PlaypexTheme.colorOnFocus : "transparent"
                        border.color: index === row.actionIndex ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorOnFocusLine
                        labelColor: index === row.actionIndex ? PlaypexTheme.colorFocus : PlaypexTheme.colorOnFocus
                        onClicked: row.actionClicked(index)
                    }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !row.done
                text: Math.floor(row.progress * 100) + "%"
                color: row.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorText
                opacity: row.stopped && !row.focused ? 0.6 : 1
                font.family: ConsoleTheme.displayFont
                font.weight: Font.Bold
                font.variableAxes: ({ "wght": 700 })
                font.pixelSize: Math.round(40 * row.u)
                font.features: { "tnum": 1 }
            }
            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.done
                width: 36 * row.u
                height: width
                source: Qt.resolvedUrl("../../icons/tick.svg")
                isMask: true
                color: row.focused ? PlaypexTheme.colorOnFocus : PlaypexTheme.colorProgress
            }
        }

        // Playpex's progress line, along the bottom
        Item {
            visible: !row.done
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 36 * row.u
            anchors.rightMargin: 36 * row.u
            anchors.bottomMargin: 18 * row.u
            height: 5 * row.u
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: row.focused ? PlaypexTheme.colorOnFocusTrack : PlaypexTheme.colorProgressTrack
            }
            Rectangle {
                width: parent.width * row.progress
                height: parent.height
                radius: height / 2
                color: row.stopped ? (row.focused ? PlaypexTheme.colorOnFocusMuted : PlaypexTheme.colorTextDim) : PlaypexTheme.colorProgress
                Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
            }
        }
    }
}
