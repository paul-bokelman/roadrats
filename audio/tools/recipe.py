"""What every recipe file shares: the list of sounds (`sound`), and the helpers more than one of them uses.
Recipe files: build.py (truck, trailer, road, things, hands, stops, hero, pills) and the sounds_*.py beside it."""
import inspect, json, os, sys
from multiprocessing import Pool
import soundfile as sf
from dsp import *
OUT = os.path.join(HERE, "..", "..", "godot", "audio", "sounds")
ALL = {}
def sound(group, lufs, loop=False, top=False, kind=None, wide=False):
    """kind: (shortest, longest seconds, lowest, highest middle of the spectrum in Hz) that check.py holds it to; None: its group's.
    wide: a bed that is all round us and is played flat: saved in stereo, its right side half a loop behind its left above 250 Hz."""
    def wrap(f): ALL[f.__name__] = dict(group=group, lufs=lufs, loop=loop, make=f, kind=kind, wide=wide); return f
    return wrap
def ev(pat, *which, tail=.12, gate=18, low=40, most=None, more=0.):
    """The sounds of these numbers in a recording (survey.py shows the numbers)."""
    e = events(raw(pat)); return takes(pat, *[(e[i][0], min(e[i][1], e[i][0] + most) + more if most else e[i][1] + more) for i in which], tail=tail, gate=gate, low=low)
def body(xs, f=70, f1=38, sec=.25, gain=-3, at=.0):
    """Every take with weight under it."""
    hit = lambda x: float(np.argmax(level(x, .01, .002) > level(x, .01, .002).max() - 6)) * .002      # with the blow, not before it
    return [mix(peak(x), (thump(f * (1 + .06 * i), f1, sec), at + max(0, hit(x) - .006), gain)) for i, x in enumerate(xs)]
def each(xs, fn): return [fn(x) for x in xs]
def short(x, sec, out=.08): return fade(x[:int(sec * SR)], 0, out)
def scatter(sec, clips, per_second, seed, lo=-14, hi=0, spread=.12):
    """Small sounds strewn over a stretch that joins up with itself."""
    n = int(sec * SR); y = np.zeros(n); r = rng(seed)
    for _ in range(int(sec * per_second)):
        c = pitch(clips[r.integers(len(clips))], 1 + r.uniform(-spread, spread)) * db(r.uniform(lo, hi)); k = r.integers(n)
        idx = (k + np.arange(len(c))) % n; y[idx] += c
    return y
def strewn(x, sec, seed, piece=(.9, 2.1), xf=.12):
    """A long loop out of a short recording: pieces from anywhere in it, a little higher or lower, never two from the same spot running."""
    n, f = int(sec * SR), int(xf * SR); y = np.zeros(n); r = rng(seed); k = 0; last = -9 * SR
    while k < n:
        m = min(int(r.uniform(*piece) * SR), n - k); m = n - k if n - k - m < int(piece[0] * SR) else m
        while True:
            a = int(r.integers(0, len(x) - int((m + f) * 1.08) - 1))
            if abs(a - last) > .8 * SR: break
        last = a; c = pitch(x[a:a + int((m + f) * 1.08)], r.uniform(.94, 1.06))[:m + f]
        w = np.ones(len(c)); w[:f] = np.sin(np.linspace(0, np.pi / 2, f)); w[-f:] = np.cos(np.linspace(0, np.pi / 2, f))
        y[(k + np.arange(len(c))) % n] += c * w; k += m
    return y
def ring_noise(sec, seed, tilt, *shape):
    """Noise that joins up with itself, shaped by (Hz, dB) points."""
    n = int(sec * SR); X = np.fft.rfft(rng(seed).standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR); f[0] = f[1]
    g = (f / 1000) ** (tilt / 6.02) * db(np.interp(np.log(f), np.log([p[0] for p in shape]), [p[1] for p in shape]))
    g = g * np.clip(f / 38, 0, 1) ** 4                                       # nothing below hearing
    y = np.fft.irfft(X * g, n); return y / np.sqrt((y ** 2).mean()) * .1
def slow(n, seed, depth, *cycles):
    """A slow wave of level (dB) that joins up with itself."""
    t = np.arange(n) / n; r = rng(seed); y = sum(np.sin(2 * np.pi * (c * t + r.uniform())) for c in cycles) / len(cycles) ** .5
    return db(y * depth)

def whoosh(which, r, half=.2):
    """Cloth through the air, only the middle of the swing."""
    out = []
    for x in ev("R24_18", *which): k = int(np.argmax(level(bp(x, 200, 3000), .08, .005)) * .005 * SR); y = pitch(x[max(0, k - int(half * SR)):k + int(half * SR)], r); out.append(hp(y, 150) * np.sin(np.linspace(0, np.pi, len(y))) ** 1.3)
    return out

# ---- the air: a long loop out of a recording
def bed(pat, a, b, sec, top, xf=2., low=30): return loop(steady(lp(hp(raw(pat)[int(a * SR):int(b * SR)], low), top), 6, .6), sec, xf)

# ---- a knuckle on a painted plank
def tap(k, r, sec, top):
    x = pitch(ev("R19_09", k)[0], r); a = max(0, int((np.argmax(level(x, .004, .001)) * .001 - .003) * SR)); x = x[a:a + int(2.2 * sec * SR)]; return peak(fade(lp(x, top) * np.exp(-np.arange(len(x)) / SR * 3 / sec), .0005, sec * .4))

# ---- hero sounds: a soft low thud, then a held steel note that arrives after it. A and E only
def steel(f, sec, seed, swell=.35, bend=0., bright=.35, wob=5.2):
    """A slide guitar far away: plucked, its start hidden, trembling."""
    x = pluck(f, sec + .3, bright, .9985, seed) + .6 * pluck(f * 1.003, sec + .3, bright * .8, .9985, seed + 1)
    n = len(x); t = np.arange(n) / SR; r = 1 + bend * np.exp(-t * 3.5) + .0025 * np.sin(2 * np.pi * wob * t) * np.clip(t - .4, 0, 1); x = np.interp(np.cumsum(r), np.arange(n), x, right=0)
    x = x * env(n, (0, 0), (swell, 1), (sec * .5, .8), (sec, 0)) * (1 - .22 * np.clip(t - .2, 0, 1) * (1 + np.sin(2 * np.pi * wob * t)) / 2); return lp(hp(x, 60), 3200)
def hero(thud, notes, sec, wet=-7, seed=1):
    parts = [(thump(*thud), .02, 0), (lp(hiss(.25, seed), 260) * env(int(.25 * SR), (0, 0), (.02, 1), (.25, 0)), .02, -10)] if thud else []
    for f, at, g, kw in notes: parts.append((peak(steel(f, sec - at, int(f), **kw)), at, g))
    return end(fade(room(mix(*parts), 3.2, wet, 1900, seed), .01, 1.8), 50, .6)
A2, E2, E3, A3, E4 = 110., 82.41, 164.81, 220., 329.63
