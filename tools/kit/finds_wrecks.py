"""Wrecks: what did not make it across, and what was in it."""
import math

from finds import *  # noqa: F403
from finds import bits, find
from look import piece

GREEN = (0.25, 0.50, 0.30)
GREEN_PALE = (0.50, 0.68, 0.38)
FLESH = (0.90, 0.30, 0.28)


def _wheel(m, x, y, z, side, r=0.44, wide=0.30, hub=CREAM):
    """A wheel standing up, its axle along z at height y, its outer face at z and looking to `side` (+1: +z)."""
    tyre(m, (x, y, z - side * wide), (90 * side, 0, 0), r=r, wide=wide, hub=hub)


def _skull(m, at, r=0.17, rot=(0, 0, 0)):
    """Looks to +z; stands on `at`."""
    with m.moved(at, rot):
        ball(m, r, (0, 0, 0), BONE, "toy", sides=10, rings=6, squash=0.92)
        m.box((r * 1.1, r * 0.6, r * 0.9), (0, -r * 0.2, r * 0.4), BONE, "toy", bevel=0.03)
        for x in (-1, 1):
            m.cyl(r * 0.28, 0.05, (x * r * 0.42, r * 0.95, r * 0.88), PLUM, "toy", sides=8, lie="z")


RUT = (0.86, 0.61, 0.41)


def _ruts(m, way, apart=1.5, wide=0.28, color=RUT):
    """Wheel ruts in the sand along the points [(x, z), ...]: two dark strips a truck's width apart. Nothing solid."""
    for a, b in zip(way, way[1:]):
        long = math.hypot(b[0] - a[0], b[1] - a[1])
        turn = math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0]))
        with m.moved(((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2), (0, turn, 0)):
            for side in (-1, 1):
                m.box((long + 0.3, 0.03, m.uneven(wide, 0.2)), (m.stray(0.1), -0.008, side * apart / 2), m.tone(color, 0.06), "sand", bevel=0.012, wob=0.03)


def _stones(m, where, color=ROCK, mat="rock"):
    """Stones lying about: [(x, z, size), ...]. Low, nothing solid."""
    for x, z, r in where:
        m.box((r * 2.2, r * 1.1, r * 1.7), (x, -r * 0.2, z), m.tone(color, 0.1), mat, (0, m.stray(90), m.stray(8)), bevel=r * 0.3, taper=0.7, wob=r * 0.2)


# --- Nose Dive -------------------------------------------------------------------------------------

def _sedan(m, body, roof, door=None, wing=None):
    """A fat round saloon, its boot open, its luggage still roped to the roof; nose to +x, the feet of its wheels on y 0,
    5.3 m long. door, wing: the colour of the one that came from another car."""
    door, wing = door or body, wing or body
    m.rounds = 2
    m.box((4.6, 0.14, 1.5), (-0.1, 0.40, 0), PLUM, "toy", bevel=0.04)
    low = [(-2.70, 0.50), (-2.78, 0.95), (-2.55, 1.16), (-1.45, 1.20), (1.05, 1.20), (2.15, 1.04), (2.50, 0.78), (2.44, 0.46)]
    m.extrude(low, 2.0, (0, 0, 0), body, "paint", bevel=0.16)
    cab = [(-1.50, 1.14), (-1.15, 1.72), (-0.75, 1.88), (0.40, 1.88), (0.70, 1.74), (1.15, 1.14)]
    m.extrude([(x * 0.97, y - 0.02) for x, y in cab], 1.60, (0, 0, 0), PLUM, "toy", bevel=0.06)
    m.extrude([(-1.24, 1.68), (-0.75, 1.94), (0.40, 1.94), (0.78, 1.72), (0.40, 1.79), (-0.75, 1.79)], 1.72, (0, 0, 0), roof, "paint", bevel=0.05)
    for z in (-0.80, 0.80):
        for a, b in (((-1.48, 1.16), (-1.12, 1.76)), ((-0.20, 1.16), (-0.20, 1.84)), ((1.12, 1.16), (0.68, 1.76))):
            m.tube([(a[0], a[1], z * 1.04), (b[0], b[1], z)], 0.055, body, "paint", sides=6)
    for z in (-1, 1):
        m.cyl(0.13, 0.10, (-2.80, 0.98, z * 0.72), RED, "paint", sides=10, lie="x")
        for x in (-1.62, 1.55):
            ball(m, 0.64, (x, 0.30, z * 0.74), wing if x > 0 and z > 0 else body, "paint", sides=12, rings=6, squash=0.72)
            _wheel(m, x, 0.44, z * 1.08, z, hub=roof)
    # (the roof rack: a mattress and a case, still roped on)
    for z in (-0.7, 0.7):
        m.tube([(-0.9, 1.9, z), (-0.86, 2.02, z), (0.5, 2.02, z), (0.56, 1.86, z)], 0.035, CAGE, "paint", sides=5)
    m.box((1.25, 0.26, 1.5), (-0.2, 2.0, 0), m.tone(CREAM), "cloth", (0, 3, 0), bevel=0.09, sag=0.04)
    m.box((0.7, 0.3, 0.9), (-0.3, 2.25, 0.1), BRICK, "paint", (0, -8, 0), bevel=0.05)
    for x in (-0.55, 0.15):
        m.box((0.06, 0.62, 1.56), (x, 1.97, 0), RED, "cloth", bevel=0.015)
    m.box((0.18, 0.20, 2.2), (2.52, 0.42, 0), CREAM, "paint", bevel=0.06)
    m.box((0.18, 0.20, 2.2), (-2.80, 0.46, 0), CREAM, "paint", (0, 0, 6), bevel=0.06)
    m.cyl(0.05, 2.0, (-1.62, 0.44, 0), CAGE, "paint", sides=6, lie="z")
    m.cyl(0.05, 2.0, (1.55, 0.44, 0), CAGE, "paint", sides=6, lie="z")
    m.tube([(-2.9, 0.36, -0.5), (-1.2, 0.34, -0.5), (-0.4, 0.36, -0.2), (1.2, 0.36, -0.2)], 0.05, RUST_DARK, "paint", sides=6)
    # (the boot: a dark hole, its lid up against the sky)
    m.box((1.02, 0.07, 1.56), (-2.02, 1.16, 0), PLUM, "toy", bevel=0.02)
    with m.moved((-1.46, 1.22, 0), (0, 0, -78)):
        m.box((1.16, 0.09, 1.70), (-0.60, 0, 0), body, "paint", bevel=0.04)
        m.box((0.9, 0.03, 1.4), (-0.60, -0.02, 0), m.tone(RUST, 0.05), "paint", bevel=0.01)
    # (the driver's door, open)
    m.box((1.0, 0.56, 0.04), (0.50, 0.60, 1.0), PLUM, "toy", bevel=0.01)
    with m.moved((1.06, 0.56, 1.03), (0, 62, 0)):
        m.box((1.04, 0.66, 0.10), (-0.53, 0, 0), door, "paint", bevel=0.04)
        m.tube([(-1.0, 0.64, 0), (-0.94, 1.18, -0.02), (-0.3, 1.24, -0.02), (-0.04, 0.64, 0)], 0.04, door, "paint", sides=6)
    patch(m, 0.7, 0.42, (-0.9, 0.96, 1.01), RUST)
    patch(m, 0.5, 0.3, (1.7, 0.92, 1.0), m.tone(CREAM), (0, 0, 10))
    patch(m, 0.8, 0.4, (-0.3, 0.98, -1.01), RUST_DARK, (0, 180, 0))


@find("wreck", "Free Parking")
def nose_dive(m, site):
    """A fat aqua saloon that drove up a rock and stayed there, standing on its tail. Its luggage went on without it."""
    with m.moved((-1.6, 2.75, -0.1), (0, 12, 68)), scaled(m, 1.2):
        with m.dented((2.4, 0.8, 0.5), 0.9, deep=0.22, way=(-1, 0.2, -0.3)):
            _sedan(m, AQUA, CREAM, door=BRICK, wing=BRICK)
        solid_here(m, (5.1, 0.72, 1.9), (-0.15, 0.46, 0))
        solid_here(m, (2.2, 0.66, 1.56), (-0.2, 1.18, 0))
    site.also("nose_dive_rock")
    site.also("nose_dive_bits")
    site.rail((0.62, 4.6, 0.25), (0.6, -0.04, 1.55), (-18, 0, 0))
    site.spot("small", (-0.1, 4.40, -0.2), 20, high=True)            # (up on the rock, level: what flew off the roof)
    site.spot("two_hands", (-0.5, 4.40, -0.65), -30, high=True)
    site.spot("small", (-3.6, 0.26, 2.7), 25)
    site.spot("small", (-2.3, 0, 3.6), -40)
    site.spot("small", (-1.0, 0, 2.9), 0)
    site.spot("two_hands", (-4.7, 0, 1.4), 70)
    site.spot("heavy", (3.4, 0, -0.8), 15)
    site.spot("two_hands", (3.3, 0, 1.6), 70)                    # (on the sand beside it: room for a plank or a can)
    site.lamp((-0.55, 2.42, 0.95))


@bits(shadow=True, sight=SEEN)
def nose_dive_rock(m):
    """The rock it drove up, the sand its tail dug into, the ruts it came by."""
    m.rounds = 2
    m.box((3.3, 2.5, 3.3), (0.35, -0.1, -0.2), ROCK, "rock", (0, 8, 0), bevel=0.35, taper=0.82, wob=0.14)
    m.box((2.3, 2.1, 2.3), (0.15, 2.28, -0.45), ROCK_RED, "rock", (0, -6, 0), bevel=0.42, taper=0.8, wob=0.07, lean=(3, -2))
    m.box((1.5, 0.5, 1.3), (0.6, 4.26, -1.0), ROCK, "rock", (0, 24, 3), bevel=0.2, taper=0.7, wob=0.08)
    m.box((1.2, 0.8, 1.0), (2.5, -0.1, 0.9), ROCK, "rock", (0, 30, 0), bevel=0.22, taper=0.7, wob=0.1)
    ball(m, 2.1, (-3.3, -0.5, 0.2), SAND, "sand", sides=12, rings=5, squash=0.22)
    _ruts(m, [(-3.3, 1.0), (-2.9, 2.6), (-1.9, 4.3), (-0.2, 5.4), (1.2, 5.9)], 1.5)
    _stones(m, [(-4.9, -1.2, 0.34), (-4.4, -2.1, 0.22), (2.9, 2.6, 0.26), (1.6, 3.4, 0.18), (-0.6, -2.6, 0.3), (3.9, -1.9, 0.24)])
    m.solid((2.7, 2.4, 2.7), (0.35, 0, -0.2), (0, 8, 0))
    m.solid((2.0, 2.02, 2.0), (0.15, 2.36, -0.45), (0, -6, 0))
    m.solid((0.9, 0.6, 0.8), (2.5, 0, 0.9), (0, 30, 0))


@bits(shadow=True)
def nose_dive_bits(m):
    """The ladder somebody left against the rock, and a suitcase that burst."""
    with m.moved((0.6, 0, 2.28), (-18, 0, 0)):
        for x in (-0.27, 0.27):
            m.box((0.09, 4.75, 0.07), (x, 0, 0), m.tone(WOOD_PALE), "wood", (0, 0, m.stray(1.0)), bevel=0.015, wob=0.02)
        for k in range(10):
            if k != 6:
                m.box((0.62, 0.06, 0.05), (0, 0.35 + k * 0.46, 0), m.tone(WOOD), "wood", (0, 0, m.stray(5)), bevel=0.012)
    with m.moved((-3.6, 0, 2.7), (0, 25, 0)):
        m.box((0.86, 0.22, 0.58), (0, 0, 0), RED, "paint", bevel=0.05)
        m.box((0.74, 0.05, 0.46), (0, 0.19, 0), m.tone(CREAM), "cloth", bevel=0.02)
        m.box((0.86, 0.60, 0.16), (0, 0.16, -0.40), RED, "paint", (-24, 0, 0), bevel=0.05)
        m.box((0.2, 0.05, 0.05), (0, 0.06, 0.31), CREAM, "paint", bevel=0.01)
    for x, z, turn, color, size in ((-2.3, 3.6, 30, MINT, (0.62, 0.50)), (-4.4, 3.5, -50, YELLOW, (0.5, 0.34)), (-3.0, 4.4, 80, NAVY, (0.36, 0.72)), (-1.0, 2.9, 10, CREAM, (0.44, 0.30))):
        m.box((size[0], 0.045, size[1]), (x, 0, z), color, "cloth", (0, turn, 0), bevel=0.018, wob=0.03)
    m.lathe([(0.20, 0), (0.22, 0.02), (0.14, 0.06), (0.03, 0.07)], (-1.9, 0, 4.2), CREAM, "paint", sides=12)
    m.solid((0.86, 0.22, 0.58), (-3.6, 0, 2.7), (0, 25, 0))


# --- Melon Run -------------------------------------------------------------------------------------

def _pickup(m, body, second):
    """An old pickup with a plank bed; nose to +x, the feet of its wheels on y 0."""
    m.rounds = 2
    m.box((5.0, 0.16, 1.5), (-0.2, 0.50, 0), PLUM, "toy", bevel=0.04)
    m.extrude([(0.95, 0.62), (0.95, 1.22), (1.95, 1.16), (2.36, 0.98), (2.42, 0.62)], 1.5, (0, 0, 0), body, "paint", bevel=0.13)
    with m.dented((0.1, 1.9, 0.5), 1.0, deep=0.32, way=(0, -1, 0)):      # (it landed on its roof)
        m.extrude([(-0.62, 0.60), (-0.66, 1.25), (-0.52, 1.80), (0.50, 1.85), (0.98, 1.25), (0.98, 0.60)], 1.84, (0, 0, 0), body, "paint", bevel=0.13)
        for z in (-1, 1):
            m.extrude([(-0.40, 1.28), (-0.34, 1.66), (0.40, 1.70), (0.76, 1.28)], 0.04, (0, 0, z * 0.915), PLUM, "toy")
    for z in (-1, 1):
        for x in (1.6, -1.75):
            ball(m, 0.62, (x, 0.34, z * 0.70), second, "paint", sides=12, rings=6, squash=0.72)
            _wheel(m, x, 0.48, z * 1.04, z, r=0.48, hub=CREAM)
        m.cyl(0.15, 0.10, (2.40, 0.90, z * 0.52), CREAM, "paint", sides=10, lie="x")
    m.box((0.05, 0.64, 1.5), (1.0, 1.27, 0), PLUM, "toy", (0, 0, 38.7), bevel=0.0)
    m.box((0.06, 0.34, 0.9), (2.42, 0.64, 0), PLUM, "toy", bevel=0.01)
    m.box((0.16, 0.18, 2.0), (2.52, 0.44, 0), CREAM, "paint", (5, 0, 0), bevel=0.05)
    m.cyl(0.05, 2.0, (1.6, 0.48, 0), CAGE, "paint", sides=6, lie="z")
    m.cyl(0.05, 2.0, (-1.75, 0.48, 0), CAGE, "paint", sides=6, lie="z")
    m.cyl(0.18, 0.3, (-1.75, 0.48, 0), CAGE, "paint", sides=8, lie="z")
    m.cyl(0.05, 3.2, (-0.1, 0.48, 0), CAGE, "paint", sides=6, lie="x")
    m.planks((1.9, 2.3, 0.1), (-0.62, 0.66, 0), WOOD, rot=(-90, 90, 0), count=7, uneven=0.022, wonk=0.21)
    for z in (-1, 1):
        m.planks((2.3, 0.62, 0.07), (-1.76, 0.74, z * 0.93), WOOD_PALE, run="x", count=3, uneven=0.043, wonk=0.54, skip=0.12)
        for x in (-2.8, -1.76, -0.72):
            post(m, 0.10, 0.9, (x, 0.70, z * 0.99), WOOD_DARK, lean=(m.rnd.uniform(-3, 3), 0), taper=0.9)
    m.planks((1.8, 0.62, 0.07), (-0.66, 0.74, 0), WOOD_PALE, rot=(0, 90, 0), run="x", count=3, uneven=0.033)
    with m.moved((-2.92, 0.70, 0.9), (0, 0, 0)):
        m.box((0.08, 0.56, 1.8), (-0.04, 0, -0.9), m.tone(WOOD), "wood", (0, -38, 12), bevel=0.02)
    patch(m, 0.6, 0.36, (0.2, 1.0, 0.93), RUST)
    patch(m, 0.5, 0.3, (1.6, 1.0, -0.76), RUST_DARK, (0, 180, 0))


@find("wreck", "Melon Run")
def spilled_load(m, site):
    """A melon man took the bend too fast: his pickup on its roof against the pole, his melons all over the desert."""
    with m.moved((0.0, 2.2, -1.5), (172, 20, 21)), scaled(m, 1.2):
        _pickup(m, ORANGE, (0.78, 0.36, 0.14))
        solid_here(m, (2.5, 0.3, 1.9), (-1.75, 0.46, 0))
        for z in (-1, 1):
            solid_here(m, (2.3, 0.62, 0.12), (-1.76, 0.74, z * 0.93))
        site.spot("two_hands", (0.5, 0.48, 0.1), 20, high=True)
        site.spot("small", (-1.2, 0.44, -0.3), -40, high=True)
    m.solid((2.6, 1.4, 1.8), (0.55, 0.0, -1.45), (0, 20, 0))        # (the cab, upside down: level, so no corner is under the sand)
    with m.moved((3.2, -0.1, -2.5), (0, 0, -12)):
        m.box((0.44, 6.9, 0.44), (0, 0, 0), WOOD_DARK, "wood", bevel=0.06, taper=0.66, wob=0.03, bend=(0.14, 0.08))
        m.box((2.7, 0.22, 0.22), (0, 5.7, 0.17), m.tone(WOOD), "wood", (0, 0, 9), bevel=0.04, sag=0.08)
        for x in (-0.95, 0.9):
            m.cyl(0.10, 0.22, (x, 5.90 + x * 0.16, 0.17), MINT, "paint", sides=8)
        solid_here(m, (0.36, 6.4, 0.36), (0, 0.1, 0))
    # (the sign he did not read: a bend ahead, bent)
    with m.moved((5.0, -0.1, 1.9), (0, -24, -13)):
        m.box((0.22, 4.3, 0.22), (0, 0, 0), WOOD, "wood", bevel=0.04, taper=0.75, bend=(-0.12, 0.05))
        with m.moved((-0.1, 3.5, 0.14), (0, 0, 45 + 9)):
            with m.dented((0.3, 0.3, 0), 0.7, deep=0.18, way=(0, 0, -1)):
                m.box((1.5, 1.5, 0.06), (0, -0.75, 0), YELLOW, "paint", bevel=0.02)
                m.box((1.26, 1.26, 0.03), (0, -0.63, 0.03), m.tone(YELLOW, 0.04), "paint", bevel=0.01)
            with m.moved((0, 0, 0.05), (0, 0, -54)):                                 # (the bend, drawn upright)
                m.box((0.16, 0.5, 0.03), (-0.1, -0.5, 0), PLUM, "paint", bevel=0.01)
                m.box((0.16, 0.5, 0.03), (0.0, -0.06, 0), PLUM, "paint", (0, 0, -38), bevel=0.01)
                m.extrude([(-0.22, 0), (0.22, 0), (0, 0.3)], 0.03, (0.3, 0.3, 0), PLUM, "paint", (0, 0, -38))
        solid_here(m, (0.22, 3.4, 0.22), (0, 0.1, 0))
    m.tube([(3.49, 5.83, -2.36), (2.9, 3.4, -1.9), (2.3, 1.6, -1.0), (2.2, 0.5, 0.0), (2.6, 0.03, 1.0), (3.6, 0.03, 1.6)], 0.025, PLUM, "rubber", sides=5)
    m.tube([(5.30, 5.44, -2.36), (5.45, 3.2, -2.1), (5.4, 1.2, -1.6), (5.0, 0.03, -0.7)], 0.025, PLUM, "rubber", sides=5)
    site.also("spilled_melons")
    site.spot("heavy", (-1.8, 0, -0.8), 30)
    site.spot("small", (-2.6, 0.5, 2.3), 15)
    site.spot("small", (1.3, 0.42, 3.0), -30)
    site.spot("two_hands", (-0.4, 0, 2.6), 60)
    site.spot("small", (4.4, 0, -1.3), 0)
    site.lamp((1.35, 1.34, -0.95))                            # (on the cab's belly, where he looked for what broke)


@bits()
def spilled_melons(m):
    """Melons in a fan from under the bed, some of them burst, and the crates they rode in."""
    m.rounds = 1
    for k in range(17):
        a = math.radians(-155 + k * 9.5 + m.rnd.uniform(-4, 4))
        far = 1.3 + (k * 37 % 11) * 0.28 + m.rnd.uniform(0, 0.4)
        x, z = -1.4 - math.cos(a) * far * 0.9, 0.1 - math.sin(a) * far
        r = m.rnd.uniform(0.20, 0.30)
        if k % 5 == 3:      # (burst: a half shell, its red inside up, and a slice thrown off)
            with m.moved((x, 0, z), (m.rnd.uniform(-20, 20), m.rnd.uniform(0, 180), m.rnd.uniform(-20, 20))):
                m.lathe([(0.02, 0), (r * 0.7, r * 0.25), (r, r * 0.8), (r * 0.96, r * 0.86), (0.02, r * 0.86)], (0, 0, 0), m.tone(GREEN, 0.1), "toy", sides=9)
                m.cyl(r * 0.86, 0.02, (0, r * 0.85, 0), FLESH, "toy", sides=9, bevel=0.0)
            m.box((r * 1.3, 0.05, r * 0.7), (x + 0.5, 0, z + 0.3), FLESH, "toy", (0, m.rnd.uniform(0, 180), 0), bevel=0.02)
        else:
            ball(m, r, (x, -0.02, z), m.tone(GREEN_PALE if k % 4 == 0 else GREEN, 0.1), "toy", sides=9, rings=5, squash=0.9)
    crate(m, (0.8, 0.5, 0.6), (-2.6, 0, 2.3), rot=(0, 15, 0))
    crate(m, (0.8, 0.42, 0.6), (1.3, 0, 3.0), rot=(0, -30, 0))
    with m.moved((0.3, 0, 4.3), (0, 70, 0)):   # (one on its side, its slats sprung)
        crate(m, (0.8, 0.6, 0.5), (0, 0, 0), rot=(0, 0, 0))
        m.box((0.9, 0.04, 0.12), (0.2, 0, 0.5), m.tone(WOOD_PALE), "wood", (0, 25, 0), bevel=0.01)
        m.box((0.8, 0.04, 0.12), (-0.3, 0, 0.8), m.tone(WOOD), "wood", (0, -40, 0), bevel=0.01)
    _ruts(m, [(5.6, 6.2), (4.6, 4.0), (3.2, 2.0), (1.6, 0.4)], 1.5)             # (how he came: off the track, sideways)
    _stones(m, [(4.4, -3.3, 0.3), (5.2, -2.4, 0.2), (-4.6, -2.2, 0.32), (-5.2, 0.6, 0.2), (2.4, 5.2, 0.24)])
    m.solid((0.8, 0.5, 0.6), (-2.6, 0, 2.3), (0, 15, 0))
    m.solid((0.8, 0.42, 0.6), (1.3, 0, 3.0), (0, -30, 0))
    m.solid((0.8, 0.6, 0.5), (0.3, 0, 4.3), (0, 70, 0))


# --- Short Flight ----------------------------------------------------------------------------------

@find("wreck", "Short Flight")
def tail_end(m, site):
    """The back half of a small plane, standing where it came down; a wing lies up against a rock beside it."""
    m.rounds = 2
    with m.moved((-1.6, -0.5, -1.2), (0, -20, 20)):
        with m.dented((0.4, 2.6, 0.8), 0.9, deep=0.22, way=(-0.3, 0, -1)):
            m.lathe([(1.00, 0), (0.98, 1.2), (0.88, 2.6), (0.66, 4.0), (0.42, 5.2), (0.25, 5.9), (0.05, 6.05)], (0, 0, 0), CREAM, "paint", sides=12)
            m.lathe([(0.955, 1.7), (0.92, 2.15)], (0, 0, 0), RED, "paint", sides=12, bevel=0.0)
            m.lathe([(0.90, 2.35), (0.885, 2.55)], (0, 0, 0), NAVY, "paint", sides=12, bevel=0.0)
        for y in (1.0, 1.6, 3.2):
            m.cyl(0.20, 0.10, (0, y, 0.97 - max(0.0, y - 1.2) * 0.14), PLUM, "toy", sides=10, lie="z")
        m.extrude([(0.3, 4.1), (2.1, 5.65), (2.25, 6.25), (1.5, 6.32), (0.3, 5.65)], 0.16, (0, 0, 0), CREAM, "paint", bevel=0.06)
        m.extrude([(1.62, 5.8), (2.34, 5.9), (2.36, 6.34), (1.46, 6.40)], 0.20, (0, 0, 0), RED, "paint", bevel=0.05)
        m.box((0.14, 1.0, 3.9), (0.1, 4.7, 0), CREAM, "paint", (0, 0, -8), bevel=0.05, taper=0.8)
        for z in (-1, 1):
            m.box((0.17, 0.5, 0.5), (0.1, 4.95, z * 1.62), RED, "paint", (0, 0, -8), bevel=0.05)
        patch(m, 0.7, 0.5, (-0.3, 3.9, 0.66), TIN, (-8, 0, 0))
        solid_here(m, (1.6, 3.6, 1.6), (0, 0.2, 0))
        solid_here(m, (0.7, 1.8, 0.7), (0, 3.8, 0))
    ball(m, 2.4, (-1.3, -0.5, -1.2), SAND, "sand", sides=14, rings=6, squash=0.26)
    # (the rock, and the wing that lies up against it: walk up it)
    m.box((1.9, 1.5, 1.7), (0.9, -0.1, 1.6), ROCK, "rock", (0, 25, 0), bevel=0.3, taper=0.7, wob=0.12)
    m.box((1.0, 0.7, 1.0), (-0.4, -0.1, 2.5), ROCK_RED, "rock", (0, -15, 0), bevel=0.2, taper=0.7, wob=0.1)
    m.solid((1.5, 1.3, 1.4), (0.9, 0, 1.6), (0, 25, 0))
    m.solid((0.8, 0.56, 0.8), (-0.4, 0, 2.5), (0, -15, 0))
    with m.moved((5.6, -0.12, 2.6), (0, -8, -17.5)):
        m.box((5.6, 0.24, 1.7), (-2.8, 0, 0), CREAM, "paint", bevel=0.09, wob=0.03)
        m.box((0.9, 0.26, 1.72), (-0.45, -0.005, 0), RED, "paint", bevel=0.09)
        m.box((1.5, 0.06, 0.5), (-3.2, 0.2, -0.58), m.tone(TIN), "paint", (0, 0, 0), bevel=0.02)
        for k in range(5):
            m.box((0.5, 0.05, 0.9), (-5.3 + m.rnd.uniform(-0.1, 0.1), 0.10 + k * 0.03, -0.6 + k * 0.3), m.tone(TIN), "paint", (m.rnd.uniform(-14, 14), m.rnd.uniform(-25, 25), m.rnd.uniform(-20, 30)), bevel=0.01)
        patch(m, 0.8, 0.5, (-1.9, 0.25, 0.2), TIN, (-90, 30, 0))
        solid_here(m, (5.6, 0.24, 1.7), (-2.8, 0, 0))
        site.spot("two_hands", (-5.0, 0.26, 0.1), 40, high=True)
        site.lamp((-5.25, 0.25, 0.55))                            # (on the wing's high end, over the rock)
    site.also("chute_cactus", (3.6, 0, -2.6), (0, -25, 0))
    site.also("last_seat", (-3.9, 0, 2.4), (0, 35, 0))
    site.spot("small", (-3.68, 0.83, 2.61), 35)
    site.spot("small", (-0.4, 0.60, 2.5), 0)
    site.spot("two_hands", (3.2, 0, -0.6), -20)
    site.spot("heavy", (2.4, 0, 3.9), 10)
    site.spot("small", (-2.9, 0, 3.6), 80)
    _ruts(m, [(-0.6, -2.6), (1.6, -3.8), (3.6, -4.6), (4.9, -4.9)], 1.9, wide=0.6)    # (the furrow it ploughed coming down)
    _stones(m, [(2.2, -2.6, 0.3), (4.6, -3.9, 0.22), (-4.6, -0.8, 0.34), (-5.2, 0.3, 0.2), (4.9, 4.6, 0.26), (-1.9, 5.0, 0.2)])
    for x, z in ((1.2, -3.3), (3.3, -4.4), (5.0, 0.6)):                               # (what came off on the way)
        m.box((m.uneven(0.8, 0.3), 0.05, m.uneven(0.5, 0.3)), (x, 0, z), m.tone(TIN), "paint", (m.stray(8), m.stray(90), m.stray(10)), bevel=0.015)
    site.spot("two_hands", (-3.6, 0, 1.2), 60)                    # (on the sand beside it: room for a plank or a can)


@piece("finds")
def chute_cactus(m):
    """A saguaro that caught the parachute."""
    m.rounds = 2
    m.lathe([(0.34, 0), (0.38, 0.6), (0.36, 2.8), (0.30, 3.5), (0.12, 3.8)], (0, 0, 0), CACTUS, "toy", (0, 0, 3), sides=10)
    m.tube([(0.2, 1.5, 0), (0.95, 1.6, 0), (1.1, 2.0, 0), (1.08, 2.7, 0)], 0.22, CACTUS, "toy", sides=8)
    m.tube([(-0.2, 1.1, 0), (-0.85, 1.2, 0.1), (-0.98, 1.6, 0.1), (-0.95, 2.0, 0.1)], 0.20, CACTUS, "toy", sides=8)
    # (the canopy, limp over its top like a sheet over a ghost, in gores of two colours)
    n = 10
    for k in range(n):
        a, b = math.tau * k / n, math.tau * (k + 1) / n
        hem = -2.2 - 0.35 * ((k * 3) % 4)
        ring = [(0.12, 0.0), (0.55, -0.32), (0.82, -1.3), (0.90 + 0.14 * (k % 2), hem)]
        verts, faces = [], []
        for r, y in ring:
            for q, drop in ((r, 0.0), (max(0.02, r - 0.05), -0.04)):
                verts += [(math.cos(a) * q, y + drop, -math.sin(a) * q), (math.cos(b) * q, y + drop, -math.sin(b) * q)]
        for j in range(len(ring) - 1):
            u, low = j * 4, (j + 1) * 4
            faces += [(low, low + 1, u + 1, u), (u + 2, u + 3, low + 3, low + 2)]
        last = (len(ring) - 1) * 4
        faces.append((last + 2, last + 3, last + 1, last))
        m._part(verts, faces, (0.12, 3.86, 0.0), ORANGE if k % 2 else WHITE, "cloth", (5, 0, -7), 0.0)
    for x, z in ((1.0, 0.6), (0.9, -0.5), (-0.6, 0.9), (0.2, 1.0)):
        rope(m, [(x, 1.5, z), (x * 1.25, 0.8, z * 1.2), (1.6, 0.08, 1.5)], 0.015)
    m.box((0.5, 0.14, 0.4), (1.6, 0, 1.5), NAVY, "cloth", (0, 30, 0), bevel=0.04)
    m.solid_round(0.36, 3.4)


@bits(shadow=True)
def last_seat(m):
    """He kept his seat belt on. Looks to +z."""
    m.rounds = 2
    m.box((0.74, 0.34, 0.70), (0, 0.16, 0), NAVY, "cloth", bevel=0.08)
    m.box((0.72, 1.05, 0.22), (0, 0.30, -0.36), NAVY, "cloth", (-12, 0, 0), bevel=0.08)
    for x in (-0.33, 0.33):
        m.box((0.08, 0.22, 0.6), (x, 0, 0), CAGE, "paint", bevel=0.02)
        m.box((0.09, 0.07, 0.56), (x * 1.22, 0.66, 0.02), CREAM, "paint", bevel=0.02)
    # (the passenger)
    _skull(m, (0.02, 1.22, -0.12), 0.19, (14, -12, 6))
    m.cyl(0.035, 0.62, (0, 0.56, -0.18), BONE, "toy", (-10, 0, 0), sides=6)
    for k in range(3):
        m.lathe([(0.20 - k * 0.02, 0), (0.22 - k * 0.02, 0.03), (0.20 - k * 0.02, 0.06)], (0, 0.78 + k * 0.12, -0.14), BONE, "toy", (-10, 0, 0), sides=8)
    for x in (-1, 1):
        bone(m, 0.46, (x * 0.20, 0.50, 0.14), (0, 90, 0))
        bone(m, 0.44, (x * 0.20, 0.06, 0.42), (0, 0, 80))
        bone(m, 0.34, (x * 0.30, 0.80, -0.06), (0, 0, 70 * x))
        bone(m, 0.32, (x * 0.24, 0.62, 0.18), (0, 60 * x, 0))
    m.box((0.5, 0.05, 0.05), (0, 0.60, 0.20), ORANGE, "cloth", bevel=0.01)
    m.box((0.50, 0.20, 0.34), (0.06, 0.62, 0.30), RUST, "paint", (0, 10, 0), bevel=0.04)
    m.solid((0.74, 0.8, 0.7), (0, 0, 0))
    m.solid((0.72, 0.6, 0.2), (0, 0.8, -0.42))


# --- Class Dismissed -------------------------------------------------------------------------------

BUS_AT, BUS_TURN = (-0.6, 0, -0.9), (0, 8, 0)
FLOOR = 0.56


def _bus_wall(m, z, door=None):
    """One long side: a panel below, posts between the windows, a strip above. door: (x from, x to) left open."""
    far = 1.45 if door else 3.0
    m.box((far + 3.0, 0.94, 0.14), ((far - 3.0) / 2, FLOOR, z), m.tone(YELLOW, 0.04), "paint", bevel=0.04)
    for y in (0.82, 1.22):
        m.box((far + 3.02, 0.10, 0.03), ((far - 3.0) / 2, y, z + (0.08 if z > 0 else -0.08)), PLUM, "paint", bevel=0.01)
    m.box((6.0, 0.33, 0.14), (0, 2.34, z), m.tone(YELLOW, 0.04), "paint", bevel=0.04)
    for x in (-2.96, -2.0, -1.0, 0.0, 1.0) + ((1.37,) if door else (2.0, 2.96)):
        m.box((0.26, 0.86, 0.14), (x, 1.49, z), m.tone(YELLOW, 0.05), "paint", bevel=0.04)
    if door:
        m.box((0.26, 0.94, 0.14), (door[0] - 0.08, FLOOR, z), YELLOW, "paint", bevel=0.04)
        m.box((0.26, 1.80, 0.14), (2.87, FLOOR, z), m.tone(YELLOW, 0.04), "paint", bevel=0.04)


@find("wreck", "Class Dismissed")
def school_bus(m, site):
    """A short school bus on blocks. Somebody lived in it: washing on the line, a chair on the roof, the stove still in."""
    m.rounds = 1
    with m.moved(BUS_AT, BUS_TURN):
        with m.crooked((7.3, 3.0, 2.4), lean=(1.2, -2.2), sag=0.09, twist=2.5):
            m.box((6.0, 0.16, 2.4), (0, FLOOR - 0.15, 0), m.tone(YELLOW, 0.05), "paint", bevel=0.04)
            _bus_wall(m, -1.15)
            _bus_wall(m, 1.15, door=(1.45, 2.75))
            m.box((0.10, 0.94, 2.3), (2.95, FLOOR, 0), YELLOW, "paint", bevel=0.03)                 # (the front)
            m.box((0.10, 0.33, 2.3), (2.95, 2.34, 0), YELLOW, "paint", bevel=0.03)
            for z in (-1.08, 0.0, 1.08):
                m.box((0.14, 0.86, 0.24), (2.95, 1.49, z), YELLOW, "paint", bevel=0.04)
            m.box((0.34, 0.26, 2.0), (2.74, 0.92, 0), CAGE, "paint", bevel=0.05)                   # (the dash, the wheel)
            m.lathe([(0.20, 0), (0.22, 0.03), (0.20, 0.06), (0.17, 0.03)], (2.46, 1.24, -0.55), PLUM, "paint", (0, 0, 62), sides=10)
            m.cyl(0.03, 0.34, (2.60, 1.02, -0.55), PLUM, "paint", (0, 0, 62), sides=6)
            m.box((0.10, 0.33, 2.3), (-2.95, 2.34, 0), YELLOW, "paint", bevel=0.03)                # (the back: open)
            for z in (-1.08, 1.08):
                m.box((0.14, 1.80, 0.24), (-2.95, FLOOR, z), m.tone(YELLOW, 0.05), "paint", bevel=0.04)
            m.extrude([(-1.33, 2.58), (-1.28, 2.84), (-0.75, 3.0), (0.75, 3.0), (1.28, 2.84), (1.33, 2.58)], 6.5, (0, 0, 0), WHITE, "paint", (0, 90, 0), bevel=0.05)
            m.extrude([(2.98, 0.46), (2.98, 1.52), (3.85, 1.50), (4.22, 1.28), (4.28, 0.46)], 1.9, (0, 0, 0), YELLOW, "paint", bevel=0.12)
            m.box((0.06, 0.6, 1.2), (4.27, 0.56, 0), PLUM, "paint", bevel=0.02)
            for z in (-0.72, 0.72):
                m.cyl(0.17, 0.12, (4.24, 1.16, z), CREAM, "paint", sides=10, lie="x")
            m.box((0.18, 0.2, 2.3), (4.36, 0.34, 0), CREAM, "paint", (0, 0, -8), bevel=0.05)
            m.patch(0.9, 0.6, (-1.5, 1.05, 1.21), RUST)
            m.patch(0.7, 0.5, (0.4, 0.98, 1.21), MINT)
            m.patch(1.0, 0.5, (3.6, 1.0, 0.96), RUST_DARK)
            with m.moved((-3.02, FLOOR + 0.02, -1.1), (0, -104, 5)):                              # (its back door, on one hinge)
                m.box((0.08, 1.85, 1.0), (0, 0, 0.5), m.tone(YELLOW, 0.06), "paint", bevel=0.03)
                m.box((0.09, 0.6, 0.6), (0, 0.95, 0.5), PLUM, "paint", bevel=0.01)
            # (on the roof: a stovepipe, an aerial, a chair)
            m.tube([(2.2, 2.85, -0.75), (2.2, 3.7, -0.75), (2.42, 4.1, -0.7), (2.36, 4.7, -0.66), (2.52, 5.3, -0.66)], 0.10, TIN, "paint", sides=7)
            m.lathe([(0.26, 0), (0.04, 0.18)], (2.52, 5.32, -0.66), RUST_DARK, "paint", (6, 0, -8), sides=8)
            m.tube([(-2.5, 2.9, -0.8), (-2.45, 4.6, -0.78)], 0.03, CAGE, "paint", sides=5)
            for y, w in ((4.5, 0.9), (4.2, 0.7), (3.9, 0.5)):
                m.tube([(-2.46, y, -0.78 - w / 2), (-2.46, y + 0.04, -0.78 + w / 2)], 0.02, CAGE, "paint", sides=4)
            with m.moved((-0.2, 3.0, -0.2), (0, 35, 0)):
                for x in (-0.3, 0.3):
                    m.box((0.05, 1.25, 0.06), (x, 0, 0.35), WOOD, "wood", (-52, 0, 0), bevel=0.012)
                    m.box((0.05, 0.9, 0.06), (x, 0, -0.45), WOOD, "wood", (48, 0, 0), bevel=0.012)
                for k in range(5):
                    m.box((0.56, 0.03, 0.2), (0, 0.12 + k * 0.125, 0.18 - k * 0.165), RED if k % 2 else CREAM, "cloth", (-52, 0, 0), bevel=0.01)
            # (on blocks)
            for x in (-2.0, 2.3):
                for z in (-0.85, 0.85):
                    m.box((0.5, 0.42, 0.42), (x, 0, z), m.tone(CONCRETE, 0.06), "paint", (0, m.stray(14), 0), bevel=0.04)
                    m.cyl(0.24, 0.22, (x, 0.44, z * 1.22), RUST_DARK, "paint", sides=10, lie="z")
                m.cyl(0.06, 2.0, (x, 0.44, 0), CAGE, "paint", sides=6, lie="z")
        # (the way in: a box to step on at the door, planks up to the back)
        m.box((0.9, 0.28, 0.6), (2.1, 0, 1.62), m.tone(WOOD_PALE), "wood", (0, 6, 0), bevel=0.03)
        solid_here(m, (0.9, 0.28, 0.6), (2.1, 0, 1.62))
        with m.moved((-3.0, FLOOR - 0.07, -0.25), (0, 0, 18.5)):
            for z in (-0.32, 0.32):
                m.box((1.9, 0.07, 0.6), (-0.95, 0, z), m.tone(WOOD), "wood", (0, m.stray(3), 0), bevel=0.02)
            solid_here(m, (1.9, 0.07, 1.25), (-0.95, 0, 0))
        # (a ladder to the roof)
        with m.moved((-2.3, 0, 2.05), (-15.5, 0, 0)):
            for x in (-0.26, 0.26):
                m.box((0.07, 3.2, 0.08), (x, 0, 0), m.tone(WOOD_PALE), "wood", bevel=0.015)
            for k in range(7):
                m.box((0.6, 0.05, 0.05), (0, 0.3 + k * 0.43, 0), m.tone(WOOD), "wood", (0, 0, m.stray(4)), bevel=0.012)
        site.rail((0.62, 3.0, 0.25), (-2.3, -0.06, 1.66), (-15.5, 8, 0))
        # (the washing)
        m.box((0.14, 2.7, 0.14), (-5.1, -0.1, 1.9), WOOD_DARK, "wood", bevel=0.03, lean=(-5, 3), taper=0.8)
        m.tube([(-3.1, 2.75, 1.15), (-3.8, 2.42, 1.4), (-4.5, 2.36, 1.65), (-5.0, 2.5, 1.86)], 0.015, CANVAS, "cloth", sides=4)
        for x, color, size in ((-3.55, CREAM, (0.5, 0.62)), (-4.15, RED, (0.42, 0.5)), (-4.65, MINT, (0.34, 0.66))):
            m.box((size[0], size[1], 0.03), (x, 2.42 - size[1] - (x + 3.1) * -0.02, 1.3 + (-3.1 - x) * 0.36), color, "cloth", (0, -20, m.stray(5)), bevel=0.01)
        # (his flag: a mast lashed to the back corner, bunting down to the bonnet)
        m.box((0.26, 7.0, 0.26), (-3.25, -0.1, -1.5), WOOD_DARK, "wood", bevel=0.05, lean=(-4, 3), taper=0.6, bend=(0.12, -0.06))
        with m.moved((-3.7, 6.05, -1.18), (0, 14, 6)):
            for k, color in enumerate((RED, CREAM, RED)):
                m.box((1.5 - k * 0.12, 0.27, 0.03), (0.72 - k * 0.06, 0.28 * k, 0), color, "cloth", (0, 0, m.stray(2)), bevel=0.01, sag=0.05)
        line = [(-3.62, 6.0, -1.2), (-1.6, 4.3, -0.6), (0.9, 3.25, -0.1), (3.2, 2.2, 0.3), (4.25, 1.5, 0.5)]
        m.tube(line, 0.015, CANVAS, "cloth", sides=4)
        for k in range(1, 12):
            t = k / 12 * (len(line) - 1)
            a, b = line[int(t)], line[min(int(t) + 1, len(line) - 1)]
            at = [a[i] + (b[i] - a[i]) * (t - int(t)) for i in range(3)]
            m.extrude([(-0.14, 0), (0.14, 0), (0, -0.34)], 0.025, (at[0], at[1], at[2]), (RED, MINT, CREAM, ORANGE)[k % 4], "cloth", (0, 12, m.stray(10)))
        solid_here(m, (0.14, 2.5, 0.14), (-5.1, 0, 1.9))
        solid_here(m, (0.24, 6.6, 0.24), (-3.4, 0, -1.42))
        solid_here(m, (6.0, 0.16, 2.4), (0, FLOOR - 0.15, 0))
        solid_here(m, (6.0, 2.1, 0.12), (0, FLOOR, -1.15))
        solid_here(m, (4.5, 2.1, 0.12), (-0.75, FLOOR, 1.15))
        solid_here(m, (0.25, 2.1, 0.12), (2.875, FLOOR, 1.15))
        solid_here(m, (0.12, 2.1, 2.3), (2.95, FLOOR, 0))
        solid_here(m, (6.3, 0.34, 2.56), (0, 2.64, 0))
        solid_here(m, (1.3, 1.0, 1.9), (3.62, 0.46, 0))
        solid_here(m, (0.34, 0.26, 2.0), (2.74, 0.92, 0))
        site.spot("two_hands", (-1.6, FLOOR + 0.48, -0.68), 90)
        site.spot("small", (-0.6, 1.37, -0.95), 0)
        site.spot("small", (0.52, FLOOR + 0.47, -0.65), 0)
        site.spot("small", (-0.6, FLOOR + 0.47, 0.72), 30)
        site.spot("small", (2.72, 1.20, 0.45), -20)
        site.spot("two_hands", (-1.2, 3.05, 0.25), 80, high=True)
        site.spot("heavy", (-4.3, 0, -1.6), 20)
        site.lamp((1.58, 1.9, 1.3))                              # (hung under the roof's edge, by the door)
    site.also("school_bus_inside", BUS_AT, BUS_TURN)
    site.spot("two_hands", (2.5, 0, 3.6), 15)                    # (on the sand beside it: room for a plank or a can)


@bits()
def school_bus_inside(m):
    """How he lived in it: a bed, the last seat, a stove, a shelf, curtains."""
    m.rounds = 1
    m.box((1.95, 0.30, 0.82), (-1.95, FLOOR, -0.68), m.tone(WOOD), "wood", bevel=0.03)
    m.box((1.9, 0.16, 0.78), (-1.95, FLOOR + 0.30, -0.68), CREAM, "cloth", bevel=0.05)
    m.box((1.0, 0.07, 0.82), (-1.5, FLOOR + 0.44, -0.68), RED, "cloth", (0, 3, 0), bevel=0.03)
    m.box((0.36, 0.12, 0.6), (-2.7, FLOOR + 0.45, -0.68), WHITE, "cloth", (0, -6, 0), bevel=0.05)
    m.box((0.46, 0.46, 0.92), (0.52, FLOOR, -0.65), MINT, "cloth", bevel=0.07)
    m.box((0.12, 0.62, 0.92), (0.26, FLOOR + 0.42, -0.65), MINT, "cloth", (0, 0, 8), bevel=0.05)
    drum(m, (2.2, FLOOR + 0.12, -0.75), RUST_DARK, r=0.26, h=0.6)
    for x, z in ((2.02, -0.9), (2.38, -0.9), (2.2, -0.56)):
        m.cyl(0.03, 0.14, (x, FLOOR, z), CAGE, "paint", sides=5)
    m.box((0.2, 0.18, 0.03), (2.2, FLOOR + 0.3, -0.49), ORANGE, "paint", bevel=0.01)
    m.tube([(2.2, FLOOR + 0.7, -0.75), (2.2, 2.66, -0.75)], 0.085, TIN, "paint", sides=7)
    m.box((1.4, 0.05, 0.28), (-0.6, 1.30, -0.95), m.tone(WOOD_PALE), "wood", bevel=0.012, sag=0.03)
    for x in (-1.1, -0.1):
        m.box((0.05, 0.2, 0.22), (x, 1.10, -0.97), WOOD_DARK, "wood", bevel=0.01)
    crate(m, (0.6, 0.45, 0.5), (-0.6, FLOOR, 0.72), rot=(0, 10, 0))
    m.box((1.5, 0.02, 0.9), (0.6, FLOOR, 0.3), NAVY, "cloth", (0, 12, 0), bevel=0.008)
    for x, z, color in ((-1.5, -1.08, RED), (-0.5, -1.08, RED), (0.5, 1.08, MINT), (-2.5, 1.08, MINT)):
        m.box((0.42, 0.86, 0.04), (x - 0.25, 1.50, z), m.tone(color), "cloth", (0, 0, m.stray(3)), bevel=0.015)
    _ruts(m, [(4.4, 0.2), (5.0, 2.2), (5.5, 5.2)], 1.6)                               # (where it was towed in)
    _stones(m, [(4.6, -1.3, 0.24), (-4.4, 3.4, 0.3), (-3.2, 4.4, 0.2), (1.2, 3.9, 0.22)], mat="sand")
    m.solid((1.95, 0.5, 0.82), (-1.95, FLOOR, -0.68))
    m.solid((0.5, 0.46, 0.92), (0.45, FLOOR, -0.65))
    m.solid((0.5, 0.7, 0.5), (2.2, FLOOR, -0.75))
    m.solid((1.4, 0.05, 0.28), (-0.6, 1.30, -0.95))
    m.solid((0.6, 0.45, 0.5), (-0.6, FLOOR, 0.72), (0, 10, 0))


# --- Low Tide --------------------------------------------------------------------------------------

BOAT_AT, BOAT_TURN = (0.3, 0, -1.0), (0, 14, 0)
DECK = 1.45
HULL = [(-3.6, 1.05, 0.30, 1.80), (-2.6, 1.25, 0.12, 1.72), (-1.0, 1.38, 0.0, 1.66), (0.8, 1.32, 0.02, 1.68),
        (2.2, 1.02, 0.18, 1.82), (3.3, 0.52, 0.50, 2.05), (4.0, 0.05, 1.00, 2.30)]      # (x, half its beam, its keel, its rail)


def _hull(m, low, high):
    """A fishing boat's hull, bow to +x: the bottom in one colour up to the water line, the boards above it in another."""
    rows = []
    for x, b, k, s in HULL:
        water = k + (s - k) * 0.5
        rows.append([(x, k, 0.03), (x, k + (water - k) * 0.4, b * 0.6), (x, water, b * 0.94), (x, s, b), (x, s, max(0.02, b - 0.09)), (x, DECK - 0.05, max(0.02, b * 0.95 - 0.09))])
    for color, rings in ((low, (0, 1, 2)), (high, (2, 3, 4, 5))):
        verts, faces = [], []
        n = len(rings)
        for side in (1, -1):
            first = len(verts)
            for row in rows:
                verts += [(row[r][0], row[r][1], row[r][2] * side) for r in rings]
            for i in range(len(rows) - 1):
                for j in range(n - 1):
                    a, b, c, d = first + i * n + j, first + (i + 1) * n + j, first + (i + 1) * n + j + 1, first + i * n + j + 1
                    faces.append((a, b, c, d) if side > 0 else (a, d, c, b))
        m._part(verts, faces, (0, 0, 0), color, "paint", (0, 0, 0), 0.0)
    stern = rows[0][:4]
    m._part([(x, y, z) for x, y, z in stern] + [(x, y, -z) for x, y, z in reversed(stern)], [tuple(range(8))], (0, 0, 0), high, "paint", (0, 0, 0), 0.0)
    m.box((0.09, 0.42, 2.0), (-3.56, DECK - 0.05, 0), high, "paint", bevel=0.02)
    deck = [(x, max(0.02, b * 0.95 - 0.08)) for x, b, k, s in HULL]
    m.extrude(deck + [(x, -z) for x, z in reversed(deck)], 0.1, (0, DECK - 0.1, 0), WOOD_PALE, "wood", along="y")


@find("wreck", "Low Tide")
def desert_boat(m, site):
    """A fishing boat, high and dry and a long way from any water. He is still fishing."""
    m.rounds = 1
    with m.moved(BOAT_AT, BOAT_TURN):
        with m.crooked((7.6, 3.6, 2.8), lean=(0, 8), sag=0.14):
            _hull(m, BRICK, CREAM)
            for x, z in ((0.8, 1.27), (-1.0, 1.33)):
                m.cyl(0.17, 0.07, (x, 1.22, z), PLUM, "paint", sides=10, lie="z")
            patch(m, 0.7, 0.4, (-2.3, 1.05, 1.2), RUST)
            patch(m, 0.5, 0.34, (2.0, 1.3, 1.02), AQUA, (0, 14, 0))
            # (the wheelhouse: open at the back)
            for z in (-0.95, 0.95):
                m.box((1.8, 0.95, 0.08), (-0.4, DECK, z), m.tone(CREAM, 0.05), "paint", bevel=0.03)
                for x in (-1.26, -0.4, 0.46):
                    m.box((0.12, 1.2, 0.1), (x, DECK + 0.93, z), m.tone(CREAM, 0.05), "paint", bevel=0.02)
                m.box((1.9, 0.14, 0.1), (-0.4, DECK + 2.0, z), CREAM, "paint", bevel=0.02)
            m.box((0.08, 0.95, 1.9), (0.5, DECK, 0), m.tone(CREAM, 0.05), "paint", bevel=0.03)
            for z in (-0.9, 0.0, 0.9):
                m.box((0.1, 1.2, 0.12), (0.5, DECK + 0.93, z), CREAM, "paint", bevel=0.02)
            m.box((2.5, 0.14, 2.3), (-0.5, DECK + 2.12, 0), AQUA, "paint", (0, 0, -3), bevel=0.05, sag=0.09)
            m.box((0.3, 0.06, 1.7), (0.3, DECK + 0.9, 0), m.tone(WOOD), "wood", bevel=0.012)
            m.lathe([(0.26, 0), (0.30, 0.03), (0.26, 0.06), (0.22, 0.03), (0.26, 0)], (0.05, DECK + 1.3, -0.35), PLUM, "paint", (0, 0, 62), sides=10)
            m.cyl(0.03, 0.4, (0.25, DECK + 1.18, -0.35), PLUM, "paint", (0, 0, 62), sides=6)
            # (the mast, what is left of the sail, a rag at the top)
            m.box((0.22, 5.9, 0.22), (1.75, DECK - 0.1, 0), WOOD_DARK, "wood", bevel=0.04, taper=0.55, lean=(3, 0), bend=(0.1, 0.0))
            m.box((3.0, 0.13, 0.13), (0.6, 5.25, 0.14), m.tone(WOOD), "wood", (0, 0, -11), bevel=0.03, sag=0.08)
            for k, (x, long, color) in enumerate(((1.4, 1.1, CREAM), (0.75, 1.5, CANVAS), (0.1, 0.8, CREAM), (-0.5, 1.25, CANVAS))):
                m.box((0.56, long, 0.03), (x, 5.3 + (x - 0.6) * 0.19 - long, 0.14), m.tone(color, 0.05), "cloth", (0, 0, m.stray(6)), bevel=0.01, taper=0.8)
            m.box((0.9, 0.5, 0.03), (2.6, 6.55, 0), RED, "cloth", (0, 0, -8), bevel=0.01, sag=0.06)
            rope(m, [(2.05, 7.2, 0), (3.2, 4.2, 0), (3.95, 2.3, 0)], 0.02)
            rope(m, [(2.05, 7.2, 0), (-1.0, 4.8, 0), (-3.55, 1.85, 0)], 0.02)
            for k in range(1, 8):
                m.extrude([(-0.13, 0), (0.13, 0), (0, -0.3)], 0.025, (2.05 - k * 0.62, 7.2 - k * 0.6, 0), (RED, MINT, CREAM, ORANGE)[k % 4], "cloth", (0, m.stray(20), m.stray(10)))
            # (his chair in the stern, his rod over the side)
            with m.moved((-2.5, DECK, -0.1), (0, 15, 0)):
                for x in (-0.3, 0.3):
                    m.box((0.05, 1.25, 0.06), (x, 0, 0.35), WOOD, "wood", (-52, 0, 0), bevel=0.012)
                    m.box((0.05, 0.9, 0.06), (x, 0, -0.45), WOOD, "wood", (48, 0, 0), bevel=0.012)
                for k in range(5):
                    m.box((0.56, 0.03, 0.2), (0, 0.12 + k * 0.125, 0.18 - k * 0.165), ORANGE if k % 2 else CREAM, "cloth", (-52, 0, 0), bevel=0.01)
            m.tube([(-2.5, DECK + 0.5, 0.4), (-2.55, 2.75, 1.9), (-2.6, 3.2, 2.75)], 0.025, WOOD_DARK, "wood", sides=5)
            m.tube([(-2.6, 3.2, 2.75), (-2.6, 0.03, 3.2)], 0.012, CREAM, "cloth", sides=4)
            tyre(m, (-0.4, 0.95, 1.42), (97, 0, 0), r=0.36, wide=0.2)
            tyre(m, (2.5, 1.2, 1.0), (97, 14, 0), r=0.36, wide=0.2)
        solid_here(m, (6.0, DECK - 0.15, 2.0), (-0.4, 0.15, 0.15))
        solid_here(m, (0.9, 0.8, 0.8), (3.2, 0.6, 0.15))
        for z in (-0.95, 0.95):
            solid_here(m, (1.8, 2.1, 0.12), (-0.4, DECK, z + 0.33))
        solid_here(m, (0.12, 2.1, 2.0), (0.5, DECK, 0.33))
        solid_here(m, (2.4, 0.14, 2.3), (-0.5, DECK + 2.12, 0.5))
        solid_here(m, (0.3, 0.06, 1.7), (0.3, DECK + 0.9, 0.33))
        round_here(m, 0.14, 2.6, (1.78, DECK, 0.38))
        site.rail((0.62, 2.3, 0.25), (-1.6, -0.06, 1.90), (-18, 14, 0))
        site.spot("small", (0.3, DECK + 0.98, 0.7), 0, high=True)
        site.spot("small", (-0.5, DECK + 0.02, 0.3), 30, high=True)
        site.spot("two_hands", (-2.6, DECK + 0.02, 0.75), 0, high=True)
        site.spot("small", (2.6, DECK + 0.02, 0.2), -20, high=True)
        site.spot("two_hands", (-0.5, 0, 3.6), 80)
        site.spot("heavy", (2.9, 0, 3.2), 10)
        site.spot("small", (-4.4, 0, 2.4), 0)
        site.lamp((1.2, 1.71, 1.43))                               # (on the rail, the side people come from)
    site.also("desert_boat_bits", BOAT_AT, BOAT_TURN)


@bits(shadow=True)
def desert_boat_bits(m):
    """What holds it up and what he threw out: the props, the ladder, the anchor on its chain, the furrow its keel cut."""
    m.rounds = 1
    ball(m, 2.6, (-0.4, -0.55, 0.1), SAND, "sand", sides=12, rings=5, squash=0.18)
    post(m, 0.17, 1.75, (0.3, -0.1, 2.15), WOOD_DARK, lean=(3, -24))
    post(m, 0.15, 1.9, (2.9, -0.1, 1.7), WOOD, lean=(-4, -22))
    post(m, 0.17, 1.75, (-0.6, -0.1, -1.95), WOOD_DARK, lean=(-3, 25))
    post(m, 0.16, 1.3, (3.5, -0.1, 0.1), WOOD, lean=(6, 0))
    with m.moved((-1.6, 0, 2.25), (-18, 0, 0)):
        for x in (-0.27, 0.27):
            m.box((0.08, 2.4, 0.07), (x, 0, 0), m.tone(WOOD_PALE), "wood", (0, 0, m.stray(1.5)), bevel=0.015)
        for k in range(5):
            m.box((0.62, 0.06, 0.05), (0, 0.3 + k * 0.44, 0), m.tone(WOOD), "wood", (0, 0, m.stray(5)), bevel=0.012)
    # (the anchor, thrown out on its chain; it did not hold either)
    m.tube([(3.95, 2.2, 0.3), (4.2, 1.0, 0.9), (4.3, 0.07, 1.6), (4.5, 0.05, 2.4)], 0.04, CAGE, "paint", sides=5)
    with m.moved((4.5, 0.06, 2.4), (8, -60, 0)), scaled(m, 1.4):
        m.box((0.09, 0.09, 0.95), (0, 0, 0.47), CAGE, "paint", bevel=0.02)
        m.tube([(-0.42, 0.05, 0.62), (-0.3, 0.05, 0.86), (0, 0.05, 0.96), (0.3, 0.05, 0.86), (0.42, 0.05, 0.62)], 0.05, CAGE, "paint", sides=5)
        for x in (-1, 1):
            m.box((0.2, 0.05, 0.22), (x * 0.42, 0.02, 0.6), CAGE, "paint", (0, x * 25, 0), bevel=0.015)
        m.box((0.07, 0.56, 0.07), (0, -0.1, 0.06), CAGE, "paint", (0, 0, 14), bevel=0.02)
    # (what he has caught)
    m.lathe([(0.02, 0), (0.09, 0.02), (0.09, 0.14), (0.02, 0.16)], (-2.6, 0, 3.2), TIN, "paint", (70, 20, 0), sides=7)
    for x, turn in ((-4.5, 4), (-5.5, -9)):
        m.box((1.5, 0.03, m.uneven(0.6, 0.15)), (x, -0.008, 0.05 + (x + 5.0) * 0.12), m.tone(RUT, 0.05), "sand", (0, turn, 0), bevel=0.012, wob=0.03)
    _stones(m, [(4.9, -1.2, 0.3), (5.4, 0.2, 0.2), (-3.6, 3.3, 0.26), (1.2, 4.3, 0.2), (-4.9, -1.6, 0.3), (0.9, -2.9, 0.24)])
    m.solid((0.2, 1.3, 0.2), (0.3, 0, 2.0))
    m.solid((0.2, 1.3, 0.2), (-0.6, 0, -1.8))


# --- The boards at the road ---------------------------------------------------------------------------

@sign()
def nose_dive_sign(m):
    top = arrow_board(m, ["PARKING", "GOOD VIEW"], AQUA, CREAM, second=BRICK)
    tyre(m, (0, top - 0.12, -0.14), (90, 0, 0), r=0.55, wide=0.28, hub=CREAM)             # (a wheel that did not make it up)


@sign()
def spilled_load_sign(m):
    top = arrow_board(m, ["MELONS", "FREE NOW"], GREEN, CREAM, second=FLESH)
    ball(m, 0.46, (0, top - 0.1, 0), GREEN, "toy", sides=10, rings=6, squash=0.9, rot=(0, 0, 12))     # (one on a spike)
    m.extrude([(0, 0), (0.5, 0.16), (0.42, 0.42)], 0.07, (0.05, top + 0.36, 0.1), FLESH, "toy", (0, 30, 0), bevel=0.02)


@sign()
def tail_end_sign(m):
    top = arrow_board(m, ["AIRPORT", "SORT OF"], CREAM, RED)
    with m.moved((0, top + 0.02, 0), (0, 25, -32)):                                       # (a little plane, coming down)
        m.lathe([(0.05, 0), (0.2, 0.25), (0.22, 0.8), (0.1, 1.5), (0.03, 1.6)], (0, 0, 0), CREAM, "paint", (0, 0, -90), sides=8)
        m.box((0.36, 0.06, 1.9), (0.62, -0.03, 0), RED, "paint", bevel=0.02, taper=0.9)
        m.box((0.24, 0.05, 0.7), (1.5, -0.02, 0), RED, "paint", bevel=0.02)
        m.box((0.3, 0.36, 0.05), (1.48, 0.0, 0), CREAM, "paint", (0, 0, -20), bevel=0.02)
        m.box((0.05, 0.7, 0.12), (-0.02, -0.35, 0), PLUM, "paint", (30, 0, 0), bevel=0.01)


@sign()
def school_bus_sign(m):
    top = arrow_board(m, ["SCHOOL", "IS OUT"], YELLOW, PLUM)
    m.box((0.14, 0.14, 1.1), (0, top - 0.3, 0.35), WOOD, "wood", bevel=0.03)                    # (the bell, for nobody)
    m.lathe([(0.34, 0), (0.30, 0.06), (0.2, 0.32), (0.12, 0.44), (0.03, 0.47)], (0, top - 0.82, 0.78), ORANGE, "paint", sides=10)
    m.cyl(0.07, 0.1, (0, top - 0.9, 0.78), PLUM, "paint", sides=6)


@sign()
def desert_boat_sign(m):
    top = arrow_board(m, ["SEA VIEW", "SOON"], NAVY, CREAM, second=AQUA)
    with m.moved((0, top - 0.5, 0.2), (90, 0, 0)):                                              # (a life ring, in case)
        m.lathe([(0.30, 0), (0.42, 0.11), (0.54, 0), (0.42, -0.11), (0.30, 0)], (0, 0, 0), ORANGE, "paint", sides=12)
        for k in range(4):
            m.box((0.3, 0.26, 0.12), (math.cos(k * math.tau / 4 + 0.6) * 0.42, -0.13, math.sin(k * math.tau / 4 + 0.6) * 0.42), CREAM, "paint", (0, -math.degrees(k * math.tau / 4 + 0.6), 0), bevel=0.04)
