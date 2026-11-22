# playpex-player

The console's player (console plan D6, P3): libmpv draws the video (headless,
through mpvqt), and Playpex's own player UI sits on top in the same window, in a
transparent Qt WebEngine view that drives mpv through the QWebChannel object
`player`.

```sh
cmake -B build . && make -C build
build/playpex-player <file or URL> [--ui <player UI url>] [--start <s>] [--windowed]
```

Status: the P3.1 spike. `spike/overlay.html` stands in for Playpex's player UI;
`spike/bench.sh <file>` measures it on the real screen against mpv's own window.

Known limit: mpvqt draws into Qt's 8-bit framebuffer object, so HDR is tone mapped
to SDR by mpv (gpu-next quality), not passed through to an HDR TV.
