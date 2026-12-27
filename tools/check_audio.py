#!/usr/bin/env python3
"""Measures the generated audio (nobody's ears needed... but they help).

    python3 tools/check_audio.py [names...]     # default: everything; exit code 1 on a problem

Decodes the .ogg files and reports peak, clipping, loudness (EBU R128 for music, loudest 80 ms for
effects), loop seams (the jump from last to first sample against the sound's own steepest steps),
spectral balance (share of energy above 6 kHz), and for music the share of energy on the notes of its
key and the strongest pulse near its written tempo.
"""
import array
import cmath
import math
import re
import subprocess
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import make_audio as M  # noqa: E402

KEYS = {}  # track: (tonic pitch class, scale "m" or "M", bpm, bars)
SCALE = {"m": {0, 2, 3, 5, 7, 8, 9, 10, 11}, "M": {0, 2, 4, 5, 7, 9, 10, 11}}


def fft(x):
    n = len(x)
    if n == 1:
        return x
    a, b = fft(x[0::2]), fft(x[1::2])
    out = [0j] * n
    for k in range(n // 2):
        t = cmath.exp(-2j * math.pi * k / n) * b[k]
        out[k], out[k + n // 2] = a[k] + t, a[k] - t
    return out


def decode(path):
    raw = subprocess.run([M.ffmpeg_bin(), "-loglevel", "error", "-i", str(path), "-f", "f32le", "-ac", "1", "-ar", "44100", "-"],
                         capture_output=True, check=True).stdout
    a = array.array("f")
    a.frombytes(raw)
    return a


def lufs(path):
    err = subprocess.run([M.ffmpeg_bin(), "-hide_banner", "-i", str(path), "-af", "ebur128=peak=true", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    tail = err[err.rfind("Summary:"):]
    return float(re.search(r"I:\s+(-?[\d.]+|-inf) LUFS", tail).group(1)), float(re.search(r"Peak:\s+(-?[\d.]+|-inf) dBFS", tail).group(1))


def spectrum(x, frames=24, size=4096):
    win = [0.5 - 0.5 * math.cos(2 * math.pi * i / size) for i in range(size)]
    acc = [0.0] * (size // 2)
    if len(x) < size:
        x = list(x) + [0.0] * (size - len(x))
    hop = max(1, (len(x) - size) // max(1, frames - 1))
    for f in range(min(frames, 1 + (len(x) - size) // hop)):
        s = fft([x[f * hop + i] * win[i] for i in range(size)])
        for k in range(size // 2):
            acc[k] += abs(s[k]) ** 2
    return acc, 44100 / size


def check(job):
    kind, name = job
    path = M.sfx_path(name) if kind == "s" else M.MUSIC_DIR / f"{name}.ogg"
    x = decode(path)
    bad = []
    integrated, pk = lufs(path)
    if pk > 0.0:
        bad.append("over 0 dBFS")
    spec, hz = spectrum(x)
    total = sum(spec) or 1e-12
    high = sum(v for k, v in enumerate(spec) if k * hz > 6000) / total
    info = ""
    loop = name in M.LOOPS or name in KEYS
    if loop:
        steps = sorted(abs(x[i + 1] - x[i]) for i in range(0, len(x) - 1, 7))
        seam, steep = abs(x[0] - x[-1]), steps[int(len(steps) * 0.995)] + 1e-6
        info += f" seam {seam / steep:4.2f}x"
        if seam > steep * 2.5:
            bad.append("loop seam jumps")
    if name in KEYS:
        tonic, mode, bpm, bars = KEYS[name]
        want = M.n_of(bars * 4 * 60.0 / bpm)
        if len(x) != want:
            bad.append(f"{len(x)} samples, wanted {want}")
        s16, h16 = spectrum(x, 20, 16384)
        on = tot = 0.0
        for k, v in enumerate(s16):
            f = k * h16
            if 160 < f < 1500:  # (below that the kick drum drowns the notes)
                m = 69 + 12 * math.log2(f / 440)
                tot += v
                if (round(m) - tonic) % 12 in SCALE[mode] and abs(m - round(m)) < 0.36:
                    on += v
        # pulse: autocorrelation of the onset envelope around the written beat
        hop = 441
        env, prev = [], 0.0
        for i in range(0, len(x) - hop, hop):
            e = math.sqrt(sum(v * v for v in x[i:i + hop:3]))
            env.append(max(0.0, e - prev))
            prev = e
        mean = sum(env) / len(env)
        env = [e - mean for e in env]

        def ac(lag):
            i, f = int(lag), lag - int(lag)
            return sum(env[j] * (env[j + i] * (1 - f) + env[j + i + 1] * f) for j in range(len(env) - i - 1))
        # (4 beats: the bar) best tempo within 8 %
        best = max((ac(4 * 60.0 / (bpm * (1 + d / 200)) * 100), bpm * (1 + d / 200)) for d in range(-16, 17))[1]
        info += f" in key {on / tot:4.0%} pulse {best:5.1f}/{bpm}"
        if on / tot < 0.75:
            bad.append("off key")
        if abs(best - bpm) > bpm * 0.012:
            bad.append("pulse is off tempo")
    if high > (0.35 if kind == "m" else 0.6):
        bad.append(f"harsh: {high:.0%} above 6 kHz")
    st = 20 * math.log10(M.short_term_rms(list(x)) + 1e-9) if kind == "s" else integrated
    return f"{kind} {name:26s} peak {pk:6.1f}  loud {st:6.1f}  >6k {high:4.0%}{info}  {'!! ' + ', '.join(bad) if bad else ''}", bad


if __name__ == "__main__":
    want = set(sys.argv[1:])
    jobs = [("m", k) for k in M.MUSIC if not want or k in want] + [("s", k) for k in M.SFX if not want or k in want]
    with Pool() as pool:
        res = pool.map(check, jobs, chunksize=1)
    for line, bad in res:
        if bad or line[0] == "m" or want or " seam" in line:
            print(line)
    n = sum(1 for _, b in res if b)
    print(f"{len(res)} files checked, {n} with problems")
    sys.exit(1 if n else 0)
