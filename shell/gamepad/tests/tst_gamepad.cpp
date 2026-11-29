// Playpex.Gamepad's Gamepad: the buttons the input handler leaves out (Y, L3,
// R3), driven by an SDL virtual gamepad.
#include <QSignalSpy>
#include <QTest>
#include <SDL3/SDL.h>

#include "../src/gamepad.h"

class TestGamepad : public QObject
{
    Q_OBJECT

    Gamepad *gamepad = nullptr;
    SDL_JoystickID id = 0;
    SDL_Joystick *joystick = nullptr;

    void attach()
    {
        SDL_VirtualJoystickDesc desc;
        SDL_INIT_INTERFACE(&desc);
        desc.type = SDL_JOYSTICK_TYPE_GAMEPAD;
        desc.naxes = SDL_GAMEPAD_AXIS_COUNT;
        desc.nbuttons = SDL_GAMEPAD_BUTTON_COUNT;
        desc.button_mask = 0xffffffffu >> (32 - SDL_GAMEPAD_BUTTON_COUNT);
        desc.axis_mask = 0xffffu >> (16 - SDL_GAMEPAD_AXIS_COUNT);
        desc.name = "Playpex test pad";
        id = SDL_AttachVirtualJoystick(&desc);
        QVERIFY2(id != 0, SDL_GetError());
        joystick = SDL_OpenJoystick(id);
        QVERIFY2(joystick, SDL_GetError());
        gamepad->poll();
    }

    void press(SDL_GamepadButton button)
    {
        SDL_SetJoystickVirtualButton(joystick, button, true);
        gamepad->poll();
        SDL_SetJoystickVirtualButton(joystick, button, false);
        gamepad->poll();
    }

private slots:
    void init()
    {
        gamepad = new Gamepad;
        gamepad->setActive(true);
        attach();
    }

    void cleanup()
    {
        if (joystick) SDL_CloseJoystick(joystick);
        joystick = nullptr;
        if (id) SDL_DetachVirtualJoystick(id);
        id = 0;
        delete gamepad;
        gamepad = nullptr;
    }

    void extraButtonsArePressed()
    {
        QSignalSpy spy(gamepad, &Gamepad::pressed);
        press(SDL_GAMEPAD_BUTTON_NORTH);
        press(SDL_GAMEPAD_BUTTON_LEFT_STICK);
        press(SDL_GAMEPAD_BUTTON_RIGHT_STICK);
        QCOMPARE(spy.count(), 3);
        QCOMPARE(spy.at(0).at(0).toString(), QStringLiteral("y"));
        QCOMPARE(spy.at(1).at(0).toString(), QStringLiteral("leftstick"));
        QCOMPARE(spy.at(2).at(0).toString(), QStringLiteral("rightstick"));
    }

    void handlerButtonsAreLeftOut()
    {
        QSignalSpy spy(gamepad, &Gamepad::pressed);
        press(SDL_GAMEPAD_BUTTON_SOUTH);
        press(SDL_GAMEPAD_BUTTON_EAST);
        press(SDL_GAMEPAD_BUTTON_LEFT_SHOULDER);
        QCOMPARE(spy.count(), 0);
    }

    void nothingWhileInactive()
    {
        QSignalSpy spy(gamepad, &Gamepad::pressed);
        gamepad->setActive(false);
        press(SDL_GAMEPAD_BUTTON_NORTH);
        gamepad->setActive(true);
        gamepad->poll();
        QCOMPARE(spy.count(), 0);
    }

    // the machine running the test may have a real pad plugged in too
    void availableFollowsThePad()
    {
        QVERIFY(gamepad->available());
        const int before = gamepad->count();
        SDL_CloseJoystick(joystick);
        joystick = nullptr;
        SDL_DetachVirtualJoystick(id);
        id = 0;
        gamepad->poll();
        QCOMPARE(gamepad->count(), before - 1);
        QCOMPARE(gamepad->available(), before - 1 > 0);
    }
};

QTEST_GUILESS_MAIN(TestGamepad)
#include "tst_gamepad.moc"
