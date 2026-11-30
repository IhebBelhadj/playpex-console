// One clock for every world on screen (the boot's, the picker's, the home's
// draw the same moment, so a handover shows no jump). It runs while any world
// is awake: World counts itself in `awake`.
pragma Singleton
import QtQuick

QtObject {
    id: clock
    property real time: 12
    property int awake: 0
    // set by tools/record-world.qml: it moves `time` itself, a frame at a time
    property bool manual: false
    readonly property FrameAnimation ticks: FrameAnimation {
        running: clock.awake > 0 && !clock.manual
        onTriggered: clock.time += frameTime
    }
}
