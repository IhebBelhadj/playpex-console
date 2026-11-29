// Playpex.Gamepad's Gamepad (a QML singleton): the controller buttons Plasma
// Bigscreen's input handler doesn't turn into key presses: Y ("y"), L3
// ("leftstick"), R3 ("rightstick"). Only those: the others reach the shell as
// keys already and must not arrive twice. SDL reads the controller without
// grabbing it (evdev only: SDL's HID drivers, which reconfigure pads, are
// off), so the input handler keeps working. Polls only while someone uses it
// (acquire / release: each open keyboard); with nobody, SDL is shut down.
#pragma once

#include <QHash>
#include <QObject>
#include <QPointF>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

struct SDL_Gamepad;

class Gamepad : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool active READ active NOTIFY activeChanged)
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    // the right stick, -1..1 each way (0 within the dead zone, or when inactive)
    Q_PROPERTY(QPointF rightStick READ rightStick NOTIFY rightStickChanged)

public:
    explicit Gamepad(QObject *parent = nullptr);
    ~Gamepad() override;

    bool active() const { return m_users > 0; }
    // one per user (an open keyboard): polling runs while any is held
    Q_INVOKABLE void acquire();
    Q_INVOKABLE void release();
    bool available() const { return !m_pads.isEmpty(); }
    QPointF rightStick() const { return m_rightStick; }
    // how many gamepads are open (a real one may be plugged in beside a test's)
    Q_INVOKABLE int count() const { return int(m_pads.size()); }

    // Reads SDL's pending events once (the timer does it every 16 ms while active)
    Q_INVOKABLE void poll();

Q_SIGNALS:
    void activeChanged();
    void availableChanged();
    void pressed(const QString &button);
    void rightStickChanged();

private:
    bool ensureSdl();
    void open(quint32 id);
    void close(quint32 id);
    void shutdownSdl();
    void setRightStick(QPointF value);

    QTimer m_timer;
    int m_users = 0;
    bool m_sdl = false;
    QHash<quint32, SDL_Gamepad *> m_pads;
    QPointF m_rightStick;
};
