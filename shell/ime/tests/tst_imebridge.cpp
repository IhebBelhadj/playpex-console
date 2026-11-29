// shell/ime's ImeBridge without a compositor: UTF-8 cursor offsets, and doing
// nothing (without crashing) when no app's field has focus
#include <QTest>
#include "imebridge.h"

using namespace Qt::StringLiterals;

class TstImeBridge : public QObject
{
    Q_OBJECT
private Q_SLOTS:
    void utf8ToIndex()
    {
        QCOMPARE(ImeBridge::utf8ToIndex(u"abc"_s, 2), 2);
        QCOMPARE(ImeBridge::utf8ToIndex(u"é a"_s, 2), 1);   // é is 2 bytes
        QCOMPARE(ImeBridge::utf8ToIndex(u"€x"_s, 3), 1);    // € is 3 bytes
        QCOMPARE(ImeBridge::utf8ToIndex(u"a😀b"_s, 5), 3);  // emoji: 4 bytes, 2 UTF-16 units
        QCOMPARE(ImeBridge::utf8ToIndex(u"ab"_s, 99), 2);   // clamped
    }
    void inactiveWithoutContext()
    {
        ImeBridge bridge(nullptr);
        QVERIFY(!bridge.active());
        QVERIFY(!bridge.hasSurroundingText());
        bridge.commit(u"x"_s);
        bridge.erase(3);
        bridge.moveCursor(-2);
        bridge.submit();
    }
};

QTEST_GUILESS_MAIN(TstImeBridge)
#include "tst_imebridge.moc"
