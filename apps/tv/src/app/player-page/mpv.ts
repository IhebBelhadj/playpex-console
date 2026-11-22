// The player's <video>, played by libmpv in playpex-player (apps/player,
// host-player.ts): this class stands in for the little of HTMLVideoElement
// the player uses (as EmbedVideo does for YouTube), so the player's own
// controls, timeline, scrubbing, settings, media keys and remote commands
// drive mpv. mpv plays every container and codec itself: nothing is
// transcoded, audio tracks switch in place, subtitles are mpv's (libass:
// ASS and PGS as they are styled).

import { MpvBridge } from '../host-player';

export class MpvVideo extends EventTarget {
  defaultPlaybackRate = 1;
  readyState = 0;
  readonly textTracks:any = [];
  private source:string | null = null;
  private rate = 1;
  private vol = 1;
  private mute = false;
  private seekingTo:number | null = null;
  private wasBuffering = false;
  private stopped = false;
  private volumeTimer:any = null;
  private readonly off:(() => void)[] = [];

  constructor(private mpv:MpvBridge, private startAt = 0) {
    super();
    let watch = (name:string, fn:() => void) => {
      let signal = this.mpv[name + 'Changed'];
      if (!signal) return;
      signal.connect(fn);
      this.off.push(() => signal.disconnect(fn));
    };
    watch('position', () => {
      if (this.seekingTo !== null && Math.abs(this.mpv.position - this.seekingTo) < 1) {
        this.seekingTo = null;
        this.fire('seeked');
      }
      if (this.seekingTo === null) this.fire('timeupdate');
    });
    watch('duration', () => {
      if (!(this.mpv.duration > 0)) return;
      this.fire('durationchange');
      if (this.readyState < 1) {
        this.readyState = 1;
        this.fire('loadedmetadata');
      }
    });
    watch('paused', () => this.fire(this.mpv.paused ? 'pause' : 'play'));
    watch('buffering', () => {
      if (this.mpv.buffering) this.fire('waiting');
      else if (this.wasBuffering) this.fire('playing');
      this.wasBuffering = this.mpv.buffering;
    });
    watch('cacheAhead', () => this.fire('progress'));
    let onEvent = (name:string) => {
      if (this.stopped) return;
      if (name == 'loaded') {
        if (this.readyState < 4) {
          this.readyState = 4;
          this.fire('canplay');
          this.fire('canplaythrough');
        }
        if (!this.mpv.paused) {
          this.fire('play');
          this.fire('playing');
        }
      } else if (name == 'ended') {
        this.fire('ended');
      } else if (name == 'error') {
        this.fire('error');
      } else if (name == 'restart') {
        if (this.seekingTo !== null) {
          this.seekingTo = null;
          this.fire('seeked');
        }
      }
    };
    this.mpv['event'].connect(onEvent);
    this.off.push(() => this.mpv['event'].disconnect(onEvent));
  }

  /** mpv's own counters, for the stats panel */
  get mpvInfo() {
    return { hwdec: this.mpv.hwdec, dropped: this.mpv.droppedFrames };
  }

  // ── HTMLVideoElement's part the player uses ──────────────────────────────

  get paused():boolean { return this.mpv.paused; }
  get duration():number { return this.mpv.duration > 0 ? this.mpv.duration : NaN; }
  get videoWidth():number { return this.mpv.videoWidth || 0; }
  get videoHeight():number { return this.mpv.videoHeight || 0; }

  get currentTime():number { return this.seekingTo ?? this.mpv.position ?? 0; }
  set currentTime(t:number) {
    if (!isFinite(t)) return;
    this.seekingTo = Math.max(0, t);
    if (this.readyState < 1) {
      this.startAt = this.seekingTo;
      return;
    }
    this.mpv.seek(this.seekingTo);
    this.fire('seeking');
    this.fire('timeupdate');
  }

  get playbackRate():number { return this.rate; }
  set playbackRate(r:number) {
    if (!isFinite(r) || r <= 0) return;
    this.rate = r;
    this.mpv.setSpeed(r);
  }

  get volume():number { return this.vol; }
  set volume(v:number) { this.vol = Math.max(0, Math.min(1, v)); this.sendVolume(); }
  get muted():boolean { return this.mute; }
  set muted(m:boolean) { this.mute = !!m; this.sendVolume(); }

  /** what's ahead of the playhead in mpv's cache */
  get buffered():TimeRanges {
    let start = this.currentTime, end = start + Math.max(0, this.mpv.cacheAhead || 0);
    return { length: 1, start: () => start, end: () => end } as TimeRanges;
  }

  getVideoPlaybackQuality() {
    return { droppedVideoFrames: this.mpv.droppedFrames || 0, totalVideoFrames: Math.round((this.mpv.position || 0) * 24) } as VideoPlaybackQuality;
  }

  get src():string { return this.source || ''; }
  set src(url:string) {
    this.source = url;
    this.readyState = 0;
    this.mpv.load(new URL(url, location.href).href, this.startAt || 0);
    this.startAt = 0;
  }

  play():Promise<void> {
    this.mpv.play();
    return Promise.resolve();
  }

  pause() {
    this.mpv.pause();
  }

  // ── what mpv does in place of <track> and audioTracks ───────────────────

  /** one subtitle at a time (a URL), or none */
  showSubtitle(url:string | null) {
    this.mpv.setSubtitle(url ? new URL(url, location.href).href : '');
  }
  subtitleDelay(seconds:number) { this.mpv.setSubtitleDelay(seconds); }
  subtitleScale(scale:number) { this.mpv.setSubtitleScale(scale); }
  /** the file's n-th audio stream (0-based, in file order) */
  audioStream(n:number) { this.mpv.selectAudio(n + 1); }
  /** an audio file beside the video (a torrent's, a folder's) */
  audioFile(url:string) { this.mpv.addAudio(new URL(url, location.href).href); }

  // the player's teardown (stopVideo)
  querySelectorAll(_selector:string):Element[] { return []; }
  appendChild(node:any) { return node; }
  getAttribute(name:string):string | null { return name == 'src' && !this.stopped ? this.source : null; }
  removeAttribute(name:string) { if (name == 'src') this.stop(); }
  load() { }

  stop() {
    if (this.stopped) return;
    this.stopped = true;
    clearTimeout(this.volumeTimer);
    this.mpv.pause();
    this.off.forEach(f => f());
  }

  private sendVolume() {
    clearTimeout(this.volumeTimer);
    this.volumeTimer = setTimeout(() => this.mpv.setVolume(Math.round(this.vol * 100), this.mute), 50);
  }

  private fire(name:string) {
    if (!this.stopped) this.dispatchEvent(new Event(name));
  }
}
