"""Listening by numbers: a picture (level over time, log-frequency spectrogram) and statistics of a sound.
Used as a module by the other tools, or: listen.py file out.png [start] [seconds]"""
import subprocess, sys
import numpy as np
from scipy import signal
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

SR = 44100
def load(path, start=0, seconds=None, channels=1):
    cmd = ["ffmpeg", "-v", "error", "-ss", str(start)] + (["-t", str(seconds)] if seconds else []) + ["-i", str(path), "-vn", "-ac", str(channels), "-ar", str(SR), "-f", "f32le", "-"]
    x = np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(float)
    return x if channels == 1 else x.reshape(-1, channels)

def level(x, win=.05, hop=.01):
    """RMS in dBFS every `hop` seconds."""
    w, h = int(win * SR), int(hop * SR)
    p = np.concatenate([[0], np.cumsum(np.pad(x, (w // 2, w)) ** 2)])
    i = np.arange(0, max(1, len(x)), h)
    return 10 * np.log10((p[i + w] - p[i]) / w + 1e-10)

def bands(x):
    """Share of the energy, in dB under the total: sub <80, low 80-250, lowmid 250-1k, mid 1-3k, high 3-8k, air >8k."""
    f, p = signal.welch(x, SR, nperseg=min(8192, len(x)))
    edges = [0, 80, 250, 1000, 3000, 8000, SR]
    tot = p.sum() + 1e-20
    return [round(float(10 * np.log10(p[(f >= a) & (f < b)].sum() / tot + 1e-9))) for a, b in zip(edges, edges[1:])]

def centroid(x):
    f, p = signal.welch(x, SR, nperseg=min(8192, len(x)))
    return float((f * p).sum() / (p.sum() + 1e-20))

def tones(x, count=5):
    """The strongest narrow peaks, and how far they stand above their surroundings (dB): over about 15 is a clear tone."""
    n = min(16384, len(x))
    f, p = signal.welch(x, SR, nperseg=n)
    d = 10 * np.log10(p + 1e-20)
    base = signal.medfilt(d, 2 * (len(d) // 300) + 9)
    ok = (f > 60) & (f < 6000)
    peaks, _ = signal.find_peaks(np.where(ok, d, -200), distance=3)
    peaks = [k for k in peaks if d[k] - base[k] > 8]
    peaks.sort(key=lambda k: -d[k])
    return [(round(float(f[k])), round(float(d[k] - base[k]))) for k in peaks[:count]]

def picture(ax_level, ax_spec, x, title="", fmin=40, vrange=75):
    lv = level(x)
    ax_level.plot(np.arange(len(lv)) * .01, lv, lw=.8); ax_level.set_ylim(-75, 0); ax_level.set_xlim(0, len(x) / SR)
    ax_level.grid(alpha=.3); ax_level.set_title(title, fontsize=8); ax_level.tick_params(labelsize=6)
    nper = 2048 if len(x) > 8192 else 512
    f, t, s = signal.spectrogram(x, SR, nperseg=min(nper, len(x)), noverlap=int(min(nper, len(x)) * .75))
    d = 10 * np.log10(s + 1e-14)
    ax_spec.pcolormesh(t, f, d, vmin=d.max() - vrange, vmax=d.max(), shading="auto", cmap="magma", rasterized=True)
    ax_spec.set_yscale("log"); ax_spec.set_ylim(fmin, 18000); ax_spec.tick_params(labelsize=6)

if __name__ == "__main__":
    x = load(sys.argv[1], *(float(a) for a in sys.argv[3:5]))
    fig, (a, b) = plt.subplots(2, 1, figsize=(12, 6), height_ratios=[1, 2.5])
    picture(a, b, x, sys.argv[1]); fig.tight_layout(); fig.savefig(sys.argv[2], dpi=80)
    print(bands(x), round(centroid(x)), tones(x))
