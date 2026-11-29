#include "gamepad.h"

#include <QDebug>
#include <SDL3/SDL.h>

Gamepad::Gamepad(QObject *parent)
    : QObject(parent)
{
    m_timer.setInterval(16);
    connect(&m_timer, &QTimer::timeout, this, &Gamepad::poll);
}

Gamepad::~Gamepad()
{
    shutdownSdl();
}

void Gamepad::shutdownSdl()
{
    const bool had = available();
    for (SDL_Gamepad *pad : std::as_const(m_pads))
        SDL_CloseGamepad(pad);
    m_pads.clear();
    if (m_sdl)
        SDL_QuitSubSystem(SDL_INIT_GAMEPAD);
    m_sdl = false;
    if (had)
        Q_EMIT availableChanged();
}

bool Gamepad::ensureSdl()
{
    if (m_sdl)
        return true;
    // the shell's windows aren't SDL windows: read the pad anyway
    SDL_SetHint(SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS, "1");
    // evdev only: SDL's HID drivers set pads up (LEDs, report modes) under
    // the input handler and games, which use the same pad
    SDL_SetHint(SDL_HINT_JOYSTICK_HIDAPI, "0");
    // plasmashell's own signal handling stays as it is
    SDL_SetHint(SDL_HINT_NO_SIGNAL_HANDLERS, "1");
    if (!SDL_InitSubSystem(SDL_INIT_GAMEPAD)) {
        qWarning() << "Playpex.Gamepad: SDL gamepads unavailable:" << SDL_GetError();
        return false;
    }
    m_sdl = true;
    int count = 0;
    if (SDL_JoystickID *ids = SDL_GetGamepads(&count)) {
        for (int i = 0; i < count; ++i)
            open(ids[i]);
        SDL_free(ids);
    }
    return true;
}

void Gamepad::open(quint32 id)
{
    if (m_pads.contains(id))
        return;
    if (SDL_Gamepad *pad = SDL_OpenGamepad(id)) {
        const bool was = available();
        m_pads.insert(id, pad);
        if (!was)
            Q_EMIT availableChanged();
    }
}

void Gamepad::close(quint32 id)
{
    if (SDL_Gamepad *pad = m_pads.take(id)) {
        SDL_CloseGamepad(pad);
        if (!available())
            Q_EMIT availableChanged();
    }
}

void Gamepad::acquire()
{
    if (++m_users > 1)
        return;
    if (ensureSdl()) {
        // presses from while nobody listened don't count
        SDL_PumpEvents();
        SDL_FlushEvents(SDL_EVENT_GAMEPAD_BUTTON_DOWN, SDL_EVENT_GAMEPAD_BUTTON_UP);
        m_timer.start();
    }
    Q_EMIT activeChanged();
}

void Gamepad::release()
{
    if (m_users == 0 || --m_users > 0)
        return;
    m_timer.stop();
    shutdownSdl();
    setRightStick(QPointF());
    Q_EMIT activeChanged();
}

void Gamepad::setRightStick(QPointF value)
{
    if (value == m_rightStick)
        return;
    m_rightStick = value;
    Q_EMIT rightStickChanged();
}

// an axis as -1..1, 0 inside the dead zone (sticks rarely rest on 0)
static qreal axisValue(Sint16 raw)
{
    constexpr qreal deadZone = 0.2;
    const qreal v = raw < 0 ? raw / 32768.0 : raw / 32767.0;
    if (qAbs(v) < deadZone)
        return 0;
    // from the dead zone's edge, so it starts slow
    return (v - (v < 0 ? -deadZone : deadZone)) / (1 - deadZone);
}

void Gamepad::poll()
{
    if (!m_sdl)
        return;
    SDL_Event event;
    while (SDL_PollEvent(&event)) {
        switch (event.type) {
        case SDL_EVENT_GAMEPAD_ADDED:
            open(event.gdevice.which);
            break;
        case SDL_EVENT_GAMEPAD_REMOVED:
            close(event.gdevice.which);
            break;
        case SDL_EVENT_JOYSTICK_REMOVED:
            // some removals come as the joystick's only
            close(event.jdevice.which);
            break;
        case SDL_EVENT_GAMEPAD_BUTTON_DOWN:
            if (!active())
                break;
            switch (event.gbutton.button) {
            case SDL_GAMEPAD_BUTTON_NORTH: Q_EMIT pressed(QStringLiteral("y")); break;
            case SDL_GAMEPAD_BUTTON_LEFT_STICK: Q_EMIT pressed(QStringLiteral("leftstick")); break;
            case SDL_GAMEPAD_BUTTON_RIGHT_STICK: Q_EMIT pressed(QStringLiteral("rightstick")); break;
            default: break;
            }
            break;
        case SDL_EVENT_GAMEPAD_AXIS_MOTION: {
            if (!active())
                break;
            if (event.gaxis.axis != SDL_GAMEPAD_AXIS_RIGHTX && event.gaxis.axis != SDL_GAMEPAD_AXIS_RIGHTY)
                break;
            SDL_Gamepad *pad = m_pads.value(event.gaxis.which);
            if (!pad)
                break;
            setRightStick(QPointF(axisValue(SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTX)),
                                  axisValue(SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTY))));
            break;
        }
        default:
            break;
        }
    }
}
