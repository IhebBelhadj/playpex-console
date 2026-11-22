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

public:
    explicit MpvItem(QQuickItem *parent = nullptr);

    double position() const { return m_position; }
    double duration() const { return m_duration; }
    bool paused() const { return m_paused; }
    QString hwdec() const { return m_hwdec; }

    Q_INVOKABLE void open(const QString &url, double start = 0);
    Q_INVOKABLE void togglePause();
    Q_INVOKABLE void seekTo(double seconds);
    // mpv's own counters, for the spike: drops, late frames, decoder
    Q_INVOKABLE QVariantMap stats();

Q_SIGNALS:
    void positionChanged();
    void durationChanged();
    void pausedChanged();
    void hwdecChanged();
    void fileLoaded();
    void ended(const QString &reason);

private:
    void onPropertyChanged(const QString &property, const QVariant &value);
    double m_position = 0;
    double m_duration = 0;
    bool m_paused = false;
    QString m_hwdec;
};
