"""Shacks: what somebody built out here, and what is left in it."""
import math

from finds import *  # noqa: F403


def dome(m, r, h, at, color, mat="rock", sides=12, rings=5):
    """A mound: half a squashed ball standing on `at`."""
    profile = [(max(0.01, r * math.cos(math.pi / 2 * j / rings)), h * math.sin(math.pi / 2 * j / rings)) for j in range(rings + 1)]
    m.lathe([(r * 1.04, -0.05)] + profile, at, color, mat, (0, m.rnd.uniform(0, 40), 0), sides)


def pole(m, a, b, r, color, mat="wood"):
    """A round pole from a to b, a little bent."""
    mid = tuple((p + q) / 2 + m.rnd.uniform(-0.06, 0.06) for p, q in zip(a, b))
    m.tube([a, mid, b], r, m.tone(color), mat, sides=6)


RUT = (0.66, 0.45, 0.33)       # sand that wheels and feet have packed
WET = (0.47, 0.36, 0.29)


def ruts(m, way, apart=1.7, wide=0.42):
    """Wheel ruts worn into the sand along the points [(x, z), ...]: two dark strips a thumb high."""
    for a, b in zip(way, way[1:]):
        long = math.hypot(b[0] - a[0], b[1] - a[1])
        turn = math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))
        with m.moved(((a[0] + b[0]) / 2, 0.0, (a[1] + b[1]) / 2), (0, turn, 0)):
            for side in (-apart / 2, apart / 2):
                m.box((wide * m.rnd.uniform(0.8, 1.2), 0.02, long + 0.3), (side + m.stray(0.06), 0, 0), m.tone(RUT, 0.05), "sand", bevel=0.0, wob=0.03)


def stones(m, places, color=ROCK, mat="rock"):
    """Stones half in the sand: [(x, z, r), ...]."""
    for x, z, r in places:
        ball(m, r, (x, -r * 0.3, z), m.tone(color, 0.12), mat, sides=7, rings=4, squash=m.rnd.uniform(0.75, 1.05), rot=(0, m.rnd.uniform(0, 90), 0))


def tufts(m, places, color=SAGE, mat="toy"):
    """Clumps of dry grass: [(x, z, tall), ...]."""
    for x, z, tall in places:
        for k in range(4):
            a = k * 1.7 + m.rnd.uniform(0, 1)
            m.lathe([(0.07, 0), (0.012, tall * m.rnd.uniform(0.7, 1.1))], (x + math.cos(a) * 0.1, 0, z + math.sin(a) * 0.1), m.tone(color, 0.12), mat,
                    (m.rnd.uniform(-22, 22), 0, m.rnd.uniform(-22, 22)), sides=5)


# --- The miner's shack -----------------------------------------------------------------------------

MX, MZ = -2.0, -1.2          # the middle of the shack
MW, MD = 4.4, 3.2
BIG = 1.22                   # the shack is built this much bigger than its numbers


@find("shack", "Struck Nothing")
def miners_shack(m, site):
    """A board shack that leans, its porch down at one end; a hole in a mound with a hoist over it."""
    w, d = MW, MD
    with m.moved((MX, 0, MZ)), scaled(m, BIG), m.moved((0, 0, 0), (0, 0, 2.5)):
        m.planks((w - 0.1, d - 0.1, 0.06), (0, 0.06, d / 2 - 0.05), WOOD_DARK, rot=(-90, 0, 0), count=10, uneven=0.0, wonk=0.14)
        m.planks((0.7, 2.5, 0.06), (-1.85, 0, d / 2), WOOD_PALE, count=3, uneven=0.048)
        m.planks((2.3, 2.5, 0.06), (1.05, 0, d / 2), WOOD_PALE, count=8, uneven=0.048, skip=0.12)
        m.planks((1.6, 0.5, 0.06), (-0.8, 2.05, d / 2), WOOD, run="x", count=2, uneven=0.05)
        m.planks((w, 2.1, 0.06), (0, 0, -d / 2), WOOD, rot=(0, 180, 0), count=14, uneven=0.057)
        m.planks((d, 2.3, 0.06), (-w / 2, 0, 0), WOOD, rot=(0, -90, 0), count=10, uneven=0.052)
        m.planks((d, 2.3, 0.06), (w / 2, 0, 0), WOOD, rot=(0, 90, 0), count=10, uneven=0.052, skip=0.12)
        for x in (-w / 2, w / 2):
            post(m, 0.20, 2.62, (x, 0, d / 2), WOOD_DARK, lean=(0, 1))
            post(m, 0.20, 2.2, (x, 0, -d / 2), WOOD_DARK, lean=(0, -1))
            m.box((0.13, 0.15, d + 0.5), (x, 2.33, 0), m.tone(WOOD_DARK), "wood", (-8, 0, 0), bevel=0.02)
        post(m, 0.14, 2.1, (-1.55, 0, d / 2 + 0.02), WOOD_DARK, taper=1.0)
        post(m, 0.14, 2.1, (-0.05, 0, d / 2 + 0.02), WOOD_DARK, taper=1.0)
        patch(m, 0.8, 0.6, (1.2, 1.7, d / 2 + 0.04), RED)
        patch(m, 0.5, 0.7, (0.5, 1.1, d / 2 + 0.04), YELLOW)
        patch(m, 0.7, 0.5, (w / 2 + 0.04, 1.5, -0.4), TEAL, rot=(0, 90, 0))
        # (the roof: tin that sags in the middle, one sheet from somewhere else)
        for x, y, slope, turn, color in ((-1.62, 2.74, -97, 2, TEAL), (0.0, 2.64, -101, -2, RUST), (1.62, 2.72, -98, 3, TEAL)):
            tin_sheet(m, 1.78, 4.1, (x, y, d / 2 + 0.5), color, rot=(slope, 0, turn))
        tin_sheet(m, 1.2, 1.5, (0.9, 2.62, -0.1), YELLOW, rot=(-98, 14, 0))
        m.tube([(-1.3, 2.2, -0.7), (-1.42, 3.5, -0.62), (-1.2, 4.3, -0.66), (-1.38, 5.15, -0.6)], 0.14, CAGE, "paint", sides=8)
        m.lathe([(0.34, 0), (0.13, 0.26), (0.02, 0.3)], (-1.38, 5.1, -0.6), RUST_DARK, "paint", (5, 0, -10), sides=8)
        # (the porch: its beam is down at the right end, and the tin with it)
        post(m, 0.18, 2.4, (-2.0, 0, d / 2 + 1.9), WOOD, lean=(-2, 3))
        m.box((4.9, 0.15, 0.15), (0.1, 1.17, d / 2 + 1.9), m.tone(WOOD_DARK), "wood", (0, 0, -27.6), bevel=0.02)
        m.box((2.4, 0.16, 0.16), (1.5, 0.02, d / 2 + 2.3), m.tone(WOOD), "wood", (0, 24, 3), bevel=0.02)
        for x, slope, long, color in ((-1.45, 103, 2.0, TEAL), (0.0, 122, 2.3, TEAL), (1.45, 136, 2.75, RUST)):
            tin_sheet(m, 1.5, long, (x, 2.5, d / 2 + 0.06), color, rot=(slope, 0, m.rnd.uniform(-3, 3)))
        # (inside: a cot, a shelf, a crate for a table)
        m.box((1.9, 0.36, 0.8), (-1.1, 0.09, -1.05), WOOD_DARK, "wood", bevel=0.03)
        m.box((1.84, 0.14, 0.74), (-1.1, 0.44, -1.05), CANVAS, "cloth", bevel=0.05)
        m.box((0.9, 0.06, 0.78), (-0.62, 0.55, -1.05), RED, "cloth", (0, 0, 2), bevel=0.02)
        m.box((0.44, 0.12, 0.5), (-1.78, 0.57, -1.05), WHITE, "cloth", (0, 8, 0), bevel=0.05)
        m.box((1.4, 0.06, 0.34), (1.2, 1.2, -1.40), WOOD_PALE, "wood", (0, 0, -3), bevel=0.015)
        for x in (0.7, 1.7):
            m.box((0.06, 0.3, 0.3), (x, 0.9, -1.42), WOOD_DARK, "wood", bevel=0.015, taper=0.4)
        m.cyl(0.06, 0.14, (0.75, 1.27, -1.40), RED, "paint", sides=8)
        m.cyl(0.07, 0.11, (0.95, 1.26, -1.44), MINT, "paint", sides=8)
        crate(m, (0.7, 0.6, 0.6), (1.5, 0.09, 0.5), rot=(0, 14, 0))
    # (the mine: a mound, a timbered hole, a hoist of three poles)
    gx, gz = 3.2, -3.2
    dome(m, 2.6, 2.5, (gx, 0, gz), ROCK)
    dome(m, 1.5, 1.2, (gx - 2.1, 0, gz - 0.6), ROCK_RED)
    dome(m, 1.0, 0.7, (gx + 1.55, 0, gz + 1.7), ROCK_PALE)
    with m.moved((gx, 0, gz + 2.3)):
        m.worn = False
        m.box((1.3, 1.8, 1.3), (0, 0, -0.7), PLUM, "paint", bevel=0.0, wob=0.0)
        m.worn = True
        post(m, 0.22, 1.95, (-0.78, 0, 0.05), WOOD_DARK, lean=(3, 0), taper=0.9)
        post(m, 0.22, 1.85, (0.78, 0, 0.05), WOOD, lean=(-4, 0), taper=0.9)
        m.box((2.1, 0.24, 0.26), (0, 1.84, 0.05), m.tone(WOOD_DARK), "wood", (0, 0, 4), bevel=0.03, wob=0.02)
        m.planks((1.4, 1.9, 0.06), (-0.72, 0, -0.65), WOOD, rot=(0, -90, 0), count=5, uneven=0.063)
        m.planks((1.4, 1.9, 0.06), (0.72, 0, -0.65), WOOD, rot=(0, 90, 0), count=5, uneven=0.063)
        m.planks((1.7, 1.5, 0.06), (0, 1.9, 0.1), WOOD_PALE, rot=(-86, 0, 0), count=6, uneven=0.08)
    top = (gx + 0.25, 7.0, gz + 1.5)
    for foot in ((gx - 2.1, 0, gz + 2.9), (gx + 2.4, 0, gz + 2.6), (gx + 0.3, 1.9, gz - 1.7)):
        pole(m, foot, tuple(t + (t - f) * 0.09 for t, f in zip(top, foot)), 0.15, WOOD_DARK)
    m.cyl(0.62, 0.14, (top[0], top[1] - 0.95, top[2] + 0.15), RUST, "paint", (0, 0, 6), sides=12, lie="x")
    m.tube([(top[0], top[1] - 0.1, top[2]), (top[0], top[1] - 0.95, top[2] + 0.15)], 0.05, CAGE, "paint", sides=4)
    rope(m, [(top[0] + 0.03, top[1] - 1.5, top[2] + 0.72), (top[0] + 0.05, 3.2, gz + 2.9), (top[0], 2.1, gz + 2.95)], 0.03)
    # (his claim: a flag of long johns on the tallest pole)
    m.tube([(top[0], top[1] + 0.3, top[2]), (top[0] + 0.1, top[1] + 1.2, top[2] + 0.05), (top[0] + 0.32, top[1] + 2.0, top[2] + 0.1)], 0.045, WOOD_PALE, "wood", sides=5)
    with m.moved((top[0] + 0.3, top[1] + 1.25, top[2] + 0.1), (0, 12, -11)):
        m.box((1.25, 0.62, 0.03), (0.66, 0, 0), RED, "cloth", bevel=0.0, wob=0.05, sag=0.12)
        m.box((0.3, 0.5, 0.03), (0.3, -0.48, 0), RED, "cloth", (0, 0, 6), bevel=0.0, wob=0.03)
        m.box((0.3, 0.55, 0.03), (0.95, -0.52, 0), RED, "cloth", (0, 0, -9), bevel=0.0, wob=0.03)
        patch(m, 0.3, 0.26, (0.7, 0.42, 0.03), WHITE, mat="cloth")
    m.lathe([(0.2, 0), (0.26, 0.05), (0.3, 0.42), (0.27, 0.45)], (top[0], 1.6, gz + 2.95), YELLOW, "paint", (5, 0, 8), sides=8)

    with m.moved((MX, 0, MZ)), scaled(m, BIG):
        solid_here(m, (w, 2.1, 0.1), (0, 0, -d / 2))
        solid_here(m, (0.1, 2.3, d), (-w / 2, 0, 0))
        solid_here(m, (0.1, 2.3, d), (w / 2, 0, 0))
        solid_here(m, (0.7, 2.5, 0.1), (-1.85, 0, d / 2))
        solid_here(m, (2.3, 2.5, 0.1), (1.05, 0, d / 2))
        solid_here(m, (4.8, 0.1, 4.1), (-0.1, 2.38, 0.05), (-8, 0, 0))
        solid_here(m, (1.9, 0.58, 0.8), (-1.1, 0, -1.05))
        solid_here(m, (1.4, 0.06, 0.34), (1.2, 1.2, -1.40))
        solid_here(m, (0.7, 0.69, 0.6), (1.5, 0, 0.5))
        site.spot("small", (1.25, 1.27, -1.40))
        site.spot("small", (-0.9, 0.60, -1.05), 90)
        site.spot("small", (1.5, 0.70, 0.5), 20)
        site.spot("two_hands", (0.1, 0.10, -0.2), 40)
        site.spot("heavy", (1.3, 0, d / 2 + 1.0), 70)
        site.spot("small", (-0.4, 2.45, -0.3), 0, high=True)
    m.solid_round(2.1, 1.6, (gx, 0, gz))
    m.solid((1.5, 2.0, 1.4), (gx, 0, gz + 1.65))
    site.spot("two_hands", (3.0, 1.08, 2.6), 12)
    site.spot("small", (gx, 0, gz + 2.75))
    m.tube([(-4.46, 2.86, 3.12), (-4.0, 2.96, 3.2), (-3.86, 2.9, 3.22)], 0.035, CAGE, "paint", sides=5)      # (a hook on the porch post)
    m.tube([(-3.86, 2.9, 3.22), (-3.86, 2.78, 3.22)], 0.014, CAGE, "paint", sides=4)
    site.lamp((-3.86, 2.06, 3.22))
    site.also("miners_cart")


@bits(shadow=True)
def miners_cart(m):
    """An ore cart off its crooked rails, and what stands on the porch."""
    for side in (-0.36, 0.36):
        m.tube([(3.3 + side, 0.06, -0.8), (3.35 + side, 0.06, 1.0), (3.1 + side, 0.06, 3.0), (2.5 + side, 0.06, 5.2)], 0.045, CAGE, "paint", sides=4)
    for k in range(9):
        z = -0.6 + k * 0.7
        x = 3.3 if z < 1.0 else 3.3 - (z - 1.0) ** 2 * 0.045
        m.box((1.25 + m.rnd.uniform(-0.1, 0.15), 0.07, 0.2), (x + m.rnd.uniform(-0.06, 0.06), 0, z), m.tone(WOOD_DARK), "wood", (0, m.rnd.uniform(-9, 9) - (z - 1.0) * 3, 0), bevel=0.015)
    with m.moved((3.0, 0.02, 2.6), (0, 12, 9)):
        m.box((0.8, 0.14, 1.3), (0, 0.24, 0), CAGE, "paint", bevel=0.03)
        for sx in (-0.42, 0.42):
            for sz in (-0.42, 0.42):
                m.cyl(0.2, 0.09, (sx, 0.2, sz), RUST_DARK, "paint", sides=10, lie="x", bevel=0.02)
        m.box((0.82, 0.62, 1.2), (0, 0.38, 0), ORANGE, "paint", bevel=0.05, taper=1.3, wob=0.03)
        m.box((1.12, 0.07, 1.62), (0, 0.96, 0), RUST, "paint", bevel=0.02, wob=0.03)
        for sx, sz, r in ((-0.2, -0.4, 0.3), (0.22, -0.1, 0.34), (-0.15, 0.3, 0.36), (0.25, 0.5, 0.26), (0.0, 0.05, 0.3)):
            ball(m, r, (sx, 0.72 + m.rnd.uniform(0, 0.08), sz), m.tone(ROCK_RED if sx < 0 else ROCK, 0.12), "rock", sides=7, rings=4, squash=0.7)
    ball(m, 0.3, (3.9, -0.05, 3.3), ROCK_RED, "rock", sides=7, rings=4, squash=0.7)
    ball(m, 0.2, (3.6, -0.03, 3.9), ROCK, "rock", sides=7, rings=4, squash=0.7)
    drum(m, (-4.3, 0, 1.3), YELLOW)
    # (a pick against the wall, a shovel in the ground)
    m.cyl(0.03, 1.1, (-0.6, 0, 1.02), WOOD_PALE, "wood", (-14, 0, 6), sides=6)
    with m.moved((-0.6, 0, 1.02), (-14, 0, 6)):
        m.box((0.7, 0.07, 0.07), (0, 1.03, 0), CAGE, "paint", bevel=0.02, wob=0.02)
    m.cyl(0.028, 1.2, (1.6, 0.15, 4.4), WOOD_PALE, "wood", (8, 30, -12), sides=6)
    m.box((0.26, 0.34, 0.03), (1.6, 0, 4.4), CAGE, "paint", (8, 30, -12), bevel=0.01)
    m.solid((1.0, 1.0, 1.5), (3.0, 0, 2.6), (0, 12, 0))
    m.solid_round(0.3, 0.88, (-4.3, 0, 1.3))
    # (how he came and what he dug out: ruts to the porch, spoil in heaps, stones)
    ruts(m, [(-1.2, 6.3), (-1.0, 4.9), (-1.5, 3.9)])
    dome(m, 1.1, 0.55, (5.4, 0, 4.2), ROCK_PALE, sides=9, rings=3)
    dome(m, 0.8, 0.4, (0.9, 0, 5.6), ROCK_RED, sides=8, rings=3)
    dome(m, 0.7, 0.34, (-5.4, 0, 4.9), ROCK_PALE, sides=8, rings=3)
    stones(m, [(4.6, 5.3, 0.3), (5.9, 3.1, 0.24), (1.7, 5.9, 0.22), (0.2, 5.3, 0.18), (-5.9, 4.1, 0.26), (-4.6, 5.6, 0.2), (-5.6, -0.4, 0.34), (-3.4, -4.6, 0.3), (0.6, -4.9, 0.36)])
    stones(m, [(4.9, 4.7, 0.2), (-5.0, 5.3, 0.16)], YELLOW)                                   # (fool's gold)


# --- The water tower -------------------------------------------------------------------------------

TZ = -1.0                    # the middle of the tower
WATER = (0.50, 0.80, 0.90)


@find("shack", "Still Dripping")
def leaky_tank(m, site):
    """A fat wooden tank on splayed stilts, its lid askew, patched and still squirting; a ladder to the walkway."""
    deck = 3.3
    for sx in (-1, 1):
        for sz in (-1, 1):
            post(m, 0.34, 3.3, (sx * 2.7, 0, TZ + sz * 2.7), WOOD_DARK, lean=(-sx * 14, -sz * 14), taper=0.75)
            m.solid((0.3, 3.1, 0.3), (sx * 2.3, 0, TZ + sz * 2.3), (-sz * 14, 0, sx * 14))
    for sx in (-1, 1):       # (braces, crossed, one of them hanging loose)
        pole(m, (sx * 2.6, 0.5, TZ - 2.6), (sx * 2.0, 2.9, TZ + 2.0), 0.07, WOOD)
        pole(m, (sx * 2.6, 0.5, TZ + 2.6), (sx * 2.0, 2.9, TZ - 2.0), 0.07, WOOD)
    pole(m, (-2.6, 0.5, TZ - 2.6), (2.0, 2.9, TZ - 2.0), 0.07, WOOD)
    pole(m, (2.6, 0.5, TZ - 2.6), (-2.0, 2.9, TZ - 2.0), 0.07, WOOD)
    pole(m, (2.0, 2.9, TZ + 2.0), (0.4, 0.9, TZ + 2.5), 0.07, WOOD)
    for z in (-1.9, 1.9):
        m.box((5.3, 0.22, 0.24), (0, deck - 0.3, TZ + z), m.tone(WOOD_DARK), "wood", (0, 0, m.rnd.uniform(-1.5, 1.5)), bevel=0.03)
    m.planks((5.0, 5.0, 0.06), (0, deck - 0.03, TZ + 2.5), WOOD_PALE, rot=(-90, 0, 0), count=12, uneven=0.036, wonk=0.25)
    # (the tank: staves, hoops, a lid that no longer fits)
    with m.moved((0, deck - 0.03, TZ), (2.5, 0, -3.5)):       # (the tank has settled to one side)
        n = 19
        for k in range(n):
            with m.moved((0, 0, 0), (0, k * 360 / n, 0)):
                m.box((0.68, 2.65 + m.rnd.uniform(-0.12, 0.1), 0.1), (0, 0, 1.88), m.tone(WOOD, 0.12), "wood", (-3, 0, m.rnd.uniform(-1.2, 1.2)), bevel=0.02, taper=0.93)
        m.lathe([(1.82, 0.02), (1.70, 2.5)], (0, 0, 0), WOOD_DARK, "wood", sides=18)
        for y, color in ((0.3, CAGE), (1.3, RUST_DARK), (2.25, CAGE)):
            r = 1.95 - y * 0.052
            m.lathe([(r, y), (r + 0.035, y), (r + 0.035, y + 0.13), (r, y + 0.13)], (0, m.rnd.uniform(-0.03, 0.03), 0), color, "paint", (m.rnd.uniform(-1.5, 1.5), 0, m.rnd.uniform(-1.5, 1.5)), sides=18)
        with m.moved((0.12, 2.55, 0.05), (5, 0, -8)):
            m.lathe([(2.25, 0), (2.2, 0.09), (0.34, 1.15), (0.02, 1.22)], (0, 0, 0), RED, "paint", sides=14)
            m.cyl(0.07, 0.5, (0, 1.12, 0), CAGE, "paint", sides=6, top=0.03)
        patch(m, 0.8, 0.6, (0.98, 1.75, 1.7), YELLOW, rot=(0, 30, 0))
        patch(m, 0.55, 0.65, (-1.1, 1.2, 1.63), TEAL, rot=(0, -34, 0))
        ball(m, 0.13, (-0.5, 0.62, 1.84), RED, "cloth", sides=6, rings=4)
    # (the leak: it clears the walkway and misses the bucket)
    m.tube([(0.4, deck + 0.9, TZ + 1.86), (0.43, deck + 0.9, TZ + 2.3), (0.47, deck + 0.5, TZ + 2.9), (0.52, 2.0, TZ + 3.3), (0.56, 0.03, TZ + 3.55)], 0.06, WATER, "toy", sides=6)
    m.lathe([(0.8, 0), (0.74, 0.025), (0.01, 0.035)], (0.6, 0, TZ + 3.6), WATER, "toy", sides=12)
    m.lathe([(0.15, 0), (0.2, 0.34), (0.18, 0.34), (0.14, 0.04)], (1.75, 0, TZ + 3.9), MINT, "toy", (0, 0, 0), sides=10)
    # (the walkway's rail, where it is still there)
    for x, z in ((-2.4, -2.4), (2.4, -2.4), (-2.4, 2.4), (2.4, 2.4), (-2.4, 0), (2.4, 0.2), (0, -2.4)):
        post(m, 0.12, 0.95, (x, deck, TZ + z), WOOD, lean=(m.rnd.uniform(-4, 4), m.rnd.uniform(-4, 4)), taper=0.9)
    m.box((4.9, 0.08, 0.1), (0, deck + 0.85, TZ - 2.4), m.tone(WOOD_PALE), "wood", (0, 0, 1.5), bevel=0.015)
    m.box((0.1, 0.08, 4.9), (-2.4, deck + 0.85, TZ), m.tone(WOOD_PALE), "wood", (-1.5, 0, 0), bevel=0.015)
    m.box((0.1, 0.08, 2.5), (2.4, deck + 0.85, TZ - 1.1), m.tone(WOOD_PALE), "wood", (2, 0, 0), bevel=0.015)
    m.box((0.1, 0.08, 2.3), (2.45, deck + 0.4, TZ + 1.2), m.tone(WOOD_PALE), "wood", (-38, 0, 0), bevel=0.015)
    # (the ladder, a rung short)
    lx, foot, head = -1.3, TZ + 3.55, TZ + 2.45
    for side in (-0.3, 0.3):
        pole(m, (lx + side, 0, foot), (lx + side, deck + 0.75, head - 0.2), 0.05, WOOD_PALE)
    for k in range(1, 10):
        if k != 6:
            t = k / 10.5
            m.box((0.66, 0.06, 0.07), (lx + m.rnd.uniform(-0.02, 0.02), t * (deck + 0.75), foot + (head - 0.2 - foot) * t), m.tone(WOOD), "wood", (0, 0, m.rnd.uniform(-5, 5)), bevel=0.015)
    site.rail((0.72, deck + 0.15, 0.1), (lx, 0, TZ + 2.72))
    # (below: a trough, a pump, a crate in the shade)
    with m.moved((-2.9, 0, TZ + 4.3), (0, 8, 0)):
        for z, lean in ((-0.36, -7), (0.36, 7)):
            m.planks((2.4, 0.5, 0.06), (0, 0.1, z), WOOD, rot=(lean, 0, 0), run="x", count=3, uneven=0.042)
        for x in (-1.15, 1.15):
            m.box((0.07, 0.56, 0.84), (x, 0.06, 0), m.tone(WOOD_DARK), "wood", bevel=0.015, taper=1.15)
        m.box((2.3, 0.3, 0.6), (0, 0.08, 0), WATER, "toy", bevel=0.0, wob=0.0)
        m.cyl(0.11, 1.15, (-1.7, 0, 0), RED, "paint", sides=10, top=0.09)
        m.lathe([(0.15, 1.15), (0.16, 1.3), (0.05, 1.38)], (-1.7, 0, 0), RED, "paint", sides=10)
        m.tube([(-1.62, 0.95, 0), (-1.3, 1.0, 0), (-1.2, 0.85, 0)], 0.05, RED, "paint", sides=6)
        m.tube([(-1.7, 1.25, 0), (-2.0, 1.5, 0.05), (-2.5, 1.2, 0.1)], 0.03, CAGE, "paint", sides=5)
    crate(m, (0.9, 0.6, 0.7), (0.9, 0, TZ - 0.6), rot=(0, 24, 0))
    crate(m, (0.6, 0.45, 0.5), (0.2, 0, TZ - 1.3), WOOD, rot=(0, -12, 0))

    m.solid((5.0, 0.16, 5.0), (0, deck - 0.14, TZ))
    m.solid_round(1.9, 2.55, (0, deck, TZ))
    m.solid((2.4, 0.58, 0.8), (-2.9, 0, TZ + 4.3), (0, 8, 0))
    m.solid_round(0.13, 1.3, (-4.58, 0, TZ + 4.54))
    m.solid((0.9, 0.69, 0.7), (0.9, 0, TZ - 0.6), (0, 24, 0))

    site.spot("small", (2.18, deck + 0.02, TZ + 0.9), 90, high=True)
    site.spot("two_hands", (-2.17, deck + 0.02, TZ - 0.6), 0, high=True)
    site.spot("small", (0.3, deck + 0.02, TZ - 2.18), 30, high=True)
    site.spot("small", (0.9, 0.70, TZ - 0.6), 24)
    site.spot("heavy", (-1.0, 0, TZ + 0.2), 50)
    site.spot("two_hands", (-2.6, 0, TZ + 5.3), 10)
    # (two crates by the ladder are the way up: a rail is only held, and a person pulls himself up 2.2 m at most)
    crate(m, (0.9, 0.85, 0.8), (1.25, 0, TZ + 3.1), WOOD, (0, 4, 0))               # (beside the leak, not under it)
    crate(m, (0.8, 0.8, 0.72), (1.27, 0.85, TZ + 3.1), WOOD_PALE, (0, -5, 0))
    m.solid((0.9, 1.65, 0.8), (1.25, 0, TZ + 3.1))
    site.lamp((1.3, deck - 0.92, TZ + 2.55))
    m.tube([(1.3, deck - 0.1, TZ + 2.55), (1.3, deck - 0.2, TZ + 2.55)], 0.014, CAGE, "paint", sides=4)
    site.also("leaky_tank_yard")


@bits()
def leaky_tank_yard(m):
    """Where the water goes and who came for it: a wet patch gone green, ruts, a cold fire, stones."""
    ruts(m, [(2.9, 6.1), (2.6, 4.6), (1.9, 3.3)])
    m.lathe([(1.9, 0), (1.8, 0.012), (0.01, 0.016)], (0.7, 0, TZ + 3.5), m.tone(WET, 0.04), "sand", (0, 20, 0), sides=9)
    tufts(m, [(-0.5, TZ + 3.0, 0.5), (0.1, TZ + 4.7, 0.6), (1.7, TZ + 4.4, 0.45), (2.0, TZ + 3.0, 0.55), (0.9, TZ + 2.3, 0.4), (-0.6, TZ + 4.1, 0.38), (1.3, TZ + 5.0, 0.5)], CACTUS)
    tufts(m, [(-4.6, -2.2, 0.4), (4.4, -3.6, 0.45), (-3.6, -4.8, 0.35)])
    fx, fz = 4.6, 3.6
    m.lathe([(0.55, 0), (0.5, 0.03), (0.01, 0.04)], (fx, 0, fz), PLUM, "sand", sides=8)
    stones(m, [(fx + math.cos(k * 0.9) * 0.62, fz + math.sin(k * 0.9) * 0.62, m.rnd.uniform(0.13, 0.2)) for k in range(7)])
    m.box((0.1, 0.1, 0.8), (fx - 0.1, 0.03, fz), PLUM, "wood", (0, 35, 8), bevel=0.02)
    m.box((0.09, 0.09, 0.7), (fx + 0.1, 0.03, fz + 0.05), WOOD_DARK, "wood", (0, -50, -6), bevel=0.02)
    stones(m, [(-4.9, 1.6, 0.46), (-5.5, 0.6, 0.26), (4.9, -1.2, 0.3), (5.6, 1.4, 0.2), (-2.2, 5.9, 0.2), (3.9, 5.6, 0.24), (-5.2, -4.4, 0.3)])
    m.solid_round(0.4, 0.5, (-4.9, 0, 1.6))


# --- The trailer with a lawn -----------------------------------------------------------------------

FX, FZ = -0.5, -2.6          # the middle of the trailer
FLOOR, TOP, LONG, DEEP = 0.55, 2.85, 2.8, 2.5
DARK_GLASS = (0.22, 0.32, 0.40)
TURF = (0.36, 0.62, 0.34)


def _ham(l, y0, y1, low, high, grow=0.0, steps=4, whole=True):
    """The side of a round-cornered trailer, anticlockwise from the bottom right; whole=False: without the bottom edge's left end."""
    points = []
    for cx, cy, r, a0 in ((l - low, y0 + low, low, 270), (l - high, y1 - high, high, 0), (-l + high, y1 - high, high, 90), (-l + low, y0 + low, low, 180)):
        for k in range(steps + 1):
            a = math.radians(a0 + 90 * k / steps)
            points.append((cx + (r + grow) * math.cos(a), cy + (r + grow) * math.sin(a)))
    return points


def _flamingo(m, at, turn, pose="up", tall=1.0):
    lay = (0, turn, 82) if pose == "down" else (0, turn, m.rnd.uniform(-6, 6))
    with m.moved((at[0], at[1] + (0.16 if pose == "down" else 0), at[2]), lay):
        m.tube([(0, 0, 0), (0.01, 0.74 * tall, 0)], 0.018, PLUM, "toy", sides=4)
        ball(m, 0.22, (0, 0.68 * tall, 0), PINK, "toy", sides=10, rings=6, squash=0.72)
        m.lathe([(0.11, 0), (0.02, 0.26)], (0, 0.80 * tall, -0.10), PINK, "toy", (-62, 0, 0), sides=10)
        y = 0.9 * tall
        if pose == "sand":
            m.tube([(0, y, 0.12), (0, y + 0.12, 0.3), (0, y - 0.3, 0.46), (0, 0.0, 0.48)], 0.04, PINK, "toy", sides=6)
        else:
            m.tube([(0, y, 0.12), (0, y + 0.28, 0.24), (0, y + 0.48, 0.16), (0, y + 0.6, 0.26)], 0.04, PINK, "toy", sides=6)
            ball(m, 0.08, (0, y + 0.52, 0.29), PINK, "toy", sides=10, rings=5)
            m.box((0.05, 0.06, 0.15), (0, y + 0.53, 0.40), PLUM, "toy", (35, 0, 0), bevel=0.012)


@find("shack", "Lawn Of The Year")
def flamingo_trailer(m, site):
    """A round little trailer home on blocks, a dish far too big for it, an awning that sags; inside a bunk and a counter."""
    d = DEEP / 2
    door = (-1.1, 0.1)
    with m.moved((FX, 0.03, FZ), (1.5, 0, 2.5)):       # (one pair of blocks has sunk)
        m.rounds = 2
        ring = _ham(LONG, FLOOR, TOP, 0.35, 0.8)
        m.extrude(_ham(LONG, FLOOR, TOP, 0.35, 0.8, 0.08) + ring[::-1], DEEP + 0.12, (0, 0, 0), CREAM, "paint", bevel=0.03)
        front = ring + [(door[0], FLOOR), (door[0], FLOOR + 1.85), (door[1], FLOOR + 1.85), (door[1], FLOOR)]
        m.extrude(front, 0.08, (0, 0, d), MINT, "paint", bevel=0.02)
        m.extrude(ring, 0.08, (0, 0, -d), MINT, "paint", bevel=0.02)
        m.rounds = 1
        m.box((LONG * 2 - 0.2, 0.12, DEEP), (0, FLOOR - 0.12, 0), WOOD_DARK, "wood", bevel=0.02)
        for x0, x1 in ((-LONG + 0.25, door[0] - 0.08), (door[1] + 0.08, LONG - 0.25)):
            m.box((x1 - x0, 0.24, 0.03), ((x0 + x1) / 2, 1.0, d + 0.045), PINK, "paint", bevel=0.01)
        m.box((1.5, 0.8, 0.05), (1.45, 1.45, d + 0.04), WHITE, "paint", (0, 0, -2), bevel=0.02)
        m.sheet(1.34, 0.64, (1.45, 1.53, d + 0.07), DARK_GLASS, "glass", (0, 0, -2))
        m.box((0.6, 0.6, 0.05), (-2.0, 1.55, d + 0.04), WHITE, "paint", (0, 0, 3), bevel=0.02)
        m.sheet(0.46, 0.46, (-2.0, 1.62, d + 0.07), DARK_GLASS, "glass", (0, 0, 3))
        patch(m, 0.7, 0.5, (2.1, 2.3, d + 0.05), YELLOW)
        with m.moved((door[1], FLOOR, d + 0.06), (0, 105, 4)):       # (the door, open and hanging)
            m.box((1.15, 1.8, 0.06), (-0.58, 0, 0), PINK, "paint", bevel=0.02, wob=0.02)
            m.sheet(0.5, 0.5, (-0.58, 1.1, -0.035), DARK_GLASS, "glass", (0, 180, 0))
        crate(m, (1.1, 0.24, 0.6), (-0.5, 0, d + 0.4), WOOD, rot=(0, -5, 0))
        # (what it stands on, and what towed it)
        for x, z, h in ((-2.1, -0.9, 0.44), (-2.1, 0.9, 0.42), (2.1, -0.9, 0.43), (2.15, 0.85, 0.44)):
            m.box((0.5, h, 0.42), (x, 0, z), m.tone(CONCRETE), "paint", (0, m.rnd.uniform(-14, 14), 0), bevel=0.03)
        m.cyl(0.07, 2.7, (0.7, 0.3, 0), RUST_DARK, "paint", sides=6, lie="z")
        for z in (-1.3, 1.3):
            m.cyl(0.18, 0.12, (0.7, 0.3, z), RUST, "paint", sides=8, lie="z", bevel=0.02)
            m.tube([(-2.75, 0.5, z * 0.6), (-3.9, 0.48, 0)], 0.05, CAGE, "paint", sides=5)
        m.cyl(0.05, 0.5, (-3.85, 0, 0), CAGE, "paint", sides=6)
        m.box((0.3, 0.06, 0.3), (-3.85, 0, 0), RUST_DARK, "paint", bevel=0.015)
        # (the dish: somebody wanted every channel)
        m.cyl(0.09, 2.0, (1.5, TOP, -0.25), CAGE, "paint", (0, 0, 5), sides=6, top=0.06)
        rope(m, [(1.36, TOP + 1.6, -0.25), (-0.4, TOP + 0.05, 0.6)], 0.012)
        rope(m, [(1.36, TOP + 1.6, -0.25), (2.5, TOP - 0.3, -1.0)], 0.012)
        with m.moved((1.33, TOP + 1.95, -0.25), (52, 22, 0)):
            m.lathe([(0.02, 0), (0.8, 0.11), (1.32, 0.38), (1.6, 0.66), (1.56, 0.69), (1.26, 0.44), (0.78, 0.18), (0.02, 0.08)], (0, 0, 0), WHITE, "paint", sides=14)
            for a in (20, 140, 260):
                m.tube([(1.5 * math.cos(math.radians(a)), 0.58, 1.5 * math.sin(math.radians(a))), (0, 1.5, 0)], 0.028, CAGE, "paint", sides=4)
            m.cyl(0.1, 0.25, (0, 1.4, 0), RED, "paint", sides=8)
        # (the awning: stripes, lower at one end)
        for k in range(6):
            x, out = -1.9 + 0.55 * (k + 0.5), 2.0 - 0.45 * k / 5
            drop = 2.5 - out
            m.box((0.56, 0.03, math.hypot(2.15, drop)), (x, (2.5 + out) / 2, d + 0.05 + 1.075), PINK if k % 2 else WHITE, "cloth",
                  (math.degrees(math.atan2(drop, 2.15)), 0, 0), bevel=0.0, wob=0.02)
        pole(m, (-2.05, 0, d + 2.3), (-1.9, 2.0, d + 2.2), 0.04, WOOD_PALE)
        pole(m, (1.55, 0, d + 2.35), (1.4, 1.55, d + 2.2), 0.04, WOOD_PALE)
        pole(m, (-2.0, 2.0, d + 2.2), (1.5, 1.55, d + 2.2), 0.03, WOOD_PALE)
        rope(m, [(-1.9, 2.0, d + 2.2), (-2.8, 0, d + 3.0)], 0.012)
        m.tube([(-1.9, 1.98, d + 2.2), (-1.9, 1.86, d + 2.24)], 0.012, CAGE, "paint", sides=4)
        # (inside)
        m.box((0.95, 0.4, 2.2), (2.15, FLOOR, 0), WOOD, "wood", bevel=0.03)
        m.box((0.9, 0.15, 2.1), (2.15, FLOOR + 0.4, 0), YELLOW, "cloth", bevel=0.05)
        m.box((0.6, 0.12, 0.4), (2.15, FLOOR + 0.54, -0.8), WHITE, "cloth", (0, 6, 0), bevel=0.05)
        m.box((1.9, 0.9, 0.55), (-1.4, FLOOR, -0.92), WOOD_PALE, "wood", bevel=0.03)
        m.box((1.96, 0.05, 0.6), (-1.4, FLOOR + 0.9, -0.92), TEAL, "paint", bevel=0.015)
        for x in (-1.85, -0.95):
            m.box((0.8, 0.7, 0.02), (x, FLOOR + 0.1, -0.64), WOOD, "wood", bevel=0.008)
        m.box((1.3, 0.45, 0.35), (-1.4, FLOOR + 1.45, -1.02), WOOD, "wood", (0, 0, -2), bevel=0.03)
        m.cyl(0.06, 0.13, (-2.1, FLOOR + 0.95, -0.95), RED, "paint", sides=8)

    def solid(size, at, rot=(0, 0, 0)):
        m.solid(size, (at[0] + FX, at[1], at[2] + FZ), rot)
    solid((LONG * 2 - 0.1, 0.12, DEEP), (0, FLOOR - 0.12, 0))
    solid((LONG * 2, TOP - FLOOR, 0.1), (0, FLOOR, -d))
    solid((LONG + door[0], TOP - FLOOR, 0.1), ((-LONG + door[0]) / 2, FLOOR, d))
    solid((LONG - door[1], TOP - FLOOR, 0.1), ((LONG + door[1]) / 2, FLOOR, d))
    solid((0.1, TOP - FLOOR, DEEP), (-LONG, FLOOR, 0))
    solid((0.1, TOP - FLOOR, DEEP), (LONG, FLOOR, 0))
    solid((LONG * 2 - 0.8, 0.1, DEEP), (0, TOP - 0.03, 0))
    solid((0.95, 0.56, 2.2), (2.15, FLOOR, 0))
    solid((1.96, 0.95, 0.6), (-1.4, FLOOR, -0.92))
    solid((1.1, 0.26, 0.8), (-0.5, 0, d + 0.3))       # (the step, right up to the sill: no gap to catch a foot)

    site.spot("small", (FX - 1.2, FLOOR + 0.96, FZ - 0.9))
    site.spot("small", (FX + 2.15, FLOOR + 0.57, FZ + 0.35), 90)
    site.spot("two_hands", (FX + 0.7, FLOOR + 0.01, FZ - 0.3), 30)
    site.spot("small", (1.9, 0.57, -0.4), 20)
    site.spot("heavy", (FX - 1.5, 0, FZ + d + 1.3), 80)
    site.spot("small", (FX - 0.6, TOP + 0.08, FZ + 0.2), 0, high=True)
    site.spot("two_hands", (FX - 3.5, 0, FZ + 1.0), 40)
    site.spot("small", (3.2, 0.05, 1.7), 10)
    site.lamp((FX - 1.9, 1.3, FZ + d + 2.24))
    site.also("flamingo_lawn")
    site.also("flamingo_yard")


@bits()
def flamingo_lawn(m):
    """A lawn of plastic grass and what belongs on it: flamingos, a deckchair, a cool box, a fence."""
    m.box((4.9, 0.04, 4.7), (2.2, 0, 1.1), TURF, "cloth", (0, 4, 0), bevel=0.0, wob=0.06)
    _flamingo(m, (2.6, 0.03, 1.5), 20)
    _flamingo(m, (3.6, 0.03, 0.5), -30, tall=0.85)
    _flamingo(m, (3.9, 0.03, 2.5), 160)
    _flamingo(m, (1.5, 0.03, 2.7), -10, tall=1.1)
    _flamingo(m, (4.9, 0.0, 3.5), 60, "sand")
    _flamingo(m, (0.3, 0.03, 2.9), 100, "down")
    with m.moved((0.9, 0.04, 0.2), (0, 25, 0)):       # (the deckchair)
        m.box((0.62, 0.03, 1.05), (0, 0.65, -0.25), YELLOW, "cloth", (55, 0, 0), bevel=0.0)
        m.box((0.62, 0.03, 0.62), (0, 0.3, 0.3), YELLOW, "cloth", (-8, 0, 0), bevel=0.0)
        for x in (-0.34, 0.34):
            pole(m, (x, 0, 0.6), (x, 1.12, -0.6), 0.025, WOOD_PALE)
            pole(m, (x, 0, -0.4), (x, 0.42, 0.62), 0.025, WOOD_PALE)
    with m.moved((1.9, 0.04, -0.4), (0, 20, 0)):      # (the cool box)
        m.box((0.7, 0.42, 0.45), (0, 0, 0), TEAL, "toy", bevel=0.04)
        m.box((0.74, 0.1, 0.49), (0, 0.42, 0), WHITE, "toy", (0, 0, 0), bevel=0.03)
    m.planks((2.6, 0.75, 0.06), (1.2, 0, 3.5), WHITE, rot=(0, 4, 0), count=9, gap=0.1, uneven=0.11, wonk=2.1, skip=0.12)
    m.box((2.7, 0.07, 0.04), (1.2, 0.4, 3.46), WHITE, "wood", (0, 4, -2), bevel=0.01)
    for x, z in ((-1.4, -2.2), (-0.6, -2.9)):         # (tyres on the roof, to keep it there)
        tyre(m, (FX + x + 0.5, TOP + 0.07, FZ + z + 2.4), (0, 0, 0), r=0.38, wide=0.22)
    m.solid((0.7, 0.52, 0.45), (1.9, 0.04, -0.4), (0, 20, 0))
    m.solid((0.66, 0.36, 1.0), (0.9, 0.04, 0.2), (0, 25, 0))


@bits(shadow=True)
def flamingo_yard(m):
    """How one gets to the lawn of the year: ruts, a path edged with whitewashed stones, a mail box nobody fills."""
    ruts(m, [(-3.0, 6.1), (-3.3, 3.6), (-3.7, 0.9)])
    stones(m, [(-0.5 + m.stray(0.08), 3.55 - k * 0.62, m.rnd.uniform(0.15, 0.22)) for k in range(7)], WHITE)
    stones(m, [(-0.2 + k * 0.66, 3.75 + m.stray(0.08), m.rnd.uniform(0.15, 0.22)) for k in range(1, 8) if k != 4], WHITE)
    stones(m, [(-5.6, 2.6, 0.3), (5.7, -2.4, 0.26), (5.4, 5.2, 0.34), (-5.2, -4.9, 0.3), (-1.9, 5.6, 0.2)])
    with m.moved((-1.6, 0, 5.2), (0, -20, 0)):
        post(m, 0.16, 1.25, (0, 0, 0), WOOD_PALE, lean=(7, -4), taper=0.75)
        with m.moved((0.16, 1.22, -0.08), (4, 0, -9)):
            m.extrude([(-0.17, 0), (0.17, 0), (0.17, 0.2), (0.1, 0.32), (-0.1, 0.32), (-0.17, 0.2)], 0.56, (0, 0, 0), MINT, "paint", bevel=0.02)
            m.box((0.03, 0.26, 0.1), (0.19, 0.1, 0.1), RED, "paint", (-25, 0, 0), bevel=0.008)
            m.box((0.3, 0.26, 0.03), (0, 0.02, 0.36), m.tone(MINT), "paint", (62, 0, 0), bevel=0.008)
    m.solid_round(0.14, 1.5, (-1.5, 0, 5.2))


# --- The wind pump ---------------------------------------------------------------------------------

@find("shack", "Out Of Wind")
def wind_pump(m, site):
    """A wind pump on a lattice tower with blades missing and its vane bent, a stock tank, a tool shed like a wardrobe."""
    tall, foot, head = 6.6, 1.35, 0.28

    def leg(sx, sz, y):
        r = foot + (head - foot) * y / tall
        return (sx * r + y * 0.05, y, sz * r)      # (the whole tower leans three degrees)
    corners = ((-1, 1), (1, 1), (1, -1), (-1, -1))
    for sx, sz in corners:
        pole(m, leg(sx, sz, 0), leg(sx, sz, tall), 0.075, RUST_DARK, "paint")
        m.solid((0.2, 3.2, 0.2), (sx * 1.09, 0, sz * 1.09), (-sz * 9, 0, sx * 9))
    levels = (0.5, 2.0, 3.25, 4.5, 5.6)
    for i, y in enumerate(levels):
        for k in range(4):
            a, b = corners[k], corners[(k + 1) % 4]
            pole(m, leg(*a, y), leg(*b, y), 0.04, RUST, "paint")
            if i < len(levels) - 1 and not (i == 0 and k == 0):
                up = levels[i + 1]
                pole(m, leg(*(a if (i + k) % 2 else b), y), leg(*(b if (i + k) % 2 else a), up), 0.03, RUST, "paint")
    for y in (0.9, 1.3, 1.7, 2.4, 2.8):      # (rungs up the front, to the platform)
        m.box((2 * (foot + (head - foot) * y / tall) + 0.1, 0.06, 0.07), (y * 0.05, y, leg(1, 1, y)[2]), m.tone(WOOD_PALE), "wood", (0, 0, m.rnd.uniform(-4, 4)), bevel=0.015)
    site.rail((1.2, 3.45, 0.1), (0, 0, 1.2), (-9, 0, 0))
    m.planks((2.1, 2.0, 0.06), (0.16, 3.3, 1.0), WOOD_PALE, rot=(-90, 0, 0), count=7, uneven=0.075, wonk=0.36)
    m.solid((2.0, 0.1, 2.0), (0.16, 3.23, 0))
    # (the head: a wheel with blades gone, a tail that took a knock)
    with m.moved((tall * 0.05, tall, 0), (0, 58, -4)):
        m.box((0.5, 0.5, 0.8), (0, 0, -0.1), RUST_DARK, "paint", bevel=0.06, wob=0.03)
        with m.moved((0, 0.28, 0.5), (-6, 0, 0)):
            m.cyl(0.16, 0.3, (0, 0, 0), CAGE, "paint", sides=8, lie="z")
            for r in (0.5, 1.55):
                m.tube([(r * math.cos(k * math.tau / 14), r * math.sin(k * math.tau / 14), 0.0) for k in range(15)], 0.03, CAGE, "paint", sides=4)
            for k in range(14):
                if k in (3, 4, 9, 12):
                    continue
                with m.moved((0, 0, 0.02), (0, 0, k * 360 / 14 + m.rnd.uniform(-4, 4))):
                    m.box((0.26, 1.2 + m.rnd.uniform(-0.1, 0.1), 0.03), (0, 0.42, 0), m.tone(RED if k == 6 else TIN, 0.1), "paint", (0, 20, 0), bevel=0.008, taper=1.9)
            with m.moved((0, 0, 0.02), (0, 0, 12 * 360 / 14 + 30)):     # (one hangs by a bolt)
                m.box((0.26, 1.2, 0.03), (0, 0.5, 0.06), m.tone(TIN), "paint", (20, 20, 0), bevel=0.008, taper=1.9)
        m.tube([(0, 0.3, -0.4), (0.05, 0.4, -1.6), (0.25, 0.3, -2.5)], 0.045, CAGE, "paint", sides=5)
        m.extrude([(0, -0.25), (1.25, -0.7), (1.4, 0.65), (0, 0.25)], 0.035, (0.2, 0.35, -1.9), RED, "paint", (0, 90, 14), bevel=0.012, twist=30)
        patch(m, 0.45, 0.4, (0.34, 0.5, -2.6), WHITE, rot=(0, 78, 14))
    m.tube([(tall * 0.05, tall, 0.1), (0.19, 3.4, 0.05), (0, 0.9, 0)], 0.02, CAGE, "paint", sides=4)
    m.cyl(0.12, 0.9, (0, 0, 0), RED, "paint", sides=8, top=0.1)
    m.tube([(0.08, 0.6, 0.05), (1.0, 0.72, 0.6), (1.75, 0.74, 1.0), (1.85, 0.6, 1.05)], 0.05, RUST_DARK, "paint", sides=6)
    # (the stock tank)
    tx, tz = 2.9, 1.7
    m.lathe([(1.5, 0), (1.56, 0.03), (1.54, 0.62), (1.60, 0.66), (1.5, 0.68), (1.46, 0.6), (1.44, 0.1), (0.01, 0.1)], (tx, 0, tz), TEAL, "paint", sides=18)
    m.lathe([(1.45, 0.0), (0.01, 0.01)], (tx, 0.42, tz), WATER, "toy", sides=18)
    patch(m, 0.6, 0.4, (tx - 0.4, 0.42, tz + 1.55), YELLOW, rot=(0, -14, 0))
    m.solid_round(1.5, 0.66, (tx, 0, tz))
    # (the shed)
    sx, sz, w, h, d = -3.0, -0.4, 1.3, 2.2, 1.0
    with m.moved((sx, 0, sz)):
        with m.crooked((w, h, d), lean=(4, 2), twist=3):
            m.planks((w, h, 0.05), (0, 0, -d / 2), WOOD, rot=(0, 180, 0))
            m.planks((d, h, 0.05), (-w / 2, 0, 0), WOOD, rot=(0, -90, 0))
            m.planks((d, h, 0.05), (w / 2, 0, 0), WOOD, rot=(0, 90, 0))
            for y in (0.7, 1.35):
                m.box((w - 0.1, 0.05, d - 0.15), (0, y, -0.03), m.tone(WOOD_PALE), "wood", bevel=0.012)
            tin_sheet(m, w + 0.5, d + 0.6, (0, h + 0.08, d / 2 + 0.3), RED, rot=(-97, 0, 3))
            with m.moved((w / 2, 0.04, d / 2), (0, 115, 3)):
                m.planks((w - 0.06, h - 0.25, 0.045), (-w / 2, 0, 0), YELLOW, count=4, uneven=0.02)
                m.box((w - 0.1, 0.12, 0.03), (-w / 2, 1.3, 0.04), m.tone(WOOD_DARK), "wood", (0, 0, 24), bevel=0.01)
        m.box((0.03, 1.2, 0.03), (0.2, 0, -0.2), WOOD_PALE, "wood", (-5, 0, 8), bevel=0.008)     # (a broom)
        m.box((0.3, 0.14, 0.06), (0.2, 0, -0.2), STRAW, "wood", (-5, 0, 8), bevel=0.02)
    m.solid((w, h, 0.08), (sx + 0.08, 0, sz - d / 2))
    m.solid((0.08, h, d), (sx - w / 2 + 0.08, 0, sz))
    m.solid((0.08, h, d), (sx + w / 2 + 0.08, 0, sz))
    m.solid((w - 0.1, 0.05, d - 0.15), (sx + 0.1, 1.35, sz - 0.03))
    crate(m, (0.8, 0.5, 0.6), (1.0, 0, -1.8), rot=(0, 30, 0))
    m.solid((0.8, 0.59, 0.6), (1.0, 0, -1.8), (0, 30, 0))
    # (two crates at its side are the way up: a rail is only held, and a person pulls himself up 2.2 m at most)
    crate(m, (0.8, 0.85, 0.8), (-1.55, 0, -0.3), WOOD, (0, -4, 0))
    crate(m, (0.72, 0.8, 0.72), (-1.57, 0.85, -0.3), WOOD_PALE, (0, 6, 0))
    m.solid((0.8, 1.65, 0.8), (-1.55, 0, -0.3))

    site.spot("small", (0.5, 3.34, -0.4), 20, high=True)
    site.spot("two_hands", (-0.45, 3.34, 0.3), 70, high=True)
    site.spot("small", (sx + 0.1, 1.41, sz - 0.05))
    site.spot("two_hands", (sx - 0.15, 0, sz - 0.1), 90)
    site.spot("heavy", (1.2, 0, 3.4), 20)
    site.spot("small", (1.0, 0.60, -1.8), 30)
    site.lamp((-0.75, 2.42, 1.08))
    m.tube([(-0.75, 3.22, 1.08), (-0.75, 3.12, 1.08)], 0.014, CAGE, "paint", sides=4)
    site.also("wind_pump_yard")


@bits(shadow=True)
def wind_pump_yard(m):
    """Who drank here: the ground trodden dark round the tank, a path, a fence that keeps nothing in, what is left of a cow."""
    m.lathe([(2.6, 0), (2.5, 0.02), (0.01, 0.025)], (2.9, 0, 1.7), m.tone(RUT, 0.04), "sand", (0, 10, 0), sides=10)
    ruts(m, [(-0.9, 6.1), (-0.6, 4.6), (0.4, 3.4)], apart=0.9, wide=0.34)
    before = None
    for k, z in enumerate((-5.4, -3.3, -1.3, 0.9, 3.0)):
        x = -5.5 + m.stray(0.15)
        if k == 3:        # (one is down)
            m.box((0.17, 1.4, 0.17), (x + 0.3, 0.06, z), m.tone(WOOD_DARK), "wood", (78, 20, 0), bevel=0.025, taper=0.75)
            before = None
            continue
        lean = (m.rnd.uniform(-9, 9), m.rnd.uniform(-9, 9))
        post(m, 0.18, 1.35 + m.stray(0.12), (x, 0, z), WOOD_DARK, lean=lean, taper=0.72)
        top = (x + math.sin(math.radians(lean[0])) * 1.1, 1.1, z + math.sin(math.radians(lean[1])) * 1.1)
        if before:
            for y in (0.0, -0.45):
                m.tube([(before[0], before[1] + y, before[2]), ((before[0] + top[0]) / 2, 0.82 + y, (before[2] + top[2]) / 2), (top[0], top[1] + y, top[2])], 0.014, CAGE, "toy", sides=4)
        before = top
    m.tube([(-5.5, 1.1, 3.0), (-5.2, 0.5, 4.2), (-4.8, 0.03, 5.0), (-4.2, 0.03, 5.3)], 0.014, CAGE, "toy", sides=4)
    with m.moved((4.6, 0, 4.9), (0, -35, 0)):          # (what is left of a cow)
        ball(m, 0.2, (0, 0, 0), BONE, "toy", sides=8, rings=5, squash=0.8)
        m.box((0.2, 0.17, 0.36), (0, 0.02, 0.3), BONE, "toy", (8, 0, 0), bevel=0.05, taper=0.7)
        for side in (-1, 1):
            m.tube([(side * 0.15, 0.24, -0.02), (side * 0.42, 0.34, -0.06), (side * 0.56, 0.56, 0.0)], 0.04, BONE, "toy", sides=5)
    bone(m, 0.6, (3.9, 0, 5.6), (0, 25, 0))
    bone(m, 0.5, (5.3, 0, 5.4), (0, -50, 0))
    for k in range(4):
        m.tube([(4.3 + k * 0.2, 0.02, 4.0), (4.25 + k * 0.2, 0.34, 3.85), (4.3 + k * 0.2, 0.05, 3.6)], 0.022, BONE, "toy", sides=4)
    stones(m, [(5.6, -1.6, 0.34), (-2.6, 5.7, 0.24), (1.9, -5.3, 0.4), (-4.4, -5.6, 0.26), (5.8, 2.6, 0.2)])
    tufts(m, [(1.0, 3.3, 0.5), (4.8, 0.3, 0.45), (2.3, -0.8, 0.4), (-5.0, 1.9, 0.5), (-5.9, -2.2, 0.4)])
    m.solid_round(0.12, 1.3, (-5.5, 0, -5.4))
    m.solid_round(0.12, 1.3, (-5.5, 0, -3.3))
    m.solid_round(0.12, 1.3, (-5.5, 0, -1.3))
    m.solid_round(0.12, 1.3, (-5.5, 0, 3.0))
    m.solid_round(0.36, 0.4, (1.9, 0, -5.3))


# --- The row of thrones ----------------------------------------------------------------------------

@find("shack", "Best Seats In The House")
def throne_row(m, site):
    """Four outhouses in a row on a plank deck, facing the view with their backs to the track: one door hangs open, one seat has lost its walls."""
    deck, w, h, d = 0.3, 1.6, 2.3, 1.5
    with m.moved((-0.3, 0, -0.4), (0, -30, 0)):
        m.planks((8.6, 2.9, 0.07), (0, deck - 0.04, 1.15), WOOD_PALE, rot=(-90, 0, 0), run="x", count=9, uneven=0.06, wonk=0.3)
        for x in (-4.0, -1.3, 1.4, 4.0):
            for z in (-1.5, 0.9):
                m.box((0.3, deck - 0.04, 0.3), (x + m.stray(0.1), 0, z), m.tone(WOOD_DARK), "wood", (0, m.stray(20), 0), bevel=0.03)
        solid_here(m, (8.0, deck - 0.04, 2.5), (0, 0.04, -0.3))
        m.box((1.3, 0.14, 0.5), (-1.0, 0, -2.0), m.tone(WOOD), "wood", (0, 6, 3), bevel=0.02)       # (a step up)
        cabins = ((-3.3, BRICK, CREAM, TIN, (5, -3), False), (-1.45, AQUA, YELLOW, RUST, (-6, 2), False), (0.45, PINK, TEAL, TIN, (4, 4), True))
        for cx, wall, door, tin, lean, walk in cabins:
            with m.moved((cx, deck, 0.2)):
                with m.crooked((w, h, d), lean=lean if not walk else (3, 2), twist=3 if walk else 5):
                    m.planks((w, h - 0.15, 0.05), (0, 0, d / 2), wall, count=5, uneven=0.08)
                    m.planks((d, h, 0.05), (-w / 2, 0, 0), wall, rot=(0, -90, 0), count=4)
                    m.planks((d, h, 0.05), (w / 2, 0, 0), wall, rot=(0, 90, 0), count=4)
                    m.extrude([(0.0, 0.26), (0.19, 0.13), (0.23, -0.06), (0.13, -0.26), (0.08, -0.08), (0.07, 0.1)], 0.02, (0.1, 1.55, d / 2 + 0.035), PLUM, "paint", (0, 0, 14), bevel=0.0)
                    patch(m, 0.5, 0.4, (-0.35, 0.9, d / 2 + 0.04), door)
                    tin_sheet(m, w + 0.45, d + 0.6, (0, h - 0.12, d / 2 + 0.3), tin, rot=(-83, 0, m.stray(4)))
                    m.box((w - 0.12, 0.5, 0.62), (0, 0, d / 2 - 0.36), m.tone(WOOD_PALE), "wood", bevel=0.02)
                    m.cyl(0.19, 0.02, (0, 0.5, d / 2 - 0.4), PLUM, "paint", sides=10)
                    if walk:        # (the door hangs open by one hinge)
                        with m.moved((w / 2, 0.03, -d / 2), (0, -118, 6)):
                            m.planks((w - 0.2, h - 0.35, 0.045), (-w / 2 + 0.1, 0, 0), door, count=4, uneven=0.03)
                            m.box((w - 0.3, 0.12, 0.03), (-w / 2 + 0.1, 1.1, 0.04), m.tone(WOOD_DARK), "wood", (0, 0, 28), bevel=0.01)
                    else:
                        m.planks((w - 0.1, h - 0.3, 0.045), (0, 0, -d / 2), door, rot=(0, 180, 0), count=4, uneven=0.03)
                        m.extrude([(0.0, 0.2), (0.14, 0.1), (0.17, -0.05), (0.1, -0.2), (0.06, -0.06), (0.05, 0.08)], 0.02, (0, 1.6, -d / 2 - 0.04), PLUM, "paint", (0, 180, 0), bevel=0.0)
                    # (the vent: each taller than it needs to be)
                    top = 3.6 + (cx + 3.3) * 0.45
                    m.tube([(w / 2 - 0.25, h - 0.3, d / 2 + 0.12), (w / 2 - 0.2, h + 0.6, d / 2 + 0.16), (w / 2 - 0.34, top, d / 2 + 0.1)], 0.07, CAGE, "paint", sides=6)
                    m.lathe([(0.2, 0), (0.07, 0.16), (0.02, 0.18)], (w / 2 - 0.34, top - 0.04, d / 2 + 0.1), RUST_DARK, "paint", (m.stray(10), 0, m.stray(10)), sides=7)
                    if walk:        # (the flag on the tallest vent: somebody is in)
                        with m.moved((w / 2 - 0.34, top + 0.1, d / 2 + 0.1), (0, 20, -8)):
                            m.tube([(0, 0, 0), (0.03, 0.9, 0)], 0.03, WOOD_PALE, "wood", sides=4)
                            m.box((0.85, 0.5, 0.025), (0.45, 0.38, 0), RED, "cloth", bevel=0.0, wob=0.04, sag=0.08)
                if walk:
                    solid_here(m, (w, h, 0.08), (0, 0, d / 2))
                    solid_here(m, (0.08, h, d), (-w / 2, 0, 0))
                    solid_here(m, (0.08, h, d), (w / 2, 0, 0))
                    solid_here(m, (w, 0.08, d), (0, h, 0))
                    solid_here(m, (w - 0.12, 0.5, 0.62), (0, 0, d / 2 - 0.36))
                    site.spot("small", (0.1, 0.52, d / 2 - 0.4))
                else:
                    solid_here(m, (w, h + 0.05, d), (0, 0, 0))
        site.spot("small", (-3.3, deck + h + 0.07, 0.2), 0, high=True)
        # (the fourth lost its walls; nobody minds)
        with m.moved((2.7, deck, 0.45), (0, -9, 0)):
            m.box((1.0, 0.5, 0.7), (0, 0, 0), m.tone(WOOD_PALE), "wood", (0, 0, 2), bevel=0.02)
            m.cyl(0.19, 0.02, (-0.1, 0.5, 0), PLUM, "paint", sides=10)
            m.lathe([(0.28, 0), (0.28, 0.03), (0.17, 0.03), (0.17, 0)], (0.1, 0.52, 0.42), WHITE, "paint", (-72, 0, 0), sides=12)
            post(m, 0.16, 2.5, (-0.6, 0, 0.42), WOOD_DARK, lean=(-7, 5), taper=0.75)
            post(m, 0.14, 1.0, (0.85, 0, 0.1), WOOD, lean=(6, -4), taper=0.8)                 # (the paper roll on its stick)
            m.box((0.5, 0.035, 0.035), (0.72, 0.9, 0.02), m.tone(WOOD_PALE), "wood", (0, 0, -8), bevel=0.01)
            m.cyl(0.1, 0.16, (0.55, 0.83, 0.02), WHITE, "cloth", sides=10, lie="x")
            m.box((0.12, 0.3, 0.01), (0.55, 0.52, 0.11), WHITE, "cloth", (6, 0, 0), bevel=0.0)
            for side in (-1, 1):                                                              # (the newspaper, left open)
                m.box((0.34, 0.015, 0.46), (0.3 + side * 0.15, 0.56, -0.02), CREAM, "cloth", (0, 12, side * 24), bevel=0.0)
            solid_here(m, (1.0, 0.5, 0.7), (0, 0, 0))
            site.spot("small", (-0.1, 0.52, 0.0), 20)
        crate(m, (0.7, 0.5, 0.6), (3.7, deck, -0.6), rot=(0, 14, 0))
        solid_here(m, (0.7, 0.5, 0.6), (3.7, deck, -0.6), (0, 14, 0))
        site.spot("small", (3.7, deck + 0.61, -0.6), 14)
        site.spot("heavy", (-2.2, deck + 0.02, -1.2), 0)
        site.spot("two_hands", (-1.5, 0, 2.3), 90)
        site.spot("two_hands", (1.0, 0, -2.9), 90)
        # (the lamp on a hook off the back wall, for who must go at night)
        m.tube([(-0.5, 2.55, 0.95), (-0.52, 2.62, 1.4), (-0.5, 2.5, 1.55)], 0.03, CAGE, "paint", sides=5)
        m.tube([(-0.5, 2.5, 1.55), (-0.5, 2.4, 1.55)], 0.014, CAGE, "paint", sides=4)
        site.lamp((-0.5, 1.68, 1.55))
    site.also("throne_row_yard")


@bits(shadow=True)
def throne_row_yard(m):
    """The path everybody takes and what they leave: ruts, stones along it, a bucket of lime, a shovel."""
    ruts(m, [(3.2, 5.8), (2.6, 4.4), (1.2, 3.0)], apart=0.8, wide=0.36)
    stones(m, [(4.2, 5.4, 0.22), (3.7, 3.9, 0.18), (1.4, 4.9, 0.2), (-4.9, 3.6, 0.3), (-5.6, -1.9, 0.24), (5.6, 0.6, 0.3), (0.4, -5.4, 0.34), (-3.0, -5.0, 0.2)], mat="sand")
    tufts(m, [(-4.4, 2.6, 0.5), (5.0, 2.2, 0.45), (-5.2, -4.0, 0.4), (3.9, -4.6, 0.5), (-1.9, 4.9, 0.4)])
    m.lathe([(0.17, 0), (0.24, 0.36), (0.22, 0.36), (0.15, 0.04), (0.01, 0.04)], (-4.6, 0, 1.5), TIN, "paint", (0, 0, 4), sides=9)
    m.lathe([(0.2, 0), (0.01, 0.06)], (-4.6, 0.28, 1.5), WHITE, "paint", sides=9)
    m.box((0.05, 1.3, 0.05), (-5.1, 0, 1.2), WOOD_PALE, "wood", (-9, 0, 12), bevel=0.012)
    m.box((0.26, 0.34, 0.03), (-5.1, 0, 1.2), CAGE, "paint", (-9, 0, 12), bevel=0.01)
    m.solid_round(0.24, 0.36, (-4.6, 0, 1.5))


# --- The boards at the road ---------------------------------------------------------------------------

@sign()
def miners_shack_sign(m):
    top = arrow_board(m, ["GOLD!", "MAYBE"], YELLOW, PLUM)
    with m.moved((0, top - 0.25, 0), (0, 0, 0)):          # (a pan and a pick, nailed up)
        m.lathe([(0.02, 0), (0.34, 0.03), (0.58, 0.2), (0.62, 0.2), (0.36, 0.0)], (-0.1, 0.42, 0.12), YELLOW, "paint", (78, 0, 12), sides=12)
        m.cyl(0.04, 1.5, (0.0, -0.1, -0.2), WOOD_PALE, "wood", (0, 0, -24), sides=6)
        with m.moved((0.0, -0.1, -0.2), (0, 0, -24)):
            m.tube([(-0.62, 1.22, 0), (-0.3, 1.42, 0), (0, 1.48, 0), (0.3, 1.42, 0), (0.62, 1.22, 0)], 0.055, CAGE, "paint", sides=5)


@sign()
def leaky_tank_sign(m):
    top = arrow_board(m, ["WATER", "BRING A CUP"], TEAL, CREAM)
    m.tube([(0.05, top - 0.3, 0), (-0.5, top + 0.02, 0.02), (-1.05, top - 0.12, 0.04)], 0.05, CAGE, "paint", sides=5)      # (a bucket with a hole in it)
    m.tube([(-1.05, top - 0.12, 0.04), (-1.07, top - 0.5, 0.04)], 0.015, CAGE, "paint", sides=4)
    m.lathe([(0.2, 0), (0.3, 0.42), (0.32, 0.44), (0.27, 0.42), (0.18, 0.04), (0.01, 0.04)], (-1.07, top - 0.96, 0.04), MINT, "paint", (6, 0, -9), sides=10)
    for k, drop in enumerate((1.3, 1.75, 2.4)):
        ball(m, 0.05 + k * 0.012, (-1.1, top - drop, 0.04), WATER, "paint", sides=6, rings=4, squash=1.4)


@sign()
def flamingo_trailer_sign(m):
    top = arrow_board(m, ["KEEP OFF", "THE LAWN"], PINK, CREAM)
    with m.moved((0.02, top - 0.4, 0.1), (0, 90, 0)), scaled(m, 1.6):      # (one of them keeps watch)
        _flamingo(m, (0, 0, 0), 0, tall=0.7)


@sign()
def wind_pump_sign(m):
    top = arrow_board(m, ["NO WIND", "TODAY"], RED, CREAM)
    m.cyl(0.05, 0.9, (0, top - 0.1, 0), CAGE, "paint", (0, 0, 5), sides=6)          # (a little wind wheel that does not turn either)
    with m.moved((-0.07, top + 0.78, 0.12), (0, 0, 17)):
        m.cyl(0.1, 0.16, (0, 0, 0), CAGE, "paint", sides=8, lie="z")
        for k in range(8):
            if k in (2, 5):
                continue
            with m.moved((0, 0, 0.05), (0, 0, k * 45 + m.stray(5))):
                m.box((0.2, 0.62, 0.025), (0, 0.1, 0), m.tone(RED if k == 0 else TIN, 0.1), "paint", (0, 22, 0), bevel=0.006, taper=1.8)
    m.extrude([(0, -0.1), (0.5, -0.3), (0.55, 0.28), (0, 0.1)], 0.03, (-0.07, top + 0.78, -0.45), YELLOW, "paint", (0, 90, 10), bevel=0.01)
    m.tube([(-0.07, top + 0.78, 0.0), (-0.07, top + 0.8, -0.5)], 0.03, CAGE, "paint", sides=4)


@sign()
def throne_row_sign(m):
    top = arrow_board(m, ["FOUR SEATS", "NO WAITING"], AQUA, CREAM)
    m.lathe([(0.34, 0), (0.34, 0.05), (0.2, 0.05), (0.2, 0)], (-0.02, top + 0.02, 0.1), WHITE, "paint", (80, 0, 8), sides=12)      # (a seat, hung on the post)
    m.box((0.6, 0.04, 0.04), (-0.3, top - 0.5, 0), WOOD_PALE, "wood", (0, 0, 6), bevel=0.01)
    m.cyl(0.13, 0.2, (-0.5, top - 0.6, 0), WHITE, "paint", sides=10, lie="x")
    m.box((0.16, 0.42, 0.012), (-0.5, top - 0.98, 0.12), WHITE, "paint", (5, 0, 0), bevel=0.0)
