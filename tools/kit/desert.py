"""What stands beside the desert road (group "desert"): rock built from stacked, bevelled slabs, a few plants, poles, a sign,
a wreck, a skull. The world draws the rock with its own material (godot/world/world_materials.tres)."""
import math

from look import piece

ROCK = [(0.80, 0.45, 0.29), (0.74, 0.38, 0.25), (0.86, 0.53, 0.35), (0.70, 0.34, 0.24)]
PALE = (0.91, 0.66, 0.46)
SAND = (0.88, 0.62, 0.41)
CACTUS = (0.36, 0.52, 0.31)
CACTUS_DARK = (0.29, 0.44, 0.29)
SAGE = (0.66, 0.62, 0.38)
STRAW = (0.80, 0.65, 0.38)
POLE = (0.45, 0.32, 0.25)
PORCELAIN = (0.55, 0.70, 0.66)
RUST = (0.60, 0.31, 0.20)
RUST_DARK = (0.42, 0.23, 0.20)
OLD_PAINT = (0.52, 0.68, 0.64)
DARK = (0.24, 0.18, 0.24)
BONE = (0.93, 0.87, 0.74)
SIGN = (0.93, 0.68, 0.20)
TIN = (0.62, 0.60, 0.60)


def _outline(m, w, d, sides, ragged):
    """An uneven rounded outline, w by d."""
    turn = m.rnd.uniform(0, math.tau)
    out = []
    for k in range(sides):
        a = turn + (k + m.rnd.uniform(-0.22, 0.22)) * math.tau / sides
        r = 1.0 - m.rnd.uniform(0, ragged)
        # (squarer than an ellipse, so slabs read as broken rock)
        c, s = math.cos(a), math.sin(a)
        fill = 1.0 / max(abs(c), abs(s)) ** 0.55
        out.append((c * r * fill * w / 2, s * r * fill * d / 2))
    return out


def slab(m, w, h, d, at, color, sides=7, taper=0.93, bevel=None, ragged=0.16, lean=0.0):
    """One layer of rock: an uneven outline given height, a little narrower at the top, with a wide soft bevel."""
    outline = _outline(m, w, d, sides, ragged)
    verts = [(x, 0, -z) for x, z in outline]
    verts += [(x * taper + lean * h, h * (1 + m.rnd.uniform(-0.04, 0.04)), -z * taper) for x, z in outline]
    n = len(outline)
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    m._part(verts, faces, at, color, "paint", (0, 0, 0), min(h, w, d) * 0.2 if bevel is None else bevel)


def _solid(m, w, h, d, at):
    m.solid((w * 0.8, h, d * 0.8), at)


def _wall(m, w, d, layers):
    """A length of cliff, front to +z: slabs that step in and out."""
    y = -1.5
    for i, h in enumerate(layers):
        out = m.rnd.uniform(-0.9, 0.9)
        color = PALE if i == len(layers) - 2 else ROCK[(i + m.rnd.randrange(2)) % 4]
        wide = w * m.rnd.uniform(0.88, 1.08)
        deep = d * m.rnd.uniform(0.86, 1.0)
        at = (m.rnd.uniform(-0.6, 0.6), max(y, 0) if i == 0 else y, out)
        tall = h + 0.5 + (y if i == 0 else 0)
        slab(m, wide, tall, deep, at, color, sides=7, taper=0.94, bevel=min(0.75, h * 0.24), ragged=0.12)
        _solid(m, wide, tall, deep, at)
        y += h


@piece("desert")
def wall_a(m):
    _wall(m, 15, 9, (5.0, 3.0, 4.2, 1.6, 2.6))


@piece("desert")
def wall_b(m):
    _wall(m, 14, 9, (6.5, 2.0, 4.6, 1.4, 2.0))


@piece("desert")
def wall_c(m):
    _wall(m, 17, 9.5, (4.2, 4.6, 2.0, 4.0))


@piece("desert")
def wall_d(m):
    _wall(m, 12, 10, (7.0, 3.6, 1.6, 3.4))


def _stack(m, layers):
    y = 0.0
    x = z = 0.0
    for i, (w, h) in enumerate(layers):
        d = w * m.rnd.uniform(0.75, 0.95)
        color = PALE if i == len(layers) - 2 and len(layers) > 3 else ROCK[(i + 1) % 4]
        slab(m, w, h + 0.25, d, (x, y, z), color, sides=8, taper=0.9, bevel=min(0.6, h * 0.28))
        _solid(m, w, h, d, (x, y, z))
        y += h
        x += m.rnd.uniform(-0.06, 0.06) * w
        z += m.rnd.uniform(-0.06, 0.06) * w


@piece("desert")
def stack_a(m):
    _stack(m, [(7.0, 2.4), (5.2, 1.6), (3.6, 2.6), (4.6, 1.3), (3.4, 1.5)])


@piece("desert")
def stack_b(m):
    _stack(m, [(9.0, 1.8), (7.4, 2.4), (5.8, 1.2), (6.4, 1.8)])


@piece("desert")
def stack_c(m):
    _stack(m, [(5.4, 3.0), (3.2, 2.2), (2.4, 2.6), (4.2, 1.7)])


@piece("desert")
def boulder_a(m):
    slab(m, 3.6, 2.1, 3.0, (0, 0, 0), ROCK[0], sides=7, taper=0.7, bevel=0.55)
    m.solid((2.3, 1.9, 2.0))


@piece("desert")
def boulder_b(m):
    slab(m, 2.4, 1.3, 2.0, (0, 0, 0), ROCK[2], sides=6, taper=0.72, bevel=0.36)
    m.solid((1.6, 1.2, 1.3))


@piece("desert")
def boulder_c(m):
    slab(m, 5.2, 1.7, 3.8, (0, 0, 0), ROCK[1], sides=8, taper=0.82, bevel=0.5)
    slab(m, 3.0, 1.4, 2.4, (-0.5, 1.5, 0.1), ROCK[0], sides=7, taper=0.75, bevel=0.42)
    m.solid((3.9, 1.6, 2.8))
    m.solid((2.0, 1.2, 1.6), (-0.5, 1.6, 0.1))


def _butte(m, w, d, foot, layers, sides=10):
    """foot: height of the slope of fallen rock round it. layers: (width share, height)."""
    slab(m, w * 1.9, foot * 0.55, d * 1.9, (0, 0, 0), SAND, sides=sides + 2, taper=0.80, bevel=foot * 0.12, ragged=0.10)
    slab(m, w * 1.52, foot * 0.5, d * 1.52, (0, foot * 0.5, 0), ROCK[2], sides=sides + 2, taper=0.80, bevel=foot * 0.1, ragged=0.10)
    m.solid((w * 1.35, foot * 0.55, d * 1.35))
    m.solid((w * 1.05, foot * 0.45, d * 1.05), (0, foot * 0.55, 0))
    y = foot * 0.92
    for i, (share, h) in enumerate(layers):
        color = PALE if i % 3 == 1 else ROCK[(i + m.rnd.randrange(2)) % 4]
        at = (m.rnd.uniform(-0.03, 0.03) * w, y, m.rnd.uniform(-0.03, 0.03) * d)
        slab(m, w * share, h * 1.06, d * share, at, color, sides=sides, taper=0.95, bevel=min(h * 0.22, 4.0), ragged=0.12)
        _solid(m, w * share, h, d * share, at)
        y += h


@piece("desert")
def butte_a(m):
    _butte(m, 52, 40, 26, [(1.0, 16), (0.93, 6), (0.86, 24), (0.90, 7), (0.72, 9)])


@piece("desert")
def butte_b(m):
    _butte(m, 34, 30, 22, [(1.0, 20), (0.84, 7), (0.70, 30), (0.78, 8)])


@piece("desert")
def mesa_a(m):
    _butte(m, 190, 100, 24, [(1.0, 14), (0.96, 6), (0.92, 20), (0.94, 6)], sides=13)


@piece("desert")
def mesa_b(m):
    _butte(m, 130, 90, 20, [(1.0, 12), (0.95, 5), (0.88, 14), (0.58, 5), (0.50, 13)], sides=12)


def _limb(m, r, h, at, color):
    """An upright round stem with a domed top."""
    m.lathe([(r * 0.88, 0), (r, h * 0.3), (r, h - r * 0.9), (r * 0.86, h - r * 0.42), (r * 0.5, h - r * 0.1), (r * 0.12, h)], at, color, sides=10)


def _arm(m, r, out, y, up, side, color):
    m.tube([(0, y, 0), (side * out * 0.6, y - 0.03, 0), (side * out * 0.92, y + 0.12, 0), (side * out, y + 0.4, 0)], r, color, sides=10)
    _limb(m, r, up, (side * out, y + 0.34, 0), color)


@piece("desert")
def cactus_a(m):
    _limb(m, 0.30, 4.4, (0, 0, 0), CACTUS)
    _arm(m, 0.20, 0.95, 1.7, 1.6, 1, CACTUS)
    _arm(m, 0.18, 0.85, 2.3, 1.1, -1, CACTUS_DARK)
    m.solid_round(0.28, 4.3)


@piece("desert")
def cactus_b(m):
    _limb(m, 0.27, 2.9, (0, 0, 0), CACTUS)
    _arm(m, 0.17, 0.75, 1.1, 1.0, -1, CACTUS)
    m.solid_round(0.25, 2.8)


def _tuft(m, count, reach, tall, colors):
    for k in range(count):
        a = k * math.tau / count + m.rnd.uniform(-0.3, 0.3)
        r = reach * m.rnd.uniform(0.35, 0.6) if k else 0.0
        s = m.rnd.uniform(0.75, 1.1)
        w = reach * 0.55 * s
        h = tall * s * (1.0 if k else 1.2)
        m.lathe([(w * 0.62, 0), (w, h * 0.35), (w * 0.86, h * 0.68), (w * 0.45, h * 0.92), (w * 0.1, h)],
                (math.cos(a) * r, 0, math.sin(a) * r), colors[k % len(colors)], sides=7)


@piece("desert", shadow=False)
def bush_a(m):
    _tuft(m, 4, 0.75, 0.55, (SAGE, STRAW))
    m.solid_round(0.1, 0.3)


@piece("desert", shadow=False)
def bush_b(m):
    _tuft(m, 3, 0.5, 0.42, (STRAW, SAGE))
    m.solid_round(0.1, 0.25)


@piece("desert")
def pole(m):
    m.cyl(0.15, 8.2, (0, 0, 0), POLE, sides=8, top=0.11)
    m.box((2.3, 0.16, 0.14), (0, 7.3, 0.14), POLE)
    for x in (-1.0, 0.0, 1.0):
        m.cyl(0.055, 0.2, (x, 7.46 if x else 8.2, 0.14 if x else 0), PORCELAIN, sides=6)
    m.solid_round(0.15, 8.0)


def _bend_sign(m, side):
    """A yellow warning diamond with an arrow, facing +z."""
    m.box((0.09, 2.3, 0.07), (0, 0, 0), TIN)
    m.extrude([(0, 1.25), (0.6, 1.85), (0, 2.45), (-0.6, 1.85)], 0.04, (0, 0, 0.06), SIGN, bevel=0.012)
    m.solid_round(0.06, 2.3)
    with m.moved((0, 0, 0.09)):
        m.tube([(-side * 0.12, 1.60, 0), (-side * 0.12, 1.84, 0), (-side * 0.02, 1.98, 0), (side * 0.10, 1.98, 0)], 0.035, DARK, sides=4)
        m.extrude([(side * 0.08, 1.86), (side * 0.28, 1.98), (side * 0.08, 2.10)], 0.03, (0, 0, 0), DARK)


@piece("desert")
def sign_left(m):
    _bend_sign(m, -1)


@piece("desert")
def sign_right(m):
    _bend_sign(m, 1)


@piece("desert")
def wreck(m):
    """An old round sedan, long dead, sunk to its axles, nose to +z."""
    m.box((1.72, 0.62, 3.9), (0, 0.16, 0), OLD_PAINT, bevel=0.2, taper=0.94)
    m.box((1.3, 0.34, 1.35), (0, 0.72, 1.12), RUST, bevel=0.15, taper=0.82)
    m.box((1.42, 0.30, 0.9), (0, 0.70, -1.45), RUST, bevel=0.14, taper=0.8)
    m.box((1.46, 0.66, 1.75), (0, 0.72, -0.28), DARK, bevel=0.16, taper=0.80)       # (the empty windows)
    m.box((1.30, 0.12, 1.45), (0, 1.36, -0.28), RUST, bevel=0.05, taper=0.86)
    for x in (-0.62, 0.62):
        for z, lean in ((0.52, -20), (-1.06, 22), (-0.3, 0)):
            m.box((0.09, 0.66, 0.11), (x, 0.74, z), OLD_PAINT, rot=(lean, 0, 8 if x < 0 else -8), bevel=0.02)
    for x in (-0.80, 0.80):
        for z in (1.25, -1.25):
            m.box((0.34, 0.46, 1.05), (x, 0.26, z), RUST if z > 0 else OLD_PAINT, bevel=0.15, taper=0.8)
    for x in (-0.55, 0.55):
        m.cyl(0.15, 0.12, (x, 0.62, 1.95), DARK, sides=10, lie="z")
    m.box((1.7, 0.14, 0.12), (0.04, 0.24, 2.05), TIN, rot=(0, 0, 5), bevel=0.04)
    m.cyl(0.33, 0.2, (0.95, 0.2, 1.25), DARK, sides=12, lie="x")
    m.solid((1.7, 0.95, 3.9), (0, 0.05, 0))
    m.solid((1.25, 0.5, 1.5), (0, 0.95, -0.28))


@piece("desert", shadow=False)
def skull(m):
    m.box((0.24, 0.16, 0.24), (0, 0.02, -0.08), BONE, bevel=0.05)
    m.box((0.17, 0.12, 0.34), (0, 0.01, 0.17), BONE, bevel=0.045, taper=0.8)
    for x in (-1, 1):
        m.box((0.07, 0.07, 0.07), (x * 0.085, 0.09, 0.02), DARK, bevel=0.02)
        m.tube([(x * 0.10, 0.13, -0.12), (x * 0.26, 0.15, -0.12), (x * 0.36, 0.24, -0.10), (x * 0.38, 0.36, -0.06)], 0.032, BONE, sides=6)
    m.solid((0.25, 0.16, 0.5), (0, 0, 0.05))
