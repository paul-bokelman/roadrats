"""More sound effects for make_audio.py (loaded by it; run make_audio.py, not this file).

Helpers for loops and engines, and menu swipes. To add one: a builder, then a line
in the SFX.update table at the end. A loop is also named in LOOPS in make_audio.py.
"""
import math
import random

import make_audio as M
from make_audio import *  # noqa: F401,F403  (the DSP core)
from make_audio import _exp, _sin


def burst(ms, fc, q, seed, t60=None, mode="bp"):
    """A short filtered noise burst."""
    n = n_of(ms / 1000.0)
    return mul(svf(noise(n, seed), fc, q, mode), env_exp(n, t60 or ms / 1200.0, 0.0006))


def thump(f0, f1, t60, dur=None):
    n = n_of(dur or t60 * 1.2)
    return mul(sine(glide([(0, f0), (0.04, f1)], n), n), env_exp(n, t60, 0.0015))


def periodic_noise(L, seed):
    """Noise whose filtered version loops: the caller filters noise + itself and keeps the 2nd copy."""
    x = noise(L, seed)
    return x + x


def loop_filter(L, seed, fc, q=0.707, mode="lp"):
    """Filtered noise that loops with no seam at all (the filter has settled into the period)."""
    return svf(periodic_noise(L, seed), fc, q, mode)[L:]


def lfo(L, cycles, lo, hi, phase=0.0):
    """Sine between lo and hi doing a whole number of cycles over the loop."""
    k = TAU * cycles / L
    return [lo + (hi - lo) * (0.5 + 0.5 * _sin(phase + k * i)) for i in range(L)]


# --- Engines --------------------------------------------------------------------------

def engine(fire_hz, seconds, bright, seed, rough=0.3):
    """Four-cylinder putter as an exact loop: every cylinder fires with its own strength."""
    L = n_of(seconds)
    cyc = max(4, int(round(fire_hz * seconds / 4)) * 4)
    r = random.Random(seed)
    power = [1.0, 0.82, 0.93, 0.76]
    jit = [r.uniform(-0.05, 0.05) for _ in range(cyc)]
    exc = zeros(L)
    hiss = noise(L, seed + 1)
    for c in range(cyc):
        i0 = int(L * c / cyc)
        ln = int(L / cyc * 0.8)
        g = power[c % 4] * (1 + jit[c])
        for j in range(ln):
            e = _exp(-5.0 * j / ln)
            exc[(i0 + j) % L] += g * e * (1.0 - rough + rough * hiss[(i0 + j) % L])
    m = sum(exc) / L
    x = [v - m for v in exc] * 2
    body = add(scale(svf(x, 95, 1.6, "bp"), 1.0), scale(svf(x, 210, 2.0, "bp"), 0.9), scale(svf(x, 480 * bright, 1.6, "bp"), 0.55),
               scale(svf(x, 1150 * bright, 1.2, "bp"), 0.22))[L:]
    return drive(normalize(body, 1.0), 1.7)


# --- Menus ---------------------------------------------


def ui_tone(notes, ln=0.07, gap=0.05, soft=0.5):
    out = zeros(n_of(gap * len(notes) + ln + 0.05))
    for k, m in enumerate(notes):
        n = n_of(ln + 0.04)
        f = midi_hz(m)
        s = add(sine(f, n), scale(tri(f, n), soft))
        mix_into(out, mul(s, env_exp(n, ln, 0.002)), n_of(k * gap), 0.7)
    return svf(out, 3800, 0.7)


def ui_swipe(up=True):
    n = n_of(0.16)
    pts = [(0, 500), (0.16, 1700)] if up else [(0, 1600), (0.16, 450)]
    s = mul(svf(noise(n, 3930 + up), glide(pts, n), 1.8, "bp"), [math.sin(math.pi * i / n) ** 1.5 for i in range(n)])
    return add(scale(s, 0.9), scale(ui_tone([62, 69] if up else [69, 62], 0.06, 0.06), 0.35))


SFX.update({
    "ui_open": (lambda: ui_swipe(True), -14), "ui_close": (lambda: ui_swipe(False), -14),
})
