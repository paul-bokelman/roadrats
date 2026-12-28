"""The workshop: cutting, cleaning, layering, looping and levelling. Sounds are float arrays, mono, 44.1 kHz."""
import glob, os, re, functools
import numpy as np
from scipy import signal, ndimage
from pyloudnorm import Meter
from listen import load, level, SR
HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "..", "src", "raw")
db = lambda d: 10 ** (d / 20)
USED = {}                     # raw file -> the sounds made from it (build.py checks CREDITS.md with it)
NOW = [""]                    # the sound being made

# ---- sources
@functools.lru_cache(12)
def _raw(path): return load(path)
def path_of(pat):
    hits = [f for f in glob.glob(RAW + "/*/*.wav") + glob.glob(RAW + "/*/*.mp3") + glob.glob(RAW + "/*/*.ogg") + glob.glob(RAW + "/*/*.flac") if re.search(pat, os.path.basename(f), re.I)]
    assert len(hits) == 1, (pat, hits)
    return hits[0]
def raw(pat):
    p = path_of(pat); USED.setdefault(os.path.basename(p), set()).add(NOW[0]); return _raw(p)
def cut(pat, a, b, fin=.004, fout=.05): return fade(raw(pat)[int(a * SR):int(b * SR)].copy(), fin, fout)
def noise_of(pat, a=None, b=None):
    """The recording's own noise: a given stretch, or its quietest half second."""
    x = raw(pat)
    if a is None:
        lv = ndimage.uniform_filter1d(level(x, .05, .01), 50); lv[lv < -85] = 0; k = int(np.argmin(lv[25:-25])) + 25
        a, b = k * .01 - .25, k * .01 + .25
    return x[max(0, int(a * SR)):int(b * SR)]

# ---- shaping
def fade(x, fin=.004, fout=.05):
    x = x.copy(); n, m = min(len(x) // 2, int(fin * SR)), min(len(x) // 2, int(fout * SR))
    if n: x[:n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    if m: x[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return x
def hp(x, f, o=2): return signal.sosfilt(signal.butter(o, f, "hp", fs=SR, output="sos"), x)
def lp(x, f, o=2): return signal.sosfilt(signal.butter(o, f, "lp", fs=SR, output="sos"), x)
def bp(x, a, b, o=2): return lp(hp(x, a, o), b, o)
def bell(x, f, gain, q=1.):
    A = 10 ** (gain / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    b = np.array([1 + al * A, -2 * c, 1 - al * A]); a = np.array([1 + al / A, -2 * c, 1 - al / A])
    return signal.lfilter(b / a[0], a / a[0], x)
def shelf(x, f, gain): return x + (db(gain) - 1) * hp(x, f, 1)              # highs up or down
def clean(x, noise, cut_db=18, over=1.6):
    """Takes a recording's own hiss out of it (soft spectral gate)."""
    n = 1024; w = dict(fs=SR, nperseg=n, noverlap=n * 3 // 4)
    if len(noise) < n: return x
    prof = np.sqrt(np.mean(np.abs(signal.stft(noise, **w)[2]) ** 2, axis=1))[:, None] * over
    X = signal.stft(np.pad(x, n), **w)[2]
    g = np.clip((np.abs(X) - prof) / (np.abs(X) + 1e-12), db(-cut_db), 1)
    g = ndimage.uniform_filter(g, (3, 5))
    y = signal.istft(X * g, **w)[1][n:n + len(x)]
    return np.pad(y, (0, len(x) - len(y)))
def unhum(x, f=60., n=6, q=30):
    for k in range(1, n + 1): b, a = signal.iirnotch(f * k, q, SR); x = signal.lfilter(b, a, x)
    return x
def pitch(x, r):
    """Faster and higher by r (tape speed)."""
    t = np.arange(0, len(x) - 1, r); return np.interp(t, np.arange(len(x)), x) if r <= 1 else np.interp(t, np.arange(len(x)), lp(x, min(20000, SR / 2.2 / r), 4))
def mix(*parts):
    """(sound, at seconds, gain dB) laid over each other; a bare sound starts at 0."""
    parts = [p if isinstance(p, tuple) else (p, 0, 0) for p in parts]
    out = np.zeros(max(len(s) + int(at * SR) for s, at, *_ in parts))
    for s, at, *g in parts: k = int(at * SR); out[k:k + len(s)] += s * db(g[0] if g else 0)
    return out
def peak(x, to=0.): return x * db(to) / (np.abs(x).max() + 1e-9)
def drive(x, amount=2.): return np.tanh(x * amount) / np.tanh(amount)
def env(n, *points):
    """A line through (seconds, value) points, n samples long."""
    t, v = zip(*points); return np.interp(np.arange(n) / SR, t, v)
def thump(f=60, f1=35, sec=.25, click=0.):
    """The weight old recordings lack: a short low drop."""
    n = int(sec * SR); t = np.arange(n) / SR; fr = f1 + (f - f1) * np.exp(-t * 22)
    y = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 5.5 / sec)
    return fade(y, .003, .03)
def rng(seed): return np.random.default_rng(seed)
def hiss(sec, seed=0, tilt=0.):
    """Noise with its spectrum tilted by `tilt` dB an octave."""
    n = int(sec * SR); X = np.fft.rfft(rng(seed).standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR); f[0] = f[1]
    y = np.fft.irfft(X * (f / 1000) ** (tilt / 6.02), n); return y / np.abs(y).max()
def room(x, sec=1.2, wet=-12, dark=2500, seed=1, pre=.02):
    n = int(sec * 1.5 * SR); ir = rng(seed).standard_normal(n) * np.exp(-6.9 * np.arange(n) / SR / sec)
    ir = hp(lp(ir, dark, 1), 120, 1); ir /= np.sqrt((ir ** 2).sum())
    return mix(x, (signal.fftconvolve(x, ir), pre, wet))
def ring(freqs, decays, gains, sec, seed=0):
    t = np.arange(int(sec * SR)) / SR; r = rng(seed)
    return sum(db(g) * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) * np.exp(-6.9 * t / d) for f, d, g in zip(freqs, decays, gains))
def pluck(f, sec, bright=.5, decay=.996, seed=0):
    """A plucked string."""
    p = SR / f; n = int(sec * SR); N = int(p); buf = lp(rng(seed).uniform(-1, 1, N), 800 + 9000 * bright, 1)
    x = np.zeros(n); x[:N] = buf; fr = p - N
    b = np.zeros(N + 3); b[N] = decay * .5 * (1 - fr); b[N + 1] = decay * .5; b[N + 2] = decay * .5 * fr
    a = np.zeros(N + 3); a[0] = 1; a[N:] -= b[N:]
    return signal.lfilter([1], a, x)

# ---- finding sounds in a recording
def events(x, gap=.12, over=12):
    lv = level(x, .02, .01); thr = max(np.percentile(lv, 15) + over, lv.max() - 38)
    on = ndimage.binary_closing(np.pad(lv > thr, 50), np.ones(max(1, int(gap * 100))))[50:-50]
    lab, _ = ndimage.label(on)
    return [(s.start * .01, s.stop * .01, lv[s].max()) for (s,) in ndimage.find_objects(lab) if s.stop - s.start > 2]
def takes(pat, *at, tail=.12, pre=.012, gate=18, low=40, after=None):
    """Cuts at the given (start, end) times, cleaned with the recording's own noise, starting on the sound."""
    out = []; nz = noise_of(pat)
    for a, b in at:
        x = raw(pat)[max(0, int((a - .06) * SR)):int((b + tail) * SR)]
        x = clean(x, nz, gate) if gate else x
        out.append(start(hp(x, low), pre, tail))
    return out
def start(x, pre=.006, tail=.05, under=30):
    """Drops what comes before the sound."""
    e = level(x, .006, .001); k = int(np.argmax(e > e.max() - under)); s = max(0, int((k * .001 - pre) * SR))
    return fade(x[s:], .003, min(tail, len(x) / SR / 3))
def end(x, under=55, tail=.05):
    """Drops the silence after it."""
    e = level(x, .02, .01); k = np.flatnonzero(e > e.max() - under)
    return fade(x[:min(len(x), int((k[-1] * .01 + tail) * SR))], 0, tail) if len(k) else x

# ---- loops
def steady(x, win=1.5, amount=1.):
    """Takes slow changes of level out, so that a loop doesn't pump."""
    e = np.sqrt(ndimage.uniform_filter1d(x ** 2, int(win * SR), mode="nearest")) + 1e-6
    return x * (np.median(e) / e) ** amount
def loop(x, sec, xf=.5, seam=None):
    """The best seamless loop of about `sec` seconds: the join is where the sound is most like itself."""
    n, f = int(sec * SR), int(xf * SR); room_ = len(x) - n - f
    assert room_ >= 0, f"too short: {len(x)/SR:.1f}s for {sec}+{xf}"
    head = x[:f]; best = (-9, n)
    lo = max(f, n - int(.12 * SR)); hi = min(len(x) - f, n + int(.12 * SR))
    c = signal.fftconvolve(x[lo:hi + f], head[::-1], "valid")
    e = np.sqrt(np.convolve(x[lo:hi + f] ** 2, np.ones(f), "valid") * (head ** 2).sum()) + 1e-9
    k = int(np.argmax(c / e)); L = lo + k; r = max(0., float((c / e)[k]))
    t = np.linspace(0, np.pi / 2, f); a, b = np.sin(t) ** 2, np.cos(t) ** 2
    g = 1 / np.sqrt(a ** 2 + b ** 2 + 2 * a * b * r)                          # equal loudness for how alike they are
    y = x[:L].copy(); y[:f] = (x[:f] * a + x[L:L + f] * b) * g
    return y

# ---- levels
_m = Meter(SR)
def kweight(x):
    for flt in _m._filters.values(): x = signal.lfilter(flt.b, flt.a, x)
    return x
def loud(x, is_loop=False):
    """Loudness as heard (LUFS scale): all of a loop; of a single sound, its loudest tenth of a second."""
    y = kweight(np.tile(x, 2) if is_loop else np.pad(x, 4410))
    if is_loop: return -0.691 + 10 * np.log10((y[len(x):] ** 2).mean() + 1e-12)
    return -0.691 + 10 * np.log10(ndimage.uniform_filter1d(y ** 2, 4410).max() + 1e-12)
def to_level(x, target, is_loop=False, ceiling=-1.5):
    x = hp(x, 22) if not is_loop else x - x.mean()
    x = x * db(target - loud(x, is_loop)); p = np.abs(x).max(); c = db(ceiling)
    if p > c:                                                                 # shave the peaks softly
        k = c * .7; a = np.abs(x); x = np.where(a > k, np.sign(x) * (k + (c - k) * np.tanh((a - k) / (c - k))), x)
    return x

# ---- revs
def straighten(x, guide, to, width=.12):
    """Holds an engine at one speed. guide: [(seconds, Hz)...], roughly where a clear line of its is; that line is
    followed and the recording is played faster and slower until it stays at `to` Hz."""
    d = 20; y = signal.resample_poly(x, 1, d); sr = SR / d; N = 2048
    f, t, S = signal.spectrogram(y, sr, nperseg=1024, noverlap=960, nfft=8 * N); A = np.abs(S)
    g = np.interp(t, *zip(*guide)); line = np.zeros(len(t))
    for i in range(len(t)):
        m = (f > g[i] * (1 - width)) & (f < g[i] * (1 + width)); w = A[m, i] ** 2; line[i] = (f[m] * w).sum() / w.sum()
    line = ndimage.gaussian_filter1d(ndimage.median_filter(line, 9), 4)
    slow = np.interp(np.arange(len(x)) / SR, t, line) / to                    # how much longer each moment has to last
    pos = np.concatenate([[0], np.cumsum(slow)])                              # sample i lands at pos[i]
    want = np.arange(0, pos[-1]); src = np.interp(want, pos, np.arange(len(pos)))
    return np.interp(src, np.arange(len(x)), x), line

def wander(x, depth=.025, seed=0, cycles=(2, 3, 5)):
    """A loop on a tape whose speed drifts by up to `depth` and is back where it began at the join: nothing in it holds one pitch."""
    n = len(x); t = np.arange(n) / n; r = rng(seed)
    w = sum(np.sin(2 * np.pi * (c * t + r.uniform())) for c in cycles) / len(cycles)
    pos = (np.cumsum(1 + depth * w) - 1) % n
    return np.interp(pos, np.arange(n + 1), np.append(x, x[0]))
def detone(x, above=150., keep=6., width=170.):
    """Takes the whistles out of a loop: above `above` Hz no narrow line is left more than `keep` dB over what lies round it."""
    n = len(x); X = np.fft.rfft(x); f = np.fft.rfftfreq(n, 1 / SR); k = max(1, int(2.7 * n / SR))       # 2.7 Hz: what an ear takes for one pitch
    P = ndimage.uniform_filter1d(np.abs(X) ** 2, k); c = P[::k]; base = ndimage.median_filter(c, int(width / 2.7) | 1, mode="nearest")
    g = np.sqrt(np.clip(base * db(keep) ** 2 / (np.maximum(c, 0) + 1e-20), 0, 1)); g = np.interp(np.arange(len(P)), np.arange(len(c)) * k, g)
    return np.fft.irfft(X * np.where(f > above, g, 1), n)

def alike(a, b):
    """How much two takes are the same recording: 1 is the same, whatever their level or start."""
    a, b = [hp(x[:int(1.5 * SR)], 150) for x in (a, b)]; n = len(a) + len(b)
    c = np.fft.irfft(np.fft.rfft(a, n) * np.conj(np.fft.rfft(b, n)), n)
    return float(np.abs(c).max() / (np.sqrt((a ** 2).sum() * (b ** 2).sum()) + 1e-12))
def distinct(xs, limit=.45):
    """The takes that are really different: old tapes were often spliced into loops, so the same sound comes round again."""
    out = []
    for x in xs:
        if all(alike(x, y) < limit for y in out): out.append(x)
    return out
