# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm", "librosa", "matplotlib"]
# ///
"""Two mixes that show how the music should behave in the game, with a picture of each, in docs/pictures/music/.

    uv run audio/music/demos.py

The engine and the desert are rough stand-ins made here: the real ones are the sound effects' work.
"""
import librosa
import matplotlib
import numpy as np
import soundfile
from scipy.ndimage import uniform_filter1d
from scipy.signal import resample_poly

import dsp

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

SR = dsp.SR


def load(name):
    x, sr = soundfile.read(dsp.OUT / f"{name}.ogg")
    return resample_poly(x, SR // sr, 1, axis=0) if sr != SR else x


def noise(n, low, high, seed, slope=1.0):
    rng = np.random.default_rng(seed)
    f = np.fft.rfftfreq(n, 1 / SR)
    shape = np.where((f > low) & (f < high), np.maximum(f, 1) ** -slope, 0)
    x = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(len(f))), n)
    return x / x.std()


def line(n, points):
    """A level in dB over time, from (second, dB) points, as a factor."""
    return dsp.db(np.interp(np.arange(n) / SR, *zip(*points)))


def pan(x, side):
    """side: -1 left to 1 right."""
    a = (side + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], axis=1) * np.sqrt(2)


def desert(n, seed=1):
    return np.stack([noise(n, 30, 1800, seed + c, 1.1) * (1 + 0.4 * noise(n, 0.03, 0.2, seed + 5, 0)).clip(0.3, 2) for c in (0, 1)], axis=1)


def engine(n):
    t = np.arange(n) / SR
    f = 31 + 1.5 * np.sin(t * 0.5) + 0.8 * np.sin(t * 1.7)
    p = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * p + k * k) / k ** 1.1 for k in range(1, 10))
    return dsp.band(x / x.std() + 0.4 * noise(n, 60, 700, 3, 1.2), 40, 900)


def place(track, at, piece, gain=None):
    """Adds piece into track at a second."""
    k = int(at * SR)
    m = min(len(piece), len(track) - k)
    track[k:k + m] += piece[:m] * (1 if gain is None else gain[:m])


def radio_retune():
    """In the cab: click, static, a station comes in, a turn of the dial, another in the middle of its song, off."""
    n = 45 * SR
    r = np.zeros(n)
    hiss = np.tile(load("static"), 6)[:n]
    place(r, 1.0, load("switch"))
    level = line(n, [(0, -80), (1.0, -80), (1.5, 0), (5.2, 0), (6.4, -16), (19.0, -16), (19.2, 2), (20.8, 2), (21.8, -18), (34, -18), (36, -4), (38.5, -6), (40, -18), (43, -18), (43.05, -80), (45, -80)])
    r += hiss * level * 1.6
    # The station fades in with the static's leaving; it has been playing all along.
    old = load("old_4")[40 * SR:]
    place(r, 4.8, old[: int(14.4 * SR)] * line(int(14.4 * SR), [(0, -50), (0.4, -26), (0.9, -14), (1.6, 0), (14.2, 0), (14.4, -50)]))
    place(r, 19.0, load("tune_2") * 1.2)
    twang = load("twang_1")[62 * SR:]
    # From 34 to 40 s the truck is in a canyon: the station sinks into the static and comes back.
    place(r, 20.7, twang[: int(22.32 * SR)] * line(int(22.32 * SR), [(0, -50), (0.5, -12), (1.1, 0), (13.3, 0), (15.3, -11), (16.2, -7), (17.5, -13), (19.3, 0), (22.3, 0), (22.32, -80)]))
    place(r, 43.0, load("switch"))
    out = pan(r, 0.25) * dsp.db(-6) + dsp.level(pan(engine(n), 0) + 0.35 * desert(n), -27, -3)
    return out


def walk_up_to_diner():
    """From 40 m to the counter in 30 s: a far tinny tune, then its bass, then the room."""
    n = 30 * SR
    t = np.arange(n) / SR
    song = load("diner_1")[: n]
    far = np.interp(t, [0, 21, 24, 30], [40, 7, 4, 2.5])
    inside = np.clip((t - 20) / 3.0, 0, 1)          # the doorway
    gain = np.minimum(1, (4.5 / far) ** 0.8) * dsp.db(-4 - 2 * (1 - inside))
    dark = dsp.band(song, 180, 900, 1)                 # through the walls
    mid = dsp.band(song, 110, 2600, 1)                 # through the open door
    near = np.interp(t, [0, 14, 21], [0.0, 0.7, 1.0])
    wet = dsp.room(song, 0.5, 0.35, 4000)[:n]
    dry = dark * (1 - near) * 1.3 + mid * near
    x = (dry * 1.5 * (1 - inside) + (0.85 * song + 0.35 * wet) * inside) * gain
    outdoors = desert(n) * dsp.db(-39) * (1 - 0.7 * inside)[:, None]
    steps = np.zeros(n)
    rng = np.random.default_rng(4)
    for k in np.arange(0.5, 27, 0.56):
        m = int(0.11 * SR)
        s = dsp.band(rng.standard_normal(m) * np.exp(-np.arange(m) / m * 6), 200 if k < 21 else 90, 3000 if k < 21 else 700)
        place(steps, k + rng.uniform(-0.03, 0.03), s * 0.05)
    side = np.interp(t, [0, 20, 30], [0.15, 0.3, 0.5])
    a = (side + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], axis=1) * np.sqrt(2) + outdoors + steps[:, None]


def picture(name, x, notes):
    y = librosa.resample(x.mean(axis=1), orig_sr=SR, target_sr=22050)
    s = librosa.power_to_db(librosa.feature.melspectrogram(y=y, sr=22050, n_mels=96, hop_length=256), ref=np.max)
    e = 10 * np.log10(uniform_filter1d(x.mean(axis=1) ** 2, SR // 2)[:: SR // 10] + 1e-9)
    fig, (a, b) = plt.subplots(2, 1, figsize=(15, 7), gridspec_kw=dict(height_ratios=[3, 1]), sharex=True)
    end = len(x) / SR
    a.imshow(s, origin="lower", aspect="auto", cmap="magma", vmin=-65, vmax=0, extent=[0, end, 0, 96])
    a.set_yticks([0, 24, 48, 72, 95], [f"{f:.0f} Hz" for f in librosa.mel_frequencies(n_mels=96, fmax=11025)[[0, 24, 48, 72, 95]]])
    for at, text in notes:
        a.axvline(at, color="white", lw=0.6, alpha=0.6)
        a.text(at + 0.15, 90, text, color="white", fontsize=8, va="top", rotation=0)
    b.plot(np.arange(len(e)) / 10, e, color="black", lw=1)
    b.set_ylabel("level, dBFS")
    b.set_ylim(-55, -5)
    b.grid(alpha=0.3)
    a.set_title(f"{name}: {dsp.loudness(x):.1f} LUFS, peak {dsp.true_peak(x):.1f} dBTP", loc="left")
    fig.tight_layout()
    fig.savefig(dsp.PICTURES / f"{name}.jpg", dpi=85, pil_kwargs={"quality": 82})
    print(name, f"{dsp.loudness(x):.1f} LUFS, peak {dsp.true_peak(x):.1f}", [round(float(v)) for v in e[::20]])


def main():
    dsp.PICTURES.mkdir(parents=True, exist_ok=True)
    for name, x, notes in (
        ("radio_retune", radio_retune(), [(1, "on: static"), (4.8, "a station\nfades in"), (19, "the dial\nturns"), (21, "another, in the\nmiddle of its song"), (34, "a canyon"), (39, "out of it"), (43, "off")]),
        ("walk_up_to_diner", walk_up_to_diner(), [(0, "40 m: only the\nmiddle of it"), (14, "15 m"), (20.5, "the door"), (24, "inside: bass\nand the room")]),
    ):
        x = x * min(1, dsp.db(-1.5) / np.abs(x).max())
        soundfile.write(dsp.PICTURES / f"{name}.wav", x, SR, subtype="PCM_16")
        picture(name, x, notes)


if __name__ == "__main__":
    main()
