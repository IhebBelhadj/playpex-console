// shell/ime's ImeBridge without a compositor: UTF-8 cursor offsets, and doing
// nothing (without crashing) when no app's field has focus
#include <QTest>
#include <QWindow>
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
    // the window covers the screen (KWin places an input panel by its input
    // region's bounds) but takes input only on the keyboard
    void inputRegionIsTheKeyboard()
    {
        QWindow window;
        window.resize(1920, 1080);
        ImeBridge bridge(nullptr);
        bridge.setInputRegion(&window, QRectF(500, 600, 900, 400));
        const QRegion mask = window.mask();
        QVERIFY(mask.contains(QPoint(900, 800)));
        QVERIFY(!mask.contains(QPoint(900, 300)));
        QVERIFY(mask.contains(QPoint(0, 0)));
        QVERIFY(mask.contains(QPoint(1919, 1079)));
        QCOMPARE(mask.boundingRect(), QRect(0, 0, 1920, 1080));
    }
    // KWin blurs the page under the keyboard (offscreen there is no
    // compositor: this only shows it takes a window and an empty rect; the
    // TV shows the blur)
    void blurRegionAcceptsAWindow()
    {
        QWindow window;
        window.resize(1920, 1080);
        ImeBridge bridge(nullptr);
        bridge.setBlurRegion(&window, QRectF(500, 600, 900, 400));
        bridge.setBlurRegion(&window, QRectF());
        bridge.setBlurRegion(nullptr, QRectF(0, 0, 10, 10));
        QVERIFY(true);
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

QTEST_MAIN(TstImeBridge)
#include "tst_imebridge.moc"
