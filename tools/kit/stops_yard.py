"""The mechanic's yard, Mostly Fixed (group "stops"): everything in it was something else once. A tower of tyres that falls
tomorrow, a shed patched from other roofs, a wreck on a bent pole for a sign. Nothing is square; the rig's lane is."""
import math

from mathutils import Matrix

from look import piece
from palette import *  # noqa: F403
from stops_parts import RUST, ball, bend, board, crooked, made_of, ring, tall_sign, tin, tyre, words

FLOOR = 0.05
LANE = 0.55       # the way through the shed runs this far to its back
TINS = (RUST, ORANGE, (0.76, 0.42, 0.24), (0.60, 0.66, 0.62), (0.86, 0.68, 0.36), (0.55, 0.62, 0.60), (0.50, 0.68, 0.62), (0.88, 0.82, 0.70))   # other people's roofs


def _tin(m, k):
    return m.tone(TINS[k % len(TINS)], 0.05)


# --- The shed and the workshop -------------------------------------------------------------------

@piece("stops")
def tin_shed(m):
    """A roof to drive through, along z: open at both ends and all along -x. At +x a wall, up to where the workshop joins it.
    Tall enough for a loaded truck with people on it. It leans, and its ridge hangs in the middle."""
    w, d, h, top = 7.4, 8.4, 4.0, 6.0
    closed = 3.4
    slope = math.degrees(math.atan2(top - h, w / 2))
    side = w / 2 / math.cos(math.radians(slope)) + 0.5
    m.box((w, FLOOR, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0)
    for x in (-1, 1):     # (where the wheels go)
        m.box((0.14, 0.008, d - 0.6), (LANE + x * 1.55, FLOOR, 0), YELLOW, "plaster", bevel=0, wob=0)
    with m.crooked((w, top, d), lean=(2.4, 3.2), twist=2.5):
        z = -d / 2
        for k, share in enumerate((0.27, 0.2, 0.3, 0.23)):      # (the wall: four sheets that never met before)
            wide = closed * share
            tin(m, wide + 0.1, h - 0.05 + m.stray(0.22), (w / 2 + m.stray(0.03), 0, z + wide / 2), _tin(m, k * 3 + 3), (m.stray(1.5), 90, m.stray(2.5)))
            z += wide
        m.patch(1.0, 0.8, (w / 2 + 0.07, 1.7, -d / 2 + 1.5), _tin(m, 4), "steel", (0, 90, 0))
        m.patch(0.6, 0.9, (w / 2 + 0.07, 3.0, -d / 2 + 2.7), _tin(m, 1), "steel", (0, 90, 0))
        m.rounds = 2
        for x in (-w / 2 + 0.05, w / 2 - 0.05):
            for z in (-d / 2 + 0.3, d / 2 - 0.3):
                m.box((0.36, h + m.stray(0.12), 0.36), (x, 0, z), m.tone(WOOD_DARK), "wood", bevel=0.05, taper=0.68, lean=(m.stray(4.5), m.stray(4)))
                m.solid((0.26, h, 0.26), (x, 0, z))
        m.box((0.2, 3.0, 0.2), (-w / 2 + 0.5, 0, d / 2 - 0.3), m.tone(WOOD), "wood", (0, 0, 13), bevel=0.03)      # (a prop, since last winter)
        m.rounds = 1
        with m.crooked((w, 2.4, d), (0, h - 0.3, 0), sag=0.8, twist=3):
            for z in (-d / 2 + 0.35, d / 2 - 0.35):   # (the gables)
                m.extrude([(-w / 2, h - 0.05), (w / 2, h - 0.05), (0, top - 0.02)], 0.08, (0, 0, z), m.tone(WOOD), "wood", bevel=0.01)
            for x in (-1, 1):
                with m.moved((0, top + 0.03, 0), (0, 0, -x * slope)):
                    z = -d / 2 - 0.3
                    for k, share in enumerate((0.24, 0.17, 0.22, 0.15, 0.22)):
                        wide = (d + 0.6) * share
                        long = side + m.rnd.uniform(-0.25, 0.4)
                        with m.moved((0, -0.015 * (k % 2), z + wide / 2), (0, (-90 if x < 0 else 90) + m.stray(2.2), 0)):
                            with m.moved((0, 0, 0), (90, 0, 0)):
                                tin(m, wide + 0.16, long, (0, 0, 0), _tin(m, k * 3 + (x > 0) * 4))
                        z += wide
                for z in (d / 2 - 0.35, 0, -d / 2 + 0.35):
                    m.box((side - 0.3, 0.14, 0.12), (x * (w / 4), (h + top) / 2 - 0.14, z), WOOD_DARK, "wood", (0, 0, -x * slope), bevel=0.02)
            fall = 0.32 * math.tan(math.radians(slope))      # (a cap on the ridge: the sun came through between the two sides' waves in a row of dots)
            m.extrude([(-0.32, top + 0.07 - fall), (0, top + 0.07), (0.32, top + 0.07 - fall), (0.32, top + 0.10 - fall), (0, top + 0.11), (-0.32, top + 0.10 - fall)], d + 0.5, (0, 0, 0), RUST,
                      "steel", bevel=0.008)
            for z in (d / 2 - 0.35, 0, -d / 2 + 0.35):
                m.box((w, 0.16, 0.13), (0, h - 0.10, z), WOOD_DARK, "wood", bevel=0.02)
            with m.moved((-w / 4 - 0.4, (h + top) / 2 + 0.16, 1.2), (0, 0, slope)):     # (a mend on the roof, and a tyre to hold it down)
                with m.moved((0, 0, 0), (-90, 0, 0)):
                    m.patch(1.5, 1.2, (0, 0, 0.06), _tin(m, 7), "steel")
                tyre(m, (0.2, 0.08, 0.1), r=0.4, wide=0.22, sides=12)
    m.solid((w, FLOOR, d))
    m.solid((0.12, h, closed), (w / 2, 0, -d / 2 + closed / 2))
    for x in (-1, 1):
        m.solid((side, 0.1, d + 0.4), (x * w / 4, (h + top) / 2 - 0.05, 0), (0, 0, -x * slope))


@piece("stops", shadow=False)
def name_scrap(m):
    """MOSTLY FIXED on boards that hang from the shed's front edge by what is left of two chains."""
    m.planks((5.0, 1.25, 0.07), (0, 0, 0), CREAM, run="x", count=3, uneven=0.04)
    words(m, "MOSTLY", 0.60, (-1.22, 0.63, 0.04), ORANGE, thick=0.03, wide=2.25, crooked=4)
    words(m, "FIXED", 0.74, (1.25, 0.60, 0.04), PLUM, thick=0.03, wide=2.1, crooked=6)
    for k in range(8):
        ball(m, 0.15, (-2.3 + k * 0.66, 1.37, 0.03), WARM, "glow", 8, 5)
    m.tube([(-2.4, 1.31, 0.03), (2.4, 1.31, 0.03)], 0.012, PLUM, "wood", sides=5)
    m.solid((4.9, 1.2, 0.08))


@piece("stops")
def lean_to(m):
    """The workshop beside the shed: a low tin roof on two posts, a back wall of boards. Open at the front."""
    w, d = 4.6, 4.6
    m.box((w, FLOOR, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0)
    with m.crooked((w, 3.0, d), lean=(-3.2, 2.2), twist=-2.5):
        m.planks((w, 2.6, 0.07), (0, 0, -d / 2 + 0.05), WOOD, uneven=0.07)
        m.planks((d - 0.1, 2.5, 0.07), (w / 2 - 0.05, 0, 0), WOOD, rot=(0, 90, 0), uneven=0.08)
        m.patch(0.9, 0.6, (w / 2 + 0.01, 1.3, 0.6), _tin(m, 1), "steel", (0, 90, 0))
        m.patch(0.7, 0.5, (-1.0, 1.9, -d / 2 + 0.1), _tin(m, 3), "steel")
        drop = 9
        with m.crooked((w + 0.6, 0.4, d + 0.8), (0, 2.9, 0), sag=0.2):
            with m.moved((0, 3.05, d / 2 + 0.5), (0, 0, 0)):
                with m.moved((0, 0, 0), (-90 + drop, 0, 0)):
                    x = -w / 2 - 0.15
                    for k, share in enumerate((0.3, 0.22, 0.26, 0.22)):
                        wide = (w + 0.3) * share
                        tin(m, wide + 0.12, d + 0.75 + m.rnd.uniform(-0.3, 0.25), (x + wide / 2, 0, 0.012 * (k % 2)), _tin(m, k * 2 + 1), (0, 0, m.stray(1.8)))
                        x += wide
        m.rounds = 2
        for x in (-w / 2 + 0.12, w / 2 - 0.12):
            m.box((0.24, 2.9, 0.24), (x, 0, d / 2 - 0.12), m.tone(WOOD_DARK), "wood", bevel=0.04, taper=0.75, lean=(m.stray(2.5), m.stray(2)))
        m.rounds = 1
        m.box((w + 0.3, 0.17, 0.13), (0, 2.78, d / 2 - 0.12), WOOD_DARK, "wood", bevel=0.02, sag=0.07)
        m.tube([(0.5, 2.75, d / 2 - 0.14), (0.52, 2.5, d / 2 - 0.1), (0.5, 2.3, d / 2 - 0.12)], 0.012, PLUM, "wood", sides=5)       # (a lamp on its flex)
        ball(m, 0.17, (0.5, 2.16, d / 2 - 0.12), WARM, "glow", 10, 6)
    m.solid((w, FLOOR, d))
    m.solid((w, 2.5, 0.12), (0, 0, -d / 2 + 0.06))
    m.solid((0.12, 2.4, d), (w / 2 - 0.06, 0, 0))
    m.solid((w - 0.3, 0.08, d), (0, 2.6, 0.0), (drop, 0, 0))
    for x in (-w / 2 + 0.12, w / 2 - 0.12):
        m.solid((0.18, 2.8, 0.18), (x, 0, d / 2 - 0.12))


@piece("stops")
def tin_fence(m):
    """A length of yard fence out of old roofing: no two sheets the same height, one about to go."""
    x = -2.25
    for k in range(5):
        wide = m.uneven(0.9, 0.22)
        gone = k == 3
        tin(m, wide + 0.14, m.uneven(1.95, 0.17), (x + wide / 2, 0, 0.02 * (k % 2) + (0.12 if gone else 0)), _tin(m, k * 3 + m.rnd.randrange(3)),
            (11 if gone else m.stray(2.5), m.stray(4), m.stray(4.5)))
        x += wide
    for y in (0.45, 1.4):
        m.box((4.6, 0.11, 0.08), (0, y, -0.09), m.tone(WOOD_DARK), "wood", (0, 0, m.stray(2)), bevel=0.015, sag=0.04)
    for px in (-1.9, 0.1, 2.0):
        m.box((0.16, m.uneven(2.0, 0.12), 0.14), (px, 0, -0.16), m.tone(WOOD_DARK), "wood", bevel=0.03, taper=0.8, lean=(m.stray(3), m.stray(3)))
    m.patch(0.6, 0.5, (-1.2, 1.1, 0.06), _tin(m, 7), "steel")
    m.solid((4.4, 1.9, 0.14))


# --- Tyres ---------------------------------------------------------------------------------------

def _tower_at(y):
    """The middle of the tyre tower at this height: it bows out and comes back, and its top is well past its foot."""
    return 1.15 * (y / 10.0) ** 2 + 0.22 * math.sin(y * 0.8), 0.45 * (y / 10.0) ** 1.5


@piece("stops")
def tyre_tower(m):
    """Taller than the shed, and it falls tomorrow: tractor tyres at the foot, a pram's at the top, a ladder nobody goes up.
    It leans to +x."""
    hubs = (ORANGE, CREAM, (0.50, 0.68, 0.62), YELLOW, None, None, None)
    bands = (CREAM, ORANGE, (0.50, 0.68, 0.62), YELLOW)
    for layer in range(2):      # (the foot: a ring of the biggest, two high)
        for k in range(6):
            a = k * math.tau / 6 + layer * 0.55
            tyre(m, (math.cos(a) * 1.75, layer * 0.56, math.sin(a) * 1.75), (m.stray(5), 0, m.stray(5)), r=m.uneven(1.02, 0.07), wide=0.56, sides=10)
    for k in range(4):
        a = k * math.tau / 4 + 0.4
        tyre(m, (math.cos(a) * 1.05, 1.12, math.sin(a) * 1.05), (m.stray(6), 0, m.stray(6)), r=m.uneven(0.86, 0.06), wide=0.48, sides=10, hub=hubs[k])
    y, k = 0.0, 0
    while y < 10.0:
        r = 1.2 - 0.68 * min(1.0, y / 8.5)
        wide = r * 0.5
        cx, cz = _tower_at(y)
        cx, cz = cx + m.stray(0.09), cz + m.stray(0.09)
        tilt = (m.stray(4) + 0.6 * y, 0, -1.3 * y + m.stray(4))
        size = m.uneven(r, 0.08)
        tyre(m, (cx, y, cz), tilt, r=size, wide=wide, sides=10, hub=hubs[(k * 5) % 7] if y > 1.6 else None)
        if k % 4 == 2:      # (somebody painted a few)
            with m.moved((cx, y, cz), tilt):
                m.lathe([(size * 1.012, wide * 0.3), (size * 1.012, wide * 0.7)], (0, 0, 0), bands[(k // 4) % 4], "paint", sides=10)
        y += wide * 0.95
        k += 1
    cx, cz = _tower_at(y)
    m.tube([(cx, y - 0.3, cz), (cx + 0.12, y + 0.9, cz), (cx + 0.3, y + 1.7, cz)], 0.05, WOOD_DARK, "wood", sides=6)      # (a flag, so planes see it)
    m.extrude([(0, 0), (1.3, -0.3), (0.1, -0.75)], 0.03, (cx + 0.33, y + 1.68, cz), ORANGE, "paint", (0, 0, -8))
    ball(m, 0.25, (cx + 0.3, y + 1.85, cz), ORANGE, "glow", 10, 6)
    with m.moved((-2.3, 0, 2.0), (0, 40, 0)):      # (the ladder)
        with m.moved((0, 0, 0), (-19, 0, 0)):
            for x in (-0.3, 0.3):
                m.box((0.08, 6.4, 0.11), (x, 0, 0), m.tone(WOOD), "wood", bevel=0.015, lean=(m.stray(1), 0))
            for j in range(12):
                if j != 7:      # (one rung went with whoever last tried)
                    m.box((0.66, 0.06, 0.08), (m.stray(0.02), 0.5 + j * 0.47, 0), m.tone(WOOD_PALE), "wood", (0, 0, m.stray(4)), bevel=0.012)
    m.box((0.2, 5.2, 0.2), (3.0, 0, -0.8), m.tone(WOOD_DARK), "wood", (0, 0, 25), bevel=0.03)       # (and a prop that does nothing)
    m.solid_round(2.75, 1.1)
    m.solid_round(1.9, 0.5, (0, 1.1, 0))
    for low, high, r in ((1.6, 3.5, 1.1), (3.5, 5.5, 0.95), (5.5, 7.5, 0.8), (7.5, 10.2, 0.62)):
        cx, cz = _tower_at((low + high) / 2)
        m.solid_round(r, high - low, (cx, low, cz))


@piece("stops")
def tyre_stack(m):
    """Seven, and the top ones are thinking about it."""
    y = 0.0
    for k in range(6):
        r = 0.42 * m.rnd.uniform(0.92, 1.08)
        tyre(m, (0.012 * k * k + m.stray(0.05), y, m.stray(0.06)), (m.stray(3), 0, m.stray(3) - k), r=r, wide=0.25, hub=ORANGE if k == 5 else None)
        y += 0.24
    m.solid_round(0.42, y)


@piece("stops")
def tyre_heap(m):
    """Two stacked, one leaning on them, one lying about."""
    tyre(m, (0, 0, 0), wide=0.30, r=0.50)
    tyre(m, (0.05, 0.29, 0.03), (4, 0, -5), wide=0.25, r=0.42)
    tyre(m, (0.66, 0.38, 0.12), (0, 10, 68), wide=0.24, r=0.41, hub=ORANGE)
    tyre(m, (-0.25, 0, 0.90), (0, 0, 0), wide=0.24, r=0.40, hub=(0.60, 0.66, 0.62))
    m.solid_round(0.46, 0.54)
    m.solid((0.32, 0.7, 0.7), (0.60, 0, 0.1))
    m.solid_round(0.4, 0.24, (-0.25, 0, 0.90))


@piece("stops", shadow=False)
def yard_notice(m):
    """Nailed to the ladder's foot by whoever fell off it."""
    with m.crooked((1.5, 1.0, 0.1), lean=(4, 0), twist=5):
        m.planks((1.5, 0.95, 0.05), (0, 0, 0), CREAM, run="x", count=3, uneven=0.05)
        words(m, "DO NOT", 0.3, (0, 0.66, 0.03), RED, thick=0.02, wide=1.25, crooked=6)
        words(m, "CLIMB", 0.36, (0, 0.27, 0.03), RED, thick=0.02, wide=1.25, crooked=7)
    m.solid((1.5, 0.95, 0.06))


# --- Wrecks --------------------------------------------------------------------------------------

def _car(m, body, roof, bonnet=True, wheels=True, solid=True):
    """A small round saloon that has seen things; nose to +x."""
    m.rounds = 3
    low = [(-2.05, 0.30), (-2.12, 0.62), (-2.00, 0.88), (-1.20, 0.96), (1.05, 0.96), (1.90, 0.84), (2.10, 0.62), (2.06, 0.30)]
    m.extrude(low, 1.62, (0, 0, 0), body, "paint", bevel=0.13)
    cab = [(-1.42, 0.90), (-1.06, 1.38), (-0.72, 1.52), (0.28, 1.52), (0.52, 1.42), (0.95, 0.90)]
    m.rounds = 2
    m.extrude([(x * 0.97, y - 0.015) for x, y in cab], 1.34, (0, 0, 0), PLUM, "toy", bevel=0.05)
    m.extrude([(-1.12, 1.36), (-0.72, 1.55), (0.28, 1.55), (0.58, 1.40), (0.28, 1.44), (-0.72, 1.44)], 1.40, (0, 0, 0), roof, "paint", bevel=0.03)
    for z in (-0.66, 0.66):
        for a, b in (((-1.40, 0.92), (-1.02, 1.42)), ((-0.26, 0.92), (-0.26, 1.46)), ((0.92, 0.92), (0.50, 1.43))):
            m.tube([(a[0], a[1], z * 1.04), (b[0], b[1], z)], 0.045, body, "paint", sides=6)
    if bonnet:
        m.box((0.98, 0.06, 1.20), (1.42, 0.90, 0), roof, "paint", (0, 0, -9), bevel=0.03)
    else:
        m.box((0.92, 0.05, 1.10), (1.42, 0.88, 0), PLUM, "toy", (0, 0, -9), bevel=0.02)
        m.box((0.5, 0.24, 0.42), (1.45, 0.78, 0), CAGE, "steel", bevel=0.05)
        m.box((0.06, 0.95, 1.2), (0.92, 0.95, 0), roof, "paint", (0, 0, 16), bevel=0.025)
    for z in (-1, 1):
        for x in (-1.28, 1.28):
            arch = [(x + math.cos(math.pi * k / 10) * 0.45, 0.32 + math.sin(math.pi * k / 10) * 0.45) for k in range(11)]
            m.extrude(arch, 0.05, (0, 0, z * 0.80), PLUM, "rubber")
            if wheels:
                with m.moved((x, 0.33, z * 0.74), (90 * z, 0, 0)):
                    tyre(m, (0, -0.09, 0), r=0.33, wide=0.2, hub=CREAM, sides=14)
        m.cyl(0.13, 0.08, (2.07, 0.64, z * 0.56), CREAM, "steel", sides=14, lie="x")
    m.cyl(0.10, 0.10, (2.08, 0.64, 0.56), (1.0, 0.95, 0.80), "eye", sides=14, lie="x")
    m.box((0.13, 0.13, 1.66), (2.10, 0.34, 0.02), CREAM, "steel", (7, 0, 5), bevel=0.04)
    m.box((0.13, 0.13, 1.66), (-2.10, 0.34, 0), CREAM, "steel", bevel=0.04)
    if solid:
        m.solid((4.2, 0.68, 1.62), (0, 0.28, 0))
        m.solid((2.0, 0.6, 1.36), (-0.25, 0.94, 0))


def _flat(m, squash):
    """`with _flat(m, 0.7):` what is built inside is pressed that flat."""
    class Pressed:
        def __enter__(self):
            m.stack.append(m.stack[-1] @ Matrix.Diagonal((1.0, squash, 1.0, 1.0)))

        def __exit__(self, *_):
            m.stack.pop()
    return Pressed()


@piece("stops")
@made_of(toy="eye", steel="paint")
@crooked(sag=0.07, lean=(0, 2.5), wave=0.02)
def wreck_car(m):
    with m.dented((1.9, 0.75, 0.55), 0.9, 0.28, (-1, -0.1, -0.5)):
        _car(m, MINT, (0.80, 0.78, 0.68))


@piece("stops")
@made_of(toy="eye", steel="paint")
@crooked(sag=0.05, lean=(0, -3), drop=-0.06)
def wreck_car_open(m):
    """No wheels, its bonnet up."""
    with m.dented((-1.9, 0.8, -0.5), 0.9, 0.25, (1, -0.1, 0.4)):
        _car(m, ORANGE, RUST, bonnet=False, wheels=False)


@piece("stops")
@made_of(toy="eye", steel="paint")
def wreck_pile(m):
    """Three that will never be fixed, one on the other: the top one is on its way down."""
    with _flat(m, 0.86):
        with m.dented((0.3, 1.5, 0.0), 1.3, 0.3, (0, -1, 0)):
            _car(m, (0.86, 0.68, 0.36), (0.88, 0.82, 0.70), wheels=False, solid=False)
    with m.moved((0.25, 1.22, 0.1), (0, 168, 4)):
        with _flat(m, 0.78):
            with m.dented((-0.4, 1.5, 0.0), 1.3, 0.3, (0, -1, 0)):
                _car(m, (0.50, 0.68, 0.62), RUST, bonnet=False, wheels=False, solid=False)
    with m.moved((-0.9, 2.2, -0.15), (0, 24, 17)):
        with m.dented((1.9, 0.75, -0.55), 0.9, 0.28, (-1, -0.1, 0.5)):
            _car(m, RED, (0.88, 0.82, 0.70), solid=False)
    m.solid((3.9, 0.9, 1.5), (0, 0.15, 0))
    m.solid((4.3, 1.1, 1.7), (0.25, 1.2, 0.1), (0, 168, 0))
    m.solid((3.5, 0.9, 1.4), (-0.85, 2.4, -0.15), (0, 24, 17))


# --- The sign ------------------------------------------------------------------------------------

@piece("stops")
@made_of(toy="eye", steel="paint", plaster="paint")
@tall_sign
def sign_scrap(m):
    """A bent pole for a whole car (pole_car: its own piece, at POLE_TOP, because it can come down). Below it MOSTLY FIXED;
    MECHANIC hangs by one bolt. Faces +z and -z: up and down the road."""
    m.rounds = 2
    pole = [(0.0, 0, 0), (0.06, 2.2, 0), (0.42, 4.4, 0), (0.36, 6.4, 0), (-0.22, 8.3, 0)]
    m.tube(pole, 0.30, RUST, "steel", sides=10)
    m.cyl(0.8, 0.42, (0, 0, 0), CONCRETE, "plaster", sides=14, top=0.55, bevel=0.08)
    for (x, y), k in (((0.05, 1.7), 3), ((0.40, 4.1), 4)):     # (where it broke before)
        m.cyl(0.35, 0.55, (x, y, 0), _tin(m, k), "steel", sides=10, bevel=0.02)
    for x in (-1, 1):                                   # (what holds the wreck up there: pole_car, the scene's node PoleCar)
        m.tube([(0.36 + x * 0.1, 6.5, 0), (-0.22 + x * 1.45, 8.3 + x * 0.2, 0)], 0.075, CAGE, "steel", sides=8)
    with m.moved((0.4, 5.05, 0), (0, 0, -5)):
        board(m, 5.0, 2.3, 0.62, (0, 0, 0), ORANGE, CREAM, rim=0.13, r=0.18)

        def face():
            words(m, "MOSTLY", 0.78, (0, 0.50, 0.33), WARM, thick=0.07, wide=4.2, crooked=3, mat="glow")       # (lit; FIXED never was)
            words(m, "FIXED", 0.95, (0, -0.47, 0.33), PLUM, thick=0.07, wide=4.2, crooked=4)
            for k in range(8):
                ball(m, 0.23, (-2.1 + k * 0.6, 1.32, 0.2), WARM, "glow", 8, 5)
        face()
        with m.moved((0, 0, 0), (0, 180, 0)):
            face()
    with m.moved((-1.9, 3.8, 0), (0, 0, -62)):       # (the one bolt)
        board(m, 3.3, 0.8, 0.5, (1.5, -0.3, 0), CREAM, None, r=0.12)
        m.cyl(0.07, 0.56, (0, 0, 0), CAGE, "steel", sides=8, lie="z")
        words(m, "MECHANIC", 0.46, (1.5, -0.3, 0.26), PLUM, thick=0.04, wide=2.8, crooked=3)
        with m.moved((1.5, -0.3, 0), (0, 180, 0)):
            words(m, "MECHANIC", 0.46, (0, 0, 0.26), PLUM, thick=0.04, wide=2.8, crooked=3)
    m.solid((3.3, 0.8, 0.5), (-1.46, 1.94, 0), (0, 0, -62))
    m.solid_round(0.32, 8.3)
    m.solid((5.0, 3.6, 0.5), (0.4, 2.6, 0))


@piece("stops")
@made_of(toy="eye", steel="paint")
@tall_sign
def pole_car(m):
    """The wreck on the sign's pole, nose down, about to leave, on the shelf it stands on. 0 is the pole's top: in the scene
    it stands 1.35 x (-0.22, 8.25, 0) from the sign's foot, turned as the sign is."""
    m.rounds = 2
    with m.moved((0, 0, 0), (0, 0, 8)):
        m.box((3.5, 0.18, 1.7), (0, 0, 0), CAGE, "steel", bevel=0.04)
        with m.moved((0.35, 0.16, 0), (0, 11, -13)):
            with m.dented((1.9, 0.75, 0.55), 0.9, 0.28, (-1, -0.1, -0.5)):
                _car(m, MINT, (0.88, 0.82, 0.70), solid=False)
    m.solid((2.8, 1.1, 1.3), (0.25, 0.25, 0))


# --- In the workshop -----------------------------------------------------------------------------

@piece("stops")
@crooked(lean=(3, -2), sag=0.06, drop=0.05)
def workbench(m):
    m.rounds = 2
    m.box((2.2, 0.10, 0.72), (0, 0.84, 0), WOOD_PALE, "wood", bevel=0.025)
    for x in (-0.95, 0.95):
        for z in (-0.26, 0.26):
            m.box((0.13, 0.85, 0.13), (x, 0, z), WOOD, "wood", bevel=0.02)
    m.box((2.0, 0.06, 0.56), (0, 0.24, 0), WOOD, "wood", bevel=0.015)
    with m.moved((-0.80, 0.94, 0.16)):       # (a vice)
        m.box((0.18, 0.10, 0.22), (0, 0, 0), TEAL, "paint", bevel=0.03)
        m.box((0.16, 0.13, 0.07), (0, 0.09, 0.05), TEAL, "paint", bevel=0.02)
        m.box((0.16, 0.13, 0.07), (0, 0.09, 0.17), TEAL, "paint", bevel=0.02)
        m.cyl(0.018, 0.26, (0, 0.13, 0.26), STEEL, "steel", sides=8, lie="z")
        m.cyl(0.010, 0.2, (0, 0.13, 0.37), STEEL, "steel", sides=6, lie="x")
    m.box((0.46, 0.20, 0.22), (0.72, 0.94, -0.1), RED, "paint", bevel=0.03)      # (a tool box)
    m.tube([(0.56, 1.14, -0.1), (0.58, 1.21, -0.1), (0.86, 1.21, -0.1), (0.88, 1.14, -0.1)], 0.015, CAGE, "steel", sides=6)
    m.box((0.62, 0.30, 0.42), (0.4, 0.30, 0), CARD, "wood", bevel=0.02)
    m.cyl(0.13, 0.28, (-0.45, 0.30, 0), YELLOW, "paint", sides=14)
    m.solid((2.2, 0.94, 0.72))


@piece("stops", shadow=False)
def car_parts(m):
    """A row for a shelf board: what is left of other people's cars."""
    m.rounds = 1
    m.cyl(0.11, 0.09, (-0.62, 0.13, 0.02), CREAM, "steel", sides=16, lie="z", bevel=0.02)
    m.cyl(0.085, 0.12, (-0.62, 0.13, 0.02), (1.0, 0.95, 0.80), "eye", sides=16, lie="z", bevel=0.01)
    with m.moved((-0.28, 0.0, 0)):
        m.lathe([(0.11, 0), (0.11, 0.05), (0.05, 0.06), (0.05, 0.12), (0.09, 0.13), (0.09, 0.18), (0.03, 0.19), (0.03, 0.24)], (0, 0, 0), STEEL, "steel", sides=16)
    m.box((0.30, 0.18, 0.18), (0.10, 0, 0), PLUM, "toy", bevel=0.02)
    for x in (0.02, 0.18):
        m.cyl(0.022, 0.04, (x, 0.18, 0.03), RED if x < 0.1 else TEAL, "toy", sides=8, bevel=0.005)
    for k in range(3):
        ring(m, 0.05, 0.016, (0.45, 0.02 + k * 0.028, 0), STEEL, "steel", sides=12, around=6)
    m.lathe([(0.06, 0), (0.065, 0.02), (0.065, 0.16), (0.02, 0.21), (0.015, 0.24)], (0.66, 0, 0), YELLOW, "toy", sides=12)
    m.solid((1.45, 0.2, 0.2))


@piece("stops")
@crooked(lean=(3.5, 2), swell=0.05)
def drum(m):
    """An oil drum for rubbish."""
    m.rounds = 2
    m.lathe([(0.29, 0), (0.30, 0.02), (0.30, 0.27), (0.315, 0.29), (0.30, 0.31), (0.30, 0.57), (0.315, 0.59), (0.30, 0.61), (0.30, 0.85), (0.312, 0.88), (0.28, 0.88), (0.275, 0.72)],
            (0, 0, 0), ORANGE, "paint", sides=22)
    m.solid_round(0.3, 0.88)


# --- Light ---------------------------------------------------------------------------------------

@piece("stops", shadow=False)
def bulb_string(m):
    """Seven metres of flex with warm bulbs on it, from 0 to a hook at x 7, hanging 0.8 between."""
    def at(x):
        return -0.8 * (1 - ((x - 3.5) / 3.5) ** 2)
    m.tube([(k * 0.5, at(k * 0.5), 0) for k in range(15)], 0.012, PLUM, "rubber", sides=5)
    for k in range(9):
        x = 0.4 + k * 0.775
        m.cyl(0.03, 0.06, (x, at(x) - 0.06, 0), PLUM, "rubber", sides=6, bevel=0)
        ball(m, 0.16, (x, at(x) - 0.18, 0), WARM, "glow", 8, 5)
    m.solid((0.5, 0.05, 0.05), (3.5, -0.8, 0))                                        # (overhead: nobody meets it)


# --- The office, the crane -----------------------------------------------------------------------

@piece("stops")
@made_of(plaster="paint")
def yard_office(m):
    """A shipping container, open at its front (+z) and full of what he means to sort, and on its back half the office: a
    plank hut with a light on. A ladder goes up its +x side to the roof, where he keeps what he likes."""
    w, h, d = 2.5, 2.5, 6.0
    blue = (0.30, 0.50, 0.56)
    with m.crooked((w, h, d), lean=(1.6, -1.2), sag=0.1, twist=1.5):
        m.box((w, 0.12, d), (0, 0, 0), m.tone(RUST), "steel", bevel=0.02, wob=0)
        m.box((w + 0.06, 0.12, d + 0.06), (0, h - 0.12, 0), m.tone(blue), "steel", bevel=0.03, wob=0)
        for x in (-1, 1):
            for k in range(4):
                tone = m.tone(RUST if (k * 2 + (x > 0)) % 5 == 0 else blue, 0.09)
                tin(m, d / 4 + 0.04, h - 0.2, (x * (w / 2 - 0.04), 0.1, -d / 2 + d / 4 * (k + 0.5)), tone, (0, 90 * x, m.stray(1.2)), wave=0.5, deep=0.06)
        tin(m, w - 0.06, h - 0.2, (0, 0.1, -d / 2 + 0.04), m.tone(blue, 0.09), (0, 180, 0), wave=0.5, deep=0.06)
        for x in (-1, 1):
            for z in (-1, 1):
                m.box((0.16, h, 0.16), (x * (w / 2 - 0.05), 0, z * (d / 2 - 0.05)), m.tone(blue), "steel", bevel=0.03)
        m.patch(1.1, 0.9, (w / 2 + 0.03, 1.9, 0.4), _tin(m, 4), "steel", (0, 90, 0))
        m.patch(0.8, 0.6, (w / 2 + 0.03, 1.2, -1.6), _tin(m, 1), "steel", (0, 90, 0))
        m.patch(0.9, 1.0, (-w / 2 - 0.03, 1.8, 1.2), YELLOW, "paint", (0, -90, 0))
        with m.moved((-w / 2 + 0.02, 0.1, d / 2), (0, -112, 0)):       # (one door, open since it stuck)
            tin(m, 1.2, h - 0.3, (0.6, 0, 0), m.tone(blue, 0.09), wave=0.5, deep=0.06)
            m.box((1.24, 0.1, 0.06), (0.6, 1.1, 0.03), m.tone(RUST), "steel", bevel=0.02)
    with m.moved((0, h - 0.02, d / 2 + 0.05), (0, 0, -5)):       # (over the door)
        m.planks((2.1, 0.62, 0.05), (0.1, 0, 0), CREAM, run="x", count=2, uneven=0.06)
        words(m, "OFFICE", 0.32, (0.1, 0.38, 0.03), PLUM, thick=0.02, wide=1.7, crooked=5)
        words(m, "BACK IN 5 YEARS", 0.13, (0.1, 0.12, 0.03), RED, thick=0.015, wide=1.8, crooked=5)
    with m.moved((0, h, -d / 2 + 1.35)):       # (the hut)
        with m.crooked((2.3, 2.9, 2.4), lean=(-4.5, 3.0), twist=4):
            m.planks((2.3, 2.2, 0.06), (0, 0, 1.2), WOOD, count=6, uneven=0.09)
            m.planks((2.3, 2.3, 0.06), (0, 0, -1.2), WOOD, rot=(0, 180, 0), count=4, uneven=0.09)
            for x in (-1, 1):
                m.planks((2.4, 2.25, 0.06), (x * 1.15, 0, 0), WOOD, rot=(0, 90 * x, 0), count=5, uneven=0.09)
            m.box((0.74, 1.8, 0.05), (-0.6, 0.02, 1.24), m.tone(TEAL), "paint", (0, 0, 2), bevel=0.015)
            m.box((0.95, 0.74, 0.04), (0.55, 1.02, 1.235), m.tone(CREAM), "paint", bevel=0.012)
            m.box((0.8, 0.6, 0.05), (0.55, 1.09, 1.24), WARM, "glow", bevel=0)
            m.box((0.6, 0.6, 0.05), (1.19, 1.1, 0.2), WARM, "glow", (0, 90, 0), bevel=0)
            m.cyl(0.09, 1.5, (0.75, 2.2, -0.6), m.tone(RUST), "steel", sides=8, lean=(6, 3))
            with m.crooked((3.0, 0.5, 3.1), (0, 2.3, 0), sag=0.3):
                with m.moved((0, 2.62, 1.6), (-90 + 12, 0, 0)):
                    for k in range(3):
                        tin(m, 1.06, 3.2 + m.stray(0.25), (-1.0 + k * 1.0, 0, 0.012 * (k % 2)), _tin(m, k * 3 + 1), (0, 0, m.stray(2)))
    zc = d / 2 - 1.3       # (the ladder, a rung short)
    for z in (-0.28, 0.28):
        m.box((0.08, 3.25, 0.1), (w / 2 + 0.26, 0, zc + z), m.tone(WOOD), "wood", (0, 0, 4), bevel=0.015)
    for j in range(7):
        if j != 4:
            y = 0.4 + j * 0.42
            m.box((0.07, 0.055, 0.66), (w / 2 + 0.26 - y * 0.07, y, zc + m.stray(0.02)), m.tone(WOOD_PALE), "wood", (m.stray(4), 0, 0), bevel=0.012)
    m.solid((w, 0.12, d))
    m.solid((w, 0.14, d), (0, h - 0.14, 0))
    for x in (-1, 1):
        m.solid((0.1, h, d), (x * (w / 2 - 0.05), 0, 0))
    m.solid((w, h, 0.1), (0, 0, -d / 2 + 0.05))
    m.solid((2.3, 2.3, 2.4), (0, h, -d / 2 + 1.35))


@piece("stops")
@made_of(rubber="steel", plaster="paint")
def yard_crane(m):
    """The back half of a lorry, two telegraph poles and a jib from a railway: it has held that car up since spring.
    The jib is to +x; what hangs from the hook (6, 5, 0) is the scene's."""
    m.rounds = 2
    with m.crooked((3.0, 2.8, 2.2), lean=(-2.5, 2), sag=0.06):
        m.box((2.8, 0.5, 1.9), (0, 0.5, 0), m.tone(RUST), "steel", bevel=0.06)
        for x in (-0.85, 0.85):
            for z in (-1, 1):
                with m.moved((x, 0.52, z * 0.82), (90 * z, 0, 0)):
                    tyre(m, (0, -0.02, 0), r=0.52, wide=0.3, hub=ORANGE, sides=12)
        m.box((1.35, 1.7, 1.6), (-0.65, 1.0, 0), m.tone(YELLOW), "paint", bevel=0.09, taper=0.88)
        m.box((1.5, 0.1, 1.8), (-0.6, 2.68, 0), m.tone(RUST), "steel", (0, 0, 5), bevel=0.03)
        m.box((0.04, 0.62, 0.95), (0.0, 1.8, 0), WARM, "glow", bevel=0)
        m.box((0.75, 0.55, 0.04), (-0.65, 1.85, 0.79), WARM, "glow", bevel=0)
        m.patch(0.6, 0.5, (-0.7, 1.7, -0.8), _tin(m, 6), "steel", (0, 180, 0))
    top = (1.7, 8.4, 0.1)
    tip = (6.0, 7.0, 0.0)
    for z in (-0.85, 0.85):
        m.tube([(-0.1, 0.95, z), (0.75, 4.6, z * 0.5), top], 0.14, m.tone(WOOD_DARK), "wood", sides=8)
        m.tube([(1.25, 1.0, z * 0.45), (3.7, 4.2, z * 0.2), tip], 0.09, m.tone(RUST), "steel", sides=6)
    for t in (0.25, 0.5, 0.75):
        x, y = 1.25 + (tip[0] - 1.25) * t, 1.0 + (tip[1] - 1.0) * t
        m.box((0.07, 0.07, 0.8 * (1 - t) + 0.1), (x, y, 0), m.tone(RUST), "steel", (0, 0, 50), bevel=0.01)
    m.box((0.1, 0.1, 1.1), (0.35, 2.9, 0), WOOD_DARK, "wood", bevel=0.02)
    m.tube([top, tip], 0.03, PLUM, "steel", sides=5)
    m.tube([top, (-1.3, 1.0, 0)], 0.03, PLUM, "steel", sides=5)
    for k in range(7):       # (the chain, and a hook the size of a head)
        m.box((0.05, 0.3, 0.13) if k % 2 else (0.13, 0.3, 0.05), (tip[0], tip[1] - 0.25 - k * 0.24, 0), CAGE, "steel", bevel=0.02)
    m.tube([(6.0, 5.2, 0), (6.0, 4.95, 0), (6.14, 4.8, 0), (6.3, 4.9, 0), (6.32, 5.05, 0)], 0.055, CAGE, "steel", sides=6)
    ball(m, 0.24, (top[0], top[1] + 0.2, top[2]), WARM, "glow", 10, 6)
    m.solid((2.8, 1.0, 1.9))
    m.solid((1.35, 1.75, 1.6), (-0.65, 1.0, 0))


@piece("stops", shadow=False)
def lean_ladder(m):
    """Nearly three metres of ladder leaning to -z, a rung short. Its hand rail is a body under the scene's Rails."""
    for x in (-0.28, 0.28):
        m.box((0.08, 2.95, 0.1), (x, 0, 0), m.tone(WOOD), "wood", (-8, 0, 0), bevel=0.015, lean=(m.stray(1), 0))
    for j in range(6):
        if j != 3:
            y = 0.4 + j * 0.43
            m.box((0.64, 0.055, 0.075), (m.stray(0.02), y, -y * 0.14), m.tone(WOOD_PALE), "wood", (0, 0, m.stray(4)), bevel=0.012)
    m.solid((0.6, 0.08, 0.08), (0, 2.8, -0.4))                                          # (its top, on what it leans against)
