#include "mpvitem.h"

#include <MpvController>
#include <QQuickWindow>
#include <QImage>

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
    // the player chooses the tracks (its saved choice, the profile's
    // languages): mpv shows no subtitle of its own accord
    setProperty(QStringLiteral("sid"), QStringLiteral("no"));
    setProperty(QStringLiteral("sub-auto"), QStringLiteral("no"));
    setProperty(QStringLiteral("cache"), QStringLiteral("yes"));
    // PLAYPEX_PLAYER_LOG=<file>: mpv's own log, for when something doesn't play
    if (qEnvironmentVariableIsSet("PLAYPEX_PLAYER_LOG")) {
        setProperty(QStringLiteral("log-file"), qEnvironmentVariable("PLAYPEX_PLAYER_LOG"));
    }

    observeProperty(QStringLiteral("time-pos"), MPV_FORMAT_DOUBLE);
    observeProperty(QStringLiteral("duration"), MPV_FORMAT_DOUBLE);
    observeProperty(QStringLiteral("pause"), MPV_FORMAT_FLAG);
    observeProperty(QStringLiteral("hwdec-current"), MPV_FORMAT_STRING);
    observeProperty(QStringLiteral("paused-for-cache"), MPV_FORMAT_FLAG);
    observeProperty(QStringLiteral("eof-reached"), MPV_FORMAT_FLAG);
    observeProperty(QStringLiteral("demuxer-cache-duration"), MPV_FORMAT_DOUBLE);
    observeProperty(QStringLiteral("width"), MPV_FORMAT_INT64);
    observeProperty(QStringLiteral("height"), MPV_FORMAT_INT64);
    observeProperty(QStringLiteral("frame-drop-count"), MPV_FORMAT_INT64);

    connect(mpvController(), &MpvController::propertyChanged, this, &MpvItem::onPropertyChanged, Qt::QueuedConnection);
    connect(mpvController(), &MpvController::fileLoaded, this, &MpvItem::fileLoaded, Qt::QueuedConnection);
    connect(mpvController(), &MpvController::endFile, this, &MpvItem::fileEnded, Qt::QueuedConnection);
    connect(mpvController(), &MpvController::playbackRestart, this, &MpvItem::restarted, Qt::QueuedConnection);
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
    } else if (property == QLatin1String("paused-for-cache")) {
        m_buffering = value.toBool();
        Q_EMIT bufferingChanged();
    } else if (property == QLatin1String("eof-reached")) {
        m_ended = value.toBool();
        Q_EMIT endedChanged();
    } else if (property == QLatin1String("demuxer-cache-duration")) {
        m_cacheAhead = value.toDouble();
        Q_EMIT cacheAheadChanged();
    } else if (property == QLatin1String("width") || property == QLatin1String("height")) {
        (property == QLatin1String("width") ? m_videoWidth : m_videoHeight) = value.toInt();
        Q_EMIT videoSizeChanged();
    } else if (property == QLatin1String("frame-drop-count")) {
        m_droppedFrames = value.toInt();
        Q_EMIT droppedFramesChanged();
    }
}

void MpvItem::open(const QString &url, double start)
{
    m_externalSubtitle = false;
    setProperty(QStringLiteral("start"), start > 0 ? QString::number(start) : QStringLiteral("none"));
    setProperty(QStringLiteral("pause"), false);
    command({QStringLiteral("loadfile"), url});
}

void MpvItem::setPaused(bool paused)
{
    setProperty(QStringLiteral("pause"), paused);
}

void MpvItem::setSpeed(double rate)
{
    setProperty(QStringLiteral("speed"), rate);
}

void MpvItem::setVolume(int volume, bool muted)
{
    setProperty(QStringLiteral("volume"), volume);
    setProperty(QStringLiteral("mute"), muted);
}

void MpvItem::setSubtitle(const QString &url)
{
    if (m_externalSubtitle) {
        command({QStringLiteral("sub-remove")});
        m_externalSubtitle = false;
    }
    if (url.isEmpty()) {
        setProperty(QStringLiteral("sid"), QStringLiteral("no"));
        return;
    }
    command({QStringLiteral("sub-add"), url, QStringLiteral("select")});
    m_externalSubtitle = true;
}

void MpvItem::setSubtitleDelay(double seconds)
{
    setProperty(QStringLiteral("sub-delay"), seconds);
}

void MpvItem::setSubtitleScale(double scale)
{
    setProperty(QStringLiteral("sub-scale"), scale);
}

void MpvItem::selectAudio(int id)
{
    setProperty(QStringLiteral("aid"), id);
}

void MpvItem::addAudio(const QString &url)
{
    command({QStringLiteral("audio-add"), url, QStringLiteral("select")});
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

bool MpvItem::saveWindow(const QString &path)
{
    return window() && window()->grabWindow().save(path);
}
