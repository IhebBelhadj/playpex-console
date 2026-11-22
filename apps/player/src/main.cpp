// playpex-player: the console's player (console plan D6, P3).
//
//   playpex-player --request <json file> --profile <id> [--server <url>]
//       Playpex's player page (the server's /tv/ build, host-player.ts) plays
//       the request; libmpv draws the video under it
//   playpex-player <file or URL> [--ui <url of a player UI>] [--start <s>]
//                  [--spike <seconds> [--shot <png>]]   (prints mpv's counters, a screenshot, quits)

#include <QCommandLineParser>
#include <QFile>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QtWebEngineQuick/qtwebenginequickglobal.h>

#include "mpvitem.h"

int main(int argc, char *argv[])
{
    // mpvqt draws through an OpenGL framebuffer object
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    QCoreApplication::setAttribute(Qt::AA_ShareOpenGLContexts);
    QtWebEngineQuick::initialize();
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("playpex-player"));
    app.setDesktopFileName(QStringLiteral("playpex-player"));
    // libmpv wants the C locale for numbers
    std::setlocale(LC_NUMERIC, "C");

    QCommandLineParser args;
    args.addPositionalArgument(QStringLiteral("media"), QStringLiteral("what to play"));
    args.addOption({QStringLiteral("ui"), QStringLiteral("the player UI's URL"), QStringLiteral("url")});
    args.addOption({QStringLiteral("start"), QStringLiteral("where to start (seconds)"), QStringLiteral("s"), QStringLiteral("0")});
    args.addOption({QStringLiteral("spike"), QStringLiteral("measure for N seconds, print, quit"), QStringLiteral("n"), QStringLiteral("0")});
    args.addOption({QStringLiteral("windowed"), QStringLiteral("not full screen")});
    args.addOption({QStringLiteral("request"), QStringLiteral("Playpex's playback request (a JSON file): the player UI plays it"), QStringLiteral("file")});
    args.addOption({QStringLiteral("profile"), QStringLiteral("the Playpex profile playing"), QStringLiteral("id")});
    args.addOption({QStringLiteral("server"), QStringLiteral("the Playpex server"), QStringLiteral("url"), QStringLiteral("http://127.0.0.1:28470")});
    args.addOption({QStringLiteral("display"), QStringLiteral("how Playpex TV shows its UI (JSON: its scale, frame, CSS width): the player UI looks the same"), QStringLiteral("json")});
    args.addOption({QStringLiteral("shot"), QStringLiteral("with --spike: a screenshot of the window to this file"), QStringLiteral("png")});
    args.addHelpOption();
    args.process(app);

    // registered by hand: mpvqt's base class has no QML registration of its own
    qmlRegisterType<MpvItem>("Playpex.Player.Video", 1, 0, "MpvItem");

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("startMedia"), args.positionalArguments().value(0));
    engine.rootContext()->setContextProperty(QStringLiteral("startAt"), args.value(QStringLiteral("start")).toDouble());
    // with a request: Playpex's own player page, from the server (host-player.ts)
    QString request;
    if (args.isSet(QStringLiteral("request"))) {
        QFile f(args.value(QStringLiteral("request")));
        if (f.open(QIODevice::ReadOnly)) {
            request = QString::fromUtf8(f.readAll());
        }
    }
    QString ui = args.value(QStringLiteral("ui"));
    if (ui.isEmpty() && !request.isEmpty()) {
        ui = args.value(QStringLiteral("server")) + QStringLiteral("/tv/?host=mpv");
    }
    engine.rootContext()->setContextProperty(QStringLiteral("uiUrl"), ui);
    engine.rootContext()->setContextProperty(QStringLiteral("requestJson"), request);
    engine.rootContext()->setContextProperty(QStringLiteral("startProfileId"), args.value(QStringLiteral("profile")));
    engine.rootContext()->setContextProperty(QStringLiteral("spikeSeconds"), args.value(QStringLiteral("spike")).toInt());
    engine.rootContext()->setContextProperty(QStringLiteral("windowed"), args.isSet(QStringLiteral("windowed")));
    engine.rootContext()->setContextProperty(QStringLiteral("testBack"), qEnvironmentVariableIntValue("PLAYPEX_PLAYER_TEST_BACK"));
    engine.rootContext()->setContextProperty(QStringLiteral("testKey"), qEnvironmentVariable("PLAYPEX_PLAYER_TEST_KEY"));
    engine.rootContext()->setContextProperty(QStringLiteral("displayJson"), args.value(QStringLiteral("display")));
    engine.rootContext()->setContextProperty(QStringLiteral("shotFile"), args.value(QStringLiteral("shot")));
    engine.loadFromModule("Playpex.Player", "Main");
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }
    return app.exec();
}
