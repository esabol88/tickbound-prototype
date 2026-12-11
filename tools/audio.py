"""Renders the game's recorded and composed audio into audio/ (bible: Audio direction).

    python tools/audio.py <yells dir> <crowd.ogg>        # needs numpy, scipy and soundfile

Two parts:
  * The siege's voices and drums (audio/sfx/). The voices are CC0 recordings: "Male Grunt/Yelling sounds" by
    HaelDB and "Crowd Shouting/Speaking Ambience" by StarNinjas, both from OpenGameArt (credits in the README).
    Each is trimmed, set back as if heard from the walls (a low-pass and a little stone echo) and evened out.
    A few long cries, shifted in pitch and laid over each other, make the charge's group cry. The war drums are
    synthesised: a deep skin whose pitch falls as it rings, its overtones, the slap, and the echo.
  * The music (audio/music/), composed here: one loop for each setting, in a mode and tempo of its own, played by
    a plucked lute (Karplus-Strong), a bowed drone, a flute, a horn, low strings and bells. Every loop's echo tail
    is folded back onto its start, so it loops without a seam.
"""
import os
import sys
import numpy as np
import soundfile as sf
from scipy.signal import lfilter, butter, resample_poly

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
SR = 44100      # music
SFX = 22050     # sound effects (the game's own synth rate)


# ---------------------------------------------------------------------------------------------------------
# Shared pieces
# ---------------------------------------------------------------------------------------------------------
def lowpass(x, hz, sr, order=2):
    b, a = butter(order, hz / (sr / 2), "low")
    return lfilter(b, a, x)


def highpass(x, hz, sr, order=2):
    b, a = butter(order, hz / (sr / 2), "high")
    return lfilter(b, a, x)


def reverb(x, sr, wet=0.25, size=1.0, damp=0.4):
    """A small Schroeder reverb: four damped combs in parallel, two all-passes after."""
    out = np.zeros_like(x)
    for ms, g in ((29.7, 0.80), (37.1, 0.78), (41.1, 0.76), (43.7, 0.74)):
        d = int(ms * size * sr / 1000)
        # comb with a one-pole low-pass in its loop: y[n] = x[n] + g * lp(y[n - d])
        a = np.zeros(d + 2); a[0] = 1; a[d] = -g * (1 - damp); a[d + 1] = -g * damp
        out += lfilter([1.0], a, x)
    for ms, g in ((5.0, 0.7), (1.7, 0.7)):
        d = int(ms * sr / 1000)
        b = np.zeros(d + 1); b[0] = -g; b[d] = 1
        a = np.zeros(d + 1); a[0] = 1; a[d] = -g
        out = lfilter(b, a, out)
    return x * (1 - wet) + out * wet * 0.25


def normalize(x, peak=0.89):
    m = np.abs(x).max()
    return x * (peak / m) if m > 0 else x


def fade(x, sr, a=0.005, r=0.02):
    n_a, n_r = int(a * sr), int(r * sr)
    x = x.copy()
    if n_a: x[:n_a] *= np.linspace(0, 1, n_a)
    if n_r: x[-n_r:] *= np.linspace(1, 0, n_r)
    return x


def write(path, x, sr):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.clip(x, -1, 1).astype(np.float32)
    # In small blocks: libsndfile's Vorbis encoder overflows its stack on a whole file at once (on Windows).
    with sf.SoundFile(path, "w", sr, 1 if x.ndim == 1 else x.shape[1], format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(x), 4096): f.write(x[i:i + 4096])
    print("wrote", os.path.relpath(path, os.path.join(OUT, "..")), "%.1f s" % (len(x) / sr))


def load_mono(path, sr):
    x, r = sf.read(path)
    if x.ndim > 1: x = x.mean(axis=1)
    if r != sr:
        from math import gcd
        g = gcd(r, sr)
        x = resample_poly(x, sr // g, r // g)
    return x


def trim(x, sr, rel=0.05, pad=0.03):
    a = np.abs(x)
    idx = np.where(a > a.max() * rel)[0]
    if not len(idx): return x
    p = int(pad * sr)
    return x[max(0, idx[0] - p):min(len(x), idx[-1] + p * 4)]


# ---------------------------------------------------------------------------------------------------------
# The siege
# ---------------------------------------------------------------------------------------------------------
def from_the_walls(x, sr, lp=3200, wet=0.3):
    """A voice heard from the wall: no hiss below 120 Hz, no sharpness above lp, a little stone echo."""
    x = highpass(x, 120, sr)
    x = lowpass(x, lp, sr)
    x = np.concatenate([x, np.zeros(int(0.35 * sr))])
    return fade(normalize(reverb(x, sr, wet=wet, size=1.1)), sr, 0.004, 0.08)


def pitch(x, factor):
    """Shift pitch (and length) by resampling: factor > 1 is higher."""
    n = int(len(x) / factor)
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)


def war_drum(rng, sr, big=True):
    t = np.arange(int(1.6 * sr)) / sr
    f0 = (58 if big else 82) * rng.uniform(0.96, 1.04)
    f = f0 * (1 + 0.9 * np.exp(-t * 28))                 # the skin's pitch falls as it rings
    ph = 2 * np.pi * np.cumsum(f) / sr
    body = np.sin(ph) * np.exp(-t * (3.2 if big else 5))
    body += 0.35 * np.sin(1.59 * ph) * np.exp(-t * 7)     # the skin's first overtone
    body += 0.15 * np.sin(2.14 * ph) * np.exp(-t * 11)
    slap = rng.standard_normal(len(t)) * np.exp(-t * 60)
    slap = lowpass(highpass(slap, 150, sr), 1800, sr) * 0.6
    x = np.tanh(1.6 * (body + slap))
    return fade(normalize(reverb(x, sr, wet=0.35, size=1.6, damp=0.55)), sr, 0.001, 0.2)


def siege(yells_dir, crowd_path):
    rng = np.random.default_rng(7)
    sfx = os.path.join(OUT, "sfx")
    files = sorted(f for f in os.listdir(yells_dir) if f.endswith(".wav"))
    clips = {}
    for f in files:
        x = trim(load_mono(os.path.join(yells_dir, f), SFX), SFX)
        clips[f] = x
    long_ = [f for f in files if "grunt" not in f and len(clips[f]) / SFX >= 0.9]
    short = [f for f in files if "grunt" not in f and 0.35 <= len(clips[f]) / SFX < 0.9]
    grunts = [f for f in files if "grunt" in f]
    for i, f in enumerate(long_[:14]):
        write(os.path.join(sfx, "holler%d.ogg" % (i + 1)), from_the_walls(clips[f], SFX), SFX)
    for i, f in enumerate(short[:10]):
        write(os.path.join(sfx, "hey%d.ogg" % (i + 1)), from_the_walls(clips[f], SFX, lp=3600, wet=0.22), SFX)
    for i, f in enumerate(grunts):
        write(os.path.join(sfx, "grunt%d.ogg" % (i + 1)), from_the_walls(clips[f], SFX, lp=4000, wet=0.15), SFX)
    # The charge's cry: five men at once, each a little higher or lower, a little late.
    for v in range(3):
        picks = rng.choice(long_, 5, replace=False)
        parts = []
        for f in picks:
            p = pitch(clips[f], rng.uniform(0.82, 1.08))
            parts.append(np.concatenate([np.zeros(int(rng.uniform(0, 0.3) * SFX)), p]))
        n = max(len(p) for p in parts)
        mix = sum(np.pad(p, (0, n - len(p))) for p in parts)
        write(os.path.join(sfx, "shout%d.ogg" % (v + 1)), from_the_walls(mix, SFX, lp=2800, wet=0.4), SFX)
    # The men behind the fighting: the crowd recording, set back, made to loop.
    c = load_mono(crowd_path, SFX)
    c = lowpass(highpass(c, 140, SFX), 3000, SFX)
    xf = int(0.8 * SFX)
    loop = c[:-xf].copy()
    loop[:xf] = loop[:xf] * np.linspace(0, 1, xf) + c[-xf:] * np.linspace(1, 0, xf)
    write(os.path.join(sfx, "crowd.ogg"), normalize(loop, 0.7), SFX)
    for v in range(3):
        write(os.path.join(sfx, "drum%d.ogg" % (v + 1)), war_drum(rng, SFX, big=True), SFX)
    for v in range(2):
        write(os.path.join(sfx, "drum_hi%d.ogg" % (v + 1)), war_drum(rng, SFX, big=False), SFX)


# ---------------------------------------------------------------------------------------------------------
# The instruments
# ---------------------------------------------------------------------------------------------------------
def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def env_adsr(n, sr, a=0.01, d=0.1, s=0.7, r=0.1):
    e = np.ones(n) * s
    na, nd, nr = int(a * sr), int(d * sr), int(r * sr)
    na = min(na, n); e[:na] = np.linspace(0, 1, na)
    nd = min(nd, max(0, n - na)); e[na:na + nd] = np.linspace(1, s, nd)
    if nr and nr < n: e[-nr:] *= np.linspace(1, 0, nr)
    return e


def lute(rng, f, dur, bright=0.5):
    """Karplus-Strong: a burst of noise ringing round a delay the length of the string."""
    n = int((dur + 1.2) * SR)
    d = max(2, int(SR / f))
    burst = rng.uniform(-1, 1, d)
    burst = lfilter([bright, 1 - bright], [1], burst)     # a softer pluck is darker
    x = np.zeros(n); x[:d] = burst
    g = 0.996
    a = np.zeros(d + 2); a[0] = 1; a[d] = -g * 0.5; a[d + 1] = -g * 0.5
    y = lfilter([1.0], a, x)
    y = highpass(y, 70, SR)
    return y * np.exp(-np.arange(n) / SR * 1.6)


def additive(f, dur, harmonics, a=0.05, r=0.3, vib=(5, 0.0, 0.3), s=1.0, bright_fall=0.0):
    n = int((dur + r) * SR)
    t = np.arange(n) / SR
    vrate, vdepth, vdelay = vib
    vibr = 1 + vdepth * np.clip((t - vdelay) / 0.4, 0, 1) * np.sin(2 * np.pi * vrate * t)
    ph = 2 * np.pi * np.cumsum(f * vibr) / SR
    y = np.zeros(n)
    for k, amp in enumerate(harmonics, start=1):
        if f * k > SR / 2.2: break
        y += amp * np.sin(k * ph) * (np.exp(-t * bright_fall * (k - 1)) if bright_fall else 1)
    return y * env_adsr(n, SR, a, 0.1, s, r)


def drone(f, dur):
    h = [1 / k for k in range(1, 14)]
    x = additive(f, dur, h, a=1.2, r=1.5, vib=(0.3, 0.003, 0))
    x += additive(f * 1.003, dur, h, a=1.4, r=1.5, vib=(0.23, 0.003, 0))   # a second bow, a hair sharp
    return lowpass(x, 900, SR) * 0.5


def flute(rng, f, dur):
    x = additive(f, dur, [1, 0.12, 0.05], a=0.06, r=0.12, vib=(5.2, 0.006, 0.25), s=0.85)
    breath = rng.standard_normal(len(x))
    breath = lowpass(highpass(breath, f * 0.8, SR), f * 3, SR) * 0.08
    return (x + breath * env_adsr(len(x), SR, 0.03, 0.1, 0.6, 0.12)) * 0.6


def horn(f, dur):
    return lowpass(additive(f, dur, [1, 0.6, 0.45, 0.3, 0.2, 0.12, 0.08], a=0.12, r=0.35,
                            vib=(4.5, 0.004, 0.4), s=0.9), 1600, SR) * 0.5


def strings(f, dur):
    h = [1 / k for k in range(1, 12)]
    return lowpass(additive(f, dur, h, a=0.03, r=0.08, vib=(5, 0.003, 0.15), s=0.8), 1400, SR) * 0.45


def bell(f, dur):
    n = int((dur + 3) * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for ratio, amp, dec in ((1, 1, 1.2), (2.76, 0.5, 2.0), (5.4, 0.25, 3.5), (8.93, 0.12, 5)):
        y += amp * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t * dec)
    return fade(y, SR, 0.002, 0.05) * 0.35


def frame_drum(rng, dur, low=True):
    n = int(1.0 * SR)
    t = np.arange(n) / SR
    f = (90 if low else 160) * (1 + 0.5 * np.exp(-t * 30))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * (9 if low else 14))
    y += lowpass(rng.standard_normal(n), 2500, SR) * np.exp(-t * 45) * 0.3
    return y * 0.5


# ---------------------------------------------------------------------------------------------------------
# The music
# ---------------------------------------------------------------------------------------------------------
MODES = {
    "dorian": [0, 2, 3, 5, 7, 9, 10], "mixolydian": [0, 2, 4, 5, 7, 9, 10], "aeolian": [0, 2, 3, 5, 7, 8, 10],
    "phrygian": [0, 1, 3, 5, 7, 8, 10],
}
RHYTHMS = [[1, 1, 1, 1], [1.5, 0.5, 1, 1], [2, 1, 1], [1, 0.5, 0.5, 2], [1, 1, 2], [0.5, 0.5, 1, 2], [3, 1]]


class Track:
    def __init__(self, bpm, bars, tonic, mode):
        self.beat = 60 / bpm
        self.bars = bars
        self.length = int(bars * 4 * self.beat * SR)
        self.tail = int(6 * SR)
        self.L = np.zeros(self.length + self.tail)
        self.R = np.zeros(self.length + self.tail)
        self.tonic, self.scale = tonic, MODES[mode]

    def note(self, degree, octave=0):
        o, d = divmod(degree, 7)
        return self.tonic + 12 * (o + octave) + self.scale[d]

    def add(self, x, beat, pan=0.0, vol=1.0):
        i = int(beat * self.beat * SR)
        if i >= len(self.L): return
        x = x[:len(self.L) - i] * vol
        self.L[i:i + len(x)] += x * np.sqrt(0.5 * (1 - pan))
        self.R[i:i + len(x)] += x * np.sqrt(0.5 * (1 + pan))

    def finish(self, wet=0.3, size=1.4):
        out = []
        for ch in (self.L, self.R):
            y = reverb(ch, SR, wet=wet, size=size, damp=0.5)
            body = y[:self.length].copy()
            body[:self.tail] += y[self.length:self.length + self.tail]   # the echo of the end, over the start
            out.append(body)
        st = np.stack(out, axis=1)
        st = np.tanh(1.2 * normalize(st, 0.95)) / np.tanh(1.2)
        return normalize(st, 0.85)


def melody(rng, bars, lo=0, hi=9, start=4):
    """A tune of 4-bar phrases, A A' B A'', each note a scale degree: returns [(beat, length, degree)]."""
    def phrase(seed_deg, end_deg):
        out, deg, b = [], seed_deg, 0
        for bar in range(4):
            r = RHYTHMS[rng.integers(len(RHYTHMS))] if bar < 3 else [2, 2]
            for k, ln in enumerate(r):
                if bar == 3 and k == len(r) - 1: deg = end_deg
                out.append((b, ln, deg)); b += ln
                step = rng.choice([-2, -1, -1, 1, 1, 2, 0, 3, -3], p=[.12, .2, .0, .2, .0, .12, .16, .1, .1])
                deg = int(np.clip(deg + step, lo, hi))
        return out
    a = phrase(start, 4)
    a2 = a[:-2] + phrase(a[-3][2], 1)[-2:]
    b = phrase(start + 2, 4)
    a3 = a[:-2] + [(a[-2][0], a[-2][1], 2), (a[-1][0], a[-1][1], 0)]
    tune = []
    for k, ph in enumerate((a, a2, b, a3)):
        for (bt, ln, d) in ph: tune.append((k * 16 + bt, ln, d))
    reps = bars // 16
    return [(r * 64 + bt, ln, d) for r in range(reps) for (bt, ln, d) in tune]


def arpeggio(t, rng, chords, octave, pattern, vol, pan=-0.3, bright=0.45, every=0.5):
    for bar in range(t.bars):
        root = chords[bar % len(chords)]
        for k, idx in enumerate(pattern):
            deg = root + [0, 2, 4, 7][idx]
            t.add(lute(rng, hz(t.note(deg, octave)), every * t.beat), bar * 4 + k * every, pan, vol)


def compose(name, rng):
    if name == "title":     # stately: D dorian, lute and drone, the flute takes the tune
        t = Track(72, 32, 50, "dorian")
        chords = [0, 0, 6, 3, 0, 3, 6, 4]
        arpeggio(t, rng, chords, -1, [0, 1, 2, 3, 2, 1, 0, 1], 0.45)
        for bar in range(0, t.bars, 4):
            t.add(drone(hz(t.note(0, -2)), 4 * 4 * t.beat), bar * 4, 0, 0.5)
            t.add(drone(hz(t.note(4, -2)), 4 * 4 * t.beat), bar * 4, 0.2, 0.3)
        for (bt, ln, d) in melody(rng, 32):
            if bt >= 16: t.add(flute(rng, hz(t.note(d, 0)), ln * t.beat), bt, 0.25, 0.55)
        for bar in range(t.bars): t.add(frame_drum(rng, 1), bar * 4, 0, 0.35)
        return t.finish(0.32, 1.5)
    if name == "camp":      # the days in the fortress: warm, G mixolydian, the lute alone with a quiet drone
        t = Track(88, 32, 55, "mixolydian")
        chords = [0, 6, 3, 0, 0, 4, 6, 0]
        arpeggio(t, rng, chords, -1, [0, 2, 1, 2, 3, 2, 1, 2], 0.38, pan=-0.35, bright=0.4)
        for (bt, ln, d) in melody(rng, 32, start=2):
            t.add(lute(rng, hz(t.note(d, 0)), ln * t.beat, 0.6), bt, 0.3, 0.5)
        for bar in range(0, t.bars, 8):
            t.add(drone(hz(t.note(0, -2)), 8 * 4 * t.beat), bar * 4, 0, 0.3)
        for bar in range(t.bars):
            t.add(frame_drum(rng, 1, low=True), bar * 4, 0, 0.18)
            t.add(frame_drum(rng, 1, low=False), bar * 4 + 2.5, 0.1, 0.1)
        return t.finish(0.25, 1.2)
    if name == "road":      # beyond the gates: A aeolian, a flute over a drone, far apart
        t = Track(66, 32, 57, "aeolian")
        for bar in range(0, t.bars, 4):
            t.add(drone(hz(t.note(0, -2)), 4 * 4 * t.beat), bar * 4, -0.1, 0.45)
            t.add(drone(hz(t.note(4, -2)), 4 * 4 * t.beat), bar * 4, 0.1, 0.25)
        tune = melody(rng, 32, start=4)
        for (bt, ln, d) in tune:
            if (bt // 16) % 2 == 0: t.add(flute(rng, hz(t.note(d, 0)), ln * t.beat), bt, 0.2, 0.55)
        for bar in range(0, t.bars, 2):
            t.add(lute(rng, hz(t.note([0, 5, 3, 4][(bar // 2) % 4], -1)), 2 * t.beat, 0.35), bar * 4, -0.3, 0.35)
        return t.finish(0.38, 1.7)
    if name == "depths":    # the cellar and the delve: E phrygian, slow, a low drone and bells in the dark
        t = Track(52, 16, 52, "phrygian")
        for bar in range(0, t.bars, 4):
            t.add(drone(hz(t.note(0, -2)), 4 * 4 * t.beat), bar * 4, 0, 0.55)
        for bar in range(t.bars):
            if bar % 2 == 0: t.add(bell(hz(t.note([0, 1, 4, 3][(bar // 2) % 4], 1)), 2), bar * 4 + 1, 0.4, 0.35)
            if bar % 4 == 3: t.add(lute(rng, hz(t.note(1, -1)), 3 * t.beat, 0.3), bar * 4 + 2.5, -0.4, 0.3)
        return t.finish(0.5, 2.0)
    if name == "siege":     # the war board: D phrygian, low strings driving, horns calling; the drums are the board's
        t = Track(96, 16, 50, "phrygian")
        riff = [0, 0, 0, 1, 0, 0, -1, 0]
        for bar in range(t.bars):
            shift = [0, 0, 5, 6][(bar // 2) % 4] if bar >= 8 else 0
            for k, d in enumerate(riff):
                t.add(strings(hz(t.note(d + shift, -2)), 0.45 * t.beat), bar * 4 + k * 0.5, -0.2, 0.45)
        for bar in range(0, t.bars, 4):
            t.add(drone(hz(t.note(0, -3)), 4 * 4 * t.beat), bar * 4, 0, 0.35)
        calls = [(0, 3, 4), (3, 1, 3), (4, 4, 4), (8, 2, 6), (10, 2, 5), (12, 4, 4)]
        for rep in (0, 32):
            for (bt, ln, d) in calls:
                t.add(horn(hz(t.note(d, -1)), ln * t.beat), rep + 16 + bt, 0.25, 0.5)
        return t.finish(0.3, 1.5)
    raise ValueError(name)


def music():
    for i, name in enumerate(["title", "camp", "road", "depths", "siege"]):
        rng = np.random.default_rng(100 + i)
        write(os.path.join(OUT, "music", name + ".ogg"), compose(name, rng), SR)


if __name__ == "__main__":
    if len(sys.argv) >= 3:
        siege(sys.argv[1], sys.argv[2])
    music()
