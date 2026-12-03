#!/usr/bin/env python3
"""Synthesises Playpex's navigation sounds for Plasma Bigscreen: original,
quiet sounds in a calm, "zen" register. Pure tones (almost no overtones),
soft attacks, slow natural decays, all on one pentatonic scale (D major
pentatonic) so that sounds overlapping never clash; the bigger moments ring
like a small singing bowl.

  moving.wav   a focus move: a soft, short drop of a note
  row.wav      moving between zones (row, buttons, top bar): the same, lower
  clicked.wav  a select: two soft notes rising
  back.wav     going back: the two notes falling, softer
  edge.wav     the end of a row: a low, muffled touch
  open.wav     the Home overlay coming up: a small bowl struck softly
  switch.wav   going from one app to another: a breath of air, a bell note
  launch.wav   starting a game or an app: a low bowl, swelling, a high note
  notify.wav   a notification at the top right: two soft notes, D then A,
               a fifth apart, gentle enough to sit under a film
  boot.wav     the console starting (the boot sequence): a slow, warm D chord
               swelling in under the mark, a far high shimmer as it lights

    make-sounds.py <out dir>
"""
import math, random, struct, sys, wave

RATE = 48000

# D major pentatonic
D4, E4, Fs4, A4, B4 = 293.66, 329.63, 369.99, 440.00, 493.88
D5, E5, Fs5, A5, B5 = 587.33, 659.25, 739.99, 880.00, 987.77
D6, A6 = 1174.66, 1760.00
D3, A3 = 146.83, 220.00

def env(t, attack, decay):
    """A soft rise (raised-cosine), then an exponential fall."""
    if t < 0:
        return 0.0
    if t < attack:
        return 0.5 - 0.5 * math.cos(math.pi * t / attack)
    return math.exp(-(t - attack) / decay)

def sine(t, f, partials=((1, 1.0), (2, 0.04))):
    """A nearly pure tone: the fundamental and a whisper of its octave."""
    return sum(a * math.sin(2 * math.pi * f * m * t) for m, a in partials)

# a singing bowl's partials: inharmonic, the upper ones fading faster
BOWL = ((1.0, 1.0, 1.0), (2.76, 0.32, 0.45), (5.40, 0.10, 0.22))

def bowl(t, f, attack, decay, beat=0.6):
    """A struck bowl: each partial with a slow beat (two near-unison tones)."""
    if t < 0:
        return 0.0
    s = 0.0
    for ratio, amp, dk in BOWL:
        fr = f * ratio
        s += amp * (math.sin(2 * math.pi * fr * t) + math.sin(2 * math.pi * (fr + beat) * t)) / 2 \
            * env(t, attack, decay * dk)
    return s

def render(length, fn, gain):
    n = int(RATE * length)
    raw = [fn(i / RATE) for i in range(n)]
    peak = max(abs(x) for x in raw) or 1
    out = []
    for i, x in enumerate(raw):
        fade = min(1.0, (n - i) / (RATE * 0.02))       # a 20 ms fade at the end
        out.append(x / peak * gain * fade)
    return out

def room(samples, delays=(0.043, 0.061, 0.089, 0.113), fb=0.18, length=0.35):
    """A soft, dark room: a few low echoes, gently low-passed."""
    out = samples + [0.0] * int(RATE * length)
    for d in delays:
        k = int(RATE * d)
        y = 0.0
        for i in range(k, len(out)):
            y += 0.35 * (out[i - k] - y)                  # one-pole low-pass on the echo
            out[i] += y * fb
    peak = max(abs(x) for x in out) or 1
    g = max(abs(x) for x in samples)
    n = len(out)
    return [x / peak * g * min(1.0, (n - i) / (RATE * 0.05)) for i, x in enumerate(out)]

def breath(lo, hi, length, seed):
    """Soft noise through a low-pass whose cutoff rises and falls once."""
    rng = random.Random(seed)
    y = 0.0
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        k = math.sin(math.pi * min(1, t / length))
        fc = lo + (hi - lo) * k
        a = 1 - math.exp(-2 * math.pi * fc / RATE)
        y += a * ((rng.random() * 2 - 1) - y)
        out.append(y * k)
    return out

def write(path, samples):
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x)) * 32767)) for x in samples))

def moving(t):
    return sine(t, A5) * env(t, 0.004, 0.035)

def row(t):
    return sine(t, D5) * env(t, 0.005, 0.05)

def clicked(t):
    return sine(t, Fs5) * env(t, 0.005, 0.08) * 0.8 + sine(t - 0.06, A5) * env(t - 0.06, 0.006, 0.14)

def back(t):
    return sine(t, A5) * env(t, 0.005, 0.06) * 0.8 + sine(t - 0.06, Fs5) * env(t - 0.06, 0.006, 0.11)

def edge(t):
    return sine(t, D4, ((1, 1.0),)) * env(t, 0.006, 0.03)

def open_(t):
    # a small bowl (D5) struck softly, a fifth above it a moment later
    return bowl(t, D5, 0.012, 0.55) + 0.35 * bowl(t - 0.09, A5, 0.02, 0.4)

_switch_air = breath(200, 1400, 0.36, 23)
def switch(t):
    i = int(t * RATE)
    air = _switch_air[i] * 1.2 if i < len(_switch_air) else 0
    return air + 0.8 * sine(t - 0.14, E5) * env(t - 0.14, 0.012, 0.22)

def launch(t):
    # a low bowl (D4), its fifth after it, and one high note far off
    return bowl(t, D4, 0.05, 0.9) + 0.45 * bowl(t - 0.16, A4, 0.06, 0.7) \
        + 0.12 * sine(t - 0.32, D6) * env(t - 0.32, 0.02, 0.4)

def notify(t):
    return sine(t, D5) * env(t, 0.006, 0.3) * 0.8 + sine(t - 0.09, A5) * env(t - 0.09, 0.006, 0.3)

def boot(t):
    # D3, A3, D4, F#4 swelling in one after another (a slow strum), one bowl
    # an octave up as the mark is lit, then a far shimmer that fades
    s = 0.0
    for i, (f, g) in enumerate(((D3, 0.9), (A3, 0.7), (D4, 0.55), (Fs4, 0.4))):
        t0 = i * 0.12
        s += g * sine(t - t0, f, ((1, 1.0), (2, 0.08), (3, 0.02))) * env(t - t0, 0.9, 2.2)
    s += 0.35 * bowl(t - 0.9, D5, 0.05, 1.4)
    s += 0.06 * sine(t - 1.4, A6) * env(t - 1.4, 0.4, 0.9)
    return s

out = sys.argv[1]
write(f'{out}/moving.wav', render(0.16, moving, 0.13))
write(f'{out}/row.wav', render(0.2, row, 0.12))
write(f'{out}/clicked.wav', room(render(0.45, clicked, 0.16)))
write(f'{out}/back.wav', room(render(0.4, back, 0.12)))
write(f'{out}/edge.wav', render(0.16, edge, 0.14))
write(f'{out}/open.wav', room(render(1.1, open_, 0.15), length=0.4))
write(f'{out}/switch.wav', room(render(0.7, switch, 0.13)))
write(f'{out}/launch.wav', room(render(2.0, launch, 0.17), length=0.5))
write(f'{out}/notify.wav', room(render(0.8, notify, 0.11)))
write(f'{out}/boot.wav', room(render(4.2, boot, 0.2), length=0.8))
print('wrote', out)
