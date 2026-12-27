"""What prepare.py, sounds.py, check.py and demos.py share: reading, filters, speakers, loudness, writing."""
import subprocess
from pathlib import Path

import numpy as np
import pyloudnorm
import soundfile
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, resample_poly, sosfiltfilt

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
SOURCES = HERE / "sources"
OUT = ROOT / "godot" / "audio" / "music"
PICTURES = ROOT / "docs" / "pictures" / "music"
SR = 44100


def read(path, sr=SR):
    """Any audio file as float samples, shape (n, 2)."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "2", "-ar", str(sr), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


def write(path, x, quality=0.45, sr=SR):
    """Ogg Vorbis through libsndfile (Homebrew's ffmpeg has no libvorbis). In blocks: one big write can crash it."""
    path.parent.mkdir(parents=True, exist_ok=True)
    channels = 1 if x.ndim == 1 else x.shape[1]
    with soundfile.SoundFile(path, "w", sr, channels, format="OGG", subtype="VORBIS", compression_level=1 - quality) as f:
        for i in range(0, len(x), SR):
            f.write(x[i:i + SR])


def db(v):
    return 10 ** (v / 20)


def band(x, low=None, high=None, order=2):
    """Zero-phase, so the real slope is twice `order`."""
    if low:
        x = sosfiltfilt(butter(order, low, "highpass", fs=SR, output="sos"), x, axis=0)
    if high:
        x = sosfiltfilt(butter(order, high, "lowpass", fs=SR, output="sos"), x, axis=0)
    return x


def bump(x, centre, gain_db, width=0.7):
    """A soft peak (or dip) around a frequency; width in octaves."""
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = db(gain_db * np.exp(-0.5 * (np.log2(np.maximum(f, 1) / centre) / width) ** 2))
    return np.fft.irfft(np.fft.rfft(x, axis=0) * (g if x.ndim == 1 else g[:, None]), n, axis=0)


def drive(x, amount):
    """Soft, slightly lopsided saturation, oversampled so that it does not alias."""
    level = np.sqrt(np.mean(x ** 2)) + 1e-9
    y = resample_poly(x / level * 0.2 * amount, 4, 1, axis=0)
    y = np.tanh(y + 0.12) - np.tanh(0.12)
    return resample_poly(y, 1, 4, axis=0)[: len(x)]


def loudness(x):
    return pyloudnorm.Meter(SR).integrated_loudness(x)


def true_peak(x):
    return 20 * np.log10(np.abs(resample_poly(x, 4, 1, axis=0)).max() + 1e-9)


def level(x, lufs, ceiling=-1.5):
    """To one loudness; peaks that would pass the ceiling are turned down for a few milliseconds."""
    for _ in range(3):
        x = x * db(lufs - loudness(x))
        mono = np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1)
        need = np.minimum(1, db(ceiling - 0.5) / np.maximum(mono, 1e-9))
        if need.min() >= 1:
            break
        w = int(0.004 * SR)
        gain = uniform_filter1d(minimum_filter1d(need, 2 * w + 1), 2 * w + 1)
        x = x * (gain if x.ndim == 1 else gain[:, None])
    return x


def fades(x, fade_in, fade_out):
    x = x.copy()
    for n, part in ((int(fade_in * SR), "in"), (int(fade_out * SR), "out")):
        if n < 2:
            continue
        r = np.sin(np.linspace(0, np.pi / 2, n)) ** 2
        r = r if x.ndim == 1 else r[:, None]
        if part == "in":
            x[:n] *= r
        else:
            x[-n:] *= r[::-1]
    return x


def brighten(x, wanted=0.1, most=10):
    """Lifts what is above 1.8 kHz until it holds this share of the energy, by at most so many dB: old records and dark
    guitars would drown under the engine."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    e = np.abs(np.fft.rfft(x)) ** 2
    share = e[(f > 1800) & (f < 5000)].sum() / e[(f > 200) & (f < 5000)].sum()
    gain = np.clip(10 * np.log10(wanted / max(share, 1e-6)), 0, most)
    curve = db(gain / (1 + (1800 / np.maximum(f, 1)) ** 4))
    return np.fft.irfft(np.fft.rfft(x) * curve, len(x))


def trim_end(x, floor=-58):
    """Cuts what cannot be heard any more."""
    e = uniform_filter1d(np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1), SR // 5)
    return x[: np.nonzero(e > db(floor))[0][-1] + 1]


# The speakers a piece can come out of. Baked into the files: a speaker distorts what it is fed, whatever the distance
# to the listener, and a bus effect in the game would sit after the distance.
def dashboard(x):
    """An oval paper cone in a tin dashboard: no bass, little top, a honk at 1.1 kHz, a bit overdriven."""
    x = brighten(band(x, 220, 4200))
    x = drive(bump(x, 1100, 4, 0.6), 1.5)
    return band(bump(x, 420, 2, 0.4), 200, 4600)


def jukebox(x):
    """A big old cabinet with a 12 inch speaker: warm, round, a soft top."""
    x = band(bump(x, 130, 3.5, 0.6), 60, 6500, 1)
    return band(drive(x, 1.0), 55, 7500)


def transistor(x):
    """A pocket radio hanging from a parasol: all middle, thin and rattly."""
    x = brighten(band(x, 450, 3300))
    return band(drive(bump(x, 1700, 5, 0.5), 2.2), 420, 3600)


def open_air(x):
    """Nothing: the piece as it is, for the rare ones that come from nowhere."""
    return x


def tail(seconds, dark=3500, seed=1):
    """A made-up room: noise that dies away and gets darker."""
    rng = np.random.default_rng(seed)
    n = int(seconds * 1.4 * SR)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-6.9 * t / seconds)
    ir = band(ir, 180, dark, 1)
    return ir / np.sqrt(np.sum(ir ** 2))


def room(x, seconds, wet, dark=3500):
    y = np.concatenate([x, np.zeros(int(seconds * SR))]) if x.ndim == 1 else np.vstack([x, np.zeros((int(seconds * SR), 2))])
    if x.ndim == 1:
        return y + wet * fftconvolve(y, tail(seconds, dark))[: len(y)]
    return np.stack([y[:, c] + wet * fftconvolve(y[:, c], tail(seconds, dark, c + 1))[: len(y)] for c in (0, 1)], 1)
