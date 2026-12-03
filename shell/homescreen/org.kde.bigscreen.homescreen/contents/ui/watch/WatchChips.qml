// Watch's sections as chips under the top bar (For you, Movies, Shows):
// the chosen one a white pill; Left / Right choose at once, as the tabs do.

import QtQuick
import "../theme"

Item {
    id: chips

    property real u: 1
    property var chips: []              // [{ key, label }]
    property string current: ""         // the chosen section's key
    property bool focused: false

    signal chosen(string key)

    function ms(d) { return PlaypexTheme.reduceMotion ? 0 : d; }
    readonly property int currentIndex: Math.max(0, chips.chips.findIndex(c => c.key === chips.current))

    // false at an edge
    function move(step) {
        const i = currentIndex + step;
        if (i < 0 || i >= chips.chips.length) return false;
        chips.chosen(chips.chips[i].key);
        return true;
    }

    height: 44 * u
    width: row.width

    Row {
        id: row
        height: parent.height
        spacing: 8 * chips.u

        Repeater {
            model: chips.chips
            Item {
                id: chip
                required property var modelData
                required property int index
                readonly property bool isCurrent: index === chips.currentIndex
                width: label.implicitWidth + 44 * chips.u
                height: row.height

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: PlaypexTheme.white
                    opacity: chip.isCurrent ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: chips.ms(150) } }
                }
                // the focus: a ring around the chosen one
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -6 * chips.u
                    radius: height / 2
                    color: "transparent"
                    border.width: 3 * chips.u
                    border.color: PlaypexTheme.white
                    visible: chips.focused && chip.isCurrent
                }
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: chip.modelData.label
                    color: chip.isCurrent ? "#141414" : PlaypexTheme.white
                    opacity: chip.isCurrent ? 1 : 0.7
                    font.family: PlaypexTheme.fontBold
                    font.weight: PlaypexTheme.fontBoldWeight
                    font.pixelSize: Math.round(22 * chips.u)
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: chips.chosen(chip.modelData.key)
                }
            }
        }
    }
}
