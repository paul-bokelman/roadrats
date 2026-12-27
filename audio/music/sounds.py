# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm"]
# ///
"""The radio's own noises: static, the whistle of the dial, the switch, and the hosts, who talk nonsense.

    uv run audio/music/sounds.py

The hosts are a public domain LibriVox reading, cut into syllables, shuffled and changed in pitch. Whisper hears a different guess in each, none of them sure (listen for accidental swearing
after changing a seed: it has happened).
Behind each is a scrap of a record from that station.
"""
import urllib.request

import numpy as np
from scipy.ndimage import uniform_filter1d
from scipy.signal import find_peaks, resample_poly

import dsp
from prepare import source
from tracks import TRACKS

SR = dsp.SR
VOICE = "https://archive.org/download/story_pony_express_rm_librivox/storyofponyexpress_2_bradley_64kb.mp3"
STATIC_LUFS = -30.0


def loop_noise(n, low, high, rng):
    """Noise that repeats without a seam: made of whole waves."""
    f = np.fft.rfftfreq(n, 1 / SR)
    shape = np.where((f > low) & (f < high), 1 / np.sqrt(np.maximum(f, 1)), 0) * rng.normal(1, 0.3, len(f))
    x = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(len(f))), n)
    return x / x.std()


def static(seconds, seed):
    """What the dial gives between stations: hiss that breathes, with small crackles."""
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    breath = 1 + 0.35 * loop_noise(n, 0.1, 1.5, rng).clip(-2, 2) / 2
    x = loop_noise(n, 250, 4200, rng) * breath
    for _ in range(int(seconds * 5)):
        k, w = rng.integers(0, n), rng.integers(20, 250)
        x[(k + np.arange(w)) % n] += rng.standard_normal(w) * np.exp(-np.arange(w) / w * 4) * rng.uniform(1, 5)
    return x


def whistle(seconds, path):
    """Two carriers beating: a tone that dives to nothing as the dial meets the station. path: (time 0..1, Hz) points."""
    n = int(seconds * SR)
    t = np.linspace(0, 1, n)
    f = uniform_filter1d(np.interp(t, *zip(*path)), int(0.05 * SR))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.25 * np.sin(4 * np.pi * np.cumsum(f) / SR), f


def save(name, x, lufs, fade=(0.005, 0.03)):
    x = dsp.fades(x, *fade)
    long = np.tile(x, int(np.ceil(1.0 * SR / len(x))) + 1) if len(x) < SR else x
    x = x * dsp.db(lufs - dsp.loudness(long))
    peak = np.abs(x).max()
    x = x * min(1, dsp.db(-2) / peak)
    x = resample_poly(x, 1, 2)
    dsp.write(dsp.OUT / f"{name}.ogg", x, sr=SR // 2)
    print(f"{name:14} {len(x) / (SR // 2):5.2f} s  peak {20 * np.log10(np.abs(x).max()):.1f}")


def tuning(seed, seconds, path, scraps):
    """A turn of the dial: static, the whistle, and half a second of other stations going by."""
    rng = np.random.default_rng(seed)
    x = static(seconds, seed) * 0.5
    w, f = whistle(seconds, path)
    x += w * 0.5 * np.clip(f / 500, 0, 1) * np.clip(1.3 - f / 3200, 0, 1)
    for at, length, scrap in scraps:
        k, n = int(at * SR), int(length * SR)
        piece = scrap[int(rng.integers(20, 60) * SR):][:n]
        hump = np.sin(np.linspace(0, np.pi, n)) ** 2
        x[k:k + n] = x[k:k + n] * (1 - 0.6 * hump) + piece / piece.std() * 0.9 * hump
    return dsp.dashboard(x)


def syllables(x):
    """Cuts a reading where it dips: pieces of 0.1 to 0.3 s."""
    e = uniform_filter1d(np.abs(x), int(0.02 * SR))
    loud = np.percentile(e, 85)
    out, start = [], 0
    dips = find_peaks(-e, distance=int(0.06 * SR), prominence=loud * 0.15)[0]
    for d in dips:
        if 0.1 * SR < d - start < 0.3 * SR and e[start:d].max() > loud * 0.7:
            out.append(x[start:d])
        start = d
    return out


def talk(pool, rng, plan, pitch):
    """Nonsense with the tune of speech: phrases of n syllables that fall at the end. plan: [(syllables, pause)]."""
    out = []
    for count, pause in plan:
        line = np.zeros(0)
        for i in range(count):
            s = pool[rng.integers(len(pool))]
            if rng.random() < 0.35:
                s = s[::-1]   # a few backwards: nothing left to understand
            lilt = pitch * (1.10 - 0.22 * i / max(count - 1, 1) + rng.uniform(-0.05, 0.05))
            s = np.interp(np.arange(0, len(s), lilt), np.arange(len(s)), s)
            s = dsp.fades(s / (np.sqrt(np.mean(s ** 2)) + 1e-9), 0.012, 0.02)
            lap = int(0.015 * SR) if len(line) else 0
            line = np.concatenate([line[: len(line) - lap], line[len(line) - lap:] + s[:lap], s[lap:]])
        out += [line, np.zeros(int(pause * SR))]
    return np.concatenate(out)


def host(voice, bed, bed_db):
    """The host over the end of a record, which comes up again when he stops."""
    n = len(voice) + int(1.6 * SR)
    v = np.concatenate([np.zeros(int(0.5 * SR)), voice, np.zeros(n)])[:n]
    b = bed[:n] / bed[:n].std()
    duck = uniform_filter1d((uniform_filter1d(np.abs(v), int(0.3 * SR)) > 0.05).astype(float), int(0.4 * SR))
    return dsp.fades(dsp.dashboard(v / v.std() + b * dsp.db(bed_db) * (1 - 0.6 * duck) + 0.03 * static(n / SR + 0.1, 9)[:n]), 0.2, 0.9)


def main():
    raw = {t.id: dsp.read(source(t)).mean(axis=1) for t in TRACKS if t.id in ("old_4", "old_6", "twang_3", "twang_4", "night_1", "night_6")}
    save("static", dsp.band(static(9, 1), 250, 4200), STATIC_LUFS, (0, 0))
    save("tune_1", tuning(2, 1.5, [(0, 2600), (0.45, 60), (0.55, 60), (1, 1500)], [(0.45, 0.5, raw["night_1"])]), -22)
    save("tune_2", tuning(3, 1.8, [(0, 900), (0.3, 40), (0.6, 2400), (0.9, 80), (1, 30)], [(0.3, 0.45, raw["old_6"]), (1.0, 0.4, raw["twang_3"])]), -22)
    save("tune_3", tuning(4, 1.2, [(0, 1800), (0.7, 200), (1, 40)], [(0.25, 0.4, raw["old_4"])]), -22)
    rng = np.random.default_rng(5)
    t = np.arange(int(0.12 * SR)) / SR
    click = rng.standard_normal(len(t)) * np.exp(-t * 900) + 0.6 * np.sin(2 * np.pi * 180 * t) * np.exp(-t * 60)
    save("switch", dsp.band(click, 120, 5000, 1), -26)

    path = dsp.SOURCES / "voice-pony-express.mp3"
    if not path.exists():
        path.write_bytes(urllib.request.urlopen(urllib.request.Request(VOICE, headers={"User-Agent": "Mozilla/5.0"}), timeout=180).read())
    pool = syllables(dsp.band(dsp.read(path).mean(axis=1)[60 * SR:300 * SR], 90, 6000))
    print(len(pool), "syllables")
    s = lambda k: np.random.default_rng(k)  # noqa: E731
    # An old man in a hurry; a man who has all day; a man who has not slept since Tuesday.
    save("host_old_1", host(talk(pool, s(11), [(7, 0.25), (4, 0.2), (9, 0.1)], 1.18), raw["old_6"][30 * SR:], -9), -19)
    save("host_old_2", host(talk(pool, s(12), [(5, 0.35), (11, 0.1)], 1.18), raw["old_4"][82 * SR:], -9), -19)
    save("host_twang_1", host(talk(pool, s(13), [(4, 0.6), (6, 0.1)], 0.84), raw["twang_4"][20 * SR:], -9), -19)
    save("host_twang_2", host(talk(pool, s(24), [(3, 0.5), (3, 0.6), (5, 0.1)], 0.84), raw["twang_3"][60 * SR:], -9), -19)
    save("host_night_1", host(talk(pool, s(15), [(5, 0.9), (2, 1.0), (6, 0.1)], 0.70), raw["night_6"][60 * SR:], -10), -19)
    save("host_night_2", host(talk(pool, s(16), [(3, 1.1), (7, 0.1)], 0.70), raw["night_1"][110 * SR:], -10), -19)


if __name__ == "__main__":
    main()
