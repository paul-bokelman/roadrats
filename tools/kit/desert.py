"""What stands in the desert (group "desert"): layered rock (buttes, mesas, spires, hoodoos, arches, boulders), plants, what
people left beside the road (poles, signs, fences, drums, bones), and the landmarks a run steers by (`mark_*`).
Everything is crooked on purpose: rock leans and steps in and out, posts bend, signs hang. The world draws the rock with
its own material (godot/world/world_materials.gd)."""
import math

from mathutils import Vector

import functools

import look
from palette import (BRUSH, CACTUS, CREAM, MINT, SAGE, ORANGE, PLUM, RED, ROCK, ROCK_PALE, ROCK_RED, SAND, SAND_RED, STEEL, STRAW, TEAL, WOOD,
                     WOOD_DARK, WOOD_PALE, YELLOW)

ROCKS = [ROCK, (0.76, 0.44, 0.33), (0.84, 0.55, 0.41), ROCK_RED]
ROCK_DARK = (0.50, 0.27, 0.25)         # deep shade in rock: a hole, a hollow
TALUS = (0.82, 0.57, 0.42)             # fallen rock, half sand
CACTUS_DARK = (0.30, 0.48, 0.27)
CACTUS_PALE = (0.56, 0.66, 0.32)
JOSHUA = (0.47, 0.53, 0.30)
TWIG = (0.60, 0.47, 0.30)
SAGE_GREEN = tuple(0.7 * a + 0.3 * b for a, b in zip(SAGE, CACTUS))            # (sage that stays a plant in the shade, where grey-green goes to stone)
BRUSH_GREEN = tuple(0.62 * a + 0.38 * b for a, b in zip(BRUSH, CACTUS))       # (brush beside straw-yellow grass: greener than the palette's)
RUST = (0.62, 0.36, 0.26)
RUST_PALE = (0.74, 0.47, 0.32)
BONE = (0.93, 0.87, 0.74)
TAU = math.tau
MOST_SOLIDS = 12                        # (kit_budget.tres)
REACH_OUT = 0.1                         # (metres a solid shape may reach past its model: the budget allows 0.12)


def piece(group, **options):
    """As look.piece, and what is solid is made to fit: no shape of it reaches outside the model, and there are never too many."""
    def register(build):
        @functools.wraps(build)
        def fitted(m):
            build(m)
            _fit(m)
        return look.piece(group, **options)(fitted)
    return register


def _fit(m):
    xs = [v.co.x for v in m.bm.verts]
    ys = [v.co.z for v in m.bm.verts]           # (the model is Blender's by now: its z is up, its -y is the front)
    zs = [-v.co.y for v in m.bm.verts]
    low = (min(xs) - REACH_OUT, min(ys) - REACH_OUT, min(zs) - REACH_OUT)
    high = (max(xs) + REACH_OUT, max(ys) + REACH_OUT, max(zs) + REACH_OUT)
    kept = []
    for kind, size, centre, rot in m.solids:
        if kind == "box":
            turn = look._place((0, 0, 0), rot).to_3x3()
            half = [sum(abs(turn[row][col]) * size[col] / 2 for col in range(3)) for row in range(3)]
            a = [max(centre[i] - half[i], low[i]) for i in range(3)]
            b = [min(centre[i] + half[i], high[i]) for i in range(3)]
            if any(b[i] - a[i] < 0.04 for i in range(3)):
                continue
            if any(rot):                        # (a turned box: made smaller as a whole, round where it may be)
                middle = tuple((a[i] + b[i]) / 2 for i in range(3))
                share = min(1.0, min((b[i] - a[i]) / (2 * half[i]) for i in range(3)))
                kept.append((kind, tuple(n * share for n in size), middle, rot))
            else:
                kept.append((kind, tuple(b[i] - a[i] for i in range(3)), tuple((a[i] + b[i]) / 2 for i in range(3)), rot))
        else:
            r, h = size
            foot, top = max(centre[1] - h / 2, low[1]), min(centre[1] + h / 2, high[1])
            r = min(r, centre[0] - low[0], high[0] - centre[0], centre[2] - low[2], high[2] - centre[2])
            if r > 0.03 and top - foot > 0.04:
                kept.append((kind, (r, top - foot), (centre[0], (foot + top) / 2, centre[2]), rot))
    m.solids = kept[:MOST_SOLIDS]


def _tint(color, by):
    return tuple(min(1.0, c * by) for c in color)


# --- Rock -------------------------------------------------------------------------------------------------------------

def _outline(m, w, d, sides, ragged):
    """An uneven rounded outline, w by d."""
    turn = m.rnd.uniform(0, TAU)
    out = []
    for k in range(sides):
        a = turn + (k + m.rnd.uniform(-0.22, 0.22)) * TAU / sides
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


class Crag:
    """Rock that keeps one ragged outline from foot to top, so its layers line up: bands that step in and out, lean and
    change colour, each a closed slab with a worn rim."""

    def __init__(self, m, sides=10, ragged=0.16, square=0.55):
        self.m = m
        turn = m.rnd.uniform(0, TAU)
        self.base = []
        for k in range(sides):
            a = turn + (k + m.rnd.uniform(-0.25, 0.25)) * TAU / sides
            r = 1.0 - m.rnd.uniform(0, ragged)
            c, s = math.cos(a), math.sin(a)
            fill = 1.0 / max(abs(c), abs(s)) ** square
            self.base.append((c * r * fill, s * r * fill))

    def ring(self, w, d, x=0.0, z=0.0, wob=0.04):
        rnd = self.m.rnd
        return [(x + bx * w / 2 * (1 + rnd.uniform(-wob, wob)), z + bz * d / 2 * (1 + rnd.uniform(-wob, wob))) for bx, bz in self.base]

    def band(self, low, y0, high, y1, color, bevel=None, mat="rock"):
        n = len(low)
        rnd = self.m.rnd
        uneven = (y1 - y0) * 0.05
        verts = [(x, y0, -z) for x, z in low] + [(x, y1 + rnd.uniform(-uneven, uneven), -z) for x, z in high]
        faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
        faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
        self.m._part(verts, faces, (0, 0, 0), color, mat, (0, 0, 0), (y1 - y0) * 0.22 if bevel is None else bevel)

    def stack(self, layers, y=0.0, x=0.0, z=0.0, lean=(0.0, 0.0), solid=True):
        """layers: (width, depth, height, colour[, taper]) from the foot up. Returns the height reached."""
        for layer in layers:
            w, d, h, color = layer[:4]
            taper = layer[4] if len(layer) > 4 else 0.94
            x2, z2 = x + lean[0] * h, z + lean[1] * h
            self.band(self.ring(w, d, x, z), y, self.ring(w * taper, d * taper, x2, z2), y + h * 1.04, color, min(h * 0.16, w * 0.08, 2.2))
            if solid and len(self.m.solids) < 11:
                self.m.solid((w * 0.72, h, d * 0.72), (x, y, z))
            x, z, y = x2, z2, y + h
        return y


def lump(m, w, h, d, at=(0, 0, 0), color=ROCK, mat="rock", sides=8, rows=4, rough=0.12, rot=(0, 0, 0), smooth=65.0, foot=0.18):
    """A boulder, a bush, a belly: an uneven rounded mass standing on `at`. foot: 0 a ball, 0.5 cut off at its middle."""
    turn = m.rnd.uniform(0, TAU)
    verts, faces = [], []
    for j in range(rows + 1):
        t = j / rows
        r = max(0.12, math.sin(math.pi * (foot + (0.95 - foot) * t))) ** 0.7
        y = h * (1 - math.cos(math.pi * (foot + (1 - foot) * t))) / (1 - math.cos(math.pi)) - h * (1 - math.cos(math.pi * foot)) / 2
        for k in range(sides):
            a = turn + k * TAU / sides
            rr = r * (1 + m.rnd.uniform(-rough, rough))
            verts.append((math.cos(a) * rr * w / 2, y * (1 + m.rnd.uniform(-rough, rough) * 0.3), -math.sin(a) * rr * d / 2))
    for j in range(rows):
        a, b = j * sides, (j + 1) * sides
        faces += [(a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k) for k in range(sides)]
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple(range(len(verts) - sides, len(verts))))
    m._part(verts, faces, at, color, mat, rot, 0.0, sharp=math.radians(smooth))


def sweep(m, path, radii, color, mat="rock", sides=7, flat=1.0, rough=0.0, smooth=65.0, ribs=0):
    """A bent limb through the points, as thick as `radii` at each: a trunk, an arch, a tail. flat: squashed across.
    ribs: so many ridges run along it (a cactus)."""
    sides = ribs * 2 if ribs else sides
    points = [Vector(p) for p in path]
    verts, faces = [], []
    side = None
    for i, p in enumerate(points):
        before = (p - points[i - 1]).normalized() if i else (points[1] - p).normalized()
        after = (points[i + 1] - p).normalized() if i < len(points) - 1 else before
        way = (before + after).normalized()
        if side is None:
            side = way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0))).normalized()
        side = (side - way * side.dot(way)).normalized()
        up = way.cross(side)
        fat = radii[i] / max(0.5, way.dot(after))
        for k in range(sides):
            r = fat * (1 + m.rnd.uniform(-rough, rough)) * (RIB if ribs and k % 2 else 1.0)
            verts.append(tuple(p + (side * math.cos(k * TAU / sides) * flat + up * math.sin(k * TAU / sides)) * r))
    for j in range(len(points) - 1):
        a, b = j * sides, (j + 1) * sides
        faces += [(a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k) for k in range(sides)]
    faces += [tuple(reversed(range(sides))), tuple(range(len(verts) - sides, len(verts)))]
    m._part(verts, faces, (0, 0, 0), color, mat, (0, 0, 0), 0.0, sharp=math.radians(smooth))


RIB = 0.78                              # (how deep the furrow between two ribs is, of the radius)


def ribbed(m, profile, at, color, rot=(0, 0, 0), ribs=7, mat="cloth", closed=True):
    """A round stem with ribs running up it, from [(radius, height), ...]: a cactus. The ridges stay crisp, the furrows soft."""
    sides = ribs * 2
    verts, faces = [], []
    for r, y in profile:
        for k in range(sides):
            out = r * (RIB if k % 2 else 1.0)
            verts.append((math.cos(k * TAU / sides) * out, y, math.sin(k * TAU / sides) * out))
    for j in range(len(profile) - 1):
        a, b = j * sides, (j + 1) * sides
        faces += [(a + k, b + k, b + (k + 1) % sides, a + (k + 1) % sides) for k in range(sides)]
    if closed:
        faces += [tuple(range(sides)), tuple(reversed(range(len(verts) - sides, len(verts))))]
    m._part(verts, faces, at, color, mat, rot, 0.0, sharp=math.radians(60))


def _strata(m, i):
    """The colour of a layer: reds and oranges, now and then a pale band."""
    return ROCK_PALE if i % 3 == 1 else ROCKS[(i + m.rnd.randrange(2)) % 4]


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
        slab(m, w, h + 0.25, d, (x, y, z), color, sides=8, taper=0.9, bevel=min(0.6, h * 0.28), lean=m.rnd.uniform(-0.08, 0.08))
        _solid(m, w, h, d, (x, y, z))
        y += h
        x += m.rnd.uniform(-0.09, 0.09) * w
        z += m.rnd.uniform(-0.09, 0.09) * w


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
    lump(m, 3.8, 2.6, 3.1, (0, -0.3, 0), ROCKS[0], rough=0.14, smooth=72, foot=0.3)
    m.solid((2.4, 2.0, 2.0))


@piece("desert")
def boulder_b(m):
    lump(m, 2.5, 1.5, 2.0, (0, -0.15, 0), ROCKS[2], sides=7, rows=3, rough=0.16, smooth=72, foot=0.3)
    m.solid((1.6, 1.2, 1.3))


@piece("desert")
def boulder_c(m):
    lump(m, 5.4, 2.4, 4.0, (0, -0.4, 0), ROCKS[1], sides=9, rough=0.12, smooth=72, foot=0.32)
    lump(m, 3.0, 1.9, 2.5, (-0.6, 1.5, 0.2), ROCKS[0], sides=7, rows=3, rough=0.15, rot=(0, 30, 9), smooth=72, foot=0.3)
    m.solid((3.9, 1.8, 2.8))
    m.solid((2.0, 1.4, 1.6), (-0.6, 1.7, 0.2))


@piece("desert")
def boulder_d(m):
    """A split one: two halves leaning apart."""
    lump(m, 2.6, 3.4, 2.4, (-1.0, -0.3, 0), ROCKS[3], sides=7, rough=0.13, rot=(0, 0, 10), smooth=72, foot=0.3)
    lump(m, 2.2, 2.7, 2.6, (1.25, -0.3, 0.2), ROCKS[1], sides=7, rough=0.13, rot=(0, 40, -13), smooth=72, foot=0.3)
    m.solid((3.6, 2.4, 2.0))


@piece("desert")
def slab_a(m):
    """A fallen plate of rock, one end up on another."""
    slab(m, 6.4, 0.9, 4.2, (0, 0.2, 0), ROCKS[2], sides=6, taper=0.9, bevel=0.25)
    with m.moved((0.6, 0.9, 0.2), (0, 25, 13)):
        slab(m, 5.2, 0.8, 3.4, (0, 0, 0), ROCK_PALE, sides=6, taper=0.92, bevel=0.22)
    m.solid((5.0, 1.6, 3.2))


@piece("desert")
def slab_b(m):
    """A plate standing on its edge, leaning."""
    with m.moved((0, -0.3, 0), (0, 0, 72)):
        slab(m, 5.0, 1.1, 3.6, (2.0, -0.5, 0), ROCKS[0], sides=6, taper=0.86, bevel=0.3)
    lump(m, 2.2, 1.3, 1.8, (1.9, -0.2, 0.4), ROCKS[1], sides=6, rows=3, smooth=72, foot=0.3)
    m.solid((1.6, 3.6, 3.0), (-0.3, 0, 0))


def _talus(m, count, reach, big):
    """A heap of fallen blocks, biggest in the middle."""
    for k in range(count):
        a = k * 2.4 + m.rnd.uniform(-0.4, 0.4)
        out = reach * math.sqrt(k / count)
        size = big * (1.0 - 0.6 * k / count) * m.rnd.uniform(0.8, 1.15)
        lump(m, size * 1.3, size, size * 1.1, (math.cos(a) * out, -size * 0.2, math.sin(a) * out), ROCKS[k % 4] if k % 3 else TALUS, sides=6, rows=3,
             rough=0.18, rot=(m.rnd.uniform(-14, 14), m.rnd.uniform(0, 360), m.rnd.uniform(-14, 14)), smooth=72, foot=0.3)
    m.solid((reach * 1.1, big * 0.7, reach * 1.1))


@piece("desert")
def talus_a(m):
    _talus(m, 9, 4.2, 2.2)


@piece("desert")
def talus_b(m):
    _talus(m, 13, 6.5, 1.6)


def _skirt(c, w, d, h, x=0.0, z=0.0, spread=2.4):
    """The long slope of fallen rock round the foot of a butte."""
    c.band(c.ring(w * spread, d * spread, x, z, 0.07), -1.0, c.ring(w * (1 + (spread - 1) * 0.55), d * (1 + (spread - 1) * 0.55), x, z, 0.06), h * 0.45,
           SAND_RED, h * 0.05)
    c.band(c.ring(w * (1 + (spread - 1) * 0.6), d * (1 + (spread - 1) * 0.6), x, z, 0.06), h * 0.38, c.ring(w * 1.04, d * 1.04, x, z), h, TALUS, h * 0.06)
    c.m.solid((w * (1 + (spread - 1) * 0.5), h * 0.5, d * (1 + (spread - 1) * 0.5)), (x, 0, z))
    c.m.solid((w * 1.1, h * 0.5, d * 1.1), (x, h * 0.5, z))


def _butte(m, w, d, foot, layers, sides=11, lean=(0.0, 0.0), x=0.0, z=0.0, spread=2.4):
    """foot: height of the skirt of fallen rock. layers: (width share, height) of the cliff bands; a thin band is a ledge."""
    c = Crag(m, sides, 0.27, 0.75)             # (ragged and squarish: a round one with pale ledges is a layer cake)
    _skirt(c, w, d, foot, x, z, spread)
    made = []
    for i, (share, h) in enumerate(layers):
        ledge = h < foot * 0.3
        color = ROCK_PALE if ledge and i % 2 else (ROCK_RED if ledge else _strata(m, i))
        made.append((w * share * (1.012 if ledge else 1.0), d * share * (1.012 if ledge else 1.0), h, color, 0.995 if ledge else 0.965))
    return c.stack(made, foot * 0.9, x, z, lean)


@piece("desert")
def butte_a(m):
    """The classic: one tall block on a wide skirt."""
    _butte(m, 60, 46, 34, [(1.0, 26), (0.97, 3), (0.88, 30), (0.86, 3), (0.78, 9)], lean=(0.03, 0.0))


@piece("desert")
def butte_b(m):
    """Stepped, with a tower on one end."""
    y = _butte(m, 52, 40, 28, [(1.0, 24), (1.0, 5), (0.82, 20), (0.8, 4)], lean=(-0.02, 0.02))
    Crag(m, 8, 0.2).stack([(17, 14, 16, ROCKS[1], 0.86), (15, 12, 3, ROCK_PALE, 0.98), (11, 10, 9, ROCKS[3], 0.8)], y - 1.0, -11, 3, (-0.04, 0.0), solid=False)


@piece("desert")
def butte_c(m):
    """A mitten: a block with a thumb standing beside it."""
    _butte(m, 40, 30, 30, [(1.0, 30), (1.0, 4), (0.86, 22), (0.84, 4), (0.6, 8)], sides=9, lean=(0.04, 0.0))
    Crag(m, 7, 0.2).stack([(13, 11, 26, ROCKS[0], 0.8), (10, 9, 3, ROCK_PALE, 0.97), (8, 7, 20, ROCKS[3], 0.72), (5.5, 5, 6, ROCKS[1], 0.7)], 20, -30, 2,
                          (-0.05, 0.02), solid=False)
    m.solid((9, 60, 8), (-31, 10, 2))


@piece("desert")
def mesa_a(m):
    """A long table."""
    _butte(m, 190, 96, 34, [(1.0, 22), (1.0, 5), (0.95, 24), (0.94, 5), (0.9, 6)], sides=15, spread=1.7)


@piece("desert")
def mesa_b(m):
    """A table with a second storey at one end."""
    y = _butte(m, 140, 90, 30, [(1.0, 20), (1.0, 5), (0.93, 20), (0.92, 4)], sides=13, spread=1.8)
    Crag(m, 9, 0.18).stack([(56, 44, 17, ROCKS[0], 0.9), (54, 42, 4, ROCK_PALE, 0.98), (40, 32, 12, ROCKS[3], 0.86)], y - 1.0, 30, -6, solid=False)


@piece("desert")
def mesa_c(m):
    """A low broken one: two tables that were one."""
    _butte(m, 84, 60, 24, [(1.0, 18), (1.0, 4), (0.9, 14), (0.88, 4)], sides=11, x=-52, spread=1.9, lean=(-0.03, 0.0))
    _butte(m, 60, 54, 22, [(1.0, 16), (1.0, 4), (0.86, 18), (0.6, 6)], sides=10, x=50, z=8, spread=1.9, lean=(0.04, 0.0))


def _spire(m, w, layers, lean, foot=0.0):
    c = Crag(m, 7, 0.2)
    y = 0.0
    if foot:
        c.band(c.ring(w * 2.6, w * 2.4, wob=0.08), -0.6, c.ring(w * 1.1, w * 1.05), foot, TALUS, foot * 0.08)
        y = foot * 0.85
    made = [(w * share, w * share * 0.88, h, ROCK_PALE if h < w * 0.5 else _strata(m, i), 0.97 if h < w * 0.5 else 0.86) for i, (share, h) in enumerate(layers)]
    top = c.stack(made, y, 0, 0, lean, solid=False)
    m.solid_round(w * 0.36, top * 0.9)
    return top


@piece("desert")
def spire_a(m):
    _spire(m, 7.5, [(1.0, 9), (0.9, 1.6), (0.72, 10), (0.66, 1.4), (0.5, 8), (0.3, 5)], (0.05, 0.02), foot=4)


@piece("desert")
def spire_b(m):
    _spire(m, 5.5, [(1.0, 6), (0.84, 1.2), (0.7, 7), (0.45, 5), (0.5, 1.2), (0.26, 3)], (-0.07, 0.03), foot=3)


@piece("desert")
def spire_c(m):
    """Two fingers from one foot."""
    _spire(m, 6.0, [(1.0, 5), (0.9, 1.2), (0.62, 9), (0.56, 1.2), (0.36, 6)], (0.09, 0.0), foot=3)
    Crag(m, 6, 0.2).stack([(3.6, 3.2, 6, ROCKS[1], 0.84), (3.3, 3.0, 1.0, ROCK_PALE, 0.97), (2.4, 2.2, 5, ROCKS[3], 0.6)], 1.5, -3.6, 1.0, (-0.1, 0.0), solid=False)


def _hoodoo(m, w, neck, cap, at=(0.0, 0.0), lean=(0.0, 0.0), solid=True):
    """A pillar of soft rock under a hat of hard rock: neck is [(width share, height)...], cap (width share, height)."""
    c = Crag(m, 7, 0.18, 0.3)
    made = [(w * share, w * share * 0.9, h, ROCKS[(i + 1) % 4] if i % 2 == 0 else ROCK_PALE, 0.82 if i % 2 == 0 else 1.0) for i, (share, h) in enumerate(neck)]
    y = c.stack(made, -0.3, at[0], at[1], lean, solid=False)
    x, z = at[0] + lean[0] * y, at[1] + lean[1] * y
    c.band(c.ring(w * cap[0] * 0.8, w * cap[0] * 0.74, x, z), y - 0.1, c.ring(w * cap[0], w * cap[0] * 0.9, x, z), y + cap[1] * 0.5, ROCK_RED, cap[1] * 0.2)
    c.band(c.ring(w * cap[0], w * cap[0] * 0.9, x, z), y + cap[1] * 0.45, c.ring(w * cap[0] * 0.6, w * cap[0] * 0.55, x, z), y + cap[1], ROCKS[3], cap[1] * 0.2)
    if solid:
        m.solid_round(w * 0.36, y + cap[1], (at[0] + lean[0] * y * 0.5, 0, at[1] + lean[1] * y * 0.5))
    return y + cap[1]


@piece("desert")
def hoodoo_a(m):
    _hoodoo(m, 3.4, [(1.0, 2.6), (0.7, 0.5), (0.62, 3.2), (0.5, 0.4), (0.44, 1.6)], (0.86, 1.5), lean=(0.05, 0.0))


@piece("desert")
def hoodoo_b(m):
    _hoodoo(m, 2.6, [(1.0, 1.8), (0.66, 0.4), (0.56, 2.2)], (1.1, 1.3), lean=(-0.08, 0.04))


@piece("desert")
def hoodoo_c(m):
    """A family of three."""
    _hoodoo(m, 3.0, [(1.0, 2.4), (0.7, 0.5), (0.58, 3.6), (0.46, 0.4), (0.4, 1.4)], (0.8, 1.4), (0, 0), (0.04, 0.02))
    _hoodoo(m, 2.3, [(1.0, 1.6), (0.68, 0.4), (0.56, 2.4)], (0.95, 1.1), (2.9, 0.8), (0.07, 0.0), solid=False)
    _hoodoo(m, 1.7, [(1.0, 1.2), (0.6, 1.4)], (1.05, 0.9), (-2.2, 1.6), (-0.1, 0.0), solid=False)


def _arch(m, span, rise, thick, bands=5, at=(0.0, 0.0)):
    """A bow of rock over a gap, in bands of colour that lie level; fat feet, a thin crown."""
    points = []
    steps = bands * 2
    for k in range(steps + 1):
        a = math.pi * k / steps
        points.append((at[0] - math.cos(a) * span / 2, math.sin(a) ** 0.8 * rise - 0.6, at[1] + math.sin(a * 2) * span * 0.03))
    radii = [thick * (1.0 - 0.52 * math.sin(math.pi * k / steps)) for k in range(steps + 1)]
    for b in range(steps // 2):
        i = b * 2
        level = min(b, steps // 2 - 1 - b)
        sweep(m, points[i:i + 3], radii[i:i + 3], ROCK_PALE if level % 3 == 1 else ROCKS[level % 4], sides=7, flat=0.8, rough=0.08, smooth=72)
    for side in (-1, 1):
        lump(m, thick * 3.2, thick * 1.5, thick * 2.6, (at[0] + side * span / 2, -thick * 0.3, at[1]), TALUS, sides=8, rows=3, smooth=72, foot=0.36)
        m.solid_round(thick * 0.8, rise * 0.55, (at[0] + side * span * 0.46, 0, at[1]))


@piece("desert")
def arch_a(m):
    """A small arch: a truck fits under it, just."""
    _arch(m, 11.0, 7.0, 1.5, bands=4)


@piece("desert")
def balanced_a(m):
    """A rock on a neck too thin for it."""
    Crag(m, 6, 0.2).stack([(2.6, 2.4, 1.3, ROCKS[1], 0.7), (1.7, 1.6, 0.4, ROCK_PALE, 1.0), (1.5, 1.4, 1.5, ROCKS[3], 0.62)], -0.2, 0, 0, (0.06, 0.0), solid=False)
    lump(m, 3.6, 2.5, 3.0, (0.35, 2.75, 0), ROCKS[0], sides=8, rough=0.12, rot=(0, 20, -9), smooth=72, foot=0.22)
    m.solid_round(0.8, 3.0)
    m.solid((2.6, 2.0, 2.3), (0.35, 3.0, 0))


# --- Plants -----------------------------------------------------------------------------------------------------------

def _limb(m, r, h, at, color, rot=(0, 0, 0)):
    """An upright ribbed stem: thin at the foot, fattest a third of the way up, tapering to a paler domed top."""
    with m.moved(at, rot):
        ribbed(m, [(r * 0.74, 0), (r * 1.1, h * 0.3), (r * 1.0, h * 0.62), (r * 0.9, h - r * 0.9)], (0, 0, 0), color)
        ribbed(m, [(r * 0.9, h - r * 0.9), (r * 0.8, h - r * 0.42), (r * 0.5, h - r * 0.1), (r * 0.14, h)], (0, 0, 0), _tint(CACTUS_PALE, 1.04))


def _arm(m, r, out, y, up, turn, color, lean=0.0):
    """An arm of a saguaro: out from the trunk at `turn` degrees round it, then up."""
    with m.moved((0, 0, 0), (0, turn, 0)):
        sweep(m, [(0, y, 0), (out * 0.5, y - 0.04 * out, 0), (out * 0.82, y + 0.03 * out, 0), (out * 0.98 + lean * 0.1, y + 0.2 * out, 0),
                  (out + lean * 0.3, y + 0.46 * out, 0)], [r * 0.9, r, r * 1.06, r * 1.06, r], color, "cloth", ribs=6)
        _limb(m, r, up, (out + lean * 0.3, y + 0.42 * out, 0), color, (0, 0, -lean * 14))


@piece("desert")
def saguaro_a(m):
    _limb(m, 0.36, 5.2, (0, -0.1, 0), CACTUS, (2, 0, -3))
    _arm(m, 0.24, 1.1, 2.0, 2.0, 0, CACTUS)
    _arm(m, 0.21, 0.95, 2.8, 1.2, 170, CACTUS_DARK, 0.5)
    for x, z, size in ((0.1, 0.05, 0.3), (-0.12, 0.12, 0.22), (0.02, -0.16, 0.2)):          # (it is in flower)
        lump(m, size, size * 0.8, size, (x + 0.27, 5.02 - abs(x), z), CREAM, "cloth", sides=7, rows=3, smooth=80, foot=0.15)
    m.solid_round(0.34, 5.0)


@piece("desert")
def saguaro_b(m):
    _limb(m, 0.31, 3.4, (0, -0.1, 0), CACTUS_DARK, (-3, 0, 4))
    _arm(m, 0.2, 0.8, 1.3, 1.1, 200, CACTUS)
    m.solid_round(0.3, 3.2)


@piece("desert")
def saguaro_c(m):
    """An old one: four arms, one of them drooping."""
    _limb(m, 0.42, 6.6, (0, -0.1, 0), CACTUS, (0, 0, 2))
    _arm(m, 0.27, 1.25, 2.2, 2.6, 10, CACTUS)
    _arm(m, 0.25, 1.1, 3.0, 2.2, 150, CACTUS_DARK, -0.4)
    _arm(m, 0.22, 0.9, 3.9, 1.3, 260, CACTUS)
    sweep(m, [(0, 4.4, 0), (0, 4.5, 0.8), (0, 4.0, 1.25), (0, 3.3, 1.3)], [0.2, 0.2, 0.19, 0.15], CACTUS_DARK, "cloth", ribs=6)
    m.solid_round(0.4, 6.4)


@piece("desert", shadow=False)
def saguaro_young(m):
    """A spear with no arms yet."""
    _limb(m, 0.26, 1.7, (0, -0.05, 0), CACTUS, (0, 0, 5))
    m.solid_round(0.24, 1.6)


def _joshua(m, trunk, limbs):
    """A shaggy trunk that forks; each limb ends in a ball of spikes. limbs: (start along the trunk, end point, thickness)."""
    sweep(m, trunk, [0.3, 0.27, 0.24, 0.2][:len(trunk)], WOOD_DARK, "cloth", sides=7, rough=0.1)
    for k, (start, end, r) in enumerate(limbs):
        a = Vector(trunk[start])
        b = Vector(end)
        mid = a.lerp(b, 0.55) + Vector((0, -0.25, 0))
        sweep(m, [tuple(a), tuple(mid), tuple(b)], [r * 1.15, r, r * 0.9], WOOD_DARK if k % 2 else WOOD, "cloth", sides=6, rough=0.1)
        lump(m, 1.15, 1.0, 1.15, (b.x, b.y - 0.3, b.z), JOSHUA if k % 2 else CACTUS_PALE, "cloth", sides=8, rows=3, rough=0.16, smooth=80, foot=0.12)
        for s in range(4):
            turn = s * 90 + k * 37
            m.lathe([(0.11, 0), (0.02, 0.62)], (b.x, b.y + 0.15, b.z), JOSHUA, "cloth", (58, turn, 0), sides=4)
    m.solid_round(0.3, trunk[-1][1])


@piece("desert")
def joshua_a(m):
    _joshua(m, [(0, -0.1, 0), (0.15, 1.3, 0), (0.05, 2.3, 0.1), (0.3, 3.0, 0.1)],
            [(2, (-1.3, 3.5, 0.2), 0.17), (3, (1.25, 4.3, -0.2), 0.16), (3, (0.2, 4.6, 0.9), 0.15), (1, (1.5, 2.6, 0.7), 0.15), (2, (-0.5, 4.0, -1.0), 0.14)])


@piece("desert")
def joshua_b(m):
    _joshua(m, [(0, -0.1, 0), (-0.2, 1.0, 0.1), (-0.1, 1.9, 0)], [(2, (-1.0, 2.9, 0.1), 0.16), (2, (0.8, 3.1, 0.3), 0.15), (1, (0.9, 1.9, -0.6), 0.14)])


@piece("desert")
def ocotillo(m):
    """Long thorny whips from one root, each with a red tip."""
    for k in range(8):
        a = k * TAU / 8 + m.rnd.uniform(-0.3, 0.3)
        out = m.rnd.uniform(0.8, 1.5)
        h = m.rnd.uniform(2.6, 3.8)
        x, z = math.cos(a) * out, math.sin(a) * out
        sweep(m, [(x * 0.08, -0.05, z * 0.08), (x * 0.4, h * 0.45, z * 0.4), (x * 0.82, h * 0.82, z * 0.82), (x, h, z)], [0.06, 0.05, 0.045, 0.035],
              CACTUS_DARK if k % 2 else JOSHUA, "cloth", sides=4)
        m.lathe([(0.07, 0), (0.09, 0.16), (0.02, 0.42)], (x, h - 0.04, z), RED, "cloth", (m.rnd.uniform(-20, 20), 0, m.rnd.uniform(-20, 20)), sides=5)
    m.solid_round(0.2, 1.4)


def _yucca(m, blades, reach, stalk):
    for k in range(blades):
        turn = k * 360 / blades + m.rnd.uniform(-14, 14)
        lean = 68 if k % 3 == 0 else (44 if k % 3 == 1 else 20)
        m.lathe([(0.075, 0), (0.09, reach * 0.4), (0.012, reach * m.rnd.uniform(0.85, 1.1))], (0, 0.05, 0), CACTUS_PALE if k % 2 else SAGE, "cloth",
                (lean, turn, 0), sides=4)
    if stalk:
        sweep(m, [(0, 0.1, 0), (0.05, stalk * 0.6, 0), (0.16, stalk, 0.04)], [0.045, 0.04, 0.035], STRAW, "cloth", sides=5)
        lump(m, 0.42, 0.9, 0.42, (0.16, stalk - 0.2, 0.04), CREAM, "cloth", sides=7, rows=3, rough=0.1, smooth=80, foot=0.1)
    m.solid_round(0.2, 0.6)


@piece("desert", shadow=False)
def yucca_a(m):
    _yucca(m, 13, 0.95, 2.3)


@piece("desert", shadow=False)
def yucca_b(m):
    _yucca(m, 10, 0.7, 0)


def _pads(m, pads, fruit):
    """Prickly pear: flat pads growing out of one another. pads: (x, y, z, size, turn, lean)."""
    for k, (x, y, z, size, turn, lean) in enumerate(pads):
        lump(m, size, size * 1.15, size * 0.3, (x, y, z), CACTUS if k % 2 else CACTUS_PALE, "cloth", sides=8, rows=3, rough=0.07, rot=(0, turn, lean),
             smooth=50, foot=0.1)
    for x, y, z in fruit:
        lump(m, 0.24, 0.26, 0.24, (x, y - 0.04, z), RED, "cloth", sides=7, rows=3, rough=0.05, smooth=80, foot=0.12)
    m.solid_round(0.3, 0.7)


@piece("desert", shadow=False)
def prickly_a(m):
    _pads(m, [(0, -0.05, 0, 0.62, 10, 6), (0.32, 0.5, 0.03, 0.52, -25, -24), (-0.28, 0.55, 0, 0.5, 30, 22), (0.6, 0.95, 0.08, 0.4, 0, -30),
              (-0.5, 1.02, 0.02, 0.36, 60, 35), (0.6, -0.05, 0.3, 0.5, 80, -12), (-0.7, -0.05, -0.2, 0.46, -50, 14)],
          [(0.76, 1.36, 0.1), (-0.62, 1.4, 0.03), (0.38, 1.06, 0.05)])


@piece("desert", shadow=False)
def prickly_b(m):
    _pads(m, [(0, -0.05, 0, 0.5, -20, -8), (0.25, 0.42, 0, 0.42, 20, -28), (-0.22, 0.44, 0.02, 0.36, -40, 26), (0.5, -0.04, -0.2, 0.36, 70, 10)],
          [(0.42, 0.9, 0.0)])


@piece("desert", shadow=False)
def barrel_cactus(m):
    for x, z, s in ((0, 0, 1.0), (0.52, 0.22, 0.62), (-0.2, 0.5, 0.45)):
        ribbed(m, [(0.24 * s, 0), (0.38 * s, 0.22 * s), (0.38 * s, 0.56 * s), (0.24 * s, 0.76 * s), (0.08 * s, 0.82 * s)], (x, -0.04, z), CACTUS_DARK,
               (m.rnd.uniform(-8, 8), 0, m.rnd.uniform(-8, 8)), ribs=8)
        lump(m, 0.26 * s, 0.16 * s, 0.26 * s, (x, 0.74 * s, z), YELLOW, "cloth", sides=7, rows=3, smooth=80, foot=0.2)
    m.solid_round(0.36, 0.7)


def _sage(m, count, reach, tall, colors):
    """Brush: soft round balls of leaf, one against the next, the tallest in the middle, and bare twigs standing out of
    them (so that nobody takes it for a stone)."""
    for k in range(count):
        a = k * 2.4
        out = reach * 0.5 * math.sqrt(k / count)
        size = tall * (1.0 - 0.45 * k / count) * m.rnd.uniform(0.85, 1.1)
        lump(m, size * 1.15, size, size * 1.05, (math.cos(a) * out, -size * 0.12, math.sin(a) * out), colors[k % len(colors)], "cloth", sides=8, rows=3,
             rough=0.16, smooth=80, foot=0.2)
    for k in range(count + 1):
        a = k * 2.1 + 0.5
        out = reach * m.rnd.uniform(0.08, 0.3)
        h = tall * m.rnd.uniform(1.05, 1.35)
        x, z = math.cos(a) * out, math.sin(a) * out
        sweep(m, [(x, tall * 0.3, z), (x * 1.5, h * 0.72, z * 1.5), (x * 2.1 + m.rnd.uniform(-0.1, 0.1), h, z * 2.1)], [0.036, 0.03, 0.012], TWIG, "cloth",
              sides=3)


@piece("desert", shadow=False)
def sage_a(m):
    """Grey-green sagebrush."""
    _sage(m, 5, 1.5, 0.95, (SAGE_GREEN, _tint(SAGE_GREEN, 1.1), _tint(SAGE_GREEN, 0.9)))
    m.solid_round(0.1, 0.3)


@piece("desert", shadow=False)
def sage_b(m):
    """A small yellow-green one."""
    _sage(m, 3, 0.95, 0.6, (BRUSH_GREEN, _tint(BRUSH_GREEN, 0.9)))
    m.solid_round(0.1, 0.25)


@piece("desert", shadow=False)
def sage_c(m):
    """A wide low one, dry at one side."""
    _sage(m, 7, 2.3, 0.8, (BRUSH_GREEN, _tint(BRUSH_GREEN, 1.1), _tint(SAGE_GREEN, 0.95), _tint(BRUSH_GREEN, 0.88)))
    m.solid_round(0.1, 0.3)


def _tuft(m, count, reach, tall, colors):
    """Dry grass: rounded blades leaning out from one root."""
    for k in range(count):
        a = k * TAU / count + m.rnd.uniform(-0.35, 0.35)
        lean = m.rnd.uniform(22, 44) if k < count - 2 else m.rnd.uniform(0, 12)
        h = tall * m.rnd.uniform(0.75, 1.15)
        w = reach * 0.1
        with m.moved((0, 0, 0), (0, math.degrees(a), 0)):
            m.lathe([(w * 0.6, 0), (w, h * 0.45), (w * 0.12, h)], (0, -0.03, 0), colors[k % len(colors)], "cloth", rot=(lean, 0, 0), sides=4)


@piece("desert", shadow=False)
def grass_a(m):
    _tuft(m, 12, 0.9, 0.9, (STRAW, (0.86, 0.70, 0.42), (0.93, 0.80, 0.50)))
    m.solid_round(0.1, 0.3)


@piece("desert", shadow=False)
def grass_b(m):
    _tuft(m, 8, 0.6, 0.55, ((0.86, 0.70, 0.42), STRAW))
    m.solid_round(0.1, 0.25)


@piece("desert")
def dead_tree(m):
    """Bleached, leaning, bare."""
    sweep(m, [(0, -0.1, 0), (0.2, 1.2, 0.05), (0.7, 2.4, 0), (0.9, 3.4, 0.2)], [0.3, 0.24, 0.19, 0.12], WOOD_PALE, "cloth", sides=7, rough=0.1)
    for start, end, r in (((0.3, 1.5, 0.03), (-1.3, 2.9, 0.4), 0.13), ((0.7, 2.4, 0), (2.2, 3.3, -0.5), 0.12), ((0.8, 3.0, 0.1), (0.2, 4.5, 0.9), 0.09),
                          ((-0.7, 2.3, 0.2), (-1.6, 2.5, -0.7), 0.07), ((1.5, 2.9, -0.3), (1.9, 4.0, 0.1), 0.06)):
        a, b = Vector(start), Vector(end)
        sweep(m, [start, tuple(a.lerp(b, 0.5) + Vector((0, 0.18, 0))), end], [r, r * 0.8, r * 0.4], WOOD_PALE if r > 0.1 else CREAM, "cloth", sides=5)
    m.solid_round(0.28, 3.0, (0.3, 0, 0))


@piece("desert", shadow=False)
def tumbleweed(m):
    """A ball of dry twigs: hoops of straw crossing each other."""
    for k in range(5):
        with m.moved((0, 0.36, 0), (k * 37, k * 71, k * 23)):
            r = 0.34 * m.rnd.uniform(0.85, 1.1)
            m.tube([(math.cos(a * TAU / 7) * r, math.sin(a * TAU / 7) * r * m.rnd.uniform(0.85, 1.1), m.rnd.uniform(-0.05, 0.05)) for a in range(8)], 0.022,
                   (0.78, 0.62, 0.40) if k % 2 else (0.66, 0.50, 0.34), "cloth", sides=3)
    m.solid_round(0.3, 0.6)


# --- What people left -------------------------------------------------------------------------------------------------

def _pole(m, arms):
    """A telegraph pole that has stood too long. Its wires hang from (-1, 7.64, 0.14), (0, 8.38, 0) and (1, 7.64, 0.14):
    SceneryPlan.ARMS."""
    sweep(m, [(0, -0.3, 0), (0.07, 2.8, 0.02), (-0.05, 5.6, 0), (0, 8.2, 0)], [0.19, 0.17, 0.14, 0.11], WOOD_DARK, "cloth", sides=7)
    m.box((2.5, 0.17, 0.15), (0, 7.3, 0.14), WOOD_DARK, "cloth", rot=(0, 0, 2.5))
    m.box((0.07, 1.25, 0.06), (-0.75, 6.5, 0.12), WOOD, "cloth", rot=(0, 0, -40))
    for x in (-1.0, 0.0, 1.0):
        m.cyl(0.06, 0.2, (x, 7.46 if x else 8.2, 0.14 if x else 0), MINT, "cloth", sides=6)
    if arms > 1:
        m.box((1.7, 0.15, 0.14), (0.05, 6.3, 0.14), WOOD, "cloth", rot=(0, 0, -4))
        for x in (-0.7, 0.75):
            m.cyl(0.055, 0.18, (x, 6.44, 0.14), MINT, "cloth", sides=6)
    m.solid_round(0.17, 8.0)


@piece("desert")
def pole(m):
    _pole(m, 1)


@piece("desert")
def pole_b(m):
    _pole(m, 2)


@piece("desert")
def edge_post(m):
    """A weathered post at the edge of a dirt road, its head painted once."""
    m.box((0.24, 0.95, 0.21), (0, 0, 0), WOOD, "cloth", bevel=0.03, taper=0.86)
    m.box((0.22, 0.34, 0.20), (0, 0.95, 0), CREAM, "cloth", bevel=0.03, taper=0.9)
    m.solid_round(0.11, 1.28)


@piece("desert")
def mile_post(m):
    """A fat concrete marker with a painted head and two bands: how far along."""
    m.box((0.42, 1.0, 0.3), (0, -0.1, 0), CREAM, "plaster", rot=(3, 0, -5), bevel=0.06, taper=0.82)
    m.box((0.37, 0.16, 0.31), (-0.03, 0.5, 0.0), RED, "plaster", rot=(3, 0, -5), bevel=0.02)
    m.box((0.36, 0.08, 0.31), (-0.05, 0.72, 0.0), PLUM, "plaster", rot=(3, 0, -5), bevel=0.02)
    m.solid_round(0.2, 0.9)


def _diamond(m, mark, post=2.3, lean=(0.0, 0.0), hang=0.0, sunk=0.0, color=YELLOW):
    """A warning diamond on a crooked post, facing +z. mark(m) draws on it round (0, 0), 0.6 to each corner."""
    with m.moved((0, -sunk, 0), (lean[0], 0, lean[1])):
        m.box((0.1, post, 0.08), (0, 0, 0), WOOD_DARK, "cloth", bevel=0.015, taper=0.85)
        with m.moved((0, post - 0.45, 0.07), (0, 0, hang)):
            m.extrude([(0, -0.62), (0.62, 0), (0, 0.62), (-0.62, 0)], 0.045, (0, 0, 0), color, bevel=0.014)
            m.extrude([(0, -0.52), (0.52, 0), (0, 0.52), (-0.52, 0)], 0.02, (0, 0, 0.022), _tint(color, 1.06))
            m.cyl(0.03, 0.03, (0, 0.42, 0.035), STEEL, sides=6, lie="z")
            with m.moved((0, 0, 0.045)):
                mark(m)
    m.solid_round(0.08, max(0.5, post - sunk))


def _ink(m, outline, at=(0, 0, 0), rot=(0, 0, 0)):
    m.extrude(outline, 0.02, at, PLUM, rot=rot)


def _line(m, points, r=0.032):
    m.tube([(x, y, 0) for x, y in points], r, PLUM, sides=4)


def _arrow(m, side):
    _line(m, [(-side * 0.14, -0.24), (-side * 0.14, 0.0), (-side * 0.04, 0.14), (side * 0.1, 0.14)], 0.04)
    _ink(m, [(side * 0.08, 0.0), (side * 0.3, 0.14), (side * 0.08, 0.28)])


def _truck_mark(m, at, tilt):
    with m.moved(at, (0, 0, tilt)):
        _ink(m, [(-0.2, 0.05), (0.2, 0.05), (0.2, 0.17), (0.06, 0.17), (0.06, 0.27), (-0.08, 0.27), (-0.08, 0.17), (-0.2, 0.17)])
        for x in (-0.12, 0.12):
            m.cyl(0.05, 0.02, (x, 0.04, 0), PLUM, sides=7, lie="z")


@piece("desert")
def sign_left(m):
    _diamond(m, lambda m: _arrow(m, -1), lean=(3, -5))


@piece("desert")
def sign_right(m):
    _diamond(m, lambda m: _arrow(m, 1), lean=(-2, 6))


@piece("desert")
def sign_bumps(m):
    """Washboard ahead: the sign has been shaken off one bolt and hangs."""
    def mark(m):
        _line(m, [(-0.34, -0.2), (-0.22, -0.08), (-0.1, -0.2), (0.02, -0.08), (0.14, -0.2), (0.26, -0.08), (0.36, -0.2)])
        _truck_mark(m, (0.02, -0.06, 0), 12)
    _diamond(m, mark, lean=(2, 4), hang=38)


@piece("desert")
def sign_ruts(m):
    """Ruts: two tracks that wander apart."""
    def mark(m):
        _line(m, [(-0.1, -0.36), (-0.16, -0.12), (-0.06, 0.1), (-0.2, 0.34)])
        _line(m, [(0.1, -0.36), (0.14, -0.12), (0.24, 0.1), (0.12, 0.34)])
    _diamond(m, mark, lean=(-3, -7), hang=-6)


@piece("desert")
def sign_rocks(m):
    """Rocks ahead: one of them has already found the sign."""
    def mark(m):
        _ink(m, [(-0.36, -0.2), (-0.3, -0.02), (-0.14, 0.02), (-0.06, -0.2)])
        _ink(m, [(-0.04, -0.2), (0.02, 0.1), (0.2, 0.16), (0.32, -0.04), (0.3, -0.2)])
        _ink(m, [(-0.16, 0.2), (-0.06, 0.3), (0.04, 0.22), (-0.04, 0.12)])
    _diamond(m, mark, post=2.2, lean=(0, 52), hang=-20)
    lump(m, 1.25, 0.95, 1.1, (-0.75, -0.1, 0.05), ROCKS[0], sides=7, rows=3, rough=0.15, smooth=72, foot=0.3)
    m.solid((1.0, 0.8, 0.9), (-0.75, 0, 0.05))


@piece("desert")
def sign_steep(m):
    """A steep loose climb: the sign stands at the slope it warns of."""
    def mark(m):
        _ink(m, [(-0.4, -0.22), (0.4, -0.22), (0.4, 0.12)])
        _truck_mark(m, (-0.02, -0.07, 0), 23)
    _diamond(m, mark, lean=(0, -23))


@piece("desert")
def sign_sand(m):
    """Soft sand: the sign has sunk to its neck in it."""
    def mark(m):
        _line(m, [(-0.4, -0.1), (-0.24, -0.04), (-0.08, -0.1), (0.08, -0.04), (0.24, -0.1), (0.4, -0.04)])
        _truck_mark(m, (0.0, -0.14, 0), -9)
    _diamond(m, mark, post=2.3, lean=(6, -11), sunk=1.25)
    lump(m, 1.7, 0.5, 1.5, (0.1, -0.2, 0), SAND, "sand", sides=8, rows=2, rough=0.06, smooth=60, foot=0.4)


@piece("desert")
def sign_washout(m):
    """The road is gone ahead: the sign leans out over where it was."""
    def mark(m):
        _ink(m, [(-0.42, -0.14), (-0.12, -0.14), (-0.16, -0.24), (-0.42, -0.24)])
        _ink(m, [(0.14, -0.14), (0.42, -0.14), (0.42, -0.24), (0.18, -0.24)])
        _truck_mark(m, (0.0, -0.3, 0), -50)
    _diamond(m, mark, lean=(24, 3), hang=5)


@piece("desert")
def sign_shot(m):
    """A sign nobody can read any more: bleached, shot at, hanging off one nail."""
    def mark(m):
        for x, y in ((-0.2, 0.1), (0.14, 0.22), (0.05, -0.18), (-0.1, -0.3), (0.3, -0.02)):
            m.cyl(0.035, 0.02, (x, y, 0), PLUM, sides=6, lie="z")
    _diamond(m, mark, lean=(-4, 9), hang=64, color=CREAM)


@piece("desert")
def cattle_guard(m):
    """Rails across the road between two fat posts: 9 m wide, flat enough to drive over."""
    for k in range(7):
        m.cyl(0.07, 8.4, (0, 0.02, -0.9 + k * 0.3), STEEL if k % 2 else RUST, "steel", sides=6, lie="x")
    for x in (-4.5, 4.5):
        m.box((0.36, 1.5, 2.2), (x, -0.1, 0), WOOD_DARK, "wood", rot=(0, 0, 4 if x > 0 else -6), bevel=0.05, taper=0.88)
        m.box((0.42, 0.2, 0.42), (x, 1.35, 0), CREAM, "wood", rot=(0, 0, 4 if x > 0 else -6), bevel=0.04)
        m.solid((0.4, 1.4, 2.2), (x, 0, 0))


def _fence(m, posts, apart, broken):
    """Barbed wire on crooked posts, running along x."""
    half = (posts - 1) * apart / 2
    tops = []
    for k in range(posts):
        x = -half + k * apart
        h = m.rnd.uniform(1.15, 1.45)
        lean = m.rnd.uniform(-9, 9) if not (broken and k == posts - 1) else 58
        m.box((0.13, h, 0.12), (x, -0.1, m.rnd.uniform(-0.08, 0.08)), WOOD_DARK if k % 2 else WOOD, "cloth", rot=(m.rnd.uniform(-6, 6), 0, lean), bevel=0.02,
              taper=0.8)
        tops.append((x - math.sin(math.radians(lean)) * h, math.cos(math.radians(lean)) * h - 0.1))
    for k in range(posts - 1):
        for share in (0.9, 0.62, 0.34):
            if broken and k == posts - 2 and share > 0.5:
                continue
            (x0, y0), (x1, y1) = tops[k], tops[k + 1]
            m.tube([(x0, y0 * share, 0.07), ((x0 + x1) / 2, (y0 + y1) / 2 * share - 0.07, 0.07), (x1, y1 * share, 0.07)], 0.014, PLUM, "steel", sides=3)
    m.solid((half * 2, 1.0, 0.12))


@piece("desert", shadow=False)
def fence_run(m):
    _fence(m, 4, 3.0, False)


@piece("desert", shadow=False)
def fence_broken(m):
    _fence(m, 3, 3.0, True)


@piece("desert")
def windmill(m):
    """A water pump on a lattice tower: its wheel has lost blades, its tail points nowhere."""
    for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.box((0.12, 9.3, 0.12), (x * 1.25, -0.1, z * 1.25), STEEL, "steel", rot=(-z * 7.5, 0, x * 7.5), bevel=0.02)
    for y, w in ((2.2, 1.0), (4.6, 0.7), (7.0, 0.38)):
        for a in range(4):
            with m.moved((0, y, 0), (0, a * 90, 0)):
                m.box((w * 2.5, 0.08, 0.07), (0, 0, w * 1.25), RUST, "steel", rot=(0, 0, m.rnd.uniform(-4, 4)))
    with m.moved((0, 9.3, 0), (0, 25, 4)):
        m.cyl(0.16, 0.5, (0, 0, 0.35), RUST, "steel", sides=8, lie="z")
        for k in range(12):
            if k in (3, 4, 9):
                continue
            with m.moved((0, 0, 0.62), (0, 0, k * 30)):
                m.box((0.34, 1.35, 0.03), (0, 0.3, 0), CREAM if k % 2 else STEEL, "paint", rot=(0, 18, 0), bevel=0.01, taper=1.5)
        m.box((0.04, 0.9, 1.7), (0, -0.4, -1.9), RED, "paint", rot=(0, 0, 0), bevel=0.02, taper=1.0)
        m.box((0.06, 0.08, 1.6), (0, 0, -0.9), STEEL, "steel")
    m.box((1.9, 0.75, 1.9), (2.6, -0.1, 0.4), RUST, "paint", bevel=0.1, taper=1.04)
    m.box((1.7, 0.05, 1.7), (2.6, 0.5, 0.4), TEAL, "paint", bevel=0.0)
    m.solid((1.9, 0.7, 1.9), (2.6, 0, 0.4))
    m.solid((2.4, 4.0, 2.4))
    m.solid_round(0.5, 5.0, (0, 4.0, 0))


@piece("desert")
def water_tower(m):
    """A railway water tank on four crooked legs, with a spout that hangs."""
    for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.box((0.26, 5.6, 0.26), (x * 1.75, -0.1, z * 1.75), WOOD_DARK, "wood", rot=(-z * 4, 0, x * 4 + 2), bevel=0.04)
    for a in range(4):
        with m.moved((0, 0, 0), (0, a * 90, 0)):
            m.box((0.1, 4.6, 0.08), (-1.5, 0.4, 1.62), WOOD, "wood", rot=(0, 0, -40))
    with m.moved((0.2, 5.4, 0), (0, 0, 3)):
        m.cyl(2.4, 3.3, (0, 0, 0), RUST_PALE, "wood", sides=14, top=2.25, bevel=0.06)
        for y in (0.5, 1.6, 2.7):
            m.cyl(2.44, 0.14, (0, y, 0), PLUM, "steel", sides=14, top=2.4)
        m.lathe([(2.6, 0), (1.3, 0.9), (0.14, 1.4)], (0, 3.3, 0), RUST, "paint", sides=14, bevel=0.05)
        m.box((0.16, 0.16, 2.6), (0.3, 0.3, 2.3), STEEL, "steel", rot=(28, 20, 0))
    m.solid((3.6, 5.4, 3.6))
    m.solid_round(2.3, 4.4, (0.2, 5.4, 0))


def _board(m, w, h, y, colors, missing, art):
    """A billboard's face of upright panels, a few of them gone; `art(m)` paints on it (x right, y up from its foot)."""
    panels = len(colors)
    for k in range(panels):
        if k in missing:
            continue
        x = -w / 2 + (k + 0.5) * w / panels
        m.box((w / panels - 0.04, h + m.rnd.uniform(-0.2, 0.1), 0.08), (x, y + m.rnd.uniform(-0.06, 0.06), 0), colors[k], "wood",
              rot=(0, 0, m.rnd.uniform(-1.5, 1.5)), bevel=0.02)
    with m.moved((0, y, 0.06)):
        art(m)


def _legs(m, xs, h, lean):
    for k, x in enumerate(xs):
        m.box((0.24, h, 0.22), (x, -0.2, -0.2), WOOD_DARK, "wood", rot=(m.rnd.uniform(-2, 2), 0, lean + m.rnd.uniform(-2, 2)), bevel=0.03)
        m.box((0.12, h * 0.9, 0.1), (x, -0.2, -1.9), WOOD, "wood", rot=(26, 0, 0), bevel=0.02)
        m.solid_round(0.16, h, (x, 0, -0.2))


@piece("desert")
def billboard_a(m):
    """A sun going down behind a road, painted long ago: half the boards are gone."""
    def art(m):
        m.cyl(1.25, 0.04, (0.6, 1.5, 0), ORANGE, sides=14, lie="z")
        m.extrude([(-0.5, 0.05), (1.7, 0.05), (0.8, 1.5), (0.45, 1.5)], 0.04, (0, 0, 0.02), PLUM)
        m.extrude([(-3.6, 0.05), (3.6, 0.05), (3.6, 1.1), (1.2, 1.5), (-1.0, 1.25), (-3.6, 1.5)], 0.03, (0, 0, 0.0), TEAL)
    with m.moved((0, 0, 0), (0, 0, -2.5)):
        _legs(m, (-2.9, 0.1, 2.8), 3.4, 1.5)
        m.box((8.2, 0.16, 0.14), (0, 3.0, -0.1), WOOD_DARK, "wood")
        m.box((8.2, 0.16, 0.14), (0, 6.3, -0.1), WOOD_DARK, "wood", rot=(0, 0, 1))
        _board(m, 8.0, 3.4, 3.1, [CREAM, _tint(CREAM, 0.94), CREAM, YELLOW, CREAM, _tint(CREAM, 0.92), CREAM, CREAM, _tint(CREAM, 0.95), CREAM], (2, 8), art)
    m.solid((8.0, 3.4, 0.3), (0, 3.1, 0))


@piece("desert")
def billboard_b(m):
    """A giant pointing hand: something was this way once."""
    def art(m):
        m.box((2.2, 1.0, 0.04), (-0.9, 0.7, 0), CREAM, bevel=0.2)
        m.box((1.7, 0.36, 0.04), (0.95, 1.3, 0), CREAM, bevel=0.14)
        for k in range(3):
            m.box((0.7, 0.3, 0.05), (0.35, 0.72 + k * 0.01 + k * 0.28 - 0.3, 0.01), _tint(CREAM, 0.93), bevel=0.12)
        m.box((0.7, 1.1, 0.04), (-2.3, 0.65, 0), NAVY_FADED, bevel=0.05)
    with m.moved((0, 0, 0), (0, 0, 3.5)):
        _legs(m, (-2.2, 2.3), 4.2, -1.0)
        m.box((6.4, 0.16, 0.14), (0, 3.9, -0.1), WOOD_DARK, "wood")
        _board(m, 6.2, 2.5, 4.0, [RED, _tint(RED, 0.92), RED, _tint(RED, 1.06), RED, _tint(RED, 0.9), RED, RED], (6,), art)
    m.solid((6.2, 2.5, 0.3), (0, 4.0, 0))


NAVY_FADED = (0.30, 0.36, 0.55)


def _drum(m, at, color, rot=(0, 0, 0), lie=None):
    x, y, z = at
    if lie:
        m.cyl(0.3, 0.9, (x, y + 0.3, z), color, "paint", rot, sides=10, bevel=0.03, lie=lie)
        return
    m.cyl(0.3, 0.9, at, color, "paint", rot, sides=10, bevel=0.03)
    for h in (0.3, 0.6):
        m.cyl(0.315, 0.04, (x, y + h, z), _tint(color, 0.85), "paint", rot, sides=10)


@piece("desert")
def oil_drum(m):
    _drum(m, (0, -0.03, 0), RED, (0, 0, 4))
    m.solid_round(0.3, 0.9)


@piece("desert")
def oil_drums(m):
    """Three drums: one on its side, one that kept the rain."""
    _drum(m, (0, -0.03, 0), TEAL, (2, 0, -3))
    _drum(m, (0.72, -0.03, 0.2), RUST, (0, 0, 5))
    _drum(m, (0.2, -0.02, 0.9), YELLOW, lie="x")
    m.cyl(0.26, 0.02, (0, 0.84, 0), ROCK_DARK, "paint", sides=10)
    m.solid((1.4, 0.9, 0.7), (0.35, 0, 0.1))
    m.solid((0.9, 0.6, 0.6), (0.2, 0, 0.9))


def _tyre(m, at, rot=(0, 0, 0), r=0.48):
    m.lathe([(r * 0.56, 0), (r * 0.9, -0.02), (r, 0.06), (r, 0.2), (r * 0.9, 0.28), (r * 0.56, 0.26)], at, PLUM, "rubber", rot, sides=11)


@piece("desert", shadow=False)
def tyre(m):
    _tyre(m, (0, 0, 0), (7, 0, 0))
    m.solid_round(0.45, 0.26)


@piece("desert")
def tyres(m):
    """A stack that leans, and one that rolled off."""
    for k in range(4):
        _tyre(m, (k * 0.05, k * 0.26, m.rnd.uniform(-0.04, 0.04)), (m.rnd.uniform(-4, 4), k * 40, m.rnd.uniform(-4, 4)))
    _tyre(m, (0.95, 0.42, 0.3), (0, 20, 78))
    m.solid_round(0.48, 1.05)


@piece("desert", shadow=False)
def skull(m):
    """A steer's skull, horns and all."""
    m.box((0.26, 0.17, 0.24), (0, 0.02, -0.08), BONE, "cloth", bevel=0.05)
    m.box((0.17, 0.12, 0.36), (0, 0.01, 0.17), BONE, "cloth", bevel=0.045, taper=0.8)
    for x in (-1, 1):
        m.box((0.05, 0.07, 0.08), (x * 0.1, 0.085, -0.02), PLUM, "cloth", bevel=0.02)
        sweep(m, [(x * 0.1, 0.13, -0.12), (x * 0.3, 0.15, -0.12), (x * 0.44, 0.26, -0.1), (x * 0.47, 0.42, -0.05)], [0.04, 0.038, 0.03, 0.012], BONE,
              "cloth", sides=5)
    m.solid((0.25, 0.16, 0.5), (0, 0, 0.05))


@piece("desert", shadow=False)
def ribs(m):
    """What is left of a steer: a spine and a cage of ribs, half in the sand."""
    sweep(m, [(0, 0.5, -0.9), (0, 0.62, -0.2), (0, 0.56, 0.6), (0, 0.38, 1.1)], [0.05, 0.06, 0.06, 0.04], BONE, "cloth", sides=5)
    for k in range(6):
        z = -0.75 + k * 0.3
        size = 0.42 + 0.1 * math.sin(k * 0.7)
        for x in (-1, 1):
            if k == 4 and x == 1:
                continue
            sweep(m, [(0, 0.58, z), (x * size * 0.8, 0.5, z + 0.03), (x * size, 0.2, z + 0.05), (x * size * 0.72, -0.06, z + 0.06)], [0.032, 0.03, 0.028, 0.02],
                  BONE, "cloth", sides=4)
    m.solid((0.7, 0.5, 1.8), (0, 0, 0))


@piece("desert", shadow=False)
def cairn(m):
    """Flat stones piled by somebody who came this way."""
    y = -0.05
    for k, (w, h) in enumerate(((0.75, 0.24), (0.6, 0.2), (0.5, 0.2), (0.36, 0.16), (0.3, 0.2), (0.17, 0.12))):
        lump(m, w, h * 1.5, w * 0.85, (m.rnd.uniform(-0.04, 0.04), y - h * 0.2, m.rnd.uniform(-0.04, 0.04)), ROCKS[k % 4] if k != 3 else ROCK_PALE, sides=6,
             rows=2, rough=0.12, rot=(m.rnd.uniform(-5, 5), k * 50, m.rnd.uniform(-5, 5)), smooth=72, foot=0.25)
        y += h
    m.solid_round(0.3, 1.0)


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


@piece("desert")
def ravine_deck(m):
    """A plain deck of planks, 3.6 m wide and 10 m long: what crosses the ravine until the real bridge does. Its top is its foot + 0.3."""
    for x in (-1.35, 1.35):
        m.box((0.3, 0.2, 10.0), (x, 0, 0), WOOD_DARK, "wood", bevel=0.03, wob=0)
    for k in range(20):
        m.box((3.6, 0.1, 0.47), (m.rnd.uniform(-0.03, 0.03), 0.2, -4.75 + k * 0.5), WOOD, "wood", bevel=0.02, wob=0.005)
    m.solid((3.6, 0.3, 10.0))


# --- Landmarks: seen from a kilometre off, a handful a run (SceneryPlan.MARKS) -------------------------------------------

@piece("desert")
def mark_arch(m):
    """The great arch: the whole rig could drive through it."""
    c = Crag(m, 12, 0.14)
    c.band(c.ring(78, 40, wob=0.07), -1.5, c.ring(56, 24), 5.0, TALUS, 0.6)
    _arch(m, 40.0, 30.0, 5.2, bands=6)
    Crag(m, 7, 0.2).stack([(13, 12, 9, ROCKS[1], 0.84), (11.5, 10.5, 2, ROCK_PALE, 0.98), (8, 7.5, 8, ROCKS[3], 0.7)], 3.0, -29, 1, (-0.05, 0.0), solid=False)
    m.solid((70, 4.0, 30))


@piece("desert")
def mark_twins(m):
    """Two buttes that lean towards each other."""
    _butte(m, 30, 26, 26, [(1.0, 30), (0.97, 3), (0.86, 26), (0.84, 3), (0.72, 9)], sides=9, x=-34, lean=(0.07, 0.0), spread=2.0)
    _butte(m, 26, 24, 24, [(1.0, 24), (0.97, 3), (0.84, 20), (0.82, 3), (0.6, 12)], sides=9, x=32, z=6, lean=(-0.08, 0.0), spread=2.0)


@piece("desert")
def mark_needle(m):
    """A needle of rock, taller than anything, leaning a little."""
    top = _spire(m, 15, [(1.0, 16), (0.96, 3), (0.74, 20), (0.7, 3), (0.5, 17), (0.46, 2.5), (0.3, 14), (0.16, 9)], (0.035, 0.01), foot=12)
    lump(m, 4.5, 3.4, 4.0, (top * 0.035 + 0.6, top - 0.8, top * 0.01), ROCKS[0], sides=7, rows=3, rough=0.14, rot=(0, 0, -10), smooth=72, foot=0.22)


@piece("desert")
def mark_balanced(m):
    """A rock the size of a house on a neck that should not hold it."""
    c = Crag(m, 8, 0.2)
    c.band(c.ring(34, 30, wob=0.08), -1.0, c.ring(15, 14), 6.0, TALUS, 0.5)
    c.stack([(13, 12, 5, ROCKS[1], 0.7), (9, 8.4, 1.4, ROCK_PALE, 1.0), (8, 7.6, 6, ROCKS[3], 0.6), (5.2, 5.0, 1.2, ROCK_PALE, 1.02), (4.8, 4.6, 3, ROCKS[0], 0.8)], 5.0,
            0, 0, (0.04, 0.0), solid=False)
    lump(m, 19, 14, 15.5, (2.4, 19.2, 0.5), ROCKS[0], sides=10, rows=5, rough=0.1, rot=(0, 15, -8), smooth=72, foot=0.2)
    lump(m, 5, 3.5, 4.5, (9.5, 3.2, 6), ROCKS[2], sides=7, rows=3, rough=0.14, smooth=72, foot=0.3)
    m.solid_round(4.0, 20)
    m.solid((14, 11, 12), (2.4, 20.5, 0.5))


@piece("desert")
def mark_skull(m):
    """A rock that looks like a skull from the road: two hollows, a nose, a row of teeth."""
    c = Crag(m, 10, 0.14)
    c.band(c.ring(46, 40, wob=0.07), -1.0, c.ring(26, 24), 4.0, TALUS, 0.5)
    lump(m, 26, 20, 24, (0, 7.5, -1.5), ROCK_PALE, sides=11, rows=5, rough=0.07, smooth=72, foot=0.2)          # (the brain pan)
    lump(m, 18, 9, 15, (0, 2.5, 3.5), ROCKS[2], sides=9, rows=3, rough=0.08, smooth=72, foot=0.3)             # (cheeks and jaw)
    for x in (-1, 1):
        lump(m, 7.0, 6.4, 3.6, (x * 5.0, 10.6, 8.2), ROCK_DARK, sides=8, rows=3, rough=0.08, rot=(-12, x * 14, x * 10), smooth=50, foot=0.12)
    lump(m, 3.2, 4.4, 2.4, (0, 6.6, 10.4), ROCK_DARK, sides=5, rows=3, rough=0.08, rot=(-8, 0, 0), smooth=50, foot=0.1)
    for k in range(6):
        x = -5.5 + k * 2.2
        m.box((1.8, 3.0 + m.rnd.uniform(-0.5, 0.5), 1.5), (x, 2.6, 10.2 - abs(x) * 0.22), ROCK_PALE if k != 4 else ROCK_DARK, "rock",
              rot=(0, 0, m.rnd.uniform(-5, 5)), bevel=0.4, taper=0.8)
    m.solid((20, 18, 18), (0, 4, 0))
    m.solid((30, 4, 28))


@piece("desert")
def mark_mushroom(m):
    """A wide hat of hard rock on a stalk of soft."""
    c = Crag(m, 9, 0.16, 0.35)
    c.band(c.ring(30, 28, wob=0.08), -1.0, c.ring(12, 11), 4.0, TALUS, 0.4)
    y = c.stack([(11, 10, 5, ROCKS[2], 0.7), (7.6, 7.0, 1.2, ROCK_PALE, 1.0), (7.0, 6.6, 7, ROCKS[1], 0.72), (5.0, 4.8, 1.0, ROCK_PALE, 1.05), (5.0, 4.8, 4, ROCKS[2], 0.9)],
                3.4, 0, 0, (0.03, 0.02), solid=False)
    c.band(c.ring(9, 8.4, 0.6, 0.4), y - 0.4, c.ring(27, 23, 0.9, 0.4), y + 3.2, ROCK_RED, 0.8)
    c.band(c.ring(27, 23, 0.9, 0.4), y + 3.0, c.ring(22, 18, 1.2, 0.4), y + 6.6, ROCKS[3], 1.3)
    c.band(c.ring(18, 15, 1.4, 0.4), y + 6.4, c.ring(11, 9, 1.6, 0.4), y + 9.0, ROCKS[0], 0.8)
    m.solid_round(3.4, y)
    m.solid((19, 8.5, 16), (0.9, y, 0.4))


@piece("desert")
def mark_choir(m):
    """A crowd of hoodoos standing together like singers."""
    c = Crag(m, 11, 0.14)
    c.band(c.ring(54, 34, wob=0.07), -1.0, c.ring(40, 22), 3.0, TALUS, 0.4)
    for k, (x, z, w, tall) in enumerate(((-15, 0, 5.0, 1.0), (-9, 3, 4.0, 0.7), (-4, -2, 5.6, 1.35), (2, 2, 4.4, 0.9), (7, -1, 5.2, 1.2), (13, 2, 4.0, 0.75),
                                         (17, -3, 3.4, 0.55), (-1, 6, 3.2, 0.45))):
        with m.moved((x, 2.2, z)):
            _hoodoo(m, w, [(1.0, 5 * tall), (0.72, 0.9), (0.62, 7 * tall), (0.5, 0.7), (0.44, 3.4 * tall)], (0.9, 2.6), lean=(m.rnd.uniform(-0.06, 0.06), 0.0),
                    solid=False)
        m.solid_round(w * 0.4, 12 * tall, (x, 2.2, z))


@piece("desert")
def mark_saguaro(m):
    """One enormous saguaro alone on a rise."""
    c = Crag(m, 10, 0.12, 0.2)
    c.band(c.ring(44, 40, wob=0.06), -1.0, c.ring(24, 22), 3.4, SAND_RED, 0.5)
    c.band(c.ring(25, 23), 3.0, c.ring(8, 7.5), 6.2, TALUS, 0.8)
    with m.moved((0, 5.6, 0), (0, 0, 0)):
        _limb(m, 1.15, 17.0, (0, 0, 0), CACTUS, (0, 0, 2))
        _arm(m, 0.75, 3.4, 5.0, 7.5, 0, CACTUS)
        _arm(m, 0.7, 3.0, 7.0, 6.0, 165, CACTUS_DARK, 0.5)
        _arm(m, 0.6, 2.6, 9.5, 4.0, 80, CACTUS)
        _arm(m, 0.55, 2.4, 11.0, 2.6, 250, CACTUS_DARK, -0.4)
        _arm(m, 0.5, 2.0, 3.6, 2.2, 300, CACTUS_PALE)
    for a in range(5):
        lump(m, 2.6, 1.7, 2.2, (math.cos(a * 1.3) * 7.5, 4.2, math.sin(a * 1.3) * 7.0), ROCKS[a % 4], sides=6, rows=3, rough=0.16, smooth=72, foot=0.3)
    m.solid((26, 5.5, 24))
    m.solid_round(1.1, 16.5, (0, 5.6, 0))


@piece("desert")
def mark_tower(m):
    """A town's water tower with nobody left to drink from it: it leans, its roof has slipped."""
    with m.moved((0, -0.4, 0), (2.5, 0, 6)):
        for k in range(6):
            a = k * TAU / 6
            m.box((0.5, 20.5, 0.5), (math.cos(a) * 5.4, 0, math.sin(a) * 5.4), RUST, "steel", rot=(-math.sin(a) * 8, 0, math.cos(a) * 8), bevel=0.06)
        for y, r in ((6.5, 4.6), (13.5, 3.7)):
            for k in range(6):
                a0, a1 = k * TAU / 6, (k + 1) * TAU / 6
                m.tube([(math.cos(a0) * r, y, math.sin(a0) * r), (math.cos(a1) * r, y + (2.4 if k % 2 else -2.4), math.sin(a1) * r)], 0.13, RUST_PALE, "steel",
                       sides=4)
        m.cyl(0.9, 20, (0, 0, 0), RUST_PALE, "steel", sides=8)
        m.lathe([(1.0, 0), (5.2, 2.6), (6.0, 4.4), (6.0, 10.0), (5.4, 10.6)], (0, 19.6, 0), CREAM, "paint", sides=14, bevel=0.2)
        m.cyl(6.06, 1.5, (0, 25.5, 0), RED, "paint", sides=14)
        m.lathe([(6.5, 0), (3.6, 2.2), (0.3, 3.2)], (1.2, 29.8, 0.6), RUST, "paint", (0, 0, -13), sides=14, bevel=0.1)
        m.box((0.7, 19.5, 0.12), (0, 0.5, 5.6), STEEL, "steel", rot=(-8, 0, 0))
    m.solid((11, 18, 11))
    m.solid_round(5.6, 13, (-2.4, 18, 1.0))


@piece("desert")
def mark_tail(m):
    """The tail of an airliner, standing out of the sand where it came down long ago."""
    with m.moved((0, -2.0, 0), (-16, 20, 7)):
        sweep(m, [(0, 2.4, -17), (0, 3.2, -11), (0, 3.4, -3), (0, 3.4, 5)], [0.7, 2.3, 3.3, 3.5], CREAM, "paint", sides=10, smooth=60)
        sweep(m, [(0, 3.4, 4.6), (0, 3.4, 5.6)], [3.5, 3.3], ROCK_DARK, "paint", sides=10, smooth=20)
        m.extrude([(-15.5, 4.8), (-5.5, 5.8), (-10.0, 18.5), (-15.5, 19.0), (-17.5, 17.6)], 0.7, (0, 0, 0), CREAM, "paint", rot=(0, -90, 0), bevel=0.2)
        m.extrude([(-12.2, 12.5), (-8.4, 13.0), (-10.0, 18.5), (-15.5, 19.0), (-17.5, 17.6), (-16.4, 12.8)], 0.78, (0, 0, 0), TEAL, "paint", rot=(0, -90, 0),
                  bevel=0.1)
        m.extrude([(-10.2, 7.2), (-6.8, 7.2), (-8.6, 11.6), (-11.4, 11.6)], 0.8, (0, 0, 0), RED, "paint", rot=(0, -90, 0), bevel=0.05)
        for x in (-1, 1):
            m.extrude([(x * 1.2, -15.5), (x * 1.2, -9.5), (x * 8.6, -15.2), (x * 8.6, -17.2)], 0.4, (0, 4.2, 0), CREAM, "paint", rot=(0, 0, x * 5), bevel=0.12,
                      along="y")
        for k in range(5):
            m.box((0.1, 0.9, 0.7), (3.3, 3.6, -6.5 + k * 2.3), PLUM, "paint", bevel=0.03)
            m.box((0.1, 0.9, 0.7), (-3.3, 3.6, -6.5 + k * 2.3), PLUM, "paint", bevel=0.03)
    m.solid((6.5, 6.5, 20), (0, 0, -4), (-16, 20, 0))
    m.solid((1.5, 14, 9), (-3.4, 4.5, -10.5), (-16, 20, 7))


@piece("desert")
def mark_crane(m):
    """A dragline left where the digging stopped: its boom still up, its bucket hanging."""
    m.box((7.0, 1.7, 9.0), (0, -0.3, 0), PLUM, "steel", bevel=0.4, taper=0.9)
    with m.moved((0, 1.3, 0), (0, 22, 2)):
        m.box((6.0, 4.6, 7.6), (0, 0, -1.0), YELLOW, "paint", bevel=0.3, taper=0.94)
        m.box((6.1, 1.0, 7.7), (0, 1.6, -1.0), RUST, "paint", bevel=0.05)
        m.box((2.2, 2.4, 2.4), (-1.8, 1.2, 3.2), _tint(YELLOW, 0.9), "paint", bevel=0.2, taper=0.9)
        m.box((1.9, 1.2, 0.2), (-1.8, 2.2, 4.36), PLUM, "paint", bevel=0.05)
        for x in (-1.2, 1.2):
            m.box((0.5, 40.0, 0.5), (1.2 + x, 2.0, 2.6), RUST, "steel", rot=(48, 0, -x * 1.7), bevel=0.06)
        for k in range(9):
            t = 4.0 + k * 4.0
            w = 2.4 * (1 - t / 42.0)
            y, z = 2.0 + t * math.cos(math.radians(48)), 2.6 + t * math.sin(math.radians(48))
            m.box((w + 0.3, 0.3, 0.3), (1.2, y, z), RUST_PALE if k % 2 else RUST, "steel", rot=(0, 0, 14 if k % 2 else -14))
        m.box((0.5, 14.0, 0.5), (1.2, 4.2, -3.6), RUST, "steel", rot=(18, 0, 0), bevel=0.06)
        m.tube([(1.2, 17.4, 0.6), (1.2, 28.6, 32.2)], 0.09, PLUM, "steel", sides=3)
        m.tube([(1.2, 28.6, 32.2), (1.4, 9.0, 31.6)], 0.09, PLUM, "steel", sides=3)
        m.box((2.6, 2.4, 3.2), (1.4, 6.6, 31.6), RUST, "paint", rot=(14, 0, 9), bevel=0.25, taper=1.2)
    m.solid((7.0, 6.0, 9.0))


@piece("desert")
def mark_screen(m):
    """A drive-in's screen, still standing in front of nobody; some of its panels have blown away."""
    with m.moved((0, -0.3, 0), (-3, 0, 2.5)):
        for x in (-9.0, -3.0, 3.0, 9.0):
            m.box((0.5, 17.0, 0.5), (x, 0, -0.4), WOOD_DARK, "wood", rot=(0, 0, m.rnd.uniform(-1.5, 1.5)), bevel=0.06)
            m.box((0.34, 13.0, 0.34), (x, 0, -6.4), WOOD, "wood", rot=(27, 0, 0), bevel=0.05)
            m.solid_round(0.4, 16, (x, 0, -0.4))
        for y in (5.6, 10.6, 16.2):
            m.box((22.5, 0.4, 0.3), (0, y, -0.2), WOOD_DARK, "wood", rot=(0, 0, m.rnd.uniform(-0.6, 0.6)))
        for i in range(8):
            for j in range(4):
                if (i, j) in ((1, 3), (2, 3), (6, 0), (5, 2), (7, 3)):
                    continue
                hang = 9 if (i, j) == (6, 3) else m.rnd.uniform(-0.7, 0.7)
                m.box((2.74, 2.74, 0.12), (-9.8 + i * 2.8, 5.5 + j * 2.8, 0.0), _tint(CREAM, m.rnd.uniform(0.9, 1.03)), "paint", rot=(0, 0, hang), bevel=0.03)
    m.solid((22, 11, 0.6), (0, 5.4, 0))


@piece("desert")
def mark_ribs(m):
    """The bones of something very large that died here before there was a road."""
    sweep(m, [(0, 1.2, -19), (0.4, 3.4, -12), (0, 6.2, -4), (0, 6.6, 4), (0.3, 5.0, 10), (0, 3.0, 14)], [0.3, 0.6, 0.9, 0.95, 0.75, 0.6], BONE, "plaster", sides=6,
          rough=0.06)
    for k in range(8):
        z = -9.0 + k * 2.7
        size = 6.4 * (0.62 + 0.38 * math.sin(math.pi * (k + 0.8) / 9))
        top = 6.2 - abs(k - 4.2) * 0.3
        for x in (-1, 1):
            if (k, x) in ((2, 1), (6, -1)):
                sweep(m, [(x * size * 0.9, 0.6, z + 1.5), (x * size * 1.2, 0.4, z - 2.5)], [0.3, 0.2], BONE, "plaster", sides=5)      # (fallen)
                continue
            lean = m.rnd.uniform(-0.6, 0.6)
            sweep(m, [(0, top, z), (x * size * 0.7, top + 0.8, z + lean * 0.4), (x * size, top * 0.55, z + lean * 0.8), (x * size * 0.82, -0.6, z + lean)],
                  [0.42, 0.4, 0.36, 0.26], BONE, "plaster", sides=5, rough=0.05)
            if k % 2 == 0:
                m.solid_round(0.4, top * 0.7, (x * size * 0.92, 0, z + lean))
    lump(m, 4.6, 3.6, 7.0, (0, -0.4, 17.5), BONE, "plaster", sides=8, rows=4, rough=0.08, rot=(8, 0, 4), smooth=45, foot=0.25)
    for x in (-1, 1):
        lump(m, 1.3, 1.3, 0.9, (x * 1.45, 1.4, 18.6), PLUM, "plaster", sides=6, rows=3, rot=(0, x * 60, 0), smooth=45, foot=0.1)
        sweep(m, [(x * 1.6, 2.2, 15.8), (x * 3.6, 3.4, 15.4), (x * 4.8, 5.6, 16.2)], [0.5, 0.4, 0.12], BONE, "plaster", sides=5)
    m.solid((4.0, 3.0, 6.5), (0, 0, 17.5))


@piece("desert")
def mark_derrick(m):
    """A wooden oil derrick over a well that gave nothing."""
    with m.moved((0, -0.3, 0), (2, 0, -3.5)):
        for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            m.box((0.5, 27.5, 0.5), (x * 4.6, 0, z * 4.6), WOOD_DARK, "wood", rot=(-z * 8.2, 0, x * 8.2), bevel=0.06)
        for k, y in enumerate((3.5, 8.5, 13.5, 18.5, 23.0)):
            w = 4.6 - y * 0.143
            for a in range(4):
                with m.moved((0, y, 0), (0, a * 90, 0)):
                    m.box((w * 2 + 0.4, 0.34, 0.26), (0, 0, w), WOOD if (k + a) % 3 else WOOD_PALE, "wood", rot=(0, 0, m.rnd.uniform(-2.5, 2.5)))
                    if k < 4 and (k + a) % 4:
                        m.box((0.24, 6.6 - k * 0.6, 0.2), (-w, 0.2, w - 0.05), WOOD, "wood", rot=(-8, 0, -math.degrees(math.atan2(w * 2 - 1.4, 5.0))))
        m.box((2.6, 0.8, 2.6), (0, 26.8, 0), WOOD_DARK, "wood", bevel=0.1)
        m.box((0.4, 3.0, 0.4), (0, 27.5, 0), RUST, "steel", bevel=0.05)
        m.cyl(0.25, 26, (0, 0.5, 0), RUST, "steel", sides=6)
    m.box((5.0, 3.2, 3.6), (7.8, -0.2, 1.0), WOOD, "wood", rot=(0, 12, 2), bevel=0.1, taper=0.96)
    m.box((5.6, 0.3, 4.4), (7.8, 2.9, 1.0), RUST, "paint", rot=(0, 12, 9), bevel=0.05)
    m.solid((9.6, 9, 9.6))
    m.solid((5, 3, 3.6), (7.8, 0, 1.0), (0, 12, 0))
    m.solid_round(2.2, 17, (0, 9, 0))


PINK = (0.92, 0.62, 0.54)


@piece("desert")
def mark_rat(m):
    """The giant: a plaster rat as tall as a house, sitting up with a tyre in its paws. Somebody built it to stop traffic;
    it is patched, sun-bleached and still pleased with itself."""
    fur, belly = (0.42, 0.72, 0.64), (0.93, 0.88, 0.74)
    lump(m, 10.5, 12.5, 10.0, (0, -1.6, -0.6), fur, "plaster", sides=10, rows=5, rough=0.04, rot=(-5, 0, 2), smooth=70, foot=0.16)
    lump(m, 7.0, 8.4, 3.4, (0, 0.6, 3.1), belly, "plaster", sides=9, rows=4, rough=0.04, rot=(-6, 0, 0), smooth=70, foot=0.1)
    lump(m, 6.6, 5.6, 6.4, (0.2, 9.0, 1.2), fur, "plaster", sides=10, rows=4, rough=0.04, rot=(6, 0, -4), smooth=70, foot=0.14)
    sweep(m, [(0.2, 11.2, 3.2), (0.25, 10.9, 5.2), (0.3, 10.5, 6.9)], [2.3, 1.6, 0.8], fur, "plaster", sides=8, smooth=70)
    lump(m, 1.2, 1.1, 1.1, (0.3, 10.1, 6.9), PLUM, "plaster", sides=6, rows=3, smooth=70, foot=0.1)
    for x in (-1, 1):
        with m.moved((0.2 + x * 3.1, 12.2, 0.4), (-8, x * 24, x * -16)):
            lump(m, 4.2, 4.2, 0.9, (0, 0, 0), fur, "plaster", sides=10, rows=3, rough=0.04, smooth=70, foot=0.1)
            lump(m, 3.0, 3.0, 0.6, (0, 0.6, 0.35), PINK, "plaster", sides=9, rows=3, rough=0.04, smooth=70, foot=0.1)
        lump(m, 0.85, 0.95, 0.6, (0.25 + x * 1.75, 11.75, 3.75), PLUM, "plaster", sides=6, rows=3, rot=(0, x * 30, 0), smooth=70, foot=0.1)
        m.box((0.62, 1.0, 0.3), (0.3 + x * 0.36, 8.9, 5.5), CREAM, "plaster", rot=(8, 0, x * 3), bevel=0.08)
        sweep(m, [(x * 4.4, 7.2, 1.0), (x * 4.0, 5.8, 3.4), (x * 2.3, 5.4, 5.0)], [1.2, 1.0, 0.75], fur, "plaster", sides=7, smooth=70)
        lump(m, 1.5, 1.2, 1.5, (x * 2.1, 4.9, 5.2), PINK, "plaster", sides=6, rows=3, smooth=70, foot=0.1)
        lump(m, 3.0, 1.7, 4.6, (x * 3.3, -0.4, 3.6), PINK, "plaster", sides=7, rows=3, rough=0.06, rot=(0, x * -14, 0), smooth=70, foot=0.3)
        m.solid_round(1.3, 1.2, (x * 3.3, 0, 3.6))
    m.lathe([(1.2, 0), (2.2, -0.1), (2.5, 0.35), (2.5, 0.85), (2.2, 1.3), (1.2, 1.2)], (0, 4.6, 5.6), PLUM, "rubber", (80, 0, 6), sides=12)
    sweep(m, [(2.6, 0.9, -4.6), (7.0, 0.5, -6.4), (10.8, 0.6, -3.0), (11.6, 0.7, 2.0), (9.8, 1.5, 5.0)], [1.0, 0.8, 0.6, 0.42, 0.2], PINK, "plaster", sides=7,
          smooth=70)
    m.box((2.6, 2.0, 0.25), (-4.3, 4.4, 2.0), belly, "plaster", rot=(-4, -62, 5), bevel=0.06)          # (a patch)
    m.solid((8.5, 9.0, 8.0), (0, 0, -0.6))
    m.solid((5.4, 7.0, 5.4), (0.2, 8.6, 1.0))


@piece("desert")
def mark_bus(m):
    """An old coach standing on its nose in a dune, its tail in the air: nobody knows how."""
    c = Crag(m, 10, 0.1, 0.2)
    c.band(c.ring(40, 32, wob=0.06), -1.0, c.ring(22, 16), 3.2, SAND, 0.6, "sand")
    c.band(c.ring(21, 15, 1.0, 1.5), 2.8, c.ring(9, 7, 1.0, 2.0), 5.0, SAND, 0.5, "sand")
    with m.moved((0, 1.2, 0), (27, 18, 5)):
        m.box((2.9, 13.0, 3.1), (0, 0, 0), CREAM, "paint", bevel=0.4, taper=0.97)
        m.box((2.96, 13.0, 0.7), (0, 0, -0.5), TEAL, "paint", bevel=0.05)
        m.box((2.5, 0.5, 2.7), (0, 13.0, 0), CREAM, "paint", bevel=0.2, taper=0.8)
        for k in range(6):
            for x in (-1, 1):
                m.box((0.1, 1.25, 0.95), (x * 1.44, 4.6 + k * 1.4, 0.75), PLUM if (k, x) != (3, 1) else TEAL, "paint", bevel=0.05)
        m.box((2.2, 0.1, 1.0), (0, 12.96, 0.75), PLUM, "paint", bevel=0.03)
        for x in (-1, 1):
            m.cyl(0.62, 0.5, (x * 1.35, 10.4, -1.5), PLUM, "rubber", sides=10, lie="x")
        m.box((3.0, 0.3, 0.3), (0, 12.9, -1.5), STEEL, "steel", rot=(0, 0, 4), bevel=0.06)
        m.box((2.3, 4.0, 0.14), (0, 7.4, 1.62), RUST, "steel", bevel=0.02)                      # (the roof rack)
        m.box((1.1, 0.9, 0.7), (0.3, 8.6, 1.7), RED, "paint", rot=(0, 0, 12), bevel=0.1)
        m.box((0.9, 0.7, 0.6), (-0.4, 9.9, 1.7), WOOD, "paint", rot=(0, 0, -8), bevel=0.1)
    m.solid((24, 3.0, 17))
    m.solid((3.0, 11.0, 6.0), (0.6, 2.0, 3.0), (0, 18, 0))


@piece("desert")
def mark_pumpjack(m):
    """A nodding pump over a dry well, stopped half way through a nod."""
    m.box((4.4, 0.7, 17.0), (0, -0.2, 0), RUST, "steel", rot=(0, 0, 1.5), bevel=0.1)
    for x in (-1, 1):
        m.box((0.6, 11.4, 0.6), (x * 2.0, 0.3, 3.4), RUST, "steel", rot=(-14, 0, x * 9), bevel=0.08)
        m.box((0.5, 11.2, 0.5), (x * 1.8, 0.3, -1.6), RUST_PALE, "steel", rot=(13, 0, x * 8), bevel=0.08)
        m.box((0.4, 7.2, 0.4), (x * 1.2, 2.2, -5.4), RUST_PALE, "steel", rot=(-6, 0, 0), bevel=0.06)
        m.cyl(2.5, 0.9, (x * 1.9, 3.0, -5.6), YELLOW if x > 0 else _tint(YELLOW, 0.9), "paint", sides=12, bevel=0.1, lie="x")
        m.solid_round(0.7, 10, (x * 1.6, 0, 1.0))
    m.box((2.6, 0.5, 2.0), (0, 10.9, 1.0), RUST, "steel", bevel=0.08)
    with m.moved((0, 11.4, 1.0), (-13, 0, 2)):
        m.box((1.1, 1.3, 17.0), (0, 0, -0.5), NAVY_FADED, "paint", bevel=0.14)
        m.box((1.3, 5.6, 2.6), (0, -3.6, 8.2), NAVY_FADED, "paint", rot=(-10, 0, 0), bevel=0.3, taper=0.7)      # (the horse's head)
        m.tube([(0, -2.6, 9.4), (0.1, -9.0, 8.2)], 0.09, PLUM, "steel", sides=3)
    m.cyl(0.5, 2.6, (0, 0.3, 8.0), RUST_PALE, "steel", sides=8)
    m.box((2.6, 2.4, 3.2), (0.2, 0.4, -7.6), TEAL, "paint", rot=(0, 5, 0), bevel=0.2, taper=0.92)
    m.cyl(2.4, 4.4, (6.4, -0.2, -3.0), RUST_PALE, "paint", (0, 0, 2), sides=12, bevel=0.1)
    m.solid((4.4, 6.0, 15.0), (0, 0, -0.5))
    m.solid_round(2.4, 4.2, (6.4, 0, -3.0))
