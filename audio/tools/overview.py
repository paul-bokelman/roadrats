"""Overview of a long recording: loudness over time and the loudest rises. overview.py in.mkv out.png [start seconds]"""
import subprocess, sys
import numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

SR = 22050
def load(path, start=0, seconds=None, sr=SR):
    cmd = ["ffmpeg", "-v", "error", "-ss", str(start)] + (["-t", str(seconds)] if seconds else []) + ["-i", path, "-vn", "-ac", "1", "-ar", str(sr), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32)

if __name__ == "__main__":
    src, out = sys.argv[1:3]
    x = load(src)
    hop = SR // 10
    n = len(x) // hop
    db = 10 * np.log10(np.mean(x[:n * hop].reshape(n, hop) ** 2, axis=1) + 1e-10)
    row = 600 * 10
    rows = int(np.ceil(n / row))
    fig, axes = plt.subplots(rows, 1, figsize=(20, 1.7 * rows), squeeze=False)
    for r, ax in enumerate(axes[:, 0]):
        part = db[r * row:(r + 1) * row]
        ax.plot(np.arange(len(part)) / 10 + r * 600, part, lw=.5)
        ax.set_ylim(-80, 0); ax.set_xlim(r * 600, (r + 1) * 600); ax.grid(alpha=.3)
        ax.set_xticks(range(r * 600, (r + 1) * 600 + 1, 30)); ax.tick_params(labelsize=7)
    fig.tight_layout(); fig.savefig(out, dpi=70)
    print("percentiles 5/25/50/75/95/99", np.percentile(db, [5, 25, 50, 75, 95, 99]).round(1))
    base = np.array([np.median(db[max(0, i - 50):i + 1]) for i in range(n)])
    rise = db - base
    used = np.zeros(n, bool)
    for i in np.argsort(-rise):
        if len(np.flatnonzero(used)) > 60 * 100: break
        if not used[i]:
            used[max(0, i - 50):i + 50] = True
            print(f"{i/10:.1f}s {int(i/600)}:{i/10%60:04.1f} level {db[i]:.0f} rise {rise[i]:.0f}")
