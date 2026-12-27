"""What stands beside the desert road (group "desert"): rock built from stacked, bevelled slabs, a few plants, poles, a sign,
a wreck, a skull. The world draws the rock with its own material (godot/world/world_materials.tres)."""
import math

from look import piece
from palette import CACTUS, CREAM, MINT, PLUM, ROCK, ROCK_PALE, ROCK_RED, SAGE, SAND, STEEL, STRAW, WOOD, WOOD_DARK, YELLOW

ROCKS = [ROCK, (0.76, 0.44, 0.33), (0.84, 0.55, 0.41), ROCK_RED]
CACTUS_DARK = (0.27, 0.49, 0.33)
RUST = (0.62, 0.36, 0.26)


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
    m._part(verts, faces, at, color, "rock", (0, 0, 0), min(h, w, d) * 0.2 if bevel is None else bevel)


def _solid(m, w, h, d, at):
    m.solid((w * 0.8, h, d * 0.8), at)


def _wall(m, w, d, layers):
    """A length of cliff, front to +z: slabs that step in and out."""
    y = -1.5
    for i, h in enumerate(layers):
        out = m.rnd.uniform(-0.9, 0.9)
        color = ROCK_PALE if i == len(layers) - 2 else ROCKS[(i + m.rnd.randrange(2)) % 4]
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
        color = ROCK_PALE if i == len(layers) - 2 and len(layers) > 3 else ROCKS[(i + 1) % 4]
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
    slab(m, 3.6, 2.1, 3.0, (0, 0, 0), ROCKS[0], sides=7, taper=0.7, bevel=0.55)
    m.solid((2.3, 1.9, 2.0))


@piece("desert")
def boulder_b(m):
    slab(m, 2.4, 1.3, 2.0, (0, 0, 0), ROCKS[2], sides=6, taper=0.72, bevel=0.36)
    m.solid((1.6, 1.2, 1.3))


@piece("desert")
def boulder_c(m):
    slab(m, 5.2, 1.7, 3.8, (0, 0, 0), ROCKS[1], sides=8, taper=0.82, bevel=0.5)
    slab(m, 3.0, 1.4, 2.4, (-0.5, 1.5, 0.1), ROCKS[0], sides=7, taper=0.75, bevel=0.42)
    m.solid((3.9, 1.6, 2.8))
    m.solid((2.0, 1.2, 1.6), (-0.5, 1.6, 0.1))


def _butte(m, w, d, foot, layers, sides=11):
    """foot: height of the long slope of fallen rock round it. layers: (width share, height)."""
    slab(m, w * 2.3, foot * 0.5, d * 2.3, (0, 0, 0), SAND, sides=sides + 2, taper=0.74, bevel=foot * 0.10, ragged=0.10)
    slab(m, w * 1.72, foot * 0.55, d * 1.72, (0, foot * 0.46, 0), ROCKS[2], sides=sides + 2, taper=0.70, bevel=foot * 0.08, ragged=0.10)
    m.solid((w * 1.45, foot * 0.5, d * 1.45))
    m.solid((w * 1.0, foot * 0.5, d * 1.0), (0, foot * 0.5, 0))
    y = foot * 0.92
    for i, (share, h) in enumerate(layers):
        color = ROCK_PALE if i % 3 == 1 else ROCKS[(i + m.rnd.randrange(2)) % 4]
        at = (m.rnd.uniform(-0.04, 0.04) * w, y, m.rnd.uniform(-0.04, 0.04) * d)
        slab(m, w * share, h * 1.06, d * share, at, color, sides=sides, taper=0.93, bevel=min(h * 0.24, 5.0), ragged=0.13)
        _solid(m, w * share, h, d * share, at)
        y += h


@piece("desert")
def butte_a(m):
    _butte(m, 78, 56, 30, [(1.0, 20), (0.92, 7), (0.80, 24), (0.62, 8), (0.55, 10)])


@piece("desert")
def butte_b(m):
    _butte(m, 58, 50, 26, [(1.0, 24), (0.88, 8), (0.74, 26), (0.50, 14)])


@piece("desert")
def mesa_a(m):
    _butte(m, 210, 120, 34, [(1.0, 20), (0.96, 8), (0.90, 26), (0.86, 7)], sides=14)


@piece("desert")
def mesa_b(m):
    _butte(m, 150, 105, 28, [(1.0, 18), (0.95, 7), (0.86, 18), (0.56, 7), (0.48, 20)], sides=13)


def _limb(m, r, h, at, color):
    """An upright round stem with a domed top."""
    m.lathe([(r * 0.88, 0), (r, h * 0.3), (r, h - r * 0.9), (r * 0.86, h - r * 0.42), (r * 0.5, h - r * 0.1), (r * 0.12, h)], at, color, "cloth", sides=10)


def _arm(m, r, out, y, up, side, color):
    m.tube([(0, y, 0), (side * out * 0.6, y - 0.03, 0), (side * out * 0.92, y + 0.12, 0), (side * out, y + 0.4, 0)], r, color, "cloth", sides=10)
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
    """A dry bush: rounded spikes leaning out from one root."""
    for k in range(count):
        a = k * math.tau / count + m.rnd.uniform(-0.35, 0.35)
        lean = m.rnd.uniform(24, 42) if k < count - 2 else m.rnd.uniform(0, 12)
        h = tall * m.rnd.uniform(0.8, 1.1)
        w = reach * 0.20
        with m.moved((0, 0, 0), (0, math.degrees(a), 0)):
            m.lathe([(w * 0.5, 0), (w * 1.05, h * 0.45), (w * 0.8, h * 0.78), (w * 0.2, h)], (0, -0.03, 0), colors[k % len(colors)],
                    "cloth", rot=(lean, 0, 0), sides=6)


@piece("desert", shadow=False)
def bush_a(m):
    _tuft(m, 9, 1.0, 1.05, (SAGE, (0.62, 0.64, 0.42), SAGE, STRAW))
    m.solid_round(0.1, 0.3)


@piece("desert", shadow=False)
def bush_b(m):
    _tuft(m, 7, 0.75, 0.72, (STRAW, (0.80, 0.66, 0.42)))
    m.solid_round(0.1, 0.25)


@piece("desert")
def pole(m):
    m.cyl(0.15, 8.2, (0, 0, 0), WOOD_DARK, "cloth", sides=8, top=0.11)
    m.box((2.3, 0.16, 0.14), (0, 7.3, 0.14), WOOD_DARK, "cloth")
    for x in (-1.0, 0.0, 1.0):
        m.cyl(0.055, 0.2, (x, 7.46 if x else 8.2, 0.14 if x else 0), MINT, "cloth", sides=6)
    m.solid_round(0.15, 8.0)


@piece("desert")
def edge_post(m):
    """A weathered post at the edge of a dirt road, its head painted once."""
    m.box((0.22, 0.95, 0.20), (0, 0, 0), WOOD, "cloth", bevel=0.025)
    m.box((0.23, 0.34, 0.21), (0, 0.95, 0), CREAM, "cloth", bevel=0.03)
    m.solid_round(0.11, 1.28)


def _bend_sign(m, side):
    """A yellow warning diamond with an arrow, facing +z."""
    m.box((0.09, 2.3, 0.07), (0, 0, 0), STEEL)
    m.extrude([(0, 1.25), (0.6, 1.85), (0, 2.45), (-0.6, 1.85)], 0.04, (0, 0, 0.06), YELLOW, bevel=0.012)
    m.solid_round(0.06, 2.3)
    with m.moved((0, 0, 0.09)):
        m.tube([(-side * 0.12, 1.60, 0), (-side * 0.12, 1.84, 0), (-side * 0.02, 1.98, 0), (side * 0.10, 1.98, 0)], 0.035, PLUM, sides=4)
        m.extrude([(side * 0.08, 1.86), (side * 0.28, 1.98), (side * 0.08, 2.10)], 0.03, (0, 0, 0), PLUM)


@piece("desert")
def sign_left(m):
    _bend_sign(m, -1)


@piece("desert")
def sign_right(m):
    _bend_sign(m, 1)


@piece("desert")
def wreck(m):
    """An old round sedan, long dead, sunk to its axles, nose to +z."""
    m.box((1.72, 0.62, 3.9), (0, 0.16, 0), MINT, bevel=0.2, taper=0.94)
    m.box((1.3, 0.34, 1.35), (0, 0.72, 1.12), RUST, bevel=0.15, taper=0.82)
    m.box((1.42, 0.30, 0.9), (0, 0.70, -1.45), RUST, bevel=0.14, taper=0.8)
    m.box((1.46, 0.66, 1.75), (0, 0.72, -0.28), PLUM, bevel=0.16, taper=0.80)       # (the empty windows)
    m.box((1.30, 0.12, 1.45), (0, 1.36, -0.28), RUST, bevel=0.05, taper=0.86)
    for x in (-0.62, 0.62):
        for z, lean in ((0.52, -20), (-1.06, 22), (-0.3, 0)):
            m.box((0.09, 0.66, 0.11), (x, 0.74, z), MINT, rot=(lean, 0, 8 if x < 0 else -8), bevel=0.02)
    for x in (-0.80, 0.80):
        for z in (1.25, -1.25):
            m.box((0.34, 0.46, 1.05), (x, 0.26, z), RUST if z > 0 else MINT, bevel=0.15, taper=0.8)
    for x in (-0.55, 0.55):
        m.cyl(0.15, 0.12, (x, 0.62, 1.95), PLUM, sides=10, lie="z")
    m.box((1.7, 0.14, 0.12), (0.04, 0.24, 2.05), STEEL, rot=(0, 0, 5), bevel=0.04)
    m.cyl(0.33, 0.2, (0.95, 0.2, 1.25), PLUM, sides=12, lie="x")
    m.solid((1.7, 0.95, 3.9), (0, 0.05, 0))
    m.solid((1.25, 0.5, 1.5), (0, 0.95, -0.28))


@piece("desert", shadow=False)
def skull(m):
    m.box((0.24, 0.16, 0.24), (0, 0.02, -0.08), CREAM, "cloth", bevel=0.05)
    m.box((0.17, 0.12, 0.34), (0, 0.01, 0.17), CREAM, "cloth", bevel=0.045, taper=0.8)
    for x in (-1, 1):
        m.box((0.05, 0.07, 0.08), (x * 0.098, 0.075, -0.02), PLUM, "cloth", bevel=0.02)
        m.tube([(x * 0.10, 0.13, -0.12), (x * 0.26, 0.15, -0.12), (x * 0.36, 0.24, -0.10), (x * 0.38, 0.36, -0.06)], 0.032, CREAM, "cloth", sides=6)
    m.solid((0.25, 0.16, 0.5), (0, 0, 0.05))


@piece("desert")
def ravine_deck(m):
    """A plain deck of planks, 3.6 m wide and 10 m long: what crosses the ravine until the real bridge does. Its top is its foot + 0.3."""
    for x in (-1.35, 1.35):
        m.box((0.3, 0.2, 10.0), (x, 0, 0), WOOD_DARK, "wood", bevel=0.03, wob=0)
    for k in range(20):
        m.box((3.6, 0.1, 0.47), (m.rnd.uniform(-0.03, 0.03), 0.2, -4.75 + k * 0.5), WOOD, "wood", bevel=0.02, wob=0.005)
    m.solid((3.6, 0.3, 10.0))
