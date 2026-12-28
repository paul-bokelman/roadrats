"""What the places along the road are put together from (tools/kit/stops*.py): walls with openings, flat roofs, windows,
tin, tyres, signs with raised lettering. Not pieces themselves: functions that add to a model."""
import contextlib
import functools
import math
from pathlib import Path

import bpy
from mathutils import Matrix

from palette import *  # noqa: F403

FONT = Path(__file__).resolve().parent / "fonts/LilitaOne-Regular.ttf"      # the signs' fat letters (OFL, licence beside it)
GLASS = (0.55, 0.78, 0.82)
DARK_GLASS = (0.25, 0.33, 0.42)
RUST = (0.68, 0.36, 0.24)
WHITE = (0.97, 0.94, 0.87)


# --- Building ----------------------------------------------------------------------------------

def wall(m, x0, x1, y0, y1, thick, color, openings=(), at=(0, 0, 0), rot=(0, 0, 0), mat="plaster", bevel=0.03):
    """A wall in the x/y plane, centred on z, with openings [(x0, x1, y0, y1), ...] cut out of it."""
    cut = [(max(a, x0), min(b, x1), max(c, y0), min(d, y1)) for a, b, c, d in openings]
    cut = [o for o in cut if o[1] - o[0] > 0.01 and o[3] - o[2] > 0.01]
    xs = sorted({x0, x1, *(v for o in cut for v in o[:2])})
    ys = sorted({y0, y1, *(v for o in cut for v in o[2:])})
    full = {(i, j) for i in range(len(xs) - 1) for j in range(len(ys) - 1)
            if not any(a <= (xs[i] + xs[i + 1]) / 2 <= b and c <= (ys[j] + ys[j + 1]) / 2 <= d for a, b, c, d in cut)}
    index, verts, faces = {}, [], []

    def v(i, j, side):
        key = (i, j, side)
        if key not in index:
            index[key] = len(verts)
            verts.append((xs[i], ys[j], side * thick / 2))
        return index[key]

    for i, j in full:
        faces.append((v(i, j, 1), v(i + 1, j, 1), v(i + 1, j + 1, 1), v(i, j + 1, 1)))
        faces.append((v(i + 1, j, -1), v(i, j, -1), v(i, j + 1, -1), v(i + 1, j + 1, -1)))
        for (di, dj), (a, b) in {(0, -1): ((i, j), (i + 1, j)), (1, 0): ((i + 1, j), (i + 1, j + 1)),
                                 (0, 1): ((i + 1, j + 1), (i, j + 1)), (-1, 0): ((i, j + 1), (i, j))}.items():
            if (i + di, j + dj) not in full:
                faces.append((v(*b, 1), v(*a, 1), v(*a, -1), v(*b, -1)))
    m._part(verts, faces, at, color, mat, rot, bevel)


def window(m, x0, x1, y0, y1, at, frame=WHITE, bars=1, rot=(0, 0, 0), deep=0.16, sill=True, glass=True):
    """Frame, bars and glass for an opening of a wall that stands at `at`; the front is +z."""
    with m.moved(at, rot):
        f = 0.08
        w = (x1 - x0 - f * (bars + 2)) / (bars + 1)
        holes = [(x0 + f + k * (w + f), x0 + f + k * (w + f) + w, y0 + f, y1 - f) for k in range(bars + 1)]
        wall(m, x0, x1, y0, y1, deep, frame, holes, mat="paint", bevel=0.012)
        if sill:
            m.box((x1 - x0 + 0.24, 0.07, 0.2), ((x0 + x1) / 2, y0 - 0.05, 0.12), frame, bevel=0.02)
        if glass:
            m.sheet(x1 - x0 - 0.1, y1 - y0 - 0.1, ((x0 + x1) / 2, y0 + 0.05, 0), GLASS, "glass")


def flat_roof(m, w, d, y, color, trim, over=0.0, tall=0.42, band=0.16, at=(0, 0, 0)):
    """A slab with a band of the trim colour round its top."""
    x, _, z = at
    m.box((w + over, tall, d + over), (x, y, z), color, "plaster", bevel=0.07, wob=0)
    m.box((w + over + 0.08, band, d + over + 0.08), (x, y + tall - band - 0.05, z), trim, "paint", bevel=0.04, wob=0)


def tiles(m, w, d, y, size, color, at=(0, 0)):
    """The dark squares of a chequered floor."""
    nx, nz = round(w / size), round(d / size)
    sx, sz = w / nx, d / nz
    verts, faces = [], []
    for i in range(nx):
        for k in range(nz):
            if (i + k) % 2:
                x, z = -w / 2 + i * sx, -d / 2 + k * sz
                n = len(verts)
                verts += [(x, 0, z + sz), (x + sx, 0, z + sz), (x + sx, 0, z), (x, 0, z)]
                faces.append((n, n + 1, n + 2, n + 3))
    m._part(verts, faces, (at[0], y, at[1]), color, "paint", (0, 0, 0), 0.0)


def awning(m, w, at, a, b, out=0.75, drop=0.38, stripes=8):
    """Striped, hanging out over a window; `at` is the middle of its top edge."""
    each = w / stripes
    x, y, z = at
    for k in range(stripes):
        left = x - w / 2 + k * each
        lip = [(0, 0), (out, -drop), (out, -drop - 0.17), (out - 0.05, -drop - 0.17), (out - 0.05, -drop - 0.04), (0, -0.06)]
        verts = [(left + 0.003, y + py, z + pz) for pz, py in lip] + [(left + each - 0.003, y + py, z + pz) for pz, py in lip]
        n = len(lip)
        faces = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
        m._part(verts, [tuple(reversed(f)) for f in faces], (0, 0, 0), a if k % 2 else b, "cloth", (0, 0, 0), 0.0)


def tin(m, w, h, at, color, rot=(0, 0, 0), wave=0.26, deep=0.035, mat="steel"):
    """A corrugated sheet standing on `at`, its waves running up it."""
    n = max(2, round(w / wave)) * 4
    line = [(-w / 2 + w * i / n, (0, deep, 0, -deep)[i % 4]) for i in range(n + 1)]
    verts = [(x, 0, z) for x, z in line] + [(x, h, z) for x, z in line]
    verts += [(x, 0, z - 0.02) for x, z in line] + [(x, h, z - 0.02) for x, z in line]
    k = n + 1
    faces = [(i, i + 1, i + 1 + k, i + k) for i in range(n)] + [(i + 1 + 2 * k, i + 2 * k, i + 3 * k, i + 1 + 3 * k) for i in range(n)]
    faces += [(i + k, i + 1 + k, i + 1 + 3 * k, i + 3 * k) for i in range(n)] + [(i + 1, i, i + 2 * k, i + 1 + 2 * k) for i in range(n)]
    faces += [(0, k, 3 * k, 2 * k), (n + k, n, n + 2 * k, n + 3 * k)]
    m._part(verts, faces, at, color, mat, rot, 0.0, sharp=math.radians(75))


def planks(m, w, h, at, color, count, rot=(0, 0, 0), thick=0.05, gap=0.012, ragged=0.0, upright=False):
    """Boards side by side, standing on `at`."""
    with m.moved(at, rot):
        for k in range(count):
            tone = tuple(c * m.rnd.uniform(0.88, 1.06) for c in color)
            if upright:
                each = w / count
                m.box((each - gap, h + m.rnd.uniform(-ragged, ragged), thick), (-w / 2 + each * (k + 0.5), 0, 0), tone, "wood", bevel=0.012)
            else:
                each = h / count
                m.box((w + m.rnd.uniform(-ragged, ragged), each - gap, thick), (m.rnd.uniform(-ragged, ragged) / 3, each * k, 0), tone, "wood", bevel=0.012)


# --- Round things ------------------------------------------------------------------------------

def ball(m, r, at, color, mat="toy", sides=16, rings=8, squash=1.0, rot=(0, 0, 0)):
    """`at`: its middle."""
    profile = [(max(0.01, math.sin(math.pi * j / rings)) * r, -math.cos(math.pi * j / rings) * r * squash) for j in range(rings + 1)]
    m.lathe(profile, at, color, mat, rot, sides)


def ring(m, big, small, at, color, mat="rubber", rot=(0, 0, 0), sides=18, around=8, squash=1.0):
    """A doughnut lying flat; `at` is its middle, `big` the middle of its body."""
    verts, faces = [], []
    for a in range(sides):
        for b in range(around):
            r = big + small * math.cos(b * math.tau / around)
            t = -a * math.tau / sides
            verts.append((math.cos(t) * r, small * squash * math.sin(b * math.tau / around), math.sin(t) * r))
    for a in range(sides):
        for b in range(around):
            p, q = a * around, (a + 1) % sides * around
            c = (b + 1) % around
            faces.append((p + b, q + b, q + c, p + c))
    m._part(verts, faces, at, color, mat, rot, 0.0, sharp=math.radians(70))


def tyre(m, at, rot=(0, 0, 0), r=0.40, wide=0.24, hub=None, sides=18):
    """Lying flat, `at` the middle of its foot. hub: the colour of a wheel in it."""
    with m.moved(at, rot):
        h = wide
        outline = [(r * 0.56, h * 0.20), (r * 0.66, 0.0), (r * 0.90, 0.0), (r, h * 0.2), (r, h * 0.8), (r * 0.90, h), (r * 0.66, h), (r * 0.56, h * 0.8)]
        verts, faces = [], []
        n = len(outline)
        for a in range(sides):
            t = -a * math.tau / sides
            verts += [(math.cos(t) * q, y, math.sin(t) * q) for q, y in outline]
        for a in range(sides):
            p, q = a * n, (a + 1) % sides * n
            faces += [(p + b, q + b, q + (b + 1) % n, p + (b + 1) % n) for b in range(n)]
        m._part(verts, faces, (0, 0, 0), PLUM, "rubber", (0, 0, 0), 0.0, sharp=math.radians(50))
        if hub:
            m.lathe([(r * 0.60, h * 0.25), (r * 0.60, h * 0.7), (r * 0.5, h * 0.78), (r * 0.42, h * 0.62), (r * 0.2, h * 0.66), (r * 0.16, h * 0.86), (0.02, h * 0.88)],
                    (0, 0, 0), hub, "paint", sides=sides)


# --- Signs -------------------------------------------------------------------------------------

def rounded(w, h, r, steps=4):
    """The outline of a rounded board, its middle at 0, 0."""
    out = []
    for cx, cy, turn in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        out += [(cx + math.cos(math.radians(turn + 90 * k / steps)) * r, cy + math.sin(math.radians(turn + 90 * k / steps)) * r) for k in range(steps + 1)]
    return out


def board(m, w, h, thick, at, color, edge=None, rim=0.11, r=0.22, mat="paint", rot=(0, 0, 0)):
    """A rounded sign with a raised rim of another colour, alike on both sides. `at`: its middle."""
    with m.moved(at, rot):
        m.extrude(rounded(w, h, r), thick, (0, 0, 0), edge or color, mat, bevel=min(0.05, thick * 0.3))
        if edge:
            m.extrude(rounded(w - rim * 2, h - rim * 2, max(0.04, r - rim)), thick + 0.05, (0, 0, 0), color, mat, bevel=0.015)


def words(m, text, tall, at, color, rot=(0, 0, 0), thick=0.05, wide=None, mat="paint", lean=0.0, crooked=0.0, gap=1.0):
    """Raised painted capitals; `at` is their middle, where they touch the board. tall: height of a capital.
    wide: squeezed to fit in this. crooked: degrees each letter strays, for hand-painted signs."""
    placed, x = [], 0.0
    for letter in text:
        verts, faces, step = _letter(letter)
        placed.append((x, verts, faces))
        x += step * gap
    full = x * tall
    pinch = min(1.0, wide / full) if wide else 1.0
    with m.moved(at, rot):
        for start, verts, faces in placed:
            if not faces:
                continue
            turn = m.rnd.uniform(-crooked, crooked)
            rise = m.rnd.uniform(-crooked, crooked) * 0.006 * tall
            solid = [((vx + start) * tall * pinch - full * pinch / 2 + (vy - 0.5) * tall * lean, (vy - 0.5) * tall + rise, vz * thick) for vx, vy, vz in verts]
            keep, m.worn = m.worn, False
            m._part(solid, faces, (0, 0, 0), color, mat, (0, 0, turn), 0.0)
            m.worn = keep


_letters = {}


def _letter(letter):
    """(points with a capital 1 tall and the depth 0..1, faces, how far to the next letter)"""
    if letter in _letters:
        return _letters[letter]
    if letter == " ":
        _letters[letter] = ([], [], 0.32)
        return _letters[letter]
    font = next((f for f in bpy.data.fonts if f.filepath == str(FONT)), None) or bpy.data.fonts.load(str(FONT))

    def width(text):
        curve = bpy.data.curves.new("word", "FONT")
        curve.body, curve.font, curve.resolution_u = text, font, 2
        thing = bpy.data.objects.new("word", curve)
        bpy.context.scene.collection.objects.link(thing)
        bpy.context.view_layer.update()
        mesh = bpy.data.meshes.new_from_object(thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bpy.data.objects.remove(thing)
        return mesh

    high = max(v.co.y for v in width("H").vertices)
    pair = max(v.co.x for v in width(letter + "H").vertices) - max(v.co.x for v in width("H").vertices)
    mesh = width(letter)
    flat = [(v.co.x / high, v.co.y / high) for v in mesh.vertices]
    n = len(flat)
    verts = [(x, y, 1.0) for x, y in flat] + [(x, y, 0.0) for x, y in flat]
    faces, edges = [], {}
    for poly in mesh.polygons:
        loop = list(poly.vertices)
        if poly.normal.z < 0:
            loop.reverse()
        faces.append(tuple(loop))
        for a, b in zip(loop, loop[1:] + loop[:1]):
            edges[(a, b)] = True
    faces += [(b, a, a + n, b + n) for a, b in edges if (b, a) not in edges]
    _letters[letter] = (verts, faces, pair / high)
    return _letters[letter]


def both_sides(m, build):
    """Draws the face of a sign on both sides: build() draws it for +z."""
    build()
    with m.moved((0, 0, 0), (0, 180, 0)):
        build()


@contextlib.contextmanager
def grown(m, size):
    """Everything inside comes out so many times as large, what is solid too."""
    before = len(m.solids)
    m.stack.append(m.stack[-1] @ Matrix.Scale(size, 4))
    yield
    m.stack.pop()
    m.solids[before:] = [(kind, tuple(v * size for v in extent), tuple(v * size for v in at), rot) for kind, extent, at, rot in m.solids[before:]]


def tall_sign(build):
    """For the signs that are read from down the road: drawn at a handy size, built larger."""
    @functools.wraps(build)
    def bigger(m):
        with grown(m, 1.35):
            build(m)
    return bigger


def made_of(**instead):
    """At most four materials to a piece: made_of(steel="paint") builds with paint whatever asks for steel."""
    def wrap(build):
        @functools.wraps(build)
        def simpler(m):
            part = m._part
            m._part = lambda verts, faces, at, color, mat, *rest, **more: part(verts, faces, at, color, instead.get(mat, mat), *rest, **more)
            build(m)
            del m._part
        return simpler
    return wrap


# --- Crooked on purpose ------------------------------------------------------------------------

def bend(m, lean=(0.0, 0.0), sag=0.0, drop=0.0, twist=0.0, swell=0.0, wave=0.0):
    """Bends everything built so far, as one soft thing standing on the ground: nothing in the new look is square.
    lean: degrees it leans to +x and to +z (the front). sag: metres the middle of its top hangs. drop: metres its +x end
    hangs (negative: the -x end). twist: degrees its top is turned. swell: how much fatter its foot is (0.1 = a tenth).
    wave: metres its walls wander. What is solid stays where it was: keep a lean under 5 degrees on anything people touch."""
    verts = list(m.bm.verts)
    if not verts:
        return
    low, high = min(v.co.x for v in verts), max(v.co.x for v in verts)
    tall = max(max(v.co.z for v in verts), 0.01)
    mid, half = (low + high) / 2, max((high - low) / 2, 0.01)
    tx, tz = math.tan(math.radians(lean[0])), math.tan(math.radians(lean[1]))
    for v in verts:     # (Blender's x, y, z are Godot's x, -z, y)
        x, y, z = v.co.x, v.co.z, -v.co.y
        up = max(y, 0.0) / tall
        k = 1.0 + swell * (1.0 - up)
        x, z = mid + (x - mid) * k, z * k
        a = math.radians(twist) * up
        x, z = mid + (x - mid) * math.cos(a) + z * math.sin(a), -(x - mid) * math.sin(a) + z * math.cos(a)
        x += wave * math.sin(y * 1.7 + z * 0.4 + 0.6) * up + tx * y
        z += wave * math.sin(y * 1.3 + x * 0.5 + 2.0) * up + tz * y
        side = (x - mid) / half
        y -= (sag * max(0.0, 1.0 - side * side) + drop * (side * 0.5 + 0.5)) * up
        v.co = (x, -z, y)


def crooked(**how):
    """@piece(...) then @crooked(lean=(3, -2), sag=0.25): the finished piece is bent as bend() says."""
    def wrap(build):
        @functools.wraps(build)
        def bent(m):
            build(m)
            bend(m, **how)
        return bent
    return wrap


def post(m, at, tall, r, color, mat="wood", lean=(0.0, 0.0), square=False, solid=True, top=0.8):
    """A fat post that tapers and leans (degrees to +x, to +z), standing on `at`."""
    rot = (lean[1], 0, -lean[0])
    if square:
        m.box((r * 2, tall, r * 2), at, color, mat, rot, bevel=min(0.04, r * 0.3), taper=top)
    else:
        m.cyl(r, tall, at, color, mat, rot, sides=10, top=r * top, bevel=min(0.03, r * 0.3))
    if solid:
        m.solid_round(r, tall, at)


def patch(m, w, h, at, color, rot=(0, 0, 0), mat="paint", thick=0.03, nails=PLUM):
    """A plate nailed over a hole, a little askew; `at` is its middle, its face is +z."""
    with m.moved(at, rot):
        m.box((w, h, thick), (0, -h / 2, 0), color, mat, bevel=0.008, wob=min(w, h) * 0.06)
        for x in (-1, 1):
            for y in (-1, 1):
                m.box((0.035, 0.035, 0.02), (x * (w / 2 - 0.06), y * (h / 2 - 0.06) - 0.0175, thick / 2), nails, "steel", bevel=0)
