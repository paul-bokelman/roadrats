"""The buyer's, Nothing To See Here (group "stops"): a patched hangar whose arch hangs, a control tower on crooked legs with a
beacon, a sign on one bolt, a windsock, and the plane that leaves at nightfall. The last place of a run."""
import math

from look import piece
from palette import *  # noqa: F403
from stops_parts import DARK_GLASS, RUST, WHITE, ball, bend, board, both_sides, crooked, made_of, patch, planks, post, ring, tall_sign, tin, tyre, wall, words

FLOOR = 0.05
TIN = (0.60, 0.66, 0.62)
TIN_BLUE = (0.50, 0.60, 0.66)
TIN_PALE = (0.80, 0.78, 0.70)
VIOLET = (0.40, 0.38, 0.46)
BEACON = (1.0, 0.42, 0.18)
GREEN = (0.32, 0.58, 0.34)


@piece("stops")
@crooked(lean=(2.2, 1.2), sag=0.5, wave=0.07)
def hangar(m):
    """Half a tin barrel out of whatever sheets there were, open at the front (+z), its arch hanging in the middle. One door
    is still on its rail; a lamp burns over the way in."""
    r, d = 5.6, 8.8

    def shell(radius, tones, inward, waves):
        """The tin's waves run round the arch, over and down the other side; every band of sheets is another colour."""
        parts, around = len(tones), 22
        steps = waves * 4 // parts
        for p in range(parts):
            verts, faces = [], []
            for j in range(steps + 1):
                q = radius + (0, 0.06, 0, -0.06)[j % 4]
                z = -d / 2 + d * (p + j / steps) / parts
                verts += [(math.cos(math.pi * i / around) * q, math.sin(math.pi * i / around) * q, z) for i in range(around + 1)]
            for j in range(steps):
                for i in range(around):
                    k = j * (around + 1) + i
                    f = (k, k + 1, k + around + 2, k + around + 1)
                    faces.append(tuple(reversed(f)) if inward else f)
            m._part(verts, faces, (0, 0, 0), tones[p], "steel", (0, 0, 0), 0.0, sharp=math.radians(70))
    shell(r, [VIOLET, RUST, TIN_BLUE, VIOLET, TIN_PALE, (0.46, 0.40, 0.50)], False, 12)
    shell(r - 0.14, [(0.68, 0.70, 0.70), (0.60, 0.64, 0.66), (0.70, 0.71, 0.70), (0.66, 0.50, 0.42), (0.64, 0.67, 0.68)], True, 20)
    # sheets nailed over the holes, round the arch
    for a, z, w, h, tone in ((38, 3.2, 1.9, 1.5, TIN_PALE), (71, 1.0, 1.5, 2.1, ORANGE), (118, 2.6, 2.2, 1.3, TIN), (147, -0.8, 1.6, 1.8, RUST),
                             (97, -2.6, 1.8, 1.2, CREAM), (24, -1.5, 1.4, 1.9, TIN_BLUE), (160, 3.5, 1.2, 1.4, YELLOW)):
        with m.moved((0, 0, 0), (0, 0, a)):
            patch(m, w, h, (r + 0.1, 0, z), tone, (0, 90, m.rnd.uniform(-9, 9)), "steel", 0.04)
    m.rounds = 2
    arch = [(math.cos(math.pi * k / 24), math.sin(math.pi * k / 24)) for k in range(25)]
    ringed = [(x * (r + 0.22), y * (r + 0.22)) for x, y in arch] + [(x * (r - 0.26), y * (r - 0.26)) for x, y in reversed(arch)]
    n = len(ringed)
    verts = [(x, y, 0.17) for x, y in ringed] + [(x, y, -0.17) for x, y in ringed]
    half = n // 2
    faces = [(i, i + 1, n - 2 - i, n - 1 - i) for i in range(half - 1)]
    faces += [tuple(k + n for k in reversed(f)) for f in faces[:half - 1]]
    faces += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    m._part(verts, faces, (0, 0, d / 2), PLUM, "paint", (0, 0, 0), 0.05)
    m.rounds = 1
    back = [(x * (r - 0.03), y * (r - 0.03)) for x, y in arch]
    m.extrude(back, 0.10, (0, 0, -d / 2 + 0.05), (0.52, 0.50, 0.56), "steel")
    m.box((r * 2 - 0.16, FLOOR, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0)
    # the door that is left, hanging askew from its rail, and the rail
    m.box((r * 2 + 1.6, 0.14, 0.14), (0.4, 4.9, d / 2 + 0.2), CAGE, "paint", (0, 0, -1.5), bevel=0.03)
    with m.moved((-r + 1.2, 0.25, d / 2 + 0.22), (0, 0, 4)):
        for k, tone in enumerate((RUST, TIN, TIN_PALE)):
            tin(m, 1.05, 4.6 - 0.25 * (k % 2), (-1.0 + k * 1.0, 0, 0.02 * k), tone, (0, 0, m.rnd.uniform(-1.5, 1.5)))
        for y in (0.7, 3.6):
            m.box((3.2, 0.14, 0.08), (0, y, -0.08), WOOD_DARK, "paint", bevel=0.02)
    for x, lean in ((-r - 0.25, 3), (r + 1.05, -4)):      # (what holds the rail up at its ends)
        post(m, (x, 0, d / 2 + 0.18), 5.0, 0.13, WOOD_DARK, "paint", (lean, 0), square=True, solid=False)
    # the lamp over the way in
    m.tube([(1.6, r + 0.15, d / 2 + 0.1), (1.6, r + 0.9, d / 2 + 0.5), (1.62, r + 0.75, d / 2 + 1.1)], 0.05, CAGE, "paint", sides=6)
    m.lathe([(0.08, 0.0), (0.42, -0.26), (0.44, -0.3), (0.36, -0.27)], (1.62, r + 0.75, d / 2 + 1.1), YELLOW, "paint", (20, 0, 0), sides=12)
    ball(m, 0.17, (1.62, r + 0.5, d / 2 + 1.19), WARM, "glow", 10, 6)
    m.solid((r * 2, FLOOR, d))
    m.solid((r * 2 - 1.2, 3.0, 0.12), (0, 0, -d / 2 + 0.06))
    m.solid((3.2, 4.6, 0.14), (-r + 1.2, 0.25, d / 2 + 0.2))
    long = math.tan(math.pi / 16) * (r - 0.12) * 2
    for k in range(8):
        a = math.pi * (k + 0.5) / 8
        m.solid((0.16, long, d), (math.cos(a) * (r - 0.12), math.sin(a) * (r - 0.12) - long / 2, 0), (0, 0, math.degrees(a)))


@piece("stops")
@crooked(lean=(-4.5, 2.5), twist=6, swell=0.12)
def control_tower(m):
    """A shack on four long legs: a deck with a rail, one lit window to the front (+z) and one to +x, a tin roof, a beacon."""
    legs, deck, y = 1.25, 3.7, 5.2
    m.rounds = 2
    for sx in (-1, 1):
        for sz in (-1, 1):
            post(m, (sx * legs, 0, sz * legs), y + 0.05, 0.17, WOOD_DARK, "wood", (-sx * 1.5, -sz * 1.5), square=True)
            m.box((0.5, 0.22, 0.5), (sx * legs, 0, sz * legs), CONCRETE, "wood", bevel=0.05)
    m.rounds = 1
    long = math.hypot(2 * legs, 2.3)
    turn = math.degrees(math.atan2(2.3, 2 * legs))
    for k, (z, rot) in enumerate(((legs + 0.05, 0), (-legs - 0.05, 0), (legs + 0.05, 90), (-legs - 0.05, 90))):
        with m.moved((0, 0, 0), (0, rot, 0)):
            for s in ((1, -1) if k % 2 == 0 else (1,)):
                m.box((long + 0.3, 0.13, 0.07), (0, 1.3 + 2.3 / 2 + (0.9 if k > 1 else 0), z), WOOD, "wood", (0, 0, s * turn), bevel=0.02)
            m.box((2 * legs + 0.5, 0.14, 0.08), (0, 4.4 if k < 2 else 0.9, z), WOOD, "wood", (0, 0, m.rnd.uniform(-2, 2)), bevel=0.02)
    planks(m, deck, deck, (0, y, deck / 2), WOOD_PALE, 11, (-90, 0, 0), thick=0.09, ragged=0.22, upright=True)
    for sx in (-1, 1):       # (the rail: a few uprights, one top board a side, one of them hanging)
        for sz in (-1, 1):
            m.box((0.09, 1.0, 0.09), (sx * (deck / 2 - 0.1), y + 0.05, sz * (deck / 2 - 0.1)), WOOD, "wood", (m.rnd.uniform(-5, 5), 0, m.rnd.uniform(-5, 5)), bevel=0.015)
    for z, rot, hang in ((deck / 2 - 0.1, 0, -9), (-deck / 2 + 0.1, 0, 2), (deck / 2 - 0.1, 90, 2), (-deck / 2 + 0.1, 90, -3)):
        with m.moved((0, 0, 0), (0, rot, 0)):
            m.box((deck + 0.1, 0.12, 0.05), (0, y + 0.95 - abs(hang) * 0.03, z), WOOD_PALE, "wood", (0, 0, hang), bevel=0.012)
    with m.moved((0, y + 1.0, deck / 2 - 0.05), (0, 0, -9)):      # (the board on the rail)
        planks(m, 2.5, 0.62, (0.2, -0.75, 0.06), CREAM, 2, thick=0.05, ragged=0.1)
        words(m, "NO PLANES", 0.36, (0.2, -0.44, 0.09), RED, thick=0.02, wide=2.2, crooked=4)
    # the cabin
    w, h, d = 2.5, 2.3, 2.3
    with m.moved((-0.2, y + 0.09, -0.4)):
        front, side = [(-0.8, 0.8, 0.85, 1.85)], [(-0.7, 0.75, 0.85, 1.85)]
        tones = [tuple(c * k for c in WOOD) for k in (1.0, 0.9, 1.08, 0.95)]
        wall(m, -w / 2, w / 2, 0, h, 0.1, tones[0], front, (0, 0, d / 2), mat="wood", bevel=0.02)
        wall(m, -w / 2, w / 2, 0, h - 0.35, 0.1, tones[1], [(-0.45, 0.35, 0, 1.8)], (0, 0, -d / 2), (0, 180, 0), mat="wood", bevel=0.02)
        wall(m, -d / 2, d / 2, 0, h - 0.1, 0.1, tones[2], side, (w / 2, 0, 0), (0, 90, 0), mat="wood", bevel=0.02)
        wall(m, -d / 2, d / 2, 0, h - 0.1, 0.1, tones[3], (), (-w / 2, 0, 0), (0, -90, 0), mat="wood", bevel=0.02)
        for k in range(9):       # (the boards' seams)
            m.box((0.025, h - 0.1, 0.02), (-w / 2 + 0.27 * (k + 0.6), 0, d / 2 + 0.05), WOOD_DARK, "wood", (0, 0, m.rnd.uniform(-1, 1)), bevel=0)
        m.sheet(1.7, 1.1, (0, 0.8, d / 2 - 0.03), WARM, "glow")
        m.sheet(1.55, 1.1, (w / 2 - 0.03, 0.8, 0.02), WARM, "glow", (0, 90, 0))
        for x in (-0.82, 0, 0.82):
            m.box((0.07, 1.1, 0.14), (x, 0.8, d / 2), CREAM, "paint", bevel=0.015)
        for yy in (0.8, 1.85):
            m.box((1.8, 0.07, 0.16), (0, yy, d / 2), CREAM, "paint", bevel=0.015)
        m.box((0.14, 1.1, 0.07), (w / 2, 0.8, 0.02), CREAM, "paint", bevel=0.015)
        patch(m, 0.8, 0.6, (-w / 2 - 0.06, 1.3, 0.3), TIN, (0, -90, 8), "steel")
        patch(m, 0.7, 0.9, (0.75, 0.5, d / 2 + 0.07), RUST, (0, 0, -6), "steel")
        with m.moved((0, h - 0.12, d / 2 + 0.55), (-90 + 11, 0, 0)):      # (the roof: three sheets, falling to the back)
            for k, tone in enumerate((RUST, TIN_BLUE, ORANGE)):
                tin(m, w / 3 + 0.45, d + 1.0 - 0.2 * (k % 2), (-w / 3 - 0.2 + k * (w / 3 + 0.2), 0, 0.03 * k), tone, (0, 0, m.rnd.uniform(-2, 2)))
        # the beacon and an aerial
        m.cyl(0.07, 1.5, (0.5, h - 0.2, -0.2), CAGE, "paint", (0, 0, -5), sides=8, top=0.05)
        m.cyl(0.2, 0.1, (0.62, h + 1.26, -0.2), CAGE, "paint", sides=10)
        ball(m, 0.58, (0.63, h + 1.86, -0.2), BEACON, "glow", 14, 8, squash=1.15)
        m.tube([(-0.8, h - 0.3, -0.6), (-0.86, h + 1.6, -0.62), (-0.7, h + 2.7, -0.55)], 0.03, CAGE, "paint", sides=5)
        for yy in (1.9, 2.3):
            m.box((0.7, 0.03, 0.03), (-0.78, h + yy - 0.3, -0.58), CAGE, "paint", (0, 30, 8), bevel=0)
    # a ladder nobody trusts
    with m.moved((deck / 2 + 0.1, 0, -0.6), (0, 0, 9)):
        for z in (-0.28, 0.28):
            m.box((0.08, y + 0.9, 0.08), (0, 0, z), WOOD, "wood", bevel=0.015)
        for k in range(11):
            if k not in (3, 8):
                m.box((0.05, 0.05, 0.62), (0, 0.45 + k * 0.45, 0), WOOD_PALE, "wood", (m.rnd.uniform(-6, 6), 0, 0), bevel=0.01)
    m.solid((deck, 0.14, deck), (0, y - 0.05, 0))
    m.solid((w, h, d), (-0.2, y + 0.09, -0.4))
    m.solid((0.3, y, 0.7), (deck / 2 - 0.3, 0, -0.6))


@piece("stops")
@crooked(lean=(-2.0, 0), twist=5, swell=0.08)
@tall_sign
def sign_buyer(m):
    """Says what it says, both ways, and hangs from the one bolt that held."""
    m.rounds = 2
    post(m, (-2.0, 0, 0), 9.0, 0.2, PLUM, "paint", (1.2, 0))
    post(m, (1.9, 0, 0), 6.8, 0.2, PLUM, "paint", (-2.0, 0))
    for x in (-2.0, 1.9):
        m.cyl(0.42, 0.36, (x, 0, 0), CONCRETE, "plaster", sides=14, top=0.32, bevel=0.07)
    with m.moved((-1.85, 8.7, 0), (0, 0, -13)):
        board(m, 5.8, 2.7, 0.36, (2.6, -1.25, 0), CREAM, PLUM, rim=0.13, r=0.22)
        with m.moved((2.6, -1.25, 0)):
            def face():
                words(m, "NOTHING", 0.84, (0, 0.58, 0.205), PLUM, thick=0.06, wide=4.9)
                words(m, "TO SEE HERE", 0.62, (0, -0.48, 0.205), BEACON, thick=0.06, wide=4.9, mat="glow")      # (lit: read at night)
                for k in range(12):       # (bulbs along the top and the foot of the board, some dead)
                    for y in (1.2, -1.2):
                        if (k * 7 + (y > 0)) % 5:
                            ball(m, 0.085, (-2.6 + k * 0.47, y, 0.22), WARM, "glow", 6, 4)
            both_sides(m, face)
        m.cyl(0.13, 0.56, (0.05, -0.1, 0), CAGE, "paint", sides=8, lie="z", bevel=0.02)
        for x in (1.3, 4.1):      # (two lamps on bent arms, shining down on it)
            for z in (-1, 1):
                m.tube([(x, 0.1, z * 0.1), (x, 0.55, z * 0.35), (x, 0.42, z * 0.7)], 0.035, CAGE, "paint", sides=5)
                ball(m, 0.2, (x, 0.34, z * 0.72), WARM, "glow", 8, 5)
    m.solid((5.3, 3.6, 0.36), (0.45, 4.9, 0))


@piece("stops")
@crooked(lean=(5.0, -1.5))
def windsock(m):
    """Orange and white, half full of wind, on a pole that has had enough."""
    m.rounds = 2
    m.cyl(0.15, 8.6, (0, 0, 0), WHITE, sides=12, top=0.08)
    for y in (1.0, 3.0, 5.0):
        m.cyl(0.155 - y * 0.007, 0.95, (0, y, 0), RED, sides=12, top=0.148 - y * 0.007, bevel=0)
    m.cyl(0.46, 0.34, (0, 0, 0), CONCRETE, "plaster", sides=12, top=0.34, bevel=0.06)
    ball(m, 0.14, (0, 8.65, 0), RED, "paint")
    path = [(0.18, 8.25, 0), (0.85, 8.28, 0.03), (1.55, 8.18, 0.08), (2.2, 7.92, 0.13), (2.8, 7.5, 0.15), (3.25, 6.98, 0.13)]
    radii = [0.56, 0.52, 0.46, 0.39, 0.32, 0.25]
    for k in range(5):
        a, b = path[k], path[k + 1]
        way = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        long = math.dist(a[:2], b[:2])
        with m.moved(a, (0, 0, way - 90)):
            m.lathe([(radii[k], -0.02), (radii[k + 1], long + 0.02)], (0, 0, 0), ORANGE if k % 2 == 0 else WHITE, "cloth", sides=16)
    ring(m, 0.56, 0.03, (0.18, 8.25, 0), CAGE, "steel", (0, 0, 92), sides=16, around=6)
    m.solid_round(0.15, 8.5)


@piece("stops")
@crooked(drop=-0.3, twist=2.5, wave=0.04)
@made_of(wood="paint", steel="paint")
def plane(m):
    """The buyer's way out, and it leaves at nightfall: a fat little plane mended with whatever was about, nose to +z."""
    body = CREAM
    m.rounds = 2
    with m.moved((0, 1.42, 0), (-8, 0, 0)):
        cowl = [(1.45, 0.635, 0.665, -0.035), (1.6, 0.645, 0.665, -0.04), (2.1, 0.60, 0.60, -0.05), (2.30, 0.50, 0.50, -0.05), (2.38, 0.36, 0.36, -0.05)]
        _loft(m, cowl, RED, "paint", 20)
        rows = [(-3.6, 0.10, 0.16, 0.30), (-2.8, 0.22, 0.30, 0.20), (-1.6, 0.44, 0.52, 0.08), (-0.4, 0.62, 0.72, 0.02), (0.6, 0.66, 0.74, 0.0),
                (1.5, 0.62, 0.64, -0.04), (2.1, 0.56, 0.56, -0.05), (2.35, 0.42, 0.42, -0.05)]
        _loft(m, rows, body, "paint", 20)
        m.lathe([(0.26, 0), (0.24, 0.12), (0.14, 0.30), (0.02, 0.38)], (0, -0.05, 2.36), RED, "paint", (90, 0, 0), 18)
        for a, long in ((20, 1.02), (200, 0.8)):      # (one blade has been shorter since the fence)
            with m.moved((0, -0.05, 2.52), (0, 0, a)):
                m.box((0.17, long, 0.05), (0, 0.12, 0), WOOD_DARK, "wood", (0, 14, 0), bevel=0.02, taper=0.8)
        _loft(m, [(-0.75, 0.30, 0.10, 0.62), (-0.3, 0.44, 0.40, 0.70), (0.45, 0.46, 0.46, 0.68), (1.05, 0.40, 0.12, 0.62)], DARK_GLASS, "eye", 16)
        for z in (-0.12, 0.42):
            m.tube([(-0.47, 0.70, z), (-0.40, 1.02, z), (0, 1.17, z), (0.40, 1.02, z), (0.47, 0.70, z)], 0.035, body, "paint", sides=8)
        # wings below, tail; one wing's end is off another plane
        wing = [(-0.70, -0.62), (0.45, -0.62), (0.62, 0.0), (0.45, 4.2), (0.25, 4.45), (-0.35, 4.45), (-0.55, 4.2)]
        for s in (-1, 1):
            m.extrude([(s * z, -x) for x, z in wing], 0.17, (0, -0.42, 0.55), body, "paint", (0, 0, s * 4), bevel=0.06, along="y")
            m.extrude([(s * 4.47, -0.27), (s * 4.47, 0.38), (s * 3.6, 0.50), (s * 3.6, -0.52)], 0.19, (0, -0.43, 0.55), RED if s > 0 else TEAL, "paint", (0, 0, s * 4), bevel=0.05, along="y")
            m.extrude([(s * 0.05, 0.42), (s * 1.35, 0.30), (s * 1.42, -0.15), (s * 0.05, -0.32)], 0.10, (0, 0.28, -3.35), body, "paint", bevel=0.03, along="y")
        m.extrude([(0.75, 0.30), (0.10, 1.35), (-0.35, 1.42), (-0.42, 0.30)], 0.11, (0, 0, -3.3), RED, "paint", (0, -90, 0), bevel=0.04)
        # mends: on the wings from above, on the body's sides, a board on the tail
        with m.moved((0, -0.42, 0.55), (0, 0, 4)):
            patch(m, 1.0, 0.7, (2.2, 0.2, 0.05), TIN, (-90, 20, 0), thick=0.04)
            patch(m, 0.7, 0.5, (1.2, 0.2, -0.25), ORANGE, (-90, -15, 0), thick=0.04)
        with m.moved((0, -0.42, 0.55), (0, 0, -4)):
            patch(m, 1.2, 0.8, (-2.6, 0.2, 0.0), MINT, (-90, 10, 0), thick=0.04)
        patch(m, 0.9, 0.6, (0.66, 0.1, -0.5), YELLOW, (0, 90, 8), thick=0.04)
        patch(m, 0.7, 0.55, (-0.5, 0.2, -1.4), TIN, (0, -90, -10), thick=0.04)
        m.box((0.05, 0.5, 0.75), (0.08, 0.6, -3.45), WOOD, "wood", (12, 0, 0), bevel=0.01)
    for s in (-1, 1):
        m.box((0.10, 0.75, 0.16), (s * 0.95, 0.38, 0.95), body, "paint", (0, 0, s * 10), bevel=0.03)
        with m.moved((s * 1.02, 0.30, 0.95), (0, 0, 90)):
            tyre(m, (0, -0.09, 0), r=0.30, wide=0.18, hub=RED, sides=16)
        m.extrude([(-0.42, 0.26), (-0.30, 0.52), (0.0, 0.66), (0.30, 0.52), (0.44, 0.26)], 0.30, (s * 1.02, 0, 0.95), RED if s > 0 else YELLOW, "paint", (0, 90, 0), bevel=0.08)
    m.tube([(0, 0.95, -3.1), (0, 0.55, -3.4), (0, 0.16, -3.6)], 0.045, CAGE, "steel", sides=8)
    with m.moved((0, 0.14, -3.6), (0, 0, 90)):
        tyre(m, (0, -0.05, 0), r=0.14, wide=0.10, sides=12)
    m.solid((1.1, 1.2, 5.6), (0, 0.80, -0.5), (-8, 0, 0))
    m.solid((8.8, 0.24, 1.1), (0, 1.0, 0.65))
    m.solid((2.7, 0.16, 0.7), (0, 1.12, -3.25))


def _loft(m, rows, color, mat, sides):
    """A round body through [(z, half width, half height, middle's height), ...]."""
    verts, faces = [], []
    for z, w, h, y in rows:
        for k in range(sides):
            a = k * math.tau / sides
            c, s = math.cos(a), math.sin(a)
            fat = 1 / max(abs(c), abs(s)) ** 0.18
            verts.append((c * w * fat, y + s * h * fat, z))
    for j in range(len(rows) - 1):
        a, b = j * sides, (j + 1) * sides
        faces += [(a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k) for k in range(sides)]
    faces += [tuple(reversed(range(sides))), tuple(range(len(verts) - sides, len(verts)))]
    m._part(verts, faces, (0, 0, 0), color, mat, (0, 0, 0), 0.0, sharp=math.radians(60))


@piece("stops", shadow=False)
def tarmac(m):
    """The buyer's piece of runway, mended in squares: 0 is the middle of the box where the trailer comes to stand with the
    statue; in front of it (+z) the marks for the photo. The truck goes on to -x."""
    m.box((21.0, 0.04, 7.2), (-3.5, 0, 0), (0.50, 0.46, 0.50), "plaster", bevel=0.01, wob=0.05)
    with m.moved((0, 0.041, 0)):
        for x, z, w, d, turn, k in ((-9.5, 1.8, 3.2, 2.2, 6, 0.9), (4.6, -2.3, 2.6, 1.9, -8, 1.1), (-2.6, -2.6, 1.8, 1.4, 14, 0.92), (-12.0, -2.0, 2.0, 2.4, -4, 1.07)):
            m.box((w, 0.006, d), (x, 0, z), tuple(c * k for c in (0.50, 0.46, 0.50)), "plaster", (0, turn, 0), bevel=0, wob=0.08)
    with m.moved((0, 0.05, 0)):
        for x in (-2.9, 2.9):
            m.box((0.14, 0.006, 3.6), (x, 0, 0), YELLOW, "paint", (0, x * 0.4, 0), bevel=0, wob=0.02)
        for z in (-1.8, 1.8):
            m.box((5.94, 0.006, 0.14), (0, 0, z), YELLOW, "paint", (0, z * 0.5, 0), bevel=0, wob=0.02)
        for k in range(3):
            m.box((1.1, 0.006, 0.14), (-5.6 - k * 2.4, 0, 0), YELLOW, "paint", (0, (k - 1) * 4, 0), bevel=0, wob=0.02)
        words(m, "GOODS HERE", 0.62, (0, 0, 3.0), YELLOW, (-90, 0, 0), thick=0.006, crooked=3)
        for x in (-1.85, -1.05, 1.05, 1.85):       # (where the four stand for the photo, to both sides of the statue)
            words(m, "X", 0.42, (0.82 + x, 0, 2.1), WHITE, (-90, 0, 0), thick=0.006, crooked=8)
    m.solid((21.0, 0.04, 7.2), (-3.5, 0, 0))


@piece("stops", shadow=False)
def runway_lamp(m):
    """A lamp on a bent stake at the edge of the buyer's tarmac: a jar under a tin hat."""
    m.cyl(0.035, 0.72, (0, 0, 0), CAGE, "paint", (m.rnd.uniform(-6, 6), 0, 9), sides=6, top=0.03, bevel=0)
    with m.moved((-0.11, 0.7, 0), (0, 0, 9)):
        m.cyl(0.14, 0.24, (0, 0, 0), (0.62, 0.95, 0.90), "glow", sides=8, bevel=0.03)
        m.lathe([(0.26, 0.2), (0.03, 0.36)], (0, 0, 0), RUST, "paint", sides=8)
    m.solid_round(0.06, 0.9)


@piece("stops")
def fuel_drums(m):
    """Five drums of what the plane drinks, none of them the same, one on its side."""
    m.rounds = 2
    for x, z, tone, lean in ((0, 0, RED, 3), (0.72, 0.1, TEAL, -4), (0.3, 0.66, YELLOW, 2), (-0.5, 0.55, TIN_BLUE, -6)):
        with m.moved((x, 0, z), (lean, m.rnd.uniform(0, 90), lean * 0.5)):
            m.cyl(0.3, 0.9, (0, 0, 0), tone, "paint", sides=14, bevel=0.03)
            for y in (0.28, 0.6):
                m.cyl(0.315, 0.05, (0, y, 0), tuple(c * 0.85 for c in tone), "paint", sides=14, bevel=0.012)
            m.cyl(0.05, 0.03, (0.14, 0.9, 0.05), CAGE, "paint", sides=6, bevel=0)
        m.solid_round(0.3, 0.9, (x, 0, z))
    with m.moved((1.45, 0.3, 0.75), (0, 35, 0)):
        m.cyl(0.3, 0.9, (0, 0, 0), ORANGE, "paint", sides=14, bevel=0.03, lie="x")
        for x in (-0.16, 0.16):
            m.cyl(0.315, 0.05, (x, 0, 0), RUST, "paint", sides=14, bevel=0.012, lie="x")
    m.solid((0.95, 0.6, 0.6), (1.45, 0, 0.75), (0, 35, 0))
    m.box((0.5, 0.012, 0.36), (1.05, 0.0, 1.25), (0.20, 0.17, 0.24), "paint", (0, 20, 0), bevel=0, wob=0.06)      # (what ran out of it)


# --- What stands about ---------------------------------------------------------------------------

@piece("stops", shadow=False)
def cash_case(m):
    """Open, full, and turned to whoever comes from +z."""
    m.rounds = 2
    m.box((0.66, 0.12, 0.46), (0, 0, 0), WOOD_DARK, "toy", bevel=0.03)
    m.box((0.60, 0.02, 0.40), (0, 0.105, 0), RED, "cloth", bevel=0)
    with m.moved((0, 0.11, -0.23), (-14, 0, 0)):
        m.box((0.66, 0.46, 0.09), (0, 0, -0.045), WOOD_DARK, "toy", bevel=0.03)
        m.box((0.58, 0.39, 0.01), (0, 0.035, 0.002), RED, "cloth", bevel=0)
    m.rounds = 1
    for i in range(4):
        for k in range(2):
            with m.moved((-0.21 + i * 0.14, 0.115, -0.09 + k * 0.19), (0, m.rnd.uniform(-5, 5), 0)):
                tall = 0.07 + 0.03 * ((i + k) % 2)
                m.box((0.115, tall, 0.17), (0, 0, 0), (0.55, 0.72, 0.50), "toy", bevel=0.008)
                m.box((0.12, tall + 0.004, 0.05), (0, 0, 0), CREAM, "toy", bevel=0)
    for x in (-0.2, 0.2):
        m.box((0.06, 0.05, 0.02), (x, 0.06, 0.235), YELLOW, "steel", bevel=0.006)
    m.solid((0.66, 0.2, 0.46))
    m.solid((0.66, 0.42, 0.1), (0, 0.11, -0.31))


@piece("stops")
@crooked(lean=(3, -4), twist=8)
def photo_camera(m):
    """An old box camera on three legs, looking to +z."""
    for a in (90, 210, 330):
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.tube([(x * 0.42, 0, z * 0.42), (x * 0.05, 1.22, z * 0.05)], 0.024, WOOD, "wood", sides=8)
    m.rounds = 2
    m.cyl(0.09, 0.06, (0, 1.20, 0), CAGE, "steel", sides=14)
    m.box((0.40, 0.36, 0.14), (0, 1.25, -0.12), WOOD_DARK, "wood", bevel=0.025)
    for k in range(4):
        s = 0.31 - k * 0.025
        m.box((s, s, 0.05), (0, 1.25 + (0.36 - s) / 2, -0.03 + k * 0.05), PLUM, "rubber", bevel=0.012)
    m.box((0.27, 0.27, 0.05), (0, 1.295, 0.17), WOOD_DARK, "wood", bevel=0.02)
    m.cyl(0.085, 0.10, (0, 1.43, 0.23), YELLOW, "steel", sides=18, lie="z", bevel=0.015)
    m.cyl(0.065, 0.11, (0, 1.43, 0.235), DARK_GLASS, "eye", sides=18, lie="z", bevel=0.01)
    m.solid((0.5, 1.6, 0.5))


@piece("stops")
@crooked(lean=(4, -3), twist=6)
def lone_chair(m):
    """A kitchen chair on a spread sheet of plastic. Nobody says why."""
    m.rounds = 2
    out = [(-1.2, -0.95), (-0.3, -1.05), (1.15, -0.9), (1.25, 0.1), (1.1, 1.0), (0.1, 0.92), (-1.15, 1.02), (-1.08, 0.1)]
    m.extrude(out, 0.012, (0, 0, 0), (0.46, 0.66, 0.82), "eye", along="y")
    for x in (-0.19, 0.19):
        m.box((0.05, 0.46, 0.05), (x, 0.01, 0.19), CREAM, "paint", bevel=0.012)
        m.box((0.05, 1.0, 0.05), (x, 0.01, -0.19), CREAM, "paint", bevel=0.012)
    m.box((0.46, 0.05, 0.46), (0, 0.45, 0), RED, "eye", bevel=0.02)
    for y in (0.66, 0.84):
        m.box((0.38, 0.11, 0.035), (0, y, -0.19), CREAM, "paint", bevel=0.012)
    m.solid((0.46, 0.5, 0.46))
    m.solid((0.44, 0.5, 0.07), (0, 0.5, -0.19))


@piece("stops", shadow=False)
def bulb(m):
    """A lamp under a tin shade; 0 is where its cord is fastened, it hangs 1.2 down."""
    m.tube([(0, 0, 0), (0, -1.0, 0)], 0.012, PLUM, "rubber", sides=5)
    m.lathe([(0.05, -0.92), (0.07, -1.0), (0.24, -1.13), (0.25, -1.15), (0.20, -1.13)], (0, 0, 0), GREEN, "paint", sides=18)
    ball(m, 0.075, (0, -1.15, 0), WARM, "glow", 12, 8)
    m.solid((0.4, 0.25, 0.4), (0, -1.2, 0))


@piece("stops")
def stash(m):
    """What the buyer bought before: big crates stacked anyhow, their labels fooling nobody. Faces +z; 3.4 wide, 2.6 high."""
    m.rounds = 2

    def crate(size, at, turn, tone, text=None, ink=PLUM):
        w, h, d = size
        with m.moved(at, turn):
            m.box((w, h, d), (0, 0, 0), tone, "wood", bevel=0.03, wob=0.03)
            for x in (-1, 1):
                m.box((0.12, h + 0.03, d + 0.05), (x * (w / 2 - 0.1), 0, 0), tuple(c * 0.82 for c in tone), "wood", bevel=0.015)
            for y in (0.02, h - 0.14):
                m.box((w + 0.05, 0.12, d + 0.05), (0, y, 0), tuple(c * 0.88 for c in tone), "wood", bevel=0.015)
            if text:
                words(m, text, min(0.26, h * 0.3), (0, h * 0.5, d / 2 + 0.005), ink, thick=0.012, wide=w - 0.45, crooked=4)
        m.solid(size, at, turn)
    crate((1.5, 1.1, 1.1), (-0.9, 0, 0), (0, 6, 0), WOOD, "NOT ART")
    crate((1.3, 1.0, 1.0), (0.7, 0, 0.1), (0, -9, 0), WOOD_PALE, "SOCKS", RED)
    crate((1.2, 0.8, 0.9), (-0.5, 1.1, -0.05), (0, -14, 3), WOOD_PALE, "FRAGILE", RED)
    crate((0.8, 0.7, 0.7), (0.8, 1.0, 0.0), (0, 20, -4), WOOD, "?")
    crate((0.7, 0.6, 0.6), (-0.3, 1.9, -0.05), (0, 31, -6), WOOD_DARK)
    # under a sheet at the end: nobody asks
    m.lathe([(0.75, 0), (0.7, 0.5), (0.42, 1.25), (0.3, 1.5), (0.34, 1.7), (0.2, 1.95), (0.02, 2.0)], (2.1, 0, -0.1), (0.46, 0.66, 0.82), "cloth", (0, 0, -3), sides=10)
    m.solid_round(0.7, 1.9, (2.1, 0, -0.1))


# --- Round the hangar: the office and what listens on its roof -------------------------------------

@piece("stops")
@crooked(lean=(3, -2), sag=0.14)
@made_of(wood="paint", plaster="paint")
def container_office(m):
    """A shipping box that fell off something and is the office now: 2.5 wide, 5.4 long (z), a doorway in its +x side near
    the front, a lit window in the front end (+z). Its roof holds a man, and the dish."""
    w, h, d = 2.5, 2.6, 5.4
    tones = (RUST, (0.76, 0.42, 0.24), TIN_BLUE, RUST, ORANGE, (0.60, 0.30, 0.22))
    each = d / 6
    m.box((w, 0.12, d), (0, 0, 0), CAGE, "paint", bevel=0.02, wob=0)
    for k in range(6):
        z = -d / 2 + each * (k + 0.5)
        tin(m, each + 0.04, h, (-w / 2, 0.1, z), tones[k], (0, -90, m.rnd.uniform(-1.2, 1.2)))
        if k < 4:
            tin(m, each + 0.04, h, (w / 2, 0.1, z), tones[(k + 2) % 6], (0, 90, m.rnd.uniform(-1.2, 1.2)))
    tin(m, each * 2 + 0.04, 0.45, (w / 2, h - 0.35, d / 2 - each), TIN_PALE, (0, 90, 0))       # (over the doorway)
    for k in range(3):
        tin(m, w / 3 + 0.03, h, (-w / 3 + k * w / 3, 0.1, -d / 2), tones[k + 3], (0, 180, 0))
    wall(m, -w / 2, w / 2, 0.1, h + 0.1, 0.08, RUST, [(-0.75, 0.75, 1.05, 1.95)], (0, 0, d / 2), mat="paint", bevel=0.02)
    m.sheet(1.5, 0.9, (0, 1.05, d / 2 - 0.02), WARM, "glow")
    for x in (-0.25, 0.25):
        m.box((0.06, 0.9, 0.1), (x, 1.05, d / 2), CAGE, "paint", bevel=0.01)
    words(m, "OFFICE", 0.3, (-0.1, 2.3, d / 2 + 0.045), CREAM, thick=0.02, wide=1.9, crooked=5)
    with m.moved((0.45, 0.62, d / 2 + 0.05), (0, 0, -7)):
        m.box((1.3, 0.34, 0.03), (0, 0, 0), CREAM, "wood", bevel=0.008, wob=0.02)
        words(m, "MOSTLY EXPORT", 0.15, (0, 0.17, 0.02), RED, thick=0.01, wide=1.15, crooked=4)
    m.rounds = 2
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((0.16, h + 0.14, 0.16), (sx * w / 2, 0.04, sz * d / 2), CAGE, "paint", bevel=0.03)
    m.box((w + 0.14, 0.12, d + 0.14), (0, h + 0.1, 0), (0.50, 0.28, 0.22), "paint", bevel=0.04)
    m.rounds = 1
    with m.moved((w / 2 + 0.03, 0.14, d / 2 - 2 * each), (0, 58, 2)):      # (the door, swung out)
        tin(m, each * 2 - 0.2, h - 0.5, (-each + 0.1, 0, 0), TIN_BLUE)
        m.box((each * 2 - 0.3, 0.1, 0.05), (-each + 0.1, 1.0, 0.05), CAGE, "paint", (0, 0, 20), bevel=0.01)
    patch(m, 0.9, 0.7, (-w / 2 - 0.06, 1.5, -1.2), YELLOW, (0, -90, 8), "steel")
    patch(m, 0.7, 1.0, (w / 2 + 0.06, 1.3, -1.6), TIN_PALE, (0, 90, -6), "steel")
    # inside: a desk made of a door, a stool that is a drum
    m.box((0.8, 0.06, 1.7), (-0.75, 0.82, -1.3), WOOD_PALE, "wood", (0, 3, 0), bevel=0.02)
    for z in (-2.0, -0.6):
        m.box((0.7, 0.72, 0.5), (-0.75, 0.12, z), WOOD, "wood", bevel=0.02)
    m.cyl(0.24, 0.5, (0.1, 0.12, -1.4), GREEN, "paint", sides=10, bevel=0.03)
    m.solid((w, 0.12, d))
    m.solid((0.1, h, d), (-w / 2, 0.1, 0))
    m.solid((0.1, h, each * 4), (w / 2, 0.1, -d / 2 + each * 2))
    m.solid((w, h, 0.1), (0, 0.1, -d / 2))
    m.solid((w, h, 0.1), (0, 0.1, d / 2))
    m.solid((w + 0.1, 0.14, d + 0.1), (0, h + 0.08, 0))
    m.solid((0.8, 0.76, 1.7), (-0.75, 0.12, -1.3))


@piece("stops")
@crooked(lean=(-3, 2), twist=8)
@made_of(steel="paint", wood="paint")
def junk_dish(m):
    """What listens for the plane: a dish as wide as a car is long, out of a bowl, three bonnets and hope, on a mast that
    is tied down with wire. Looks up and to the front (+z). A red lamp burns where its ear is."""
    m.rounds = 2
    post(m, (0, 0, 0), 5.0, 0.14, CAGE, "paint", (1.5, -1), solid=False)
    m.box((0.9, 0.08, 0.9), (0, 0, 0), CAGE, "paint", (0, 20, 0), bevel=0.02)
    for a in (20, 140, 260):
        x, z = math.cos(math.radians(a)) * 1.1, math.sin(math.radians(a)) * 1.1
        m.tube([(0.1, 4.4, -0.05), (x, 0.05, z)], 0.018, CAGE, "paint", sides=4)
    with m.moved((0.12, 5.0, 0.1), (52, 0, 9)):
        bowl = [(0.15, 0), (0.9, 0.12), (1.5, 0.4), (1.78, 0.72), (1.74, 0.77), (1.44, 0.48), (0.85, 0.2), (0.15, 0.08)]
        m.lathe(bowl, (0, 0, 0), TIN_PALE, "paint", sides=12)
        for a, tone, size in ((30, ORANGE, 0.8), (150, TIN_BLUE, 0.9), (265, RUST, 0.7), (330, YELLOW, 0.5)):
            with m.moved((0, 0, 0), (0, a, 0)):
                patch(m, size, size * 0.8, (1.2, 0.36, 0), tone, (-90, 0, 25), "paint", 0.03)
        for a in (0, 120, 240):
            x, z = math.cos(math.radians(a)) * 1.7, math.sin(math.radians(a)) * 1.7
            m.tube([(x, 0.72, z), (0, 1.75, 0)], 0.03, CAGE, "paint", sides=5)
        m.cyl(0.16, 0.26, (0, 1.6, 0), CAGE, "paint", sides=8, bevel=0.03)
        ball(m, 0.3, (0, 2.0, 0), BEACON, "glow", 10, 6)
    m.solid_round(0.1, 4.7)
    m.solid((1.9, 1.3, 1.5), (0.0, 5.0, 0.45))
