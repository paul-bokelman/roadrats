"""The pictures the look is painted with, into godot/look/textures/: python3 tools/look/make_textures.py [marks] [paint] [clouds]
marks.png   seamless, four grey fields spread evenly over 0-1 (so a threshold of 0.3 covers 30% of the surface):
            R big soft blotches, G brush strokes along u, B wood grain along u, A pebbles (round, bright in the middle)
paint.png   seamless, the painter's hand, spread evenly over 0-1 too:
            R broad brush strokes along u, one over the other, each its own tone, with the bristles showing
            G dabs: ragged islands (a threshold of 0.9 leaves a tenth of the surface in chips)
            B a dry brush dragged along u: broken streaks, for ragged edges
            A big soft blotches
clouds.png  a panorama of puffy clouds, 360 degrees round and TOP degrees up:
            R how lit (the sun is at the middle of the picture), G how solid, B how thin (glows with the sun behind it)"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parents[2] / "godot/look/textures"
TOP = 64.0   # degrees; look/shaders/sky.gdshader has the same number
N = 512


def noise(rnd, nu, nv, w=N, h=N):
    grid = rnd.random((nv, nu))
    u, v = np.meshgrid(np.arange(w) / w * nu, np.arange(h) / h * nv)
    i, j = u.astype(int), v.astype(int)
    f, g = u - i, v - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    at = lambda a, b: grid[b % nv, a % nu]
    return (at(i, j) * (1 - f) + at(i + 1, j) * f) * (1 - g) + (at(i, j + 1) * (1 - f) + at(i + 1, j + 1) * f) * g


def even(field):
    return (np.argsort(np.argsort(field, axis=None)) / (field.size - 1)).reshape(field.shape)


def pebbles(rnd):
    y, x = np.mgrid[0:N, 0:N]
    out = np.zeros((N, N))
    for _ in range(150):
        cx, cy = rnd.random(2) * N
        r = 4 + 13 * rnd.random() ** 3
        turn, flat = rnd.random() * np.pi, 0.6 + 0.35 * rnd.random()
        dx, dy = (x - cx + N / 2) % N - N / 2, (y - cy + N / 2) % N - N / 2
        a, b = dx * np.cos(turn) + dy * np.sin(turn), (dy * np.cos(turn) - dx * np.sin(turn)) / flat
        out = np.maximum(out, np.clip(1 - (a * a + b * b) / (r * r), 0, 1) ** 0.5)
    return out


def marks():
    rnd = np.random.default_rng(7)
    blotch = even(noise(rnd, 4, 4) * 0.55 + noise(rnd, 9, 9) * 0.27 + noise(rnd, 21, 21) * 0.12 + noise(rnd, 60, 60) * 0.06)
    stroke = even(noise(rnd, 5, 14) * 0.4 + noise(rnd, 9, 52) * 0.35 + noise(rnd, 18, 120) * 0.25)
    bend = noise(rnd, 3, 5) * 30
    rows = (np.arange(N)[:, None] + bend).astype(int) % N
    grain = even(np.take_along_axis(noise(rnd, 3, 40) * 0.65 + noise(rnd, 6, 104) * 0.35, rows, axis=0))
    save("marks", [blotch, stroke, grain, pebbles(rnd)])


def strokes(rnd):
    """Brush strokes laid one over the other, as a painter fills a surface: each has one tone, bristle lines and ragged ends."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    out = np.full((N, N), 0.5)
    bristle = noise(rnd, 3, 170) * 0.6 + noise(rnd, 9, 256) * 0.4
    ragged = noise(rnd, 40, 40)
    for k in range(520):
        cx, cy = rnd.random(2) * N
        long, wide = rnd.uniform(70, 230), rnd.uniform(16, 46)
        turn, curve = rnd.normal(0, 0.16), rnd.normal(0, 0.0012)
        dx, dy = (x - cx + N / 2) % N - N / 2, (y - cy + N / 2) % N - N / 2
        a = dx * np.cos(turn) + dy * np.sin(turn)
        b = dy * np.cos(turn) - dx * np.sin(turn) - curve * a * a
        side = np.clip((wide / 2 - np.abs(b)) / 2.5 + (ragged - 0.5) * 2.0, 0, 1)
        end = np.clip((long / 2 - np.abs(a)) / 22 + (bristle - 0.5) * 2.2, 0, 1)        # (the brush lifts: its bristles leave one by one)
        tone = rnd.uniform(0.15, 0.85) + (np.roll(bristle, int(rnd.integers(N)), axis=0) - 0.5) * 0.5 - 0.10 * np.clip(1 - (wide / 2 - np.abs(b)) / 5, 0, 1)
        cover = side * end * rnd.uniform(0.75, 1.0)
        out = out * (1 - cover) + tone * cover
    return out


def paint():
    rnd = np.random.default_rng(11)
    stroke = even(strokes(rnd))
    warp = (noise(rnd, 7, 7) - 0.5) * 26
    rows = (np.arange(N)[:, None] + warp).astype(int) % N
    dabs = np.take_along_axis(noise(rnd, 7, 9) * 0.50 + noise(rnd, 17, 22) * 0.28 + noise(rnd, 46, 60) * 0.15 + noise(rnd, 128, 128) * 0.07, rows, axis=0)
    dry = (noise(rnd, 4, 60) * 0.35 + noise(rnd, 9, 150) * 0.35 + noise(rnd, 22, 256) * 0.30) * (0.55 + 0.45 * noise(rnd, 6, 12))
    blotch = noise(rnd, 3, 3) * 0.55 + noise(rnd, 7, 7) * 0.27 + noise(rnd, 17, 17) * 0.12 + noise(rnd, 50, 50) * 0.06
    save("paint", [stroke, even(dabs), even(dry), even(blotch)])


def cloud(rnd, width, tall, px, lit_from):
    """One cloud `width` degrees wide, as (light, solid, thin) arrays at px pixels a degree. Puffs are balls; the foot is flat."""
    pad = width * 0.18
    w, h = int((width + 2 * pad) * px), int((tall * 1.5 + 2) * px)
    x, y = np.meshgrid((np.arange(w) + 0.5) / px - pad - width / 2, (h - np.arange(h) - 0.5) / px - 1.0)
    warp = [gaussian_filter(rnd.random((h, w)), s * tall * px, mode="wrap") for s in (0.16, 0.16, 0.035, 0.035)]
    warp = [(f - f.mean()) / f.std() for f in warp]
    wx = x + (warp[0] * 0.030 + warp[2] * 0.0045) * tall
    wy = y + (warp[1] * 0.030 + warp[3] * 0.0045) * tall
    high = np.full((h, w), -1.0)
    heads = [(rnd.uniform(-0.26, 0.26), rnd.uniform(0.6, 1.0), rnd.uniform(0.13, 0.22)) for _ in range(rnd.integers(2, 4))]   # towers
    reach = lambda at: max([0.34 * max(0.0, 1 - (2 * at) ** 2) ** 0.5] + [top * max(0.0, 1 - ((at - mid) / (wide * 1.5)) ** 2) ** 0.5 for mid, top, wide in heads])

    def ball(at, up, r, out):
        d2 = ((wx - at * width) ** 2 + (wy - up) ** 2) / (r * r)
        return np.where(d2 < 1, np.sqrt(np.clip(1 - d2, 0, None)) * r + out, -1.0)
    line = np.interp(wx / width, np.linspace(-0.5, 0.5, 101), [reach(a) for a in np.linspace(-0.5, 0.5, 101)], 0, 0) * tall * 0.80
    high = np.where((wy < line) & (np.abs(wx) < width / 2), np.sqrt(np.clip(1 - (np.clip(wy, 0, None) / np.maximum(line, 0.01)) ** 2, 0, 1)) * 0.16 * tall, high)
    for k in range(int(10 + width * 0.5)):          # the body: a few big balls
        at = rnd.uniform(-0.42, 0.42)
        r = tall * rnd.uniform(0.17, 0.27) * (1.15 - abs(at) * 1.5)
        high = np.maximum(high, ball(at, rnd.uniform(0.1, 1.0) * max(0.0, reach(at) * tall - r), r, 0.0))
    for k in range(int(26 + width * 1.6)):          # smaller ones bulging out of it, most of them along the top
        at = rnd.uniform(-0.47, 0.47)
        r = tall * rnd.uniform(0.07, 0.15) * (1.1 - abs(at))
        high = np.maximum(high, ball(at, rnd.uniform(0.0, 1.0) ** 0.6 * reach(at) * tall * 0.84, r, rnd.uniform(0.05, 0.20) * tall))
    solid = gaussian_filter((high > 0).astype(float), 0.018 * px * tall + 0.8)
    foot = np.clip((y + warp[0] * 0.012 * tall) / (0.13 * tall), 0, 1)
    solid = np.clip((solid - 0.25) / 0.5, 0, 1) * foot * foot * (3 - 2 * foot)
    z = gaussian_filter(np.clip(high, 0, None), 0.013 * px * tall + 0.8)
    gy, gx = np.gradient(z * px)
    n = np.dstack([-gx, gy, np.full_like(gx, 0.75)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    sun = np.array([lit_from * 0.55, 0.80, 0.25])
    sun /= np.linalg.norm(sun)
    light = np.clip(0.36 + 0.64 * (n[..., 0] * sun[0] + n[..., 1] * sun[1] + n[..., 2] * sun[2]), 0, 1)
    crease = np.clip((gaussian_filter(z, 0.10 * tall * px) - z) / (0.12 * tall), 0, 1)
    light = light * (1 - 0.5 * crease) * (0.45 + 0.55 * np.clip(y / (0.6 * tall), 0, 1) ** 0.8)
    thin = 1 - np.clip(gaussian_filter(solid, 0.09 * tall * px) * 1.6 - 0.6, 0, 1)
    return light, solid, thin


def clouds():
    rnd = np.random.default_rng(23)
    w, h = 4096, 1024
    px = w / 360.0
    tallpx = h / TOP / px   # (degrees are stretched upward: more pixels per degree)
    light, solid, thin = np.zeros((h, w)), np.zeros((h, w)), np.zeros((h, w))
    plan = []
    for band, count, wide, lift in ((0, 15, (9, 20), (3.5, 7)), (1, 8, (22, 40), (12, 22)), (2, 5, (30, 46), (33, 44))):
        for k in range(count):   # low small ones far off, then bigger and higher
            plan.append((band, (k + rnd.uniform(0.15, 0.85)) / count * 360, rnd.uniform(*wide), rnd.uniform(*lift)))
    for band, azimuth, width, lift in plan:
        tall = width * rnd.uniform(0.30, 0.46) * (0.8 if band == 0 else 1.0)
        one = cloud(rnd, width, tall, px * tallpx, -np.sign(azimuth - 180) * min(1.0, abs(azimuth - 180) / 40))
        one = [np.asarray(Image.fromarray(f.astype(np.float32)).resize((max(1, int(f.shape[1] / tallpx)), f.shape[0]), Image.BOX)) for f in one]
        ch, cw = one[0].shape
        foot = h - int(lift / TOP * h) + int(1.0 * px * tallpx)
        x0 = int(azimuth * px) - cw // 2
        rows = np.arange(foot - ch, foot)
        keep = (rows >= 0) & (rows < h)
        cols = (x0 + np.arange(cw)) % w
        where = np.ix_(rows[keep], cols)
        a = one[1][keep]
        light[where] = light[where] * (1 - a) + one[0][keep] * a
        thin[where] = thin[where] * (1 - a) + one[2][keep] * a
        solid[where] = solid[where] + a - solid[where] * a
    light = np.where(solid > 0.001, light, 0.8)
    save("clouds", [light, solid, thin])


def save(name, fields):
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.round(np.clip(np.dstack(fields), 0, 1) * 255).astype(np.uint8)).save(OUT / f"{name}.png", optimize=True)
    print("LOOK", name)


for which in sys.argv[1:] or ["marks", "paint", "clouds"]:
    {"marks": marks, "paint": paint, "clouds": clouds}[which]()
