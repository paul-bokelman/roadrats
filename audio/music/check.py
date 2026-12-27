# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm", "librosa", "matplotlib"]
# ///
"""Measures every finished file and draws a sheet for each group in docs/pictures/music/. Exits 1 if anything is flagged.

    uv run audio/music/check.py [group ...]
"""
import sys

import librosa
import matplotlib
import numpy as np
import soundfile

import dsp
from tracks import TRACKS

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

STEREO = {"rare"}


def measure(path):
    x, sr = soundfile.read(path, always_2d=True)
    m = x.mean(axis=1)
    y = librosa.resample(m, orig_sr=sr, target_sr=22050)
    n = 2205 * 4   # 0.4 s
    curve = 10 * np.log10(np.mean(y[: len(y) // n * n].reshape(-1, n) ** 2, axis=1) + 1e-10)
    spectrum = np.abs(np.fft.rfft(m)) ** 2
    f = np.fft.rfftfreq(len(m), 1 / sr)
    total = spectrum[f > 40].sum()
    part = lambda a, b: 100 * spectrum[(f >= a) & (f < b)].sum() / total  # noqa: E731
    full = librosa.resample(x.T, orig_sr=sr, target_sr=dsp.SR).T
    quiet = longest = 0
    for v in curve:
        quiet = quiet + 1 if v < -50 else 0
        longest = max(longest, quiet)
    return dict(seconds=len(m) / sr, channels=x.shape[1], sr=sr, lufs=dsp.loudness(full), peak=dsp.true_peak(full),
                clipped=int(np.sum(np.abs(x) > 0.999)), silence=longest * 0.4, tempo=float(np.atleast_1d(librosa.beat.beat_track(y=y, sr=22050)[0])[0]),
                bass=part(40, 200), middle=part(200, 2000), top=part(2000, 6000), curve=curve, y=y,
                swing=np.percentile(curve, 95) - np.percentile(curve, 10), side=float(np.std(x[:, 0] - x[:, -1]) / (np.std(m) + 1e-9)),
                first=float(np.abs(m[: int(0.003 * sr)]).max()), last=float(np.abs(m[-int(0.003 * sr):]).max()), dc=float(abs(m.mean())))


def flags(t, r):
    out = []
    if r["clipped"] or r["peak"] > -0.5:
        out.append("clips")
    if abs(r["lufs"] - t.lufs) > 1:
        out.append(f"loudness {r['lufs']:.1f}, wanted {t.lufs:.0f}")
    if r["silence"] > (6 if t.group == "rare" else 2.5):
        out.append(f"silent for {r['silence']:.0f} s")
    if (r["channels"] == 2) != (t.group in STEREO):
        out.append("mono/stereo")
    if r["first"] > 0.05 or r["last"] > 0.02:
        out.append("starts or ends with a click")
    if r["dc"] > 0.005:
        out.append("off centre")
    if t.speaker != "open_air" and r["top"] > 35:
        out.append(f"harsh: {r['top']:.0f}% above 2 kHz")
    if t.group == "rare" and not 35 <= r["seconds"] <= 95 or t.group != "rare" and not 60 <= r["seconds"] <= 185:
        out.append("length")
    return out


def main():
    groups = sys.argv[1:] or list(dict.fromkeys(t.group for t in TRACKS))
    bad = 0
    dsp.PICTURES.mkdir(parents=True, exist_ok=True)
    print("id        s   ch  LUFS  peak  bpm bass/middle/top %  swing dB")
    for g in groups:
        ts = [t for t in TRACKS if t.group == g]
        fig, axes = plt.subplots(len(ts), 1, figsize=(16, 2.1 * len(ts)), squeeze=False)
        for t, ax in zip(ts, axes[:, 0]):
            r = measure(dsp.OUT / f"{t.id}.ogg")
            f = flags(t, r)
            bad += bool(f)
            line = (f"{t.id:8} {r['seconds']:4.0f} {r['channels']:2} {r['lufs']:6.1f} {r['peak']:5.1f} {r['tempo']:4.0f} "
                    f"{r['bass']:3.0f}/{r['middle']:.0f}/{r['top']:.0f}  {r['swing']:4.0f}  {'; '.join(f) or 'ok'}")
            print(line, flush=True)
            s = librosa.power_to_db(librosa.feature.melspectrogram(y=r["y"], sr=22050, n_mels=80, hop_length=1024), ref=np.max)
            ax.imshow(s, origin="lower", aspect="auto", cmap="magma", vmin=-55, vmax=0, extent=[0, r["seconds"], 0, 80])
            ax.plot(np.arange(len(r["curve"])) * 0.4, np.clip(r["curve"] * 1.3 + 90, 0, 80), color="cyan", lw=0.9)
            ax.set_title(f"{t.title}, {t.author}   |   {line}", fontsize=8, loc="left")
            ax.set_yticks([])
            ax.tick_params(labelsize=7)
        fig.tight_layout()
        fig.savefig(dsp.PICTURES / f"{g}.jpg", dpi=80, pil_kwargs={"quality": 80})
        plt.close(fig)
    print("flagged:", bad)
    return bad


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
