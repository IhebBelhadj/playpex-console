// SPDX-License-Identifier: GPL-3.0-only
#include "imebridge.h"

#include "inputplugin.h"

#include <KWindowEffects>
#include <QDateTime>
#include <QKeyEvent>
#include <QRegion>
#include <QVariant>
#include <QWindow>
#include <xkbcommon/xkbcommon-keysyms.h>

ImeBridge::ImeBridge(InputPlugin *plugin, QObject *parent)
    : QObject(parent)
    , m_plugin(plugin)
{
    if (!m_plugin) {
        return;
    }
    connect(m_plugin, &InputPlugin::contextChanged, this, [this] {
        const bool had = m_hasText;
        m_hasText = false;
        m_text.clear();
        m_cursor = 0;
        if (had) {
            Q_EMIT hasSurroundingTextChanged();
        }
        Q_EMIT activeChanged();
        Q_EMIT contentTypeChanged();
        Q_EMIT reset();
    });
    connect(m_plugin, &InputPlugin::resetRequested, this, &ImeBridge::reset);
    connect(m_plugin, &InputPlugin::contentTypeChanged, this, &ImeBridge::contentTypeChanged);
    connect(m_plugin, &InputPlugin::surroundingTextChanged, this, [this] {
        const QString text = m_plugin->surroundingText();
        const int cursor = utf8ToIndex(text, int(m_plugin->cursorPos()));
        if (!m_hasText) {
            m_hasText = true;
            Q_EMIT hasSurroundingTextChanged();
        }
        if (text != m_text) {
            m_text = text;
            Q_EMIT surroundingTextChanged();
        }
        if (cursor != m_cursor) {
            m_cursor = cursor;
            Q_EMIT cursorChanged();
        }
    });
    connect(m_plugin, &InputPlugin::keyPressed, this, [this](QKeyEvent *event) {
        if (offer("imeKeyPressed", event)) {
            event->accept();
        }
    });
    connect(m_plugin, &InputPlugin::keyReleased, this, [this](QKeyEvent *event) {
        if (offer("imeKeyReleased", event)) {
            event->accept();
        }
    });
}

bool ImeBridge::active() const
{
    return m_plugin && m_plugin->hasContext();
}

int ImeBridge::purpose() const
{
    return m_plugin ? int(m_plugin->contentPurpose()) : 0;
}

int ImeBridge::hints() const
{
    return m_plugin ? int(m_plugin->contentHint()) : 0;
}

void ImeBridge::setHandler(QObject *handler)
{
    if (m_handler == handler) {
        return;
    }
    m_handler = handler;
    Q_EMIT handlerChanged();
}

void ImeBridge::commit(const QString &text)
{
    if (active() && !text.isEmpty()) {
        m_plugin->commit(text);
    }
}

void ImeBridge::erase(int count)
{
    keysym(XKB_KEY_BackSpace, count);
}

void ImeBridge::moveCursor(int delta)
{
    keysym(delta < 0 ? XKB_KEY_Left : XKB_KEY_Right, qAbs(delta));
}

void ImeBridge::submit()
{
    keysym(XKB_KEY_Return, 1);
}

void ImeBridge::setInputRegion(QObject *object, const QRectF &keyboard)
{
    auto window = qobject_cast<QWindow *>(object);
    if (!window) {
        return;
    }
    const int w = window->width();
    const int h = window->height();
    QRegion region(keyboard.toAlignedRect());
    region += QRect(0, 0, 1, 1);
    region += QRect(w - 1, h - 1, 1, 1);
    window->setMask(region);
}

void ImeBridge::setBlurRegion(QObject *object, const QRectF &keyboard)
{
    auto window = qobject_cast<QWindow *>(object);
    if (!window) {
        return;
    }
    const bool blur = !keyboard.isEmpty();
    KWindowEffects::enableBlurBehind(window, blur, blur ? QRegion(keyboard.toAlignedRect()) : QRegion());
}

void ImeBridge::keysym(uint sym, int times)
{
    if (!active()) {
        return;
    }
    for (int i = 0; i < times; ++i) {
        const uint now = uint(QDateTime::currentMSecsSinceEpoch());
        m_plugin->keysym(now, sym, InputPlugin::Pressed, 0);
        m_plugin->keysym(now, sym, InputPlugin::Released, 0);
    }
}

// the QML handler's verdict on a grabbed key: true when the keyboard used it
bool ImeBridge::offer(const char *method, QKeyEvent *event)
{
    if (!m_handler) {
        return false;
    }
    QVariant used;
    const bool called = event->type() == QEvent::KeyPress
        ? QMetaObject::invokeMethod(m_handler, method, Q_RETURN_ARG(QVariant, used),
                                    Q_ARG(QVariant, event->key()), Q_ARG(QVariant, event->text()),
                                    Q_ARG(QVariant, event->isAutoRepeat()))
        : QMetaObject::invokeMethod(m_handler, method, Q_RETURN_ARG(QVariant, used),
                                    Q_ARG(QVariant, event->key()), Q_ARG(QVariant, event->isAutoRepeat()));
    return called && used.toBool();
}

int ImeBridge::utf8ToIndex(const QString &text, int byteOffset)
{
    const QByteArray utf8 = text.toUtf8();
    const int bytes = qBound(0, byteOffset, int(utf8.size()));
    return int(QString::fromUtf8(utf8.left(bytes)).size());
}
