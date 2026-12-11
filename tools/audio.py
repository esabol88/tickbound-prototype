"""Renders the siege's recorded and synthesised audio into audio/sfx/ (bible: Audio direction).

    python tools/audio.py <yells dir> <crowd.ogg>        # needs numpy, scipy and soundfile

The siege's voices and drums (audio/sfx/). The voices are CC0 recordings: "Male Grunt/Yelling sounds" by HaelDB
and "Crowd Shouting/Speaking Ambience" by StarNinjas, both from OpenGameArt (credits in the README). Each is
trimmed, set back as if heard from the walls (a low-pass and a little stone echo) and evened out. A few long
cries, shifted in pitch and laid over each other, make the charge's group cry. The war drums are synthesised:
a deep skin whose pitch falls as it rings, its overtones, the slap, and the echo. The game has no music.
"""
import os
import sys
import numpy as np
import soundfile as sf
from scipy.signal import lfilter, butter, resample_poly

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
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


if __name__ == "__main__":
    siege(sys.argv[1], sys.argv[2])
