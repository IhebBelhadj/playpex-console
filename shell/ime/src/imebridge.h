// SPDX-License-Identifier: GPL-3.0-only
// What the keyboard's QML (keyboard/ImeKeyboard.qml) sees of the input
// method: the focused field (its text, cursor, purpose and hints) and the
// edits it sends to it. Keys grabbed from the compositor go to `handler`'s
// imeKeyPressed/imeKeyReleased, which say whether the keyboard used them;
// the others go back to the app.
#pragma once

#include <QObject>
#include <QPointer>
#include <QString>

class InputPlugin;
class QKeyEvent;

class ImeBridge : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool active READ active NOTIFY activeChanged)
    Q_PROPERTY(QString surroundingText READ surroundingText NOTIFY surroundingTextChanged)
    Q_PROPERTY(int cursor READ cursor NOTIFY cursorChanged)
    Q_PROPERTY(bool hasSurroundingText READ hasSurroundingText NOTIFY hasSurroundingTextChanged)
    Q_PROPERTY(int purpose READ purpose NOTIFY contentTypeChanged)
    Q_PROPERTY(int hints READ hints NOTIFY contentTypeChanged)
    Q_PROPERTY(QObject *handler READ handler WRITE setHandler NOTIFY handlerChanged)

public:
    explicit ImeBridge(InputPlugin *plugin, QObject *parent = nullptr);

    bool active() const;
    QString surroundingText() const { return m_text; }
    int cursor() const { return m_cursor; }
    bool hasSurroundingText() const { return m_hasText; }
    int purpose() const;
    int hints() const;
    QObject *handler() const { return m_handler; }
    void setHandler(QObject *handler);

    Q_INVOKABLE void commit(const QString &text);
    Q_INVOKABLE void erase(int count);
    Q_INVOKABLE void moveCursor(int delta);
    Q_INVOKABLE void submit();
    // input only inside `keyboard`, plus a pixel in two opposite corners: KWin
    // sizes an input panel to its input region's bounds, so the window keeps
    // covering the screen while apps get the pointer everywhere else
    Q_INVOKABLE void setInputRegion(QObject *window, const QRectF &keyboard);
    // KWin blurs what is under `keyboard` (nothing for an empty rect)
    Q_INVOKABLE void setBlurRegion(QObject *window, const QRectF &keyboard);

    // text-input's cursor is a byte offset into the UTF-8 text
    static int utf8ToIndex(const QString &text, int byteOffset);

Q_SIGNALS:
    void activeChanged();
    void surroundingTextChanged();
    void cursorChanged();
    void hasSurroundingTextChanged();
    void contentTypeChanged();
    void handlerChanged();
    // another field got focus, or the app reset its input
    void reset();

private:
    void keysym(uint sym, int times);
    bool offer(const char *method, QKeyEvent *event);

    InputPlugin *m_plugin;
    QPointer<QObject> m_handler;
    QString m_text;
    int m_cursor = 0;
    bool m_hasText = false;
};
