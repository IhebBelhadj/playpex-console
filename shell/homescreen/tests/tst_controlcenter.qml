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
    SignalSpy { id: notifSpy; signalName: "notificationActivated" }
    SignalSpy { id: openedSpy; signalName: "notificationsOpened" }
    SignalSpy { id: clearedSpy; signalName: "notificationsCleared" }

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
    
        // ── console notifications plan, Task 9: the recent notifications ──
        function openList(props) {
            const n = [{ key: "a", kind: "info", title: "Controller connected", text: "DualSense" },
                       { key: "b", kind: "success", title: "Download finished", text: "Dune", action: "downloads" },
                       { key: "c", kind: "error", title: "No internet connection" },
                       { key: "d", kind: "info", title: "D" }, { key: "e", kind: "info", title: "E" }];
            const cc = createTemporaryObject(ccComponent, stage, Object.assign({
                controls: [{ key: "notifications", name: "Notifications", icon: "notifications-symbolic" },
                           { key: "settings", name: "Settings", icon: "" }],
                notifications: n, unread: 2 }, props || {}));
            notifSpy.clear(); notifSpy.target = cc;
            openedSpy.clear(); openedSpy.target = cc;
            clearedSpy.clear(); clearedSpy.target = cc;
            cc.open();
            keyClick(Qt.Key_Down);
            return cc;
        }

        function test_badge_counts_unread() {
            const cc = openList();
            compare(findChild(cc, "notifBadgeText").text, "2");
            verify(findChild(cc, "notifBadge").visible);
            cc.unread = 0;
            verify(!findChild(cc, "notifBadge").visible);
        }

        function test_list_opens_and_marks_read() {
            const cc = openList();
            keyClick(Qt.Key_Return);
            compare(openedSpy.count, 1);
            const list = findChild(cc, "notifList");
            verify(list.visible);
            compare(findChild(cc, "notifView").count, 5);
        }

        function test_activate_entry() {
            const cc = openList();
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Return);
            compare(notifSpy.count, 1);
            compare(notifSpy.signalArguments[0][0].key, "b");
        }

        function test_clear() {
            const cc = openList();
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_X);
            compare(clearedSpy.count, 1);
        }

        // review I2: the controller's X comes in as the menu key
        function test_clear_with_controller_x() {
            const cc = openList();
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_MenuKB);
            compare(clearedSpy.count, 1);
        }

        // review I3: long cards scroll inside the space above the panel
        function test_long_cards_stay_above_the_panel() {
            const long = [];
            for (let i = 0; i < 6; i++)
                long.push({ key: "k" + i, kind: "app", source: "KDE Connect", title: "Mum " + i, text: "word ".repeat(60) });
            const cc = openList({ notifications: long });
            keyClick(Qt.Key_Return);
            wait(400);
            const list = findChild(cc, "notifList"), view = findChild(cc, "notifView");
            verify(list.y + list.height <= cc.height - 500 + 1, "bottom " + (list.y + list.height));
            verify(view.clip);
            for (let i = 0; i < 5; i++) keyClick(Qt.Key_Down);
            wait(400);
            const it = view.currentItem;
            compare(view.currentIndex, 5);
            verify(it.y - view.contentY >= -1, "top in view");
            verify(it.y + it.height - view.contentY <= view.height + 1, "bottom in view");
        }

        // review I4: a card with nothing to open stays in the list
        function test_no_action_stays() {
            const cc = openList();
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Return);          // "Controller connected": no action
            compare(notifSpy.count, 0);
            verify(cc.listOpen);
            verify(!cc.hints.some(h => h.label === "Open"), "no Open hint for it");
            keyClick(Qt.Key_Down);            // "Download finished": opens Downloads
            verify(cc.hints.some(h => h.label === "Open"));
        }

        function test_back_from_list() {
            const cc = openList();
            keyClick(Qt.Key_Return);
            verify(cc.back());
            verify(!findChild(cc, "notifList").visible);
        }

        function test_empty_list() {
            const cc = openList({ notifications: [], unread: 0 });
            keyClick(Qt.Key_Return);
            verify(findChild(cc, "notifEmpty").visible);
        }

        function test_reopen_closes_list() {
            const cc = openList();
            keyClick(Qt.Key_Return);
            verify(cc.listOpen);
            cc.open();
            verify(!cc.listOpen);
        }
}
}
