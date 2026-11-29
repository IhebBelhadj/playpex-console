// SPDX-License-Identifier: GPL-3.0-only
// playpex-keyboard: started by KWin as its input method ([Wayland]
// InputMethod in kwinrc), shows keyboard/ImeKeyboard.qml docked at the foot
// of the screen whenever an app's text field has focus.
#include "imebridge.h"
#include "inputmethod_p.h"
#include "inputpanelintegration.h"
#include "inputplugin.h"
#include "logging.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QWindow>
#include <QtQml>


int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("playpex-keyboard"));
    app.setDesktopFileName(QStringLiteral("playpex-keyboard"));

    InputMethod inputMethod;
    InputPlugin plugin(&inputMethod);
    plugin.setGrabbing(true);
    ImeBridge bridge(&plugin);
    qmlRegisterSingletonInstance("Playpex.Ime", 1, 0, "ImeBridge", &bridge);

    QString qml = qEnvironmentVariable("PLAYPEX_IME_QML");
    if (qml.isEmpty()) {
        qml = QStringLiteral("/usr/share/playpex-console/ime/ime/main.qml");
    }

    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated, &app, [](QObject *object, const QUrl &url) {
        auto window = qobject_cast<QWindow *>(object);
        if (!window) {
            qCCritical(PlasmaKeyboard) << "playpex-keyboard: no window from" << url;
            QCoreApplication::exit(1);
            return;
        }
        if (!initInputPanelIntegration(window, InputPanelRole::Keyboard)) {
            qCCritical(PlasmaKeyboard) << "playpex-keyboard only runs as KWin's input method"
                                       << "([Wayland] InputMethod=/usr/share/applications/playpex-keyboard.desktop in kwinrc).";
            QCoreApplication::exit(1);
        }
    }, Qt::QueuedConnection);
    engine.load(QUrl::fromLocalFile(qml));
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }
    return app.exec();
}
