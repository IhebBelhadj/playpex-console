// The video: libmpv through mpvqt, headless (no OSC, no OSD: Playpex's own
// player UI is the only one), with what the UI needs as properties.
#pragma once

#include <MpvAbstractItem>


class MpvItem : public MpvAbstractItem
{
    Q_OBJECT

    Q_PROPERTY(double position READ position NOTIFY positionChanged)
    Q_PROPERTY(double duration READ duration NOTIFY durationChanged)
    Q_PROPERTY(bool paused READ paused NOTIFY pausedChanged)
    Q_PROPERTY(QString hwdec READ hwdec NOTIFY hwdecChanged)
    Q_PROPERTY(bool buffering READ buffering NOTIFY bufferingChanged)
    Q_PROPERTY(bool ended READ ended NOTIFY endedChanged)
    Q_PROPERTY(double cacheAhead READ cacheAhead NOTIFY cacheAheadChanged)
    Q_PROPERTY(int videoWidth READ videoWidth NOTIFY videoSizeChanged)
    Q_PROPERTY(int videoHeight READ videoHeight NOTIFY videoSizeChanged)
    Q_PROPERTY(int droppedFrames READ droppedFrames NOTIFY droppedFramesChanged)

public:
    explicit MpvItem(QQuickItem *parent = nullptr);

    double position() const { return m_position; }
    double duration() const { return m_duration; }
    bool paused() const { return m_paused; }
    QString hwdec() const { return m_hwdec; }
    bool buffering() const { return m_buffering; }
    bool ended() const { return m_ended; }
    double cacheAhead() const { return m_cacheAhead; }
    int videoWidth() const { return m_videoWidth; }
    int videoHeight() const { return m_videoHeight; }
    int droppedFrames() const { return m_droppedFrames; }

    Q_INVOKABLE void open(const QString &url, double start = 0);
    Q_INVOKABLE void togglePause();
    Q_INVOKABLE void seekTo(double seconds);
    Q_INVOKABLE void setPaused(bool paused);
    Q_INVOKABLE void setSpeed(double rate);
    Q_INVOKABLE void setVolume(int volume, bool muted);
    // one external subtitle at a time (Playpex's own choice); "" hides it
    Q_INVOKABLE void setSubtitle(const QString &url);
    Q_INVOKABLE void setSubtitleDelay(double seconds);
    Q_INVOKABLE void setSubtitleScale(double scale);
    Q_INVOKABLE void selectAudio(int id);
    Q_INVOKABLE void addAudio(const QString &url);
    // mpv's own counters, for the spike: drops, late frames, decoder
    Q_INVOKABLE QVariantMap stats();
    // the whole window as it is on screen (the video and the UI over it), to a PNG
    Q_INVOKABLE bool saveWindow(const QString &path);

Q_SIGNALS:
    void positionChanged();
    void durationChanged();
    void pausedChanged();
    void hwdecChanged();
    void bufferingChanged();
    void endedChanged();
    void cacheAheadChanged();
    void videoSizeChanged();
    void droppedFramesChanged();
    void restarted();
    void fileLoaded();
    void fileEnded(const QString &reason);

private:
    void onPropertyChanged(const QString &property, const QVariant &value);
    double m_position = 0;
    double m_duration = 0;
    bool m_paused = false;
    QString m_hwdec;
    bool m_buffering = false;
    bool m_ended = false;
    double m_cacheAhead = 0;
    int m_videoWidth = 0;
    int m_videoHeight = 0;
    int m_droppedFrames = 0;
    bool m_externalSubtitle = false;
};
