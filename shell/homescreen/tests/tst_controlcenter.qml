// ps/PsControlCenter.qml's tray: Sound, and Brightness beside it (console
// polish plan, Task 3)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/ps" as Ps

Item {
    id: stage
    width: 1920
    height: 1080

    Component {
        id: ccComponent
        Ps.PsControlCenter {
            anchors.fill: parent
            soundsEnabled: false
            cards: [{ key: "home", name: "Home", icon: "" }, { key: "task:0", name: "Chrome", icon: "", glyph: "globe", running: true }]
            controls: []
            volume: 0.5
        }
    }

    SignalSpy { id: brightSpy; signalName: "brightnessRequested" }
    SignalSpy { id: volumeSpy; signalName: "volumeRequested" }
    SignalSpy { id: closeSpy; signalName: "closeRequested" }

    TestCase {
        name: "ControlCenter"
        when: windowShown

        function open(props) {
            const cc = createTemporaryObject(ccComponent, stage, props || {});
            brightSpy.clear(); volumeSpy.clear();
            brightSpy.target = cc; volumeSpy.target = cc;
            closeSpy.clear(); closeSpy.target = cc;
            cc.open();
            // from the app's card (the second) past the last: the tray's first card (Sound)
            keyClick(Qt.Key_Right);
            return cc;
        }

        function test_brightness_card() {
            open({ brightness: 0.5 });
            keyClick(Qt.Key_Right);
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Right);
            compare(brightSpy.count, 1);
            fuzzyCompare(brightSpy.signalArguments[0][0], 0.55, 0.001);
            compare(volumeSpy.count, 0);
        }

        function test_brightness_floor() {
            open({ brightness: 0.05 });
            keyClick(Qt.Key_Right);
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Left);
            compare(brightSpy.count, 0, "never below 5%: no black screen");
        }

        function test_sound_still_works() {
            open({ brightness: 0.5 });
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Right);
            compare(volumeSpy.count, 1);
            fuzzyCompare(volumeSpy.signalArguments[0][0], 0.55, 0.001);
        }

        // its title and A's hint name what it changes
        function test_brightness_hints() {
            const cc = open({ brightness: 0.5 });
            keyClick(Qt.Key_Right);
            compare(cc.hints.find(h => h.button === "A").label, "Change brightness");
            compare(cc.trayTitle, "Brightness");
        }

        // review: a download ending while Sound is being changed: still Sound
        function test_focus_keeps_its_card_when_slots_change() {
            const cc = open({ brightness: 0.5, downloadCount: 1, downloadTitle: "Dune", downloadProgress: 0.5 });
            // the tray opens on Downloads; Right: Sound
            keyClick(Qt.Key_Right);
            keyClick(Qt.Key_Return);          // adjusting the volume
            cc.downloadCount = 0;              // Downloads leaves the tray
            keyClick(Qt.Key_Right);
            compare(volumeSpy.count, 1, "still the volume");
            compare(brightSpy.count, 0);
        }

        // B steps back inside the menu before it closes it (the overlay's
        // window-wide Back handler calls back() first)
        function test_back_while_adjusting_is_done() {
            const cc = open({ brightness: 0.5 });
            keyClick(Qt.Key_Return);          // adjusting the sound
            verify(cc.back(), "B: done adjusting");
            compare(closeSpy.count, 0);
            keyClick(Qt.Key_Right);           // on to Brightness: not adjusting any more
            compare(volumeSpy.count, 0);
        }

        function test_back_from_tray_goes_to_cards() {
            const cc = open({ brightness: 0.5 });
            verify(cc.back(), "B from the tray: back to the cards");
            compare(closeSpy.count, 0);
            verify(!cc.back(), "B on the cards: nothing left inside, the menu closes");
        }

        function test_back_from_options_goes_to_cards() {
            const cc = createTemporaryObject(ccComponent, stage, {});
            closeSpy.clear(); closeSpy.target = cc;
            cc.open();
            keyClick(Qt.Key_Up);              // the options row above the cards (Close)
            verify(cc.back(), "B from the options: back to the cards");
            compare(closeSpy.count, 0);
        }

        function test_no_brightness_card() {
            open({ brightness: -1 });
            keyClick(Qt.Key_Right);       // stays on Sound
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Right);
            compare(volumeSpy.count, 1, "Right stayed on Sound");
            compare(brightSpy.count, 0);
        }
    }
}
