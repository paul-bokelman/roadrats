#!/usr/bin/env python3
"""Procedural sound effects and music for Road Rats.

Usage:
    python3 tools/make_audio.py              # everything
    python3 tools/make_audio.py sfx          # only sound effects
    python3 tools/make_audio.py music        # only music
    python3 tools/make_audio.py jump land_hard       # only these names

Everything is synthesized here from scratch (oscillators, Karplus-Strong plucks,
FM, filtered noise, a small Freeverb-style reverb), so it is original and
reproducible: tweak a function, re-run, and Godot re-imports the .ogg files.
Pure stdlib Python (no numpy). Needs ffmpeg on PATH or at ~/.local/bin/ffmpeg;
if that has no libvorbis, Blender does the encoding.

Output:
    godot/assets/audio/sfx/<name>.ogg       (mono; <name>_<n>.ogg are takes of one sound; LOOPS loop seamlessly)
    godot/assets/audio/ambience/<name>.ogg  (the same, for the sounds listed in AMBIENCE)
    godot/assets/audio/music/<track>.ogg    (stereo, seamless loops; stingers are one-shots)

The sounds live in two files: this one (DSP core, instruments, a Track to arrange music with, the first sounds)
and audio_sfx.py (noise bursts, loops, an engine, menu swipes). There is no music yet.

Levels: every sound is normalized to a short-term loudness target (per-sound
trim in the tables below) and peak-capped at -1 dBFS; music loops are
normalized to an RMS target with a soft limiter. A report of peak/RMS per
file is printed at the end.
"""
import functools
import math
import os
import random
import shutil
import struct
import subprocess
import sys
import tempfile
import wave
from multiprocessing import Pool
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SFX_DIR = ROOT / "godot" / "assets" / "audio" / "sfx"
AMBIENCE_DIR = ROOT / "godot" / "assets" / "audio" / "ambience"
MUSIC_DIR = ROOT / "godot" / "assets" / "audio" / "music"

SR = 44100
TAU = 2.0 * math.pi
_sin = math.sin
_exp = math.exp


# ---------------------------------------------------------------------------
# DSP core
# ---------------------------------------------------------------------------

def n_of(sec):
    return max(1, int(round(sec * SR)))


def db(x):
    return 10 ** (x / 20.0)


def midi_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


_NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def nm(name):
    """'C#4' / 'Bb3' -> midi number."""
    s = _NOTE[name[0]]
    i = 1
    while i < len(name) and name[i] in "#b":
        s += 1 if name[i] == "#" else -1
        i += 1
    return s + 12 * (int(name[i:]) + 1)


def zeros(n):
    return [0.0] * n


def as_list(v, n):
    return v if isinstance(v, list) else [float(v)] * n


def ramp(a, b, n, curve="exp"):
    """Values from a to b over n samples (exp needs a, b > 0)."""
    if n <= 1:
        return [float(b)] * n
    if curve == "exp" and a > 0 and b > 0:
        r = (b / a) ** (1.0 / (n - 1))
        out = [0.0] * n
        v = float(a)
        for i in range(n):
            out[i] = v
            v *= r
        return out
    step = (b - a) / (n - 1)
    return [a + step * i for i in range(n)]


def glide(points, n, curve="exp"):
    """Piecewise ramp through [(t_sec, value), ...]; holds the last value."""
    out = []
    for (t0, v0), (t1, v1) in zip(points, points[1:]):
        k = max(0, n_of(t1) - n_of(t0))
        out += ramp(v0, v1, k, curve)
    out += [float(points[-1][1])] * max(0, n - len(out))
    return out[:n]


def sine(freq, n, phase=0.0):
    out = [0.0] * n
    if not isinstance(freq, list):
        w = TAU * freq / SR
        for i in range(n):
            out[i] = _sin(phase + w * i)
        return out
    p = phase
    k = TAU / SR
    for i in range(n):
        out[i] = _sin(p)
        p += k * freq[i]
    return out


def tri(freq, n):
    f = as_list(freq, n)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        ph += f[i] / SR
        ph -= int(ph)
        out[i] = 4.0 * abs(ph - 0.5) - 1.0
    return out


def saw(freq, n, phase=0.0):
    """PolyBLEP band-limited sawtooth."""
    f = as_list(freq, n)
    out = [0.0] * n
    ph = phase
    for i in range(n):
        dt = f[i] / SR
        ph += dt
        if ph >= 1.0:
            ph -= 1.0
        v = 2.0 * ph - 1.0
        if ph < dt:
            t = ph / dt
            v -= t + t - t * t - 1.0
        elif ph > 1.0 - dt:
            t = (ph - 1.0) / dt
            v -= t * t + t + t + 1.0
        out[i] = v
    return out


def square(freq, n, duty=0.5):
    """PolyBLEP band-limited pulse."""
    f = as_list(freq, n)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        dt = f[i] / SR
        ph += dt
        if ph >= 1.0:
            ph -= 1.0
        v = 1.0 if ph < duty else -1.0
        # rising edge at 0
        if ph < dt:
            t = ph / dt
            v += t + t - t * t - 1.0
        elif ph > 1.0 - dt:
            t = (ph - 1.0) / dt
            v += t * t + t + t + 1.0
        # falling edge at duty
        p2 = ph - duty
        if p2 < 0:
            p2 += 1.0
        if p2 < dt:
            t = p2 / dt
            v -= t + t - t * t - 1.0
        elif p2 > 1.0 - dt:
            t = (p2 - 1.0) / dt
            v -= t * t + t + t + 1.0
        out[i] = v
    return out


def noise(n, seed=0):
    r = random.Random(seed)
    u = r.uniform
    return [u(-1.0, 1.0) for _ in range(n)]


def svf(x, fc, q=0.707, mode="lp"):
    """Cytomic/Simper state-variable filter. fc may be a list (time-varying)."""
    n = len(x)
    out = [0.0] * n
    k = 1.0 / q
    ic1 = ic2 = 0.0
    varying = isinstance(fc, list)
    lim = SR * 0.45

    def coefs(f):
        g = math.tan(math.pi * min(max(f, 10.0), lim) / SR)
        a1 = 1.0 / (1.0 + g * (g + k))
        return a1, g * a1, g * g * a1

    a1, a2, a3 = coefs(fc[0] if varying else fc)
    m = {"lp": 0, "bp": 1, "hp": 2, "notch": 3}[mode]
    for i in range(n):
        if varying and (i & 15) == 0:
            a1, a2, a3 = coefs(fc[i])
        v0 = x[i]
        v3 = v0 - ic2
        v1 = a1 * ic1 + a2 * v3
        v2 = ic2 + a2 * ic1 + a3 * v3
        ic1 = 2.0 * v1 - ic1
        ic2 = 2.0 * v2 - ic2
        if m == 0:
            out[i] = v2
        elif m == 1:
            out[i] = v1
        elif m == 2:
            out[i] = v0 - k * v1 - v2
        else:
            out[i] = v0 - k * v1
    return out


def lp1(x, fc):
    a = 1.0 - _exp(-TAU * fc / SR)
    y = 0.0
    out = [0.0] * len(x)
    for i, v in enumerate(x):
        y += a * (v - y)
        out[i] = y
    return out


def hp1(x, fc):
    lo = lp1(x, fc)
    return [a - b for a, b in zip(x, lo)]


def bp(x, fc, q=1.0):
    return svf(x, fc, q, "bp")


def env_exp(n, t60, attack=0.002):
    """Fast linear attack, then exponential decay reaching -60 dB at t60."""
    na = max(1, n_of(attack))
    out = [0.0] * n
    k = -6.9078 / (t60 * SR)
    for i in range(n):
        if i < na:
            out[i] = i / na
        else:
            out[i] = _exp(k * (i - na))
    return out


def adsr(n, a, d, s, r, gate=None):
    """Classic ADSR; gate (sec) = when release starts (default: n - release)."""
    na, nd, nr = n_of(a), n_of(d), n_of(r)
    g = n - nr if gate is None else min(n, n_of(gate))
    out = [0.0] * n
    lvl = 0.0
    for i in range(n):
        if i < g:
            if i < na:
                lvl = i / na
            elif i < na + nd:
                lvl = 1.0 - (1.0 - s) * (i - na) / nd
            else:
                lvl = s
            out[i] = lvl
        else:
            j = i - g
            out[i] = lvl * max(0.0, 1.0 - j / nr) if nr > 0 else 0.0
    return out


def fade(x, t_in=0.0, t_out=0.0):
    n = len(x)
    a, b = n_of(t_in) if t_in else 0, n_of(t_out) if t_out else 0
    for i in range(min(a, n)):
        x[i] *= i / a
    for i in range(min(b, n)):
        x[n - 1 - i] *= i / b
    return x


def mul(a, b):
    return [x * y for x, y in zip(a, b)]


def scale(a, g):
    return [x * g for x in a]


def add(*sigs):
    n = max(len(s) for s in sigs)
    out = [0.0] * n
    for s in sigs:
        for i, v in enumerate(s):
            out[i] += v
    return out


def mix_into(dst, src, start, gain=1.0):
    """Add src into dst at sample offset start (grows dst if needed)."""
    end = start + len(src)
    if end > len(dst):
        dst.extend([0.0] * (end - len(dst)))
    for i, v in enumerate(src):
        dst[start + i] += v * gain


def pad_to(x, n):
    if len(x) < n:
        x = x + [0.0] * (n - len(x))
    return x[:n]


def drive(x, amount=1.5):
    k = math.tanh(amount)
    return [math.tanh(v * amount) / k for v in x]


def peak(x):
    return max((abs(v) for v in x), default=0.0)


def normalize(x, target=0.9):
    p = peak(x)
    return scale(x, target / p) if p > 0 else x


def trim_silence(x, thresh=db(-62)):
    i = len(x)
    while i > 1 and abs(x[i - 1]) < thresh:
        i -= 1
    out = x[: min(len(x), i + n_of(0.01))]
    return fade(out, 0, 0.005)


class Reverb:
    """Small Freeverb-style stereo reverb: 4 damped combs + 2 allpasses per side."""

    COMBS = [1116, 1188, 1277, 1356, 1422, 1491]
    APS = [556, 441, 341]

    def __init__(self, room=0.8, damp=0.35, size=1.0):
        self.room, self.damp, self.size = room, damp, size

    def process(self, x):
        n = len(x)
        outs = []
        for spread in (0, 23):
            acc = [0.0] * n
            for c in self.COMBS[:4] if self.size < 0.9 else self.COMBS:
                d = int((c + spread) * self.size * SR / 44100)
                buf = [0.0] * d
                idx = 0
                filt = 0.0
                fb, dmp = self.room, self.damp
                for i in range(n):
                    o = buf[idx]
                    filt = o * (1.0 - dmp) + filt * dmp
                    buf[idx] = x[i] + filt * fb
                    acc[i] += o
                    idx += 1
                    if idx == d:
                        idx = 0
            for a in self.APS:
                d = int((a + spread) * SR / 44100)
                buf = [0.0] * d
                idx = 0
                for i in range(n):
                    b = buf[idx]
                    v = acc[i]
                    acc[i] = b - v * 0.5
                    buf[idx] = v + b * 0.5
                    idx += 1
                    if idx == d:
                        idx = 0
            outs.append(acc)
        g = 0.12
        return scale(outs[0], g), scale(outs[1], g)


def reverb_mono(x, wet=0.25, room=0.75, damp=0.4, size=0.8, tail=0.6):
    """Mono reverb for sfx (adds a little room)."""
    x = x + [0.0] * n_of(tail)
    l, r = Reverb(room, damp, size).process(x)
    return [d + wet * 0.5 * (a + b) for d, a, b in zip(x, l, r)]


# ---------------------------------------------------------------------------
# Instruments (music)
# ---------------------------------------------------------------------------

_cache = {}


def cached(fn):
    def wrap(*args, **kw):
        key = (fn.__name__, args, tuple(sorted(kw.items())))
        if key not in _cache:
            _cache[key] = fn(*args, **kw)
        return _cache[key]
    wrap.__name__ = fn.__name__
    return wrap


def ks(freq, dur, t60=1.0, bright=0.5, damp=0.5, seed=1, tail=0.08):
    """Karplus-Strong plucked string with allpass fine tuning.
    bright: excitation brightness 0..1; damp: loop averaging weight 0..0.5 (0.5 = darkest)."""
    n = n_of(dur + tail)
    period = SR / freq
    S = damp
    D = int(math.floor(period - S - 0.1))
    frac = period - S - D
    C = (1.0 - frac) / (1.0 + frac)
    rho = 10 ** (-3.0 / (t60 * freq))
    r = random.Random(seed)
    L = D + 1
    exc = [r.uniform(-1, 1) for _ in range(L)]
    # brightness: one-pole smoothing of the excitation (two passes for dark)
    a = 0.05 + 0.95 * bright
    for _ in range(2):
        y = 0.0
        for i in range(L):
            y += a * (exc[i] - y)
            exc[i] = y
    m = sum(exc) / L
    exc = [v - m for v in exc]
    pk = max(abs(v) for v in exc) or 1.0
    y = [0.0] * n
    for i in range(min(n, L)):
        y[i] = exc[i] / pk
    x1 = y1 = 0.0
    s1 = 1.0 - S
    for i in range(L, n):
        s = rho * (y[i - D] * s1 + y[i - D - 1] * S)
        o = C * s + x1 - C * y1
        x1, y1 = s, o
        y[i] = o
    # note-off damping
    off = n_of(dur)
    nr = n - off
    for i in range(off, n):
        y[i] *= max(0.0, 1.0 - (i - off) / nr) ** 2
    return y


@cached
def upright_bass(midi, dur, vel=1.0):
    f = midi_hz(midi)
    s = ks(f, dur, t60=1.6, bright=0.18, damp=0.5, seed=midi, tail=0.09)
    n = len(s)
    # finger thump + fundamental reinforcement
    th = mul(sine(f, n), env_exp(n, 0.35, 0.004))
    thump = mul(lp1(noise(n_of(0.03), midi + 7), 300), env_exp(n_of(0.03), 0.03, 0.001))
    out = add(scale(s, 0.8), scale(th, 0.45), scale(thump, 0.6))
    out = svf(out, 1400, 0.6)
    rel = adsr(n, 0.003, 0.1, 0.85, 0.09, gate=dur)
    return scale(mul(out, rel), vel)


@cached
def pizz(midi, dur, vel=1.0):
    """Pizzicato strings: a small section of bright plucks with a quick decay."""
    f = midi_hz(midi)
    t60 = 0.55 if midi < 72 else 0.4
    out = zeros(n_of(dur + 0.12))
    for j, cents in enumerate((-6, 0, 7)):
        s = ks(f * 2 ** (cents / 1200.0), dur, t60=t60, bright=0.55, damp=0.42, seed=midi * 3 + j, tail=0.12)
        mix_into(out, s, j * 40, 0.42)
    out = svf(out, 4200, 0.7)
    body = bp(out, 520, 1.2)
    out = add(out, scale(body, 0.6))
    return scale(fade(out, 0.002, 0.03), vel)


@cached
def vibes(midi, dur, vel=1.0, trem=5.2):
    f = midi_hz(midi)
    ring = min(2.6, dur + 1.4)
    n = n_of(ring)
    out = zeros(n)
    for ratio, amp, t60 in ((1.0, 1.0, 2.6), (4.0, 0.22, 0.6), (9.9, 0.05, 0.18)):
        if f * ratio > 15000:
            continue
        s = mul(sine(f * ratio, n), env_exp(n, t60, 0.002))
        mix_into(out, s, 0, amp)
    click = mul(lp1(noise(n_of(0.008), midi), 3000), env_exp(n_of(0.008), 0.008, 0.0005))
    mix_into(out, click, 0, 0.25)
    k = TAU * trem / SR
    for i in range(n):
        out[i] *= 1.0 - 0.28 * (0.5 + 0.5 * _sin(k * i))
    # damper: notes cut after dur + a little
    off = n_of(dur + 0.25)
    for i in range(off, n):
        out[i] *= _exp(-(i - off) / (0.08 * SR))
    return scale(out, vel)


@cached
def epiano(midi, dur, vel=1.0):
    """FM electric piano (1:1 modulator for the bark, plus a soft tine)."""
    f = midi_hz(midi)
    n = n_of(dur + 0.35)
    out = [0.0] * n
    kc = TAU * f / SR
    i0 = 1.2 + 1.3 * vel
    t60 = 3.2 if midi < 60 else (2.4 if midi < 72 else 1.6)
    kd = -6.9078 / (t60 * SR)
    ki = -1.0 / (0.22 * SR)
    off = n_of(dur)
    for i in range(n):
        idx = i0 * _exp(ki * i) + 0.35
        e = _exp(kd * i) * min(1.0, i / 90.0)
        if i > off:
            e *= max(0.0, 1.0 - (i - off) / (0.3 * SR))
        out[i] = _sin(kc * i + idx * _sin(kc * i)) * e
    tine = mul(sine(f * 7.0, n_of(0.08)), env_exp(n_of(0.08), 0.06, 0.001))
    mix_into(out, tine, 0, 0.08 * vel)
    return scale(out, 0.6 * (0.5 + 0.5 * vel))


@cached
def brass(midi, dur, vel=1.0, bright=1.0):
    f = midi_hz(midi)
    n = n_of(dur + 0.1)
    scoop = glide([(0, f * 0.97), (0.045, f)], n)
    out = zeros(n)
    for j, cents in enumerate((-7, 0, 6)):
        mix_into(out, saw([v * 2 ** (cents / 1200.0) for v in scoop], n, phase=j * 0.31), 0, 0.33)
    cut = [0.0] * n
    for i in range(n):
        t = i / SR
        cut[i] = 350 + (2600 * vel * bright) * (1 - _exp(-t / 0.025)) * (0.55 + 0.45 * _exp(-t / 0.2))
    out = svf(out, cut, 0.9)
    out = mul(out, adsr(n, 0.018, 0.12, 0.72, 0.09, gate=dur))
    return scale(drive(out, 1.3), vel)


@cached
def strings(midi, dur, vel=1.0, attack=0.25, trem=0.0):
    f = midi_hz(midi)
    n = n_of(dur + 0.5)
    vib = [f * (1 + 0.0035 * min(1.0, i / (0.4 * SR)) * _sin(TAU * 5.1 * i / SR)) for i in range(n)]
    out = zeros(n)
    for j, cents in enumerate((-9, 2, 10)):
        mix_into(out, saw([v * 2 ** (cents / 1200.0) for v in vib], n, phase=j * 0.37), 0, 0.33)
    out = svf(out, 2300 if midi < 64 else 3200, 0.6)
    out = hp1(out, 120)
    out = mul(out, adsr(n, attack, 0.3, 0.85, 0.45, gate=dur))
    if trem > 0:
        k = TAU * trem / SR
        for i in range(n):
            out[i] *= 0.35 + 0.65 * (0.5 + 0.5 * math.cos(k * i)) ** 2
    return scale(out, vel)


@cached
def bell(midi, dur, vel=1.0):
    """Glockenspiel / celesta-ish."""
    f = midi_hz(midi)
    n = n_of(dur + 0.6)
    out = zeros(n)
    for ratio, amp, t60 in ((1.0, 1.0, 1.4), (2.76, 0.35, 0.5), (5.4, 0.12, 0.2), (8.93, 0.05, 0.1)):
        if f * ratio < 16000:
            mix_into(out, mul(sine(f * ratio, n), env_exp(n, t60, 0.001)), 0, amp)
    return scale(out, vel * 0.7)


# --- drum kit (rendered once, reused) ---

@cached
def kick(kind="soft"):
    if kind == "soft":
        n = n_of(0.35)
        f = glide([(0, 110), (0.06, 52), (0.35, 46)], n)
        s = mul(sine(f, n), env_exp(n, 0.33, 0.002))
        c = mul(lp1(noise(n_of(0.01), 5), 1500), env_exp(n_of(0.01), 0.01, 0.0005))
        return add(s, scale(c, 0.25))
    n = n_of(0.4)
    f = glide([(0, 160), (0.04, 58), (0.4, 44)], n)
    s = mul(sine(f, n), env_exp(n, 0.38, 0.001))
    c = mul(svf(noise(n_of(0.012), 6), 3000, 0.8), env_exp(n_of(0.012), 0.012, 0.0003))
    return drive(add(s, scale(c, 0.35)), 1.6)


@cached
def snare(kind="tight"):
    n = n_of(0.25)
    tone = mul(sine(glide([(0, 240), (0.05, 185)], n), n), env_exp(n, 0.12, 0.001))
    nz = mul(svf(noise(n, 11), 5200, 0.6, "lp"), env_exp(n, 0.2, 0.001))
    nz = hp1(nz, 900)
    return add(scale(tone, 0.55), scale(nz, 0.9))


@cached
def brush(kind="tap"):
    if kind == "swish":
        n = n_of(0.32)
        e = adsr(n, 0.07, 0.1, 0.6, 0.15)
        return scale(mul(svf(noise(n, 21), 3500, 0.7, "bp"), e), 0.8)
    n = n_of(0.12)
    return mul(svf(noise(n, 22), 4000, 0.8, "bp"), env_exp(n, 0.1, 0.001))


@cached
def snap(seed=0):
    n = n_of(0.12)
    s = svf(noise(n, 31 + seed), 2600, 2.2, "bp")
    s = mul(s, env_exp(n, 0.045, 0.0004))
    body = mul(sine(1450, n), env_exp(n, 0.02, 0.0004))
    return normalize(add(s, scale(body, 0.25)), 1.0)


def _metal(n, base=1.0, seed=0):
    out = zeros(n)
    for f in (205.3, 304.4, 369.6, 522.7, 540.0, 800.0):
        mix_into(out, square(f * base, n), 0, 1 / 6)
    return out


@cached
def hat(kind="closed"):
    t = {"closed": 0.06, "foot": 0.04, "open": 0.35}[kind]
    n = n_of(t + 0.02)
    m = add(_metal(n, 1.0), scale(noise(n, 41), 0.6))
    m = svf(m, 8500, 0.7, "hp")
    m = mul(m, env_exp(n, t, 0.0005))
    return scale(m, 0.7 if kind != "foot" else 0.45)


@cached
def ride(kind="ride"):
    n = n_of(1.4)
    m = add(_metal(n, 1.18), scale(noise(n, 51), 0.25))
    m = svf(m, 5200, 0.8, "hp")
    m = mul(m, env_exp(n, 1.3, 0.001))
    ping = mul(add(sine(3150, n), scale(sine(4920, n), 0.5)), env_exp(n, 0.5, 0.001))
    return add(scale(m, 0.8), scale(ping, 0.12))


@cached
def crash():
    n = n_of(2.4)
    m = add(_metal(n, 1.35), noise(n, 61))
    m = svf(m, 4200, 0.6, "hp")
    m = lp1(m, 11000)
    return mul(m, env_exp(n, 2.2, 0.002))


@cached
def rim():
    n = n_of(0.06)
    s = add(mul(sine(1750, n), env_exp(n, 0.03, 0.0003)), scale(mul(svf(noise(n, 71), 3000, 1.5, "bp"), env_exp(n, 0.015, 0.0002)), 0.6))
    return s


@cached
def woodblock(freq=1250):
    n = n_of(0.1)
    exc = mul(noise(n, int(freq)), env_exp(n, 0.004, 0.0002))
    s = svf(exc, freq, 18, "bp")
    s2 = svf(exc, freq * 2.7, 12, "bp")
    return normalize(add(s, scale(s2, 0.3)), 1.0)


@cached
def shaker(seed=0):
    n = n_of(0.09)
    e = adsr(n, 0.02, 0.02, 0.5, 0.05)
    return mul(svf(noise(n, 81 + seed), 6500, 0.7, "hp"), e)


@cached
def timpani(midi, dur=1.6):
    f = midi_hz(midi)
    n = n_of(dur)
    fr = glide([(0, f * 1.03), (0.08, f)], n)
    s = add(sine(fr, n), scale(sine([v * 1.5 for v in fr], n), 0.35), scale(sine([v * 1.99 for v in fr], n), 0.2))
    s = mul(s, env_exp(n, dur, 0.003))
    m = mul(lp1(noise(n_of(0.05), midi), 900), env_exp(n_of(0.05), 0.05, 0.001))
    return add(s, scale(m, 0.4))


@cached
def tom(midi):
    f = midi_hz(midi)
    n = n_of(0.5)
    s = mul(sine(glide([(0, f * 1.5), (0.05, f)], n), n), env_exp(n, 0.45, 0.001))
    m = mul(lp1(noise(n_of(0.03), midi), 2000), env_exp(n_of(0.03), 0.03, 0.0005))
    return add(s, scale(m, 0.3))


# ---------------------------------------------------------------------------
# Music arrangement helpers
# ---------------------------------------------------------------------------

class Track:
    """A stereo arrangement with a dry bus and a reverb send. Times in beats."""

    def __init__(self, bpm, bars, swing=0.5, beats_per_bar=4):
        self.bpm, self.bars, self.swing, self.bpb = bpm, bars, swing, beats_per_bar
        self.spb = 60.0 / bpm
        self.length = bars * beats_per_bar * self.spb
        n = n_of(self.length + 5.0)
        self.L, self.R, self.send = zeros(n), zeros(n), zeros(n)

    def t(self, bar, beat=0.0):
        """bar + beat (beats, may be fractional) -> seconds, with swing on 8th offbeats."""
        b = beat
        whole = math.floor(b + 1e-9)
        frac = b - whole
        if abs(frac - 0.5) < 1e-6:
            frac = self.swing
        return (bar * self.bpb + whole + frac) * self.spb

    def beats(self, b):
        return b * self.spb

    def put(self, sig, sec, gain=1.0, pan=0.0, send=0.2):
        i = n_of(sec) if sec > 0 else 0
        a = (pan + 1.0) * math.pi / 4.0
        gl, gr = math.cos(a) * gain * 1.4142, math.sin(a) * gain * 1.4142
        L, R, S = self.L, self.R, self.send
        need = i + len(sig)
        if need > len(L):
            ext = [0.0] * (need - len(L))
            L.extend(ext)
            R.extend(ext)
            S.extend(ext)
        sg = send * gain
        for j, v in enumerate(sig):
            L[i + j] += v * gl
            R[i + j] += v * gr
            S[i + j] += v * sg

    def render(self, room=0.8, damp=0.4, size=1.0, wet=1.0, target_rms_db=-17.0):
        rl, rr = Reverb(room, damp, size).process(self.send)
        L = [a + wet * b for a, b in zip(self.L, rl)]
        R = [a + wet * b for a, b in zip(self.R, rr)]
        return finish_loop(L, R, n_of(self.length), target_rms_db)


def finish_loop(L, R, loop_n, target_rms_db, wrap=True):
    """Wrap everything past the loop point back to the start (seamless loop),
    normalize to an RMS target, then soft-limit peaks under -1 dBFS."""
    L, R = hp1(L, 25), hp1(R, 25)  # no DC / sub rumble
    if wrap:
        L2, R2 = L[:loop_n], R[:loop_n]
        for i in range(loop_n, len(L)):
            j = (i - loop_n) % loop_n
            L2[j] += L[i]
            R2[j] += R[i]
        L, R = L2, R2
    rms = math.sqrt(sum(a * a + b * b for a, b in zip(L, R)) / (2 * len(L)) + 1e-12)
    g = db(target_rms_db) / rms
    L, R = scale(L, g), scale(R, g)
    return soft_limit(L, db(-1.8)), soft_limit(R, db(-1.8))  # (a little headroom: ogg overshoots)


def soft_limit(x, ceil=db(-1.0), knee=db(-6.0)):
    """Transparent below the knee, smooth tanh squash above it, never over ceil."""
    span = ceil - knee
    out = [0.0] * len(x)
    for i, v in enumerate(x):
        a = abs(v)
        if a > knee:
            a = knee + span * math.tanh((a - knee) / span)
            v = a if v > 0 else -a
        out[i] = v
    return out


def walking_line(roots, tones_of, seed=3, lo=nm("A1"), hi=nm("D3")):
    """4 notes per bar: root, chord tones, chromatic approach into the next root."""
    r = random.Random(seed)
    line = []
    prev = None
    for b, root in enumerate(roots):
        nxt = roots[(b + 1) % len(roots)]
        base = root
        while base < lo:
            base += 12
        while base > lo + 11:
            base -= 12
        if prev is not None and abs(base + 12 - prev) < abs(base - prev) and base + 12 <= hi:
            base += 12
        tones = tones_of[b]
        n2 = base + r.choice([t for t in tones if t != 0])
        n3 = base + r.choice([7, 12 if base + 12 <= hi else 7, tones[-1]])
        nb = nxt
        while nb < base - 6:
            nb += 12
        while nb > base + 6:
            nb -= 12
        n4 = nb + r.choice([-1, 1, 2 if r.random() < 0.3 else -1])
        line.append([base, n2, n3, n4])
        prev = n4
    return line


# ---------------------------------------------------------------------------
# Voices (cartoon formant synthesis)
# ---------------------------------------------------------------------------

VOWELS = {  # F1, F2, F3 (Hz), gains
    "a": (800, 1200, 2600), "e": (550, 1800, 2500), "i": (300, 2200, 2900),
    "o": (480, 850, 2600), "u": (340, 750, 2400), "uh": (600, 1150, 2500), "m": (280, 1000, 2400),
}


def voice(pitch_pts, vowel_pts, dur, breath=0.08, formant_shift=1.25, seed=0, gains=(1.0, 0.5, 0.22), rough=0.0):
    """Glottal pulses (filtered saw) through 3 moving formants. pitch_pts/vowel_pts: [(t, value)]."""
    n = n_of(dur)
    f0 = glide(pitch_pts, n)
    if rough:
        r = random.Random(seed)
        jit = lp1([r.uniform(-1, 1) for _ in range(n)], 40)
        f0 = [f * (1 + rough * j * 6) for f, j in zip(f0, jit)]
    src = lp1(saw(f0, n), 3500)
    src = add(src, scale(noise(n, seed + 3), breath))
    # formant tracks (linear interpolation between vowels)
    tracks = [[], [], []]
    for (t0, v0), (t1, v1) in zip(vowel_pts, vowel_pts[1:]):
        k = max(0, n_of(t1) - n_of(t0))
        for fi in range(3):
            tracks[fi] += ramp(VOWELS[v0][fi] * formant_shift, VOWELS[v1][fi] * formant_shift, k, "lin")
    for fi in range(3):
        last = VOWELS[vowel_pts[-1][1]][fi] * formant_shift
        tracks[fi] = (tracks[fi] + [last] * n)[:n]
    out = zeros(n)
    for fi, (q, g) in enumerate(zip((5.0, 8.0, 10.0), gains)):
        mix_into(out, svf(src, tracks[fi], q, "bp"), 0, g)
    return out


# ---------------------------------------------------------------------------
# Sound effects
# ---------------------------------------------------------------------------

def step(seed):
    r = random.Random(seed)
    n = n_of(0.16)
    f = glide([(0, 140 + r.uniform(-15, 15)), (0.05, 70)], n)
    th = mul(sine(f, n), env_exp(n, 0.1, 0.002))
    pat = mul(svf(noise(n, seed), 900 + r.uniform(-150, 250), 1.2, "bp"), env_exp(n, 0.05, 0.001))
    sq = mul(svf(noise(n, seed + 50), glide([(0, 1800), (0.06, 700)], n), 3.0, "bp"), env_exp(n, 0.07, 0.008))
    return add(scale(th, 0.8), scale(pat, 0.6), scale(sq, 0.35 + r.uniform(0, 0.2)))


def sfx_jump():
    n = n_of(0.22)
    f = glide([(0, 220), (0.13, 640), (0.22, 700)], n)
    s = mul(add(sine(f, n), scale(tri(f, n), 0.3)), adsr(n, 0.005, 0.08, 0.5, 0.1))
    return add(s, scale(step(9), 0.6))


def sfx_land(hard=False):
    n = n_of(0.35 if hard else 0.25)
    f = glide([(0, 120 if hard else 150), (0.08, 45)], n)
    th = mul(sine(f, n), env_exp(n, 0.22 if hard else 0.14, 0.002))
    splat = mul(svf(noise(n, 77), glide([(0, 2500), (0.12, 500)], n), 1.5, "bp"), env_exp(n, 0.12, 0.002))
    out = add(scale(th, 1.0), scale(splat, 0.7 if hard else 0.5))
    if hard:
        out = add(out, scale(mul(lp1(noise(n, 78), 400), env_exp(n, 0.2, 0.003)), 0.6))
    return out


def sfx_impact(kind, seed):
    r = random.Random(seed)
    if kind == "soft":
        n = n_of(0.22)
        f0 = r.uniform(160, 260)
        body = mul(sine(glide([(0, f0 * 1.4), (0.03, f0)], n), n), env_exp(n, 0.12, 0.001))
        tok = mul(svf(noise(n, seed), r.uniform(700, 1100), 4.0, "bp"), env_exp(n, 0.05, 0.0005))
        return add(scale(body, 0.7), scale(tok, 0.8))
    if kind == "hard":
        n = n_of(0.45)
        body = mul(sine(glide([(0, 120), (0.05, 58)], n), n), env_exp(n, 0.3, 0.001))
        nz = mul(lp1(noise(n, seed), 1200), env_exp(n, 0.15, 0.0005))
        rattle = zeros(n)
        for k in range(5):
            t = r.uniform(0.03, 0.2)
            m = n_of(0.03)
            mix_into(rattle, mul(svf(noise(m, seed + k), r.uniform(800, 2400), 5, "bp"), env_exp(m, 0.02, 0.0003)), n_of(t), r.uniform(0.2, 0.5))
        return add(body, scale(nz, 0.7), rattle)
    if kind == "metal":
        n = n_of(0.9)
        base = r.uniform(380, 560)
        out = zeros(n)
        for ratio, amp, t60 in ((1.0, 1.0, 0.7), (2.76, 0.6, 0.45), (5.40, 0.35, 0.3), (8.93, 0.2, 0.2), (13.3, 0.1, 0.12)):
            mix_into(out, mul(sine(base * ratio * r.uniform(0.98, 1.02), n), env_exp(n, t60, 0.0005)), 0, amp)
        k = mul(lp1(noise(n_of(0.02), seed), 2000), env_exp(n_of(0.02), 0.02, 0.0003))
        return add(scale(out, 0.6), k)
    raise ValueError(kind)


def sfx_ui_hover():
    n = n_of(0.05)
    return mul(add(sine(1500, n), scale(sine(3000, n), 0.2)), env_exp(n, 0.035, 0.001))


def sfx_ui_click():
    n = n_of(0.09)
    f = glide([(0, 520), (0.04, 1150)], n)
    s = mul(sine(f, n), adsr(n, 0.002, 0.03, 0.4, 0.04))
    c = mul(svf(noise(n_of(0.006), 7), 3000, 1.0, "bp"), env_exp(n_of(0.006), 0.006, 0.0002))
    return add(s, scale(c, 0.4))


def sfx_ui_back():
    n = n_of(0.1)
    f = glide([(0, 900), (0.06, 420)], n)
    return mul(sine(f, n), adsr(n, 0.002, 0.03, 0.4, 0.05))


def sfx_ui_deny():
    out = zeros(n_of(0.35))
    for k, f in enumerate((240, 190)):
        n = n_of(0.12)
        s = lp1(add(scale(square(f, n, 0.5), 0.4), sine(f, n)), 1400)
        mix_into(out, mul(s, adsr(n, 0.005, 0.03, 0.7, 0.04)), n_of(k * 0.14))
    return out


SFX = {  # file name: (builder, loudness trim in dB)
    "footstep_1": (lambda: step(1), -12), "footstep_2": (lambda: step(2), -12),
    "footstep_3": (lambda: step(3), -12), "footstep_4": (lambda: step(4), -12),
    "jump": (sfx_jump, -8), "land": (lambda: sfx_land(False), -9), "land_hard": (lambda: sfx_land(True), -5),
    "impact_soft_1": (lambda: sfx_impact("soft", 1), -6), "impact_soft_2": (lambda: sfx_impact("soft", 2), -6),
    "impact_soft_3": (lambda: sfx_impact("soft", 3), -6),
    "impact_hard_1": (lambda: sfx_impact("hard", 11), -3), "impact_hard_2": (lambda: sfx_impact("hard", 12), -3),
    "ui_hover": (sfx_ui_hover, -20), "ui_click": (sfx_ui_click, -12), "ui_back": (sfx_ui_back, -12),
    "ui_deny": (sfx_ui_deny, -10),
}

# Loops: no fade, trim or reverb, so they wrap cleanly.
LOOPS = set()
# Sounds that go in assets/audio/ambience/ (the Ambience bus) instead of sfx/.
AMBIENCE = set()
# Sounds that get a touch of room reverb.
ROOMY = {"impact_hard_1", "impact_hard_2"}
# Hissy sounds that get their top rolled off (nothing in the game should be piercing).
SOFTEN = set()

MUSIC = {}  # track name: a builder that returns (left, right)


# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------

def short_term_rms(x, win=0.08):
    w = n_of(win)
    best = 0.0
    step = max(1, w // 4)
    for i in range(0, max(1, len(x) - w), step):
        seg = x[i:i + w]
        r = math.sqrt(sum(v * v for v in seg) / len(seg))
        best = max(best, r)
    return best or 1e-9


def finish_sfx(name, x, trim_db):
    if name in SOFTEN:
        y = svf(x if name not in LOOPS else x + x, 4800, 0.6)
        x = y if name not in LOOPS else y[len(x):]
    if name not in LOOPS:
        if name in ROOMY:
            x = reverb_mono(x, wet=0.35, room=0.7, damp=0.45, size=0.7, tail=0.5)
        x = hp1(x, 35)  # no sub rumble / DC
        x = trim_silence(x)
        x = fade(x, 0.0008, 0)
    target = db(-10.0 + trim_db)  # loudest 80 ms window
    g = target / short_term_rms(x)
    pk = peak(x)
    if pk <= 0:
        return x
    # allow up to 6 dB of soft limiting on spiky sounds (smash, pop) so they still punch
    g = min(g, db(-1.0) / pk * db(6.0))
    x = scale(x, g)
    return soft_limit(x, db(-2.4), db(-8.0)) if name not in LOOPS else scale(x, min(1.0, db(-1.0) / (pk * g)))


def ffmpeg_bin():
    for p in (shutil.which("ffmpeg"), os.path.expanduser("~/.local/bin/ffmpeg"), "/opt/homebrew/bin/ffmpeg"):
        if p and os.path.exists(p):
            return p
    sys.exit("ffmpeg not found")


@functools.lru_cache
def can_vorbis():
    """Homebrew's ffmpeg comes without libvorbis since version 8."""
    return " libvorbis " in subprocess.run([ffmpeg_bin(), "-hide_banner", "-encoders"], capture_output=True, text=True).stdout


def blender_ogg(wav, path, channels, quality):
    """The same encoder, inside Blender."""
    rate = int((64 + 16 * quality) * 1000 * (0.75 if channels == 1 else 1.0))
    code = (f"import aud; aud.Sound({wav!r}).write({str(path)!r}, {SR}, {channels}, "
            f"aud.FORMAT_S16, aud.CONTAINER_OGG, aud.CODEC_VORBIS, {rate})")
    subprocess.run(["blender", "-b", "--factory-startup", "--python-exit-code", "7", "--python-expr", code], check=True, capture_output=True)


def samples_in(path):
    raw = subprocess.run([ffmpeg_bin(), "-loglevel", "error", "-i", str(path), "-f", "s16le", "-ac", "1", "-"], capture_output=True, check=True).stdout
    return len(raw) // 2


def write_ogg(path, chans, quality, loops=False, pad=0):
    path.parent.mkdir(parents=True, exist_ok=True)
    n = len(chans[0])
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        tmp = tf.name
    with wave.open(tmp, "wb") as w:
        w.setnchannels(len(chans))
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        pack = struct.Struct("<h").pack
        for i in range(n):
            for c in chans:
                v = max(-1.0, min(1.0, c[i]))
                frames += pack(int(v * 32767))
        w.writeframes(bytes(frames))
    if can_vorbis():
        subprocess.run([ffmpeg_bin(), "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(quality), str(path)], check=True)
    else:
        blender_ogg(tmp, path, len(chans), quality)
        have = samples_in(path)
        if loops and pad < 1024 and have != n - pad:   # (Blender may drop the last 128 samples: a loop must keep its length)
            os.unlink(tmp)
            whole = [list(c[:n - pad]) for c in chans]
            return write_ogg(path, [c + c[:pad + 64] for c in whole], quality, True, pad + 64)
        if loops and have != n - pad:
            sys.exit(f"{path.name}: can't keep the loop's length without an ffmpeg that has libvorbis")
    os.unlink(tmp)


def stats(chans):
    pk = max(peak(c) for c in chans)
    rms = math.sqrt(sum(sum(v * v for v in c) for c in chans) / (len(chans) * len(chans[0])))
    return 20 * math.log10(pk + 1e-12), 20 * math.log10(rms + 1e-12), len(chans[0]) / SR


def sfx_path(name):
    return (AMBIENCE_DIR if name in AMBIENCE else SFX_DIR) / f"{name}.ogg"


def build_sfx(name):
    fn, trim = SFX[name]
    x = finish_sfx(name, fn(), trim)
    write_ogg(sfx_path(name), [x], 7 if name in LOOPS else 4, name in LOOPS)  # (loops: a finer encode keeps the seam silent)
    return name, stats([x])


def build_music(name):
    L, R = MUSIC[name]()
    write_ogg(MUSIC_DIR / f"{name}.ogg", [L, R], 1.8 if name.endswith(("_sus", "_chase")) else 2.4, True)
    return name, stats([L, R])


def main(argv):
    want = set(argv)
    jobs = []
    if not want or "sfx" in want:
        jobs += [("sfx", k) for k in SFX]
    if not want or "music" in want:
        jobs += [("music", k) for k in MUSIC]
    for w in want - {"sfx", "music"}:
        if w in SFX:
            jobs.append(("sfx", w))
        elif w in MUSIC:
            jobs.append(("music", w))
        else:
            sys.exit(f"unknown sound: {w}")
    # longest jobs first so the pool stays busy
    jobs.sort(key=lambda j: 0 if j[0] == "music" else 1)
    with Pool(min(len(jobs), os.cpu_count() or 4)) as pool:
        results = pool.map(_run, jobs, chunksize=1)
    print(f"{'name':22s} {'peak dB':>8s} {'rms dB':>8s} {'sec':>6s}")
    for kind, (name, (pk, rms, sec)) in sorted(results, key=lambda r: (r[0], r[1][0])):
        flag = "  !! clip" if pk > -0.5 else ""
        print(f"{kind[0]} {name:20s} {pk:8.1f} {rms:8.1f} {sec:6.2f}{flag}")
    total = sum(p.stat().st_size for d in (SFX_DIR, AMBIENCE_DIR, MUSIC_DIR) if d.exists() for p in d.glob("*.ogg"))
    print(f"total audio size: {total / 1e6:.1f} MB")


def _run(job):
    kind, name = job
    return kind, (build_sfx(name) if kind == "sfx" else build_music(name))


if __name__ == "__main__":
    # run as the importable module, so audio_sfx.py and the worker processes share its tables
    import make_audio
    make_audio.main(sys.argv[1:])
else:
    import audio_sfx  # noqa: E402,F401  (adds to SFX)
