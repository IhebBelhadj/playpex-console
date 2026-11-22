#include "mpvitem.h"

#include <MpvController>

MpvItem::MpvItem(QQuickItem *parent)
    : MpvAbstractItem(parent)
{
    // headless: Playpex draws every control; mpv only decodes, renders,
    // draws subtitles (libass)
    setProperty(QStringLiteral("osc"), false);
    setProperty(QStringLiteral("osd-level"), 0);
    setProperty(QStringLiteral("input-default-bindings"), false);
    setProperty(QStringLiteral("input-vo-keyboard"), false);
    setProperty(QStringLiteral("hwdec"), QStringLiteral("auto-safe"));
    setProperty(QStringLiteral("keep-open"), QStringLiteral("yes"));
    setProperty(QStringLiteral("video-sync"), QStringLiteral("display-resample"));
    setProperty(QStringLiteral("tone-mapping"), QStringLiteral("auto"));
    setProperty(QStringLiteral("sub-auto"), QStringLiteral("fuzzy"));

    observeProperty(QStringLiteral("time-pos"), MPV_FORMAT_DOUBLE);
    observeProperty(QStringLiteral("duration"), MPV_FORMAT_DOUBLE);
    observeProperty(QStringLiteral("pause"), MPV_FORMAT_FLAG);
    observeProperty(QStringLiteral("hwdec-current"), MPV_FORMAT_STRING);

    connect(mpvController(), &MpvController::propertyChanged, this, &MpvItem::onPropertyChanged, Qt::QueuedConnection);
    connect(mpvController(), &MpvController::fileLoaded, this, &MpvItem::fileLoaded, Qt::QueuedConnection);
    connect(mpvController(), &MpvController::endFile, this, &MpvItem::ended, Qt::QueuedConnection);
}

void MpvItem::onPropertyChanged(const QString &property, const QVariant &value)
{
    if (property == QLatin1String("time-pos")) {
        m_position = value.toDouble();
        Q_EMIT positionChanged();
    } else if (property == QLatin1String("duration")) {
        m_duration = value.toDouble();
        Q_EMIT durationChanged();
    } else if (property == QLatin1String("pause")) {
        m_paused = value.toBool();
        Q_EMIT pausedChanged();
    } else if (property == QLatin1String("hwdec-current")) {
        m_hwdec = value.toString();
        Q_EMIT hwdecChanged();
    }
}

void MpvItem::open(const QString &url, double start)
{
    if (start > 0) {
        setProperty(QStringLiteral("start"), QString::number(start));
    }
    command({QStringLiteral("loadfile"), url});
}

void MpvItem::togglePause()
{
    command({QStringLiteral("cycle"), QStringLiteral("pause")});
}

void MpvItem::seekTo(double seconds)
{
    command({QStringLiteral("seek"), QString::number(seconds), QStringLiteral("absolute")});
}

QVariantMap MpvItem::stats()
{
    QVariantMap m;
    for (const char *p : {"frame-drop-count", "decoder-frame-drop-count", "vo-delayed-frame-count", "mistimed-frame-count",
                          "estimated-vf-fps", "display-fps", "hwdec-current", "video-params/gamma", "video-params/primaries",
                          "video-params/pixelformat", "width", "height", "audio-codec-name", "current-vo", "sub-text"}) {
        m.insert(QString::fromLatin1(p), getProperty(QString::fromLatin1(p)));
    }
    return m;
}
