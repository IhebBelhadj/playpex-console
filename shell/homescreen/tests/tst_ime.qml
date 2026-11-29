// keyboard/ime.js: the kind of an app's field, from text-input-v1's purpose and hints (system keyboard plan, Task 1)
import QtQuick
import QtTest
import "../org.kde.bigscreen.homescreen/contents/ui/keyboard/ime.js" as Ime

TestCase {
    name: "Ime"

    function test_kinds() {
        compare(Ime.kindFor(8, 0), "password");
        compare(Ime.kindFor(0, 0x40), "password");
        compare(Ime.kindFor(5, 0), "address");
        compare(Ime.kindFor(6, 0), "address");
        compare(Ime.kindFor(2, 0), "address");
        compare(Ime.kindFor(7, 0), "name");
        compare(Ime.kindFor(0, 0x4), "text");       // auto_capitalization
        compare(Ime.kindFor(0, 0x2), "search");     // auto_correction only
        compare(Ime.kindFor(0, 0), "search");
        compare(Ime.startPageFor(3), 1);
        compare(Ime.startPageFor(0), 0);
        compare(Ime.doneLabelFor(5), "Go");
        compare(Ime.doneLabelFor(0), "Done");
        verify(Ime.isMultiline(0x200));
        verify(!Ime.isMultiline(0x2));
    }
}
