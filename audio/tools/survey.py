"""Raw recordings at a glance: survey.py out.png REGEX... : one row each (level and spectrogram, with the sounds
found in it numbered), and per file the noise floor, the bandwidth and the times of those sounds."""
import glob, os, re, sys
import numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from scipy import signal, ndimage
from listen import load, level, SR
RAW = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "raw", "usc")

def events(x, gap=.12, over=12):
    """[start, end, peak dB] of everything that stands out of the recording's own noise."""
    lv = level(x, .02, .01); floor = np.percentile(lv, 15)
    thr = max(floor + over, lv.max() - 38)
    on = ndimage.binary_closing(np.pad(lv > thr, 50), np.ones(int(gap * 100)))[50:-50]
    lab, n = ndimage.label(on)
    return [(s.start * .01, s.stop * .01, lv[s].max()) for (s,) in ndimage.find_objects(lab) if s.stop - s.start > 2]

if __name__ == "__main__":
    files = sorted(f for f in glob.glob(RAW + "/*.wav") if any(re.search(p, os.path.basename(f), re.I) for p in sys.argv[2:]))
    fig, axes = plt.subplots(len(files), 1, figsize=(24, 2.1 * len(files)), squeeze=False)
    for ax, f in zip(axes[:, 0], files):
        x = load(f); name = os.path.basename(f)[:-4]
        fr, t, s = signal.spectrogram(x, SR, nperseg=1024, noverlap=max(0, 1024 - max(256, len(x) // 3000)))
        d = 10 * np.log10(s + 1e-13)
        ax.pcolormesh(t, fr, d, vmin=d.max() - 80, vmax=d.max(), cmap="magma", shading="auto", rasterized=True)
        ax.set_yscale("log"); ax.set_ylim(50, 16000); ax.set_xlim(0, len(x) / SR)
        lv = level(x, .02, .01); b = ax.twinx(); b.plot(np.arange(len(lv)) * .01, lv, c="cyan", lw=.5); b.set_ylim(-90, 0)
        ev = events(x)
        for i, (a, z, p) in enumerate(ev):
            if i < 60: ax.axvline(a, c="lime", lw=.5); ax.text(a, 9000, str(i), color="w", fontsize=7)
        p = 10 * np.log10(signal.welch(x, SR, nperseg=4096)[1] + 1e-14); fw = np.linspace(0, SR / 2, len(p))
        top = fw[np.flatnonzero(signal.medfilt(p, 31) > p.max() - 60)[-1]]
        ax.set_title(f"{name}  floor {np.percentile(lv,10):.0f} max {lv.max():.0f} top {top/1000:.1f}k", fontsize=8, pad=2); ax.tick_params(labelsize=6)
        ax.set_xticks(np.arange(0, len(x) / SR, max(1, round(len(x) / SR / 40))))
        print(name, f"| floor {np.percentile(lv,10):.0f} max {lv.max():.0f} top {top/1000:.1f}k |", " ".join(f"{i}:{a:.2f}-{z:.2f}({p:.0f})" for i, (a, z, p) in enumerate(ev[:45])))
    fig.tight_layout(); fig.savefig(sys.argv[1], dpi=60)
