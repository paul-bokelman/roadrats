"""Camps: where somebody lived out here for a while, and what he left."""
import math

from mathutils import Vector

from finds import *  # noqa: F403
from finds import bits, find

SOOT = (0.30, 0.26, 0.30)
FOIL = (0.80, 0.82, 0.86)
TENT_RED = (0.80, 0.34, 0.25)
BOARD_RED = (0.82, 0.30, 0.24)
HOOD = (0.90, 0.84, 0.70)          # a wagon's canvas after some summers


# --- Tools of this file ------------------------------------------------------------------------------

def cloth(m, outline, depth, at, color, rot=(0, 0, 0), bevel=0.012):
    m.extrude(outline, depth, at, m.tone(color, 0.05), "cloth", rot, bevel)


def sack(m, r, at, color=CANVAS, squash=0.75, rot=(0, 0, 0)):
    ball(m, r, at, m.tone(color), "cloth", sides=10, rings=5, squash=squash, rot=rot)


def stone(m, r, at, color=ROCK, squash=0.7):
    ball(m, r, at, m.tone(color, 0.1), "rock", sides=7, rings=4, squash=squash, rot=(m.rnd.uniform(-12, 12), m.rnd.uniform(0, 180), m.rnd.uniform(-12, 12)))


TRODDEN = (0.70, 0.50, 0.36)       # sand that feet and wheels have packed down


def trail(m, points, wide, mat="sand"):
    """Feet or wheels wore this into the ground: a flat strip through the points [(x, z), ...]."""
    for (x0, z0), (x1, z1) in zip(points, points[1:]):               # (a string of worn patches, no two the same: a strip would read as a plank)
        long = math.hypot(x1 - x0, z1 - z0)
        count = max(2, round(long / (wide * 0.62)))
        for k in range(count):
            t = (k + m.rnd.uniform(0.2, 0.8)) / count
            x, z = x0 + (x1 - x0) * t + m.stray(wide * 0.12), z0 + (z1 - z0) * t
            r = min(wide * m.rnd.uniform(0.42, 0.62), 6.4 - abs(x), 6.4 - abs(z))            # (a find's ground is 13 m square)
            if r > 0.1:
                m.lathe([(r, 0.0), (r * 0.82, 0.022)], (x, -0.002, z), m.tone(TRODDEN, 0.04), mat, (0, m.rnd.uniform(0, 60), 0), sides=7)


def ridge_tent(m, deep, half, high, color, patches):
    """A sagging ridge tent, open at +z, its ridge along z and its middle on the ground at 0."""
    knee = (half * 0.55, high * 0.43)
    outer = [(-half, 0), (-knee[0], knee[1]), (0, high), (knee[0], knee[1]), (half, 0)]
    inner = [(half - 0.09, 0), (knee[0] - 0.07, knee[1] - 0.05), (0, high - 0.12), (-knee[0] + 0.07, knee[1] - 0.05), (-half + 0.09, 0)]
    cloth(m, outer + inner, deep, (0, 0, 0), color)
    cloth(m, inner, 0.05, (0, 0, -deep / 2 + 0.08), color, bevel=0.0)
    for side in (-1, 1):       # (the door flaps, pulled aside)
        flap = [(side * (half - 0.08), 0), (side * half * 0.4, 0), (side * 0.06, high - 0.2), (side * (knee[0] - 0.05), knee[1])]
        cloth(m, flap, 0.04, (0, 0, deep / 2 - 0.02), color, (0, side * 9, 0), bevel=0.0)
    post(m, 0.15, high + 0.5, (0.03, 0, deep / 2 + 0.06), WOOD, lean=(4, 5), taper=0.7)
    post(m, 0.15, high + 0.3, (-0.02, 0, -deep / 2 - 0.06), WOOD_DARK, lean=(-6, -5), taper=0.7)
    m.cyl(0.06, deep + 0.6, (0, high - 0.03, 0), m.tone(WOOD), "wood", (2, 0, 0), sides=6, lie="z")
    for side in (-1, 1):
        for z in (deep / 2 + 0.05, -deep / 2 - 0.05):
            peg = (side * (half + 0.7), 0.0, z * 1.2)
            rope(m, [(side * knee[0], knee[1] + 0.05, z * 0.9), (peg[0], 0.12, peg[2])], 0.02)
            post(m, 0.08, 0.3, peg, WOOD_PALE, lean=(side * 20, 0), taper=0.6)
    slope = math.degrees(math.atan2(high, half))
    for side, along, up, w, h, col in patches:      # (side -1 or 1, metres along z, share of the slope, size, colour)
        x = side * half * (1 - up)
        with m.moved((x, high * up, along), (-(90 - slope), side * 90, 0)):
            patch(m, w, h, (0, 0, 0), col, mat="cloth")
    length = math.hypot(half, high)
    for side in (-1, 1):
        solid_here(m, (length, 0.08, deep), (side * half / 2, high / 2, 0), (0, 0, -side * slope), middle=True)


# --- The prospector -------------------------------------------------------------------------------

def _mule(m, site):
    """What is left of his mule, head to +x, still standing under everything he owned."""
    for x, z, lean in ((0.62, 0.2, -3), (0.60, -0.2, 2), (-0.66, 0.2, 3), (-0.70, -0.2, -4)):
        m.cyl(0.06, 0.09, (x, 0, z), m.tone(BONE), "toy", sides=7, top=0.045)
        m.cyl(0.045, 0.52, (x, 0.08, z), BONE, "toy", (0, 0, lean), sides=6)
        ball(m, 0.075, (x - math.sin(math.radians(lean)) * 0.5, 0.54, z), BONE, sides=6, rings=4)
        m.cyl(0.055, 0.56, (x - math.sin(math.radians(lean)) * 0.5, 0.60, z), BONE, "toy", (0, 0, -lean * 2), sides=6, top=0.05)
    m.tube([(-0.86, 1.22, 0), (-0.4, 1.15, 0), (0.25, 1.13, 0), (0.72, 1.24, 0), (0.98, 1.52, 0), (1.12, 1.76, 0)], 0.065, BONE, "toy", sides=6)
    m.tube([(-0.86, 1.22, 0), (-1.02, 1.12, 0.02), (-1.10, 0.84, 0.05), (-1.08, 0.60, 0.04)], 0.022, BONE, "toy", sides=5)      # (tail)
    for k in range(6):
        x = -0.28 + k * 0.17
        deep = 0.50 - abs(k - 2.5) * 0.04
        for side in (-1, 1):
            m.tube([(x, 1.14, 0), (x + 0.02, 1.04, side * 0.24), (x + 0.04, 0.78, side * 0.29), (x + 0.08, 1.14 - deep - 0.06, side * 0.16)], 0.028, BONE, "toy", sides=4)
    m.box((0.30, 0.22, 0.50), (-0.72, 0.98, 0), BONE, "toy", bevel=0.05, taper=0.7)          # (hips, shoulders)
    m.box((0.22, 0.30, 0.44), (0.62, 0.92, 0), BONE, "toy", bevel=0.05, taper=0.7)
    with m.moved((1.10, 1.74, 0), (0, 0, -112)):                                              # (the long head, hung low)
        m.box((0.34, 0.70, 0.30), (0, 0, 0), BONE, "toy", bevel=0.07, taper=0.5)
        m.box((0.14, 0.54, 0.20), (-0.21, 0.10, 0), m.tone(BONE), "toy", (0, 0, 8), bevel=0.03, taper=0.6)
        for side in (-1, 1):
            ball(m, 0.065, (0.04, 0.12, side * 0.13), PLUM, sides=6, rings=4)
    with m.moved((1.02, 1.93, 0), (0, 0, -14)):                                               # (his hat, on the mule)
        m.lathe([(0.34, 0.0), (0.36, 0.02), (0.16, 0.05), (0.15, 0.20), (0.10, 0.24), (0.01, 0.24)], (0, 0, 0), STRAW, "cloth", sides=10)
        m.lathe([(0.158, 0.05), (0.162, 0.10)], (0, 0, 0), RED, "cloth", sides=10)
    # The load: everything, tied on, and leaning.
    m.box((1.20, 0.07, 0.96), (-0.02, 1.19, 0), RED, "cloth", (0, 0, 1), bevel=0.02, wob=0.03)
    for side in (-1, 1):
        crate(m, (0.62, 0.46, 0.26), (-0.05, 0.72, side * 0.56), WOOD_PALE, (0, 0, side * 3))
        rope(m, [(-0.2, 0.76, side * 0.70), (-0.2, 1.22, side * 0.50), (-0.2, 1.30, 0)], 0.018)
    with m.moved((-0.05, 1.26, 0), (0, 4, 4)):
        m.box((1.0, 0.50, 0.78), (0, 0, 0), TEAL, "paint", bevel=0.05, wob=0.02)             # (a trunk)
        m.box((1.04, 0.07, 0.82), (0, 0.36, 0), m.tone(TEAL, 0.12), "paint", bevel=0.02)
        m.box((0.10, 0.12, 0.03), (0, 0.26, 0.40), YELLOW, "paint", bevel=0.01)
        with m.moved((0, 0.50, 0), (0, -8, -6)):
            m.cyl(0.21, 1.05, (0.12, 0.21, 0.16), m.tone(MINT), "cloth", sides=10, lie="x", bevel=0.05)     # (bedrolls)
            m.cyl(0.19, 0.95, (0.06, 0.19, -0.22), m.tone(CANVAS), "cloth", sides=10, lie="x", bevel=0.05)
            sack(m, 0.26, (-0.42, 0.0, 0.0), CARD)
            with m.moved((0.04, 0.40, 0), (0, 14, 7)):
                crate(m, (0.74, 0.44, 0.60), (0, 0, 0), WOOD)
                m.lathe([(0.02, 0.0), (0.16, 0.02), (0.24, 0.07), (0.25, 0.08), (0.17, 0.035), (0.02, 0.02)], (-0.40, 0.14, 0.1), SOOT, "paint", (0, 0, 84), sides=10)   # (a pan, hung on)
                with m.moved((-0.02, 0.44, 0), (0, -20, -7)):
                    sack(m, 0.33, (0.05, 0, 0), CANVAS, 0.8)
                    m.cyl(0.15, 0.36, (-0.30, 0, 0.12), m.tone(ORANGE), "paint", sides=10, bevel=0.03)                 # (a keg)
                    with m.moved((0.05, 0.50, 0), (0, 10, 5)):
                        m.box((0.52, 0.27, 0.36), (0, 0, 0), YELLOW, "paint", bevel=0.04)     # (the strongbox, on top of it all)
                        m.box((0.56, 0.06, 0.40), (0, 0.24, 0), m.tone(YELLOW, 0.1), "paint", bevel=0.02)
        m.cyl(0.028, 2.5, (0.40, 0.1, -0.30), WOOD_DARK, "wood", (0, 0, -9), sides=6)       # (a shovel, stuck through the ropes)
        m.box((0.26, 0.34, 0.04), (0.78, 2.50, -0.30), SOOT, "paint", (0, 0, -9), bevel=0.012, taper=0.8)
        for x in (-0.3, 0.28):
            rope(m, [(x, 0.0, 0.42), (x, 0.52, 0.42), (x + 0.03, 1.0, 0.36), (x + 0.05, 1.42, 0.2), (x + 0.05, 1.46, -0.2), (x + 0.03, 1.0, -0.36), (x, 0.52, -0.42), (x, 0.0, -0.42)], 0.018)
    solid_here(m, (1.9, 1.24, 0.9), (0.0, 0.62, 0), middle=True)
    solid_here(m, (1.1, 1.0, 0.9), (-0.02, 1.76, 0), middle=True)
    solid_here(m, (0.8, 1.14, 0.7), (0.05, 2.83, 0), middle=True)
    site.spot("small", (-0.46, 2.27, 0), 30, high=True)       # (tucked under the strongbox, as high as a person gets by climbing the load)


@find("camp", "Gone Prospecting")
def prospector(m, site):
    """His tent, his fire, and his mule, which is still waiting."""
    m.rounds = 2
    with m.moved((-2.3, 0, -1.9), (0, -30, 0)):            # (turned so that its door and its patched side both look at the track)
        patches = [(1, 1.0, 0.55, 0.9, 0.8, CANVAS), (1, -0.7, 0.3, 0.8, 0.9, TEAL), (1, -1.3, 0.72, 0.6, 0.56, MINT), (1, 0.1, 0.2, 0.6, 0.5, YELLOW), (-1, -1.0, 0.3, 0.7, 0.6, CANVAS)]
        ridge_tent(m, 4.4, 2.2, 2.8, TENT_RED, patches)
        m.cyl(0.2, 1.9, (-0.9, 0.2, -0.6), m.tone(MINT), "cloth", sides=10, lie="z", bevel=0.05)        # (his bed)
        sack(m, 0.24, (-0.9, 0.0, -1.6), CREAM, 0.55)
        m.tube([(0.2, 2.86, 2.3), (0.34, 2.96, 2.62), (0.36, 2.86, 2.66)], 0.025, SOOT, "paint", sides=4)   # (a hook on the pole)
        site.lamp((0.36, 2.10, 2.66))
        site.spot("small", (0.6, 0.0, -0.9), 20)
        site.spot("two_hands", (0.6, 0.0, 0.6), -40)
    with m.moved((3.8, 0, -1.7), (0, -28, 0)), scaled(m, 1.5):
        _mule(m, site)
        site.spot("heavy", (0.3, 0.0, 1.2), 60)
    site.also("prospector_fire")
    site.spot("small", (-0.95, 0.66, 3.45), 10)
    site.spot("small", (2.24, 0.08, 4.62), 0)
    site.spot("two_hands", (3.4, 0.0, 2.4), -70)


@bits()
def prospector_fire(m):
    """His fire with the pot still on, the pan, the pick: what stands about the prospector's camp."""
    m.rounds = 1
    with scaled(m, 1.3):
        fire = (0.5, 0, 2.3)
        for k in range(9):
            a = k * math.tau / 9
            stone(m, m.rnd.uniform(0.15, 0.21), (fire[0] + math.cos(a) * 0.62, -0.03, fire[2] + math.sin(a) * 0.62))
        for k in range(3):
            m.cyl(0.05, 0.7, (fire[0], 0.07, fire[2]), m.tone(SOOT, 0.15), "wood", (0, k * 62 + 10, 0), sides=6, lie="x")
        top = (fire[0] + 0.04, 1.62, fire[2])
        for k in range(3):
            a = k * math.tau / 3 + 0.4
            foot = (fire[0] + math.cos(a) * 0.85, 0, fire[2] + math.sin(a) * 0.85)
            m.tube([foot, (top[0] - math.cos(a) * 0.08, top[1], top[2] - math.sin(a) * 0.08)], 0.035, m.tone(WOOD), "wood", sides=5)
        m.tube([(top[0], top[1] - 0.12, top[2]), (top[0], 0.84, top[2])], 0.012, SOOT, "paint", sides=4)
        m.lathe([(0.10, 0.0), (0.22, 0.06), (0.25, 0.22), (0.21, 0.36), (0.23, 0.38), (0.19, 0.38), (0.19, 0.32)], (top[0], 0.46, top[2]), SOOT, "paint", sides=10)
        m.tube([(top[0] - 0.21, 0.82, top[2]), (top[0], 0.98, top[2]), (top[0] + 0.21, 0.82, top[2])], 0.012, SOOT, "paint", sides=4)
        crate(m, (0.8, 0.5, 0.56), (-0.7, 0, 2.75), WOOD_PALE, (0, 14, 0))                        # (his table)
        m.lathe([(0.04, 0.0), (0.12, 0.01), (0.15, 0.10), (0.16, 0.10), (0.11, 0.0)], (-0.42, 0.50, 2.62), TEAL, "paint", sides=8)    # (a mug)
        m.lathe([(0.03, 0.0), (0.24, 0.02), (0.36, 0.09), (0.38, 0.10), (0.25, 0.045), (0.03, 0.03)], (1.72, 0.0, 3.55), STEEL, "paint", sides=12)   # (the pan)
        for k in range(3):
            ball(m, 0.035, (1.66 + k * 0.05, 0.03, 3.52 + (k % 2) * 0.05), YELLOW, "paint", sides=5, rings=3)
        for k in range(5):                                                                           # (what he dug out)
            stone(m, m.rnd.uniform(0.2, 0.34), (2.3 + m.rnd.uniform(-0.5, 0.5), -0.05, 3.9 + m.rnd.uniform(-0.3, 0.3)), ROCK_RED)
        m.cyl(0.03, 0.95, (2.25, 0.2, 3.85), WOOD, "wood", (14, 0, 20), sides=6)                    # (his pick, left in it)
        with m.moved((2.25, 0.2, 3.85), (14, 0, 20)):
            m.tube([(-0.36, 0.86, 0), (-0.18, 0.93, 0), (0, 0.95, 0), (0.18, 0.93, 0), (0.36, 0.86, 0)], 0.03, SOOT, "paint", sides=5)
        round_here(m, 0.75, 0.3, fire)
        solid_here(m, (0.8, 0.5, 0.56), (-0.7, 0.25, 2.75), (0, 14, 0), middle=True)
        round_here(m, 0.45, 0.3, (2.3, 0, 3.9))
    # How it sits in the land: the paths his feet wore, his firewood, the stones he rolled out of the way.
    trail(m, [(0.6, 6.4), (0.9, 5.0), (0.7, 3.9)], 0.7)
    trail(m, [(0.2, 2.2), (-1.4, 1.3), (-3.0, 0.4), (-3.7, -0.3)], 0.6)
    trail(m, [(1.5, 2.4), (2.6, 1.0), (3.4, 0.1)], 0.5)
    for k in range(5):
        m.cyl(0.07, m.rnd.uniform(0.7, 1.0), (-2.3 + (k % 3) * 0.16, 0.07 + (k // 3) * 0.13, 4.6), m.tone(WOOD, 0.12), "wood", (0, 12 + m.stray(8), 0), sides=6, lie="x")
    for x, z, r in ((-5.6, 3.2, 0.42), (-5.1, 3.9, 0.28), (5.4, 4.6, 0.36), (5.8, 1.4, 0.5), (1.2, -5.6, 0.45)):
        stone(m, r, (x, -r * 0.2, z))


# --- The hermit -----------------------------------------------------------------------------------

def door(m, at, color, rot=(0, 0, 0), w=0.92, h=2.05):
    """Somebody's front door, standing on `at` and facing +z: a wall now."""
    with m.moved(at, (rot[0], rot[1], rot[2] + m.rnd.uniform(-2.5, 2.5))):
        m.box((w, h, 0.08), (0, 0, 0), m.tone(color), "paint", bevel=0.02, wob=0.02)
        dark = tuple(c * 0.86 for c in color)
        m.box((w * 0.66, h * 0.36, 0.03), (0, h * 0.10, 0.04), dark, "paint", bevel=0.012)
        m.box((w * 0.66, h * 0.36, 0.03), (0, h * 0.55, 0.04), dark, "paint", bevel=0.012)
        ball(m, 0.05, (w * 0.38, h * 0.47, 0.07), YELLOW, "paint", sides=6, rings=4)


def _billboard(m):
    """Seven metres of a grinning sun that sold something once."""
    for x, lean in ((-2.7, (2.5, 1.5)), (2.7, (-2.0, 2.0))):
        post(m, 0.38, 7.0, (x, 0, -2.25), WOOD_DARK, lean, taper=0.8)
        m.tube([(x, 4.6, -2.4), (x * 1.06, 0.0, -4.4)], 0.09, m.tone(WOOD), "wood", sides=5)
    with m.moved((0, 2.85, -1.95), (4, 0, -2.2)):
        m.planks((3.7, 3.4, 0.07), (-1.8, 0, 0), BOARD_RED, run="x", count=6, uneven=0.043, wonk=0.43)
        m.planks((3.5, 3.4, 0.07), (1.85, 0, 0), BOARD_RED, run="x", count=6, uneven=0.057, wonk=0.57, skip=0.12)
        m.box((3.3, 0.5, 0.07), (2.5, 2.25, 0.12), m.tone(BOARD_RED, 0.12), "wood", (0, 0, -38), bevel=0.014)      # (one hangs by a nail)
        for y in (0.3, 3.0):
            m.box((7.0, 0.2, 0.14), (0, y, -0.12), m.tone(WOOD), "wood", bevel=0.03)
        cx, cy = -0.3, 1.62
        m.cyl(1.08, 0.06, (cx, cy, 0.07), YELLOW, "paint", sides=20, lie="z", bevel=0.0)
        for k in range(11):
            with m.moved((cx, cy, 0.05), (0, 0, k * 360 / 11 + 8)):
                m.box((0.34, 0.5 + (k % 2) * 0.16, 0.05), (0, 1.2, 0), m.tone(YELLOW, 0.05), "paint", bevel=0.012, taper=0.25)
        for x in (-0.4, 0.4):
            m.cyl(0.14, 0.04, (cx + x, cy + 0.3, 0.11), PLUM, "paint", sides=10, lie="z", bevel=0.0)
        grin = [(cx + math.cos(a) * 0.66, cy + math.sin(a) * 0.66 + 0.06, 0.12) for a in (math.radians(d) for d in range(205, 340, 15))]
        m.tube(grin, 0.055, PLUM, "paint", sides=5)
        patch(m, 1.0, 0.8, (2.3, 1.2, 0.05), TIN, mat="paint")
    m.solid((0.36, 6.3, 0.36), (-2.62, 0, -2.2))
    m.solid((0.36, 6.3, 0.36), (2.66, 0, -2.2))
    m.solids.append(("box", (7.2, 3.4, 0.2), (0.0, 4.6, -1.84), (4, 0, -2.2)))


@find("camp", "Sunny Side")
def hermit(m, site):
    """He moved in under the billboard, and sleeps on its catwalk."""
    m.rounds = 1
    _billboard(m)
    # The catwalk, his bed on it, and the ladder up.
    m.planks((6.7, 1.15, 0.07), (0, 2.74, -0.85), WOOD_PALE, rot=(-90, 0, 0), count=15, uneven=0.087, wonk=0.54)
    for x in (-2.6, 0.0, 2.6):
        m.box((0.12, 0.14, 1.3), (x, 2.60, -1.45), m.tone(WOOD), "wood", bevel=0.02)
        m.tube([(x, 2.62, -0.95), (x, 1.9, -2.05)], 0.05, WOOD_DARK, "wood", sides=5)
    m.solid((6.7, 0.14, 1.15), (0, 2.63, -1.42))
    m.box((1.95, 0.18, 0.82), (-1.5, 2.80, -1.42), m.tone(CREAM), "cloth", (0, 3, 0), bevel=0.06)
    m.box((1.15, 0.10, 0.90), (-1.15, 2.95, -1.40), m.tone(MINT), "cloth", (0, -4, 2), bevel=0.04, wob=0.03)
    sack(m, 0.22, (-2.2, 2.96, -1.42), WHITE, 0.5)
    m.box((0.42, 0.26, 0.30), (0.55, 2.80, -1.45), TEAL, "paint", (0, 12, 0), bevel=0.03)                    # (his tin box)
    site.spot("small", (0.55, 3.07, -1.45), 12, high=True)
    site.spot("two_hands", (1.55, 2.82, -1.4), -20, high=True)
    for x in (2.42, 2.98):
        m.tube([(x, 0, -0.58), (x + 0.02, 3.5, -0.90)], 0.045, m.tone(WOOD), "wood", sides=5)
    for k in range(8):
        y = 0.35 + k * 0.4
        m.cyl(0.032, 0.62, (2.71, y, -0.60 - y * 0.09), m.tone(WOOD_PALE), "wood", (0, 0, m.rnd.uniform(-4, 4)), sides=5, lie="x")
    site.rail((0.7, 2.86, 0.08), (2.7, 0, -0.42))
    # The lean-to: doors and tin under it.
    for k, color in enumerate((TEAL, CREAM, MINT)):
        door(m, (-3.4, 0, -1.4 + k * 0.98), color, (0, -90, 0))
    for k, color in enumerate((YELLOW, WOOD)):
        door(m, (-2.9 + k * 0.98, 0, 1.3), color)
    tin_sheet(m, 3.3, 2.15, (0.7, 0, -0.3), RUST, (0, 90, 2))
    m.planks((4.2, 2.7, 0.06), (-1.35, 0, -1.9), WOOD_DARK, count=12, uneven=0.037)
    post(m, 0.2, 2.2, (-3.4, 0, 1.36), WOOD, (-5, 4), taper=0.7)
    post(m, 0.2, 2.3, (-1.35, 0, 1.36), WOOD_DARK, (6, 3), taper=0.7)
    post(m, 0.2, 2.2, (0.7, 0, 1.36), WOOD, (7, -4), taper=0.7)
    m.box((4.5, 0.14, 0.16), (-1.35, 2.06, 1.36), m.tone(WOOD), "wood", (0, 0, 1.5), bevel=0.02, sag=0.16)
    tin_sheet(m, 2.25, 2.6, (-2.4, 2.10, 1.62), MINT, (-76, 0, 1.5))
    tin_sheet(m, 2.25, 2.7, (-0.25, 2.12, 1.66), TIN, (-75, 0, -2))
    m.box((1.3, 0.06, 0.34), (-3.18, 1.15, -0.4), m.tone(WOOD_PALE), "wood", (0, 90, 0), bevel=0.012)       # (a shelf)
    crate(m, (0.6, 0.45, 0.5), (-2.7, 0, -1.3), WOOD_PALE, (0, 10, 0))
    site.spot("small", (-3.18, 1.22, -0.4), 90)
    site.spot("small", (-2.7, 0.47, -1.3), 10)
    site.spot("two_hands", (-1.2, 0, -0.9), 30)
    m.solid((0.14, 2.1, 3.1), (-3.4, 0, -0.4))
    m.solid((2.0, 2.1, 0.14), (-2.4, 0, 1.3))
    m.solid((0.14, 2.1, 3.2), (0.7, 0, -0.3))
    m.solid((4.2, 2.6, 0.14), (-1.35, 0, -1.9))
    m.solids.append(("box", (4.5, 0.08, 2.6), (-1.35, 2.42, 0.4), (14, 0, 0)))
    m.solid((0.6, 0.45, 0.5), (-2.7, 0, -1.3))
    m.solid((0.34, 0.06, 1.3), (-3.18, 1.15, -0.4))
    site.also("hermit_things")
    site.spot("small", (3.42, 0.60, 3.38), -50)
    site.spot("heavy", (4.6, 0, 0.2), 40)
    m.tube([(-1.3, 4.5, -1.9), (-1.3, 4.62, -1.42), (-1.3, 4.5, -1.38)], 0.03, WOOD_DARK, "wood", sides=4)      # (a bracket on the board: his lamp lights the sun)
    site.lamp((-1.3, 3.74, -1.38))
    site.spot("two_hands", (-3.8, 0, 3.4), -20)                    # (on the sand beside it: room for a plank or a can)


@bits()
def hermit_things(m):
    """His armchair, his television, his washing."""
    m.rounds = 1
    with m.moved((3.4, 0, 3.4), (0, -50, 0)):                                                 # (the armchair, its stuffing coming out)
        for x in (-0.38, 0.38):
            for z in (-0.3, 0.3):
                m.cyl(0.05, 0.12, (x, 0, z), WOOD_DARK, "wood", sides=6)
        m.box((1.05, 0.40, 0.92), (0, 0.10, 0), m.tone(MINT), "cloth", bevel=0.10, wob=0.02)
        m.box((1.05, 0.85, 0.30), (0, 0.42, -0.38), m.tone(MINT), "cloth", (-9, 0, 0), bevel=0.11, taper=0.9)
        for x in (-0.46, 0.46):
            m.box((0.28, 0.34, 0.86), (x, 0.42, 0.03), m.tone(MINT), "cloth", bevel=0.11)
        m.box((0.56, 0.14, 0.60), (0, 0.48, 0.08), m.tone(YELLOW), "cloth", (0, 6, 0), bevel=0.06)
        for at, r in (((0.46, 0.70, 0.30), 0.13), ((0.50, 0.62, 0.42), 0.10), ((-0.2, 1.22, -0.42), 0.12), ((-0.34, 1.16, -0.36), 0.09)):
            ball(m, r, at, WHITE, "cloth", sides=7, rings=4)
        solid_here(m, (1.05, 0.5, 0.92), (0, 0.25, 0), middle=True)
        solid_here(m, (1.05, 0.8, 0.3), (0, 0.85, -0.4), middle=True)
    with m.moved((1.9, 0, 4.4), (0, 125, 0)):                                                 # (the television it faces)
        crate(m, (0.7, 0.45, 0.5), (0, 0, 0), WOOD_PALE, (0, 6, 0))
        m.box((0.78, 0.58, 0.46), (0, 0.45, 0), m.tone(WOOD), "wood", (0, -5, 0), bevel=0.06)
        m.box((0.46, 0.38, 0.04), (-0.10, 0.55, 0.22), (0.30, 0.38, 0.40), "paint", (0, -5, 0), bevel=0.012)
        for y in (0.62, 0.78):
            m.cyl(0.04, 0.04, (0.27, y, 0.21), CREAM, "paint", sides=8, lie="z")
        m.tube([(0, 1.03, 0), (-0.34, 1.62, 0)], 0.014, TIN, "paint", sides=4)
        m.tube([(0, 1.03, 0), (0.30, 1.56, 0.05)], 0.014, TIN, "paint", sides=4)
        solid_here(m, (0.78, 1.0, 0.5), (0, 0.5, 0), middle=True)
    # The washing, on a line from the lean-to to a pole.
    post(m, 0.13, 2.5, (5.3, 0, 1.9), WOOD, (-5, 3), taper=0.7)
    line = [(0.75, 2.12, 1.4), (2.0, 1.90, 1.52), (3.4, 1.84, 1.68), (4.6, 2.05, 1.84), (5.14, 2.36, 1.92)]
    rope(m, line, 0.015)
    with m.moved((1.75, 1.95, 1.50), (0, 6, 3)):                                              # (an undershirt)
        m.box((0.62, 0.66, 0.03), (0, -0.74, 0), WHITE, "cloth", bevel=0.012, wob=0.03, taper=1.12)
        for x in (-0.2, 0.2):
            m.box((0.12, 0.2, 0.03), (x, -0.10, 0), WHITE, "cloth", bevel=0.01)
    with m.moved((2.9, 1.86, 1.62), (0, 7, -2)):                                              # (long johns)
        m.box((0.56, 0.36, 0.03), (0, -0.36, 0), RED, "cloth", bevel=0.012)
        for x in (-0.16, 0.16):
            m.box((0.22, 0.72, 0.03), (x, -1.06, 0), m.tone(RED), "cloth", (0, 0, x * 20), bevel=0.012, taper=1.2)
    with m.moved((4.05, 1.92, 1.77), (0, 8, 4)):                                              # (a towel and a sock)
        m.box((0.5, 0.8, 0.03), (0, -0.8, 0), TEAL, "cloth", bevel=0.012, wob=0.03)
    m.box((0.14, 0.34, 0.03), (4.62, 1.72, 1.85), YELLOW, "cloth", (0, 8, -6), bevel=0.012)
    drum(m, (4.9, 0, -0.9), ORANGE, (0, 0, 0))
    round_here(m, 0.3, 0.88, (4.9, 0, -0.9))
    round_here(m, 0.08, 2.4, (5.3, 0, 1.9))
    # How it sits in the land: the path to his door, and what he means to mend one day.
    trail(m, [(1.2, 6.4), (0.8, 5.0), (0.2, 3.4), (-0.3, 2.0)], 0.7)
    trail(m, [(0.6, 4.2), (1.6, 3.2), (2.4, 1.2), (2.7, 0.2)], 0.5)
    with m.moved((-5.1, 0, 3.6), (0, 35, 0)):                                                 # (his pile)
        for k in range(5):
            m.box((2.2 + m.stray(0.5), 0.07, 0.22), (m.stray(0.2), k * 0.075, m.stray(0.12)), m.tone(WOOD_PALE, 0.14), "wood", (0, m.stray(14), m.stray(2)), bevel=0.012)
        drum(m, (0.3, 0.3, 0.9), TEAL, (0, 20, 90))
        m.lathe([(0.15, 0.0), (0.19, 0.28), (0.20, 0.30), (0.17, 0.30), (0.14, 0.03)], (-0.9, 0, 0.7), YELLOW, "paint", (0, 0, 6), sides=8)       # (a bucket)
        solid_here(m, (2.4, 0.38, 0.5), (0, 0.19, 0), middle=True)
        round_here(m, 0.5, 0.58, (0.0, 0, 0.9))


# --- The sky watchers -----------------------------------------------------------------------------

def bike_wheel(m, at, rot=(0, 0, 0), r=0.45):
    """A bicycle wheel without its tyre, standing on `at` and facing +z."""
    with m.moved((at[0], at[1] + r, at[2]), rot):
        rim = [(math.cos(k * math.tau / 12) * r, math.sin(k * math.tau / 12) * r, 0) for k in range(13)]
        m.tube(rim, 0.035, TIN, "paint", sides=4)
        for k in range(3):
            a = k * math.tau / 6 + 0.3
            m.tube([(math.cos(a) * r, math.sin(a) * r, 0), (-math.cos(a) * r, -math.sin(a) * r, 0)], 0.014, TIN, "paint", sides=3)
        m.cyl(0.05, 0.1, (0, 0, 0), RED, "paint", sides=6, lie="z")


def _listening_tower(m, site):
    """Poles, a dish beaten out of tin, and every aerial they could find."""
    post(m, 0.30, 4.1, (0, 0, 0), WOOD_DARK, (3, -2), taper=0.7)
    feet = []
    for k in range(3):
        a = math.radians(90 + k * 120 + 60)
        foot = (math.cos(a) * 1.55, 0, math.sin(a) * 1.55)
        feet.append(foot)
        m.tube([foot, (math.cos(a) * 0.12, 3.45, math.sin(a) * 0.12)], 0.11, m.tone(WOOD), "wood", sides=5)
    for k in range(3):
        a, b = feet[k], feet[(k + 1) % 3]
        m.tube([(a[0] * 0.62, 1.3, a[2] * 0.62), (b[0] * 0.62, 1.42, b[2] * 0.62)], 0.07, m.tone(WOOD_PALE), "wood", sides=5)
    patch(m, 0.7, 0.6, (0.55, 2.1, 0.5), RED, (0, 50, 0))
    patch(m, 0.6, 0.7, (0.05, 1.5, 0.2), TIN, (0, 0, 0))
    turn = (52, 48, 0)
    with m.moved((0.0, 3.95, 0.0), turn):                                                     # (the dish, turned to the sky over the track)
        m.lathe([(0.08, 0.0), (0.62, 0.10), (1.02, 0.34), (1.22, 0.60), (1.25, 0.65), (1.16, 0.63), (0.96, 0.40), (0.58, 0.17), (0.08, 0.08)], (0, 0, 0), TIN, "paint", sides=14)
        m.tube([(math.cos(k * math.tau / 14) * 1.25, 0.65, math.sin(k * math.tau / 14) * 1.25) for k in range(15)], 0.07, RED, "paint", sides=5)
        for k, color in enumerate((RED, YELLOW, MINT, RUST, TEAL)):
            a = k * 1.26 + 0.9
            with m.moved((math.cos(a) * 0.80, 0.27, math.sin(a) * 0.80), (0, 90 - math.degrees(a), 0)):
                m.box((0.52, 0.03, 0.44), (0, 0, 0), m.tone(color), "paint", (-31, m.rnd.uniform(-12, 12), 0), bevel=0.01, wob=0.03)
        m.cyl(0.05, 1.5, (0, 0.08, 0), TIN, "paint", (-6, 0, 5), sides=5)                     # (the aerial)
        with m.moved((0, 0.08, 0), (-6, 0, 5)):
            for k, w in enumerate((1.5, 1.2, 0.9)):
                m.cyl(0.03, w, (0, 0.6 + k * 0.3, 0), TIN, "paint", (0, 20, 0), sides=4, lie="x")
            bike_wheel(m, (0, 1.46, 0), (0, 25, 0))
        middle = m.stack[-1] @ Vector((0, 0.35, 0))
        grown = m.stack[-1].to_scale().x
    yaw = math.degrees(m.stack[-1].to_3x3().normalized().to_euler("YXZ").y)
    m.solids.append(("box", (2.3 * grown, 0.5 * grown, 2.3 * grown), tuple(middle), (turn[0], turn[1] + yaw, 0)))
    m.box((0.6, 0.4, 0.02), (0.33, 3.7, 0), RED, "cloth", (0, 30, 0), bevel=0.0, taper=0.3)                  # (a flag)
    bike_wheel(m, (0.2, 2.5, -0.7), (0, 150, 20))
    bike_wheel(m, (1.0, 2.3, 0.5), (10, 35, -15), r=0.38)
    round_here(m, 0.15, 4.0, (0, 0, 0))
    for foot in feet:
        solid_here(m, (0.34, 1.2, 0.34), (foot[0] * 0.82, 0.6, foot[2] * 0.82), middle=True)
    # The look-out and the ladder up to it.
    m.planks((1.4, 1.25, 0.07), (-1.1, 3.0, 1.3), WOOD_PALE, rot=(-90, 0, 0), count=6, uneven=0.08, wonk=0.89)
    for z in (0.2, 1.15):
        m.box((1.5, 0.12, 0.12), (-1.05, 2.86, z), m.tone(WOOD), "wood", (0, 0, 2), bevel=0.02)
        m.tube([(-1.7, 2.9, z), (-0.2, 1.75, z * 0.3)], 0.06, WOOD_DARK, "wood", sides=5)
    crate(m, (0.5, 0.36, 0.4), (-0.75, 3.07, 0.45), TEAL, (0, 20, 0))
    solid_here(m, (1.4, 0.12, 1.25), (-1.1, 2.99, 0.68), middle=True)
    # (two crates at its side are the way up: a rail is only held, and a person pulls himself up 2.2 m at most)
    crate(m, (0.7, 0.76, 0.7), (-2.25, 0, 0.7), WOOD, (0, 5, 0))
    crate(m, (0.64, 0.76, 0.64), (-2.27, 0.76, 0.7), WOOD_PALE, (0, -6, 0))
    solid_here(m, (0.7, 1.52, 0.7), (-2.25, 0, 0.7))
    site.spot("small", (-0.7, 3.07, 1.05), 20, high=True)
    site.spot("small", (-1.35, 3.07, 0.8), -30, high=True)
    for x in (-0.34, 0.34):
        m.tube([(x - 1.2, 0, 1.92), (x - 1.2, 3.75, 1.42)], 0.06, m.tone(WOOD), "wood", sides=5)
    for k in range(9):
        y = 0.35 + k * 0.4
        m.cyl(0.04, 0.76, (-1.2, y, 1.92 - y * 0.133), m.tone(WOOD_PALE), "wood", (0, 0, m.rnd.uniform(-5, 5)), sides=5, lie="x")
    site.rail((0.76, 3.1, 0.08), (-1.2, 0, 2.05))
    m.tube([(-1.75, 2.9, 1.15), (-2.0, 2.92, 1.3), (-2.02, 2.82, 1.32)], 0.025, SOOT, "paint", sides=4)        # (a hook under the look-out)
    site.lamp((-2.02, 2.15, 1.32))


def _visitor(m):
    """A visitor from the sky cut out of plywood, so the real ones know they are welcome. Faces +z, stands on 0."""
    m.tube([(0, 1.3, -0.04), (0, 0, -0.9)], 0.04, WOOD, "wood", sides=5)
    head = [(math.cos(a) * 0.42 * (1.0 + 0.22 * math.sin(a)), 1.72 + math.sin(a) * 0.36) for a in (k * math.tau / 14 for k in range(14))]
    m.extrude(head, 0.05, (0, 0, 0), MINT, "paint", bevel=0.012)
    m.box((0.16, 0.26, 0.05), (0, 1.22, 0), MINT, "paint", bevel=0.012)
    m.box((0.46, 0.66, 0.05), (0, 0.62, 0), m.tone(MINT), "paint", bevel=0.012, taper=0.7)
    for x in (-0.13, 0.13):
        m.box((0.13, 0.68, 0.05), (x, 0, 0), MINT, "paint", (0, 0, x * 30), bevel=0.012)
        m.cyl(0.1, 0.03, (x * 1.45, 1.74, 0.04), PLUM, "paint", (0, 0, x * 160), sides=8, lie="z", bevel=0.0)
    m.box((0.11, 0.62, 0.05), (0.2, 1.18, 0), MINT, "paint", (0, 0, -128), bevel=0.012)          # (one arm down)
    m.box((0.11, 0.72, 0.05), (-0.2, 1.14, 0), MINT, "paint", (0, 0, 38), bevel=0.012)           # (one waving)
    for k in range(3):
        m.box((0.05, 0.22, 0.05), (-0.63, 1.68, 0), MINT, "paint", (0, 0, 38 + (k - 1) * 28), bevel=0.01)
    solid_here(m, (0.7, 1.9, 0.1), (0, 0.95, 0), middle=True)


def dome_tent(m, r, high, color, door):
    """A round tent that zips up; its door is to +z."""
    profile = [(r * math.cos(a), high * math.sin(a)) for a in (k * math.pi / 2 / 5 for k in range(6))]
    profile[-1] = (0.03, high)
    m.lathe(profile, (0, 0, 0), color, "cloth", sides=12)
    for k in range(3):
        a = k * math.pi / 3
        arc = [(math.cos(a) * r * 1.01 * math.cos(b), high * 1.01 * math.sin(b) + 0.01, math.sin(a) * r * 1.01 * math.cos(b)) for b in (j * math.pi / 8 for j in range(9))]
        m.tube(arc, 0.03, CREAM, "cloth", sides=4)
    arch = [(math.cos(a) * 0.66, math.sin(a) * 1.2) for a in (k * math.pi / 8 for k in range(9))]
    m.extrude(arch, 0.06, (0, 0.0, r + 0.02), door, "cloth", (-16, 0, 0), bevel=0.0)
    m.box((0.5, 1.0, 0.03), (0.5, 0.0, r + 0.06), m.tone(color, 0.1), "cloth", (-14, 0, -24), bevel=0.0, taper=0.6)      # (its flap, thrown open)
    round_here(m, r * 0.9, high * 0.85, (0, 0, 0))


@find("camp", "They Are Coming")
def sky_watchers(m, site):
    """They built a tower to listen, laid out a place to land, and sat down to wait."""
    m.rounds = 1
    with m.moved((-3.3, 0, -2.7), (0, 10, 0)), scaled(m, 1.15):
        _listening_tower(m, site)
        site.spot("two_hands", (0.3, 0, 1.5), 40)
    with m.moved((3.6, 0, -3.3), (0, 14, 0)):               # (its door to the track)
        dome_tent(m, 1.9, 1.7, ORANGE, NAVY)
        site.spot("two_hands", (0.2, 0, 2.5), 15)
    with m.moved((1.2, 0, -2.5), (0, -8, 3)), scaled(m, 1.5):
        _visitor(m)
    # The arrow: land here.
    post(m, 0.2, 4.3, (4.5, 0, 0.9), WOOD, (-4, 2), taper=0.75)
    arrow = [(-0.42, 1.4), (0.42, 1.4), (0.42, 0.6), (0.87, 0.6), (0, -0.35), (-0.87, 0.6), (-0.42, 0.6)]
    m.extrude(arrow, 0.08, (4.0, 3.3, 1.04), YELLOW, "paint", (0, -6, -40), bevel=0.012)
    m.solid((0.2, 4.2, 0.2), (4.38, 0, 0.93))
    site.also("sky_watchers_things")
    site.spot("heavy", (0.4, 0, 0.6), 0)
    site.spot("small", (-1.0, 0.52, 4.3), 180)
    site.spot("small", (-2.7, 0.60, 4.1), 20)
    trail(m, [(1.6, 6.4), (1.2, 5.3)], 0.7)                  # (the way in, to the chairs; and the way they went to look)
    trail(m, [(-1.6, 3.4), (-2.6, 1.4), (-3.9, -0.3)], 0.5)
    trail(m, [(2.4, 3.2), (3.4, 0.6), (3.5, -1.0)], 0.5)


def lawn_chair(m, color):
    """A folding chair of tube and striped cloth, facing +z."""
    for x in (-0.3, 0.3):
        m.tube([(x, 0, 0.34), (x, 0.40, -0.12), (x, 1.02, -0.42)], 0.03, TIN, "paint", sides=4)
        m.tube([(x, 0, -0.34), (x, 0.40, 0.14), (x, 0.42, 0.34)], 0.03, TIN, "paint", sides=4)
        m.box((0.06, 0.03, 0.46), (x, 0.60, -0.16), WOOD_PALE, "wood", bevel=0.01)
        m.tube([(x, 0.61, 0.06), (x, 0.42, 0.14)], 0.016, TIN, "paint", sides=4)
    for k in range(4):
        tint = color if k % 2 else CREAM
        m.box((0.145, 0.03, 0.50), (-0.218 + k * 0.145, 0.39, 0.10), m.tone(tint, 0.04), "cloth", (4, 0, 0), bevel=0.0)
        m.box((0.145, 0.62, 0.03), (-0.218 + k * 0.145, 0.42, -0.14), m.tone(tint, 0.04), "cloth", (-26, 0, 0), bevel=0.0)


@bits()
def sky_watchers_things(m):
    """The landing circle, the three chairs, the telescope, the cool box."""
    m.rounds = 1
    centre = (0.4, 0.6)
    for k in range(14):
        a = k * math.tau / 14
        stone(m, m.rnd.uniform(0.27, 0.36), (centre[0] + math.cos(a) * 2.6, -0.05, centre[1] + math.sin(a) * 2.6), WHITE if k % 2 else PINK)
    for k, (x, color, fallen) in enumerate(((-1.0, RED, False), (0.6, TEAL, True), (2.2, YELLOW, False))):
        with m.moved((x, 0.66 if fallen else 0, 4.4 + (0.6 if fallen else 0)), (-96 if fallen else 0, 180 + (k - 1) * 9, 0)), scaled(m, 1.35):
            lawn_chair(m, color)
        solid_here(m, (0.8, 0.36 if fallen else 0.5, 0.8), (x, 0.18 if fallen else 0.25, 4.95 if fallen else 4.4), middle=True)
    m.lathe([(0.02, 0.0), (0.2, 0.02), (0.02, 0.42)], (0.75, 0.0, 3.6), FOIL, "paint", sides=8)                  # (a hat of foil)
    for k in range(5):                                                                           # (lights for the runway: jars on stones, either side of the way in)
        for side in (-1, 1):
            x, z = 1.4 + side * (1.5 + k * 0.12) + m.stray(0.12), 6.3 - k * 0.42 + m.stray(0.1)
            stone(m, m.rnd.uniform(0.16, 0.22), (x, -0.04, z), WHITE if (k + side) % 2 else PINK)
    with m.moved((3.9, 0, 3.5), (0, 30, 0)), scaled(m, 1.3):                                    # (the telescope)
        for k in range(3):
            a = k * math.tau / 3
            m.tube([(math.cos(a) * 0.5, 0, math.sin(a) * 0.5), (0, 1.25, 0)], 0.04, WOOD, "wood", sides=5)
        m.cyl(0.085, 1.15, (0, 1.32, 0), TEAL, "paint", (-52, 0, 0), sides=10, lie="z", bevel=0.02)
        m.cyl(0.11, 0.2, (0, 1.32 + 0.39, -0.30), YELLOW, "paint", (-52, 0, 0), sides=10, lie="z", bevel=0.02)
        round_here(m, 0.3, 1.3, (0, 0, 0))
    with m.moved((-2.7, 0, 4.1), (0, 20, 0)), scaled(m, 1.25):                                  # (the cool box)
        m.box((0.78, 0.38, 0.48), (0, 0, 0), RED, "paint", bevel=0.05)
        m.box((0.82, 0.11, 0.52), (0, 0.38, 0), CREAM, "paint", (0, 4, 0), bevel=0.04)
        solid_here(m, (0.78, 0.48, 0.48), (0, 0.24, 0), middle=True)


# --- The cowboy's camp ----------------------------------------------------------------------------

def wagon_wheel(m, at, r, rot=(0, 0, 0), color=RED, missing=()):
    """A wooden wheel standing on `at` and facing +z; missing: the spokes that have gone."""
    with m.moved((at[0], at[1] + r, at[2]), rot):
        m.tube([(math.cos(k * math.tau / 12) * r, math.sin(k * math.tau / 12) * r, 0) for k in range(13)], 0.07, m.tone(color), "wood", sides=5)
        m.cyl(0.15, 0.34, (0, 0, 0), m.tone(WOOD_DARK), "wood", sides=8, lie="z", bevel=0.03)
        for k in range(8):
            if k not in missing:
                a = k * math.tau / 8 + 0.2
                m.tube([(math.cos(a) * 0.1, math.sin(a) * 0.1, 0), (math.cos(a) * r, math.sin(a) * r, 0)], 0.04, m.tone(color), "wood", sides=4)


def hood(m, x0, x1, half, high, color, a0=0.0, a1=180.0, steps=7, sag=0.15, lean=(0.0, 0.0), ragged=7.0):
    """Canvas over two hoops of a wagon (which runs along x), from one angle over the top to another: it hangs in a belly
    between them, and its loose edges are torn (they stray by `ragged` degrees). lean: how far each hoop's top is off (metres)."""
    cols = 4
    ends = [(a0 + m.stray(ragged) + (ragged if a0 > 0 else 0), a1 + m.stray(ragged) - (ragged if a1 < 180 else 0)) for _ in range(cols + 1)]
    rows = []
    for layer in (0.0, -0.04):
        for c in range(cols + 1):
            t = c / cols
            dip = sag * 4 * t * (1 - t)
            low, top = ends[c]
            row = []
            for j in range(steps + 1):
                a = math.radians(low + (top - low) * j / steps)
                row.append((x0 + (x1 - x0) * t + (lean[0] + (lean[1] - lean[0]) * t) * math.sin(a), (high + layer - dip) * math.sin(a), (half + layer - dip * 0.6) * math.cos(a)))
            rows.append(row)
    verts = [v for row in rows for v in row]
    n = steps + 1
    faces = []
    for c in range(cols):
        faces += [(c * n + j, c * n + j + 1, (c + 1) * n + j + 1, (c + 1) * n + j) for j in range(steps)]
        faces += [((c + cols + 2) * n + j, (c + cols + 2) * n + j + 1, (c + cols + 1) * n + j + 1, (c + cols + 1) * n + j) for j in range(steps)]
    m._part(verts, faces, (0, 0, 0), m.tone(color, 0.07), "cloth", (0, 0, 0), 0.0)


def _chuck_wagon(m, site):
    """The cook's wagon, its front to +x, down on one corner."""
    body = TEAL
    m.box((3.5, 0.12, 1.34), (0, 0.88, 0), m.tone(WOOD), "wood", bevel=0.02)
    for side in (-1, 1):
        m.planks((3.5, 0.66, 0.07), (0, 0.98, side * 0.66), body, run="x", count=3, uneven=0.023, wonk=0.36)
        m.box((3.3, 0.14, 0.14), (0, 0.72, side * 0.5), m.tone(WOOD_DARK), "wood", bevel=0.02)
    m.planks((1.3, 0.66, 0.07), (1.72, 0.98, 0), body, rot=(0, 90, 0), run="x", count=3, uneven=0.031, wonk=0.36)
    for x, r in ((-1.15, 0.78), (1.2, 0.62)):                                                   # (axles and wheels: one has gone)
        m.cyl(0.07, 1.9, (x, r, 0), WOOD_DARK, "wood", sides=6, lie="z")
        wagon_wheel(m, (x, 0, -0.9), r)
        if x < 0:
            wagon_wheel(m, (x, 0, 0.9), r)
    leans = (0.20, -0.12, 0.06, -0.22, 0.14)                                                    # (the hoops, no two leaning the same way, and what is left of the hood)
    for k in range(5):
        x = -1.6 + k * 0.8
        m.tube([(x + leans[k] * math.sin(a), 1.6 + 2.0 * math.sin(a), 0.70 * math.cos(a)) for a in (j * math.pi / 8 for j in range(9))], 0.05, m.tone(WOOD_PALE), "wood", sides=4)
    with m.moved((0, 1.6, 0)):
        hood(m, -1.6, -0.8, 0.72, 2.02, HOOD, lean=leans[0:2])
        hood(m, -0.8, 0.0, 0.72, 2.02, HOOD, 0, 112, lean=leans[1:3])
        hood(m, 0.8, 1.6, 0.72, 2.02, CANVAS, 42, 180, lean=leans[3:5])
        hood(m, 0.0, 0.8, 0.72, 2.02, HOOD, 128, 180, steps=3, lean=leans[2:4])
        patch(m, 0.7, 0.62, (-1.2, 1.0, 0.59), RED, (-18, 0, 0), mat="cloth")
        patch(m, 0.6, 0.7, (-0.42, 1.52, 0.42), TEAL, (-28, 0, 0), mat="cloth")
        patch(m, 0.66, 0.6, (1.2, 1.3, -0.50), YELLOW, (22, 180, 0), mat="cloth")
        m.box((0.6, 1.0, 0.03), (1.15, 0.36, 0.60), m.tone(CANVAS, 0.08), "cloth", (5, 0, 8), bevel=0.0, taper=0.45)      # (a flap, torn loose and hanging)
        m.box((0.34, 0.8, 0.03), (0.3, 1.24, 0.05), m.tone(HOOD, 0.08), "cloth", (-6, 30, -5), bevel=0.0, taper=0.3)       # (a rag left on the top of a hoop)
        m.tube([(-1.6 + leans[0] * 0.17, 2.0 * 0.17 + 0.02, 0.69), (-1.6, 0.36, 0.88), (-1.6, 0.26, 0.9)], 0.025, SOOT, "paint", sides=4)    # (a hook on the last hoop)
        site.lamp((-1.6, -0.24, 0.9))
    m.box((0.5, 0.08, 1.2), (1.5, 1.72, 0), m.tone(WOOD_PALE), "wood", bevel=0.02)             # (the seat)
    m.tube([(1.75, 0.6, 0.0), (3.6, 0.2, 0.3)], 0.07, WOOD, "wood", sides=5)                 # (the pole)
    with m.moved((-1.98, 0.94, 0)):                                                              # (the chuck box at the back)
        m.box((0.55, 1.25, 1.34), (0, 0, 0), m.tone(WOOD_PALE), "wood", bevel=0.03)
        for row in range(3):
            for col in range(3):
                color = (YELLOW, RED, CREAM, MINT)[(row * 3 + col) % 4]
                m.box((0.05, 0.3, 0.36), (-0.29, 0.12 + row * 0.38, -0.42 + col * 0.42), m.tone(color), "paint", bevel=0.015)
                ball(m, 0.03, (-0.33, 0.24 + row * 0.38, -0.42 + col * 0.42), PLUM, "paint", sides=5, rings=3)
        m.box((0.95, 0.07, 1.3), (-0.75, 0.0, 0), m.tone(WOOD), "wood", (0, 0, 2), bevel=0.02)   # (its table, let down)
        post(m, 0.09, 0.98, (-1.1, -0.96, 0.3), WOOD_DARK, (3, 2))
        m.lathe([(0.10, 0.0), (0.13, 0.03), (0.11, 0.22), (0.06, 0.26), (0.07, 0.28)], (-0.8, 0.08, -0.3), NAVY, "paint", sides=8)      # (a coffee pot)
        site.spot("small", (-0.75, 0.09, 0.25), 90)
        site.spot("small", (0.0, 1.27, -0.2), 90, high=True)
        solid_here(m, (0.55, 1.25, 1.34), (0, 0.62, 0), middle=True)
        solid_here(m, (0.95, 0.08, 1.3), (-0.75, 0.03, 0), middle=True)
    m.lathe([(0.26, 0.0), (0.33, 0.2), (0.34, 0.4), (0.31, 0.62), (0.25, 0.74), (0.02, 0.74)], (0.3, 0.9, 0.98), m.tone(WOOD), "wood", sides=10)      # (the water barrel)
    for y in (1.05, 1.5):
        m.tube([(0.3 + math.cos(k * math.tau / 10) * 0.335, y, 0.98 + math.sin(k * math.tau / 10) * 0.335) for k in range(11)], 0.02, TIN, "paint", sides=4)
    m.box((0.8, 0.07, 0.5), (0.3, 0.83, 0.95), WOOD_DARK, "wood", bevel=0.02)
    site.spot("small", (0.3, 1.65, 0.98), 0)
    site.spot("two_hands", (0.4, 1.01, 0.0), 0)
    solid_here(m, (3.5, 0.62, 1.34), (0, 0.66, 0), middle=True)
    for side in (-1, 1):
        solid_here(m, (3.5, 0.66, 0.1), (0, 1.3, side * 0.66), middle=True)
    round_here(m, 0.33, 0.74, (0.3, 0.9, 0.98))


@find("camp", "Chuck Wagon")
def cowboy_camp(m, site):
    """The cook's wagon lost a wheel here, and the outfit went on without it."""
    m.rounds = 1
    with m.moved((-0.6, 0, -2.2), (4, -10, -6)), scaled(m, 1.55):
        _chuck_wagon(m, site)
        corner = m.stack[-1] @ Vector((1.2, 0.62, 0.9))
    stone(m, 0.5, (corner.x, -0.06, corner.z), ROCK_RED, squash=corner.y / 0.5 * 0.5 + 0.08)       # (what holds the corner up)
    stone(m, 0.3, (corner.x + 0.5, -0.04, corner.z + 0.25), ROCK_RED)
    stone(m, 0.26, (corner.x - 0.2, -0.04, corner.z + 0.5), ROCK)
    m.solid_round(0.45, 0.45, (corner.x, 0, corner.z))
    site.also("cowboy_camp_things")
    site.spot("heavy", (3.6, 0, 1.2), 30)
    site.spot("small", (1.4, 0.5, 3.4), 40)
    site.spot("two_hands", (-3.4, 0, 3.2), -20)
    site.spot("two_hands", (3.6, 0, 3.6), 30)                    # (on the sand beside it: room for a plank or a can)


@bits()
def cowboy_camp_things(m):
    """The wheel that came off, the fire, the bedroll, the rail with a saddle on it."""
    m.rounds = 1
    with m.moved((3.9, 0.12, 2.6), (-84, 30, 0)):
        wagon_wheel(m, (0, -0.87, 0), 0.87, missing=(1, 2, 6))
    m.solid_round(0.8, 0.22, (3.9, 0, 2.6))
    fire = (-0.9, 0, 2.6)
    for k in range(8):
        a = k * math.tau / 8
        stone(m, m.rnd.uniform(0.2, 0.27), (fire[0] + math.cos(a) * 0.72, -0.04, fire[2] + math.sin(a) * 0.72))
    for k in range(3):
        m.cyl(0.06, 0.8, (fire[0], 0.08, fire[2]), m.tone(SOOT, 0.15), "wood", (0, k * 62 + 10, 0), sides=6, lie="x")
    m.lathe([(0.13, 0.0), (0.17, 0.04), (0.14, 0.30), (0.08, 0.35), (0.09, 0.37)], (fire[0] + 0.1, 0.14, fire[2]), NAVY, "paint", (0, 0, 6), sides=8)
    m.tube([(fire[0] + 0.24, 0.3, fire[2]), (fire[0] + 0.38, 0.36, fire[2]), (fire[0] + 0.42, 0.44, fire[2])], 0.025, NAVY, "paint", sides=4)
    m.solid_round(0.85, 0.3, fire)
    with m.moved((1.4, 0, 3.4), (0, 40, 0)):                                                    # (his bedroll, and his hat)
        m.cyl(0.24, 1.3, (0, 0.24, 0), m.tone(RED), "cloth", sides=10, lie="x", bevel=0.06)
        m.box((1.6, 0.06, 0.8), (0.9, 0, 0), m.tone(MINT), "cloth", (0, 4, 0), bevel=0.02, wob=0.03)
        m.lathe([(0.36, 0.0), (0.38, 0.03), (0.17, 0.06), (0.16, 0.22), (0.10, 0.26), (0.01, 0.26)], (1.0, 0.06, 0.1), CARD, "cloth", (0, 0, 5), sides=10)
        solid_here(m, (1.3, 0.3, 0.5), (0, 0.15, 0), middle=True)
    with m.moved((-3.9, 0, 1.6), (0, 72, 0)), scaled(m, 1.25):                                  # (the rail, a saddle on it)
        post(m, 0.2, 1.3, (-1.3, 0, 0), WOOD_DARK, (3, 2))
        post(m, 0.2, 1.25, (1.3, 0, 0), WOOD, (-4, -2))
        m.cyl(0.08, 3.1, (0, 1.12, 0), m.tone(WOOD_PALE), "wood", (0, 0, 2), sides=6, lie="x")
        with m.moved((0.3, 1.18, 0), (0, 0, 2)):
            m.box((0.7, 0.14, 0.9), (0, 0, 0), m.tone(WOOD_DARK), "cloth", bevel=0.06, taper=0.8)
            m.box((0.16, 0.26, 0.4), (0.3, 0.1, 0), WOOD_DARK, "cloth", bevel=0.06, taper=0.7)
            m.box((0.14, 0.22, 0.2), (-0.3, 0.1, 0), WOOD_DARK, "cloth", bevel=0.05, taper=0.6)
            for z in (-0.46, 0.46):
                m.box((0.44, 0.5, 0.05), (0, -0.44, z), m.tone(WOOD), "cloth", bevel=0.02, taper=1.2)
                m.tube([(0, -0.42, z * 1.08), (0, -0.78, z * 1.1)], 0.02, CARD, "cloth", sides=4)
                m.box((0.2, 0.06, 0.12), (0, -0.84, z * 1.12), TIN, "paint", bevel=0.015)
            m.box((0.9, 0.05, 1.1), (0, -0.03, 0), RED, "cloth", bevel=0.015, wob=0.03)
        solid_here(m, (3.1, 1.25, 0.2), (0, 0.62, 0), middle=True)
    # How it sits in the land: the ruts the wagon came in by, the firewood, the stones dug out for the fire.
    for off in (-0.95, 0.95):
        trail(m, [(4.6 + off, 6.4), (4.2 + off, 4.6), (3.0 + off * 0.9, 2.2), (1.6 + off * 0.5, 0.2 + off * 0.6)], 0.34, mat="rock")
    trail(m, [(-0.6, 3.6), (-0.2, 4.6), (0.4, 6.4)], 0.6, mat="rock")
    for k in range(6):
        m.cyl(0.075, m.rnd.uniform(0.7, 1.0), (-2.4 + (k % 3) * 0.17, 0.075 + (k // 3) * 0.14, 3.9), m.tone(WOOD, 0.12), "wood", (0, 20 + m.stray(8), 0), sides=6, lie="x")
    m.box((0.5, 0.36, 0.5), (-3.0, 0, 4.5), m.tone(WOOD_DARK), "wood", (0, 30, 0), bevel=0.04, taper=0.85)     # (the chopping block, and the axe in it)
    m.tube([(-3.0, 0.3, 4.5), (-2.72, 0.95, 4.62)], 0.03, WOOD_PALE, "wood", sides=5)
    m.box((0.05, 0.2, 0.26), (-3.0, 0.36, 4.5), TIN, "paint", (0, 25, 24), bevel=0.01)
    for x, z, r in ((-5.4, 4.6, 0.4), (-5.9, -1.2, 0.5), (5.6, -0.6, 0.45), (2.2, 5.6, 0.3), (0.6, -5.5, 0.5), (1.3, -5.2, 0.28)):
        stone(m, r, (x, -r * 0.2, z), ROCK_RED if r > 0.42 else ROCK)


# --- The picture show -----------------------------------------------------------------------------

SHEETS = (WHITE, CREAM, (0.84, 0.90, 0.93), HOOD, (0.96, 0.84, 0.84), WHITE)


def car_seat(m, color):
    """A seat out of a car, on its runners, facing +z."""
    for x in (-0.24, 0.24):
        m.box((0.05, 0.1, 0.6), (x, 0, 0), SOOT, "paint", bevel=0.01)
    m.box((0.66, 0.24, 0.62), (0, 0.1, 0.02), m.tone(color), "cloth", (4, 0, 0), bevel=0.09, wob=0.02)
    m.box((0.64, 0.80, 0.2), (0, 0.30, -0.30), m.tone(color), "cloth", (-14, 0, 0), bevel=0.09, taper=0.85)
    m.box((0.34, 0.24, 0.15), (0, 1.12, -0.49), m.tone(color), "cloth", (-14, 0, 0), bevel=0.06)
    solid_here(m, (0.66, 0.4, 0.62), (0, 0.2, 0), middle=True)


@find("camp", "Picture Show")
def drive_in(m, site):
    """Somebody had a cinema of their own out here: bed sheets on two poles, and the best seats in the desert."""
    m.rounds = 1
    with m.moved((0, 0, -4.0), (0, 4, 0)):                       # (the screen: bed sheets sewn together, facing the track)
        post(m, 0.28, 6.4, (-3.5, 0, 0), WOOD_DARK, (4, 3), taper=0.7)
        post(m, 0.26, 6.0, (3.5, 0, 0), WOOD, (-6, -3), taper=0.7)
        with m.crooked((7.0, 6.2, 0.3), lean=(-2, 3), sag=0.35, twist=5):
            m.box((7.4, 0.14, 0.14), (0, 5.85, 0), m.tone(WOOD_PALE), "wood", bevel=0.02)
            m.box((6.9, 0.12, 0.12), (0, 1.95, 0), m.tone(WOOD), "wood", (0, 0, 2), bevel=0.02)
            k = 0
            for row in range(2):
                for col in range(3):
                    if (row, col) == (1, 2):          # (this one has come away, and hangs by a corner)
                        m.box((2.2, 1.9, 0.03), (2.9, 2.5, 0.16), m.tone(SHEETS[k], 0.04), "cloth", (4, 0, -38), bevel=0.0, wob=0.04, taper=0.8)
                    else:
                        m.box((2.26 + m.stray(0.08), 1.96, 0.03), (-2.2 + col * 2.2, 2.02 + row * 1.9 + m.stray(0.05), 0.08 + (k % 2) * 0.012), m.tone(SHEETS[k], 0.04), "cloth",
                              (0, 0, m.stray(2.5)), bevel=0.0, wob=0.04)
                    k += 1
            patch(m, 0.9, 0.8, (-1.9, 3.2, 0.12), TEAL, (0, 0, 8), mat="cloth")
            patch(m, 0.8, 1.0, (0.7, 4.6, 0.12), RED, (0, 0, -6), mat="cloth")
            patch(m, 1.0, 0.7, (-0.5, 2.5, 0.12), YELLOW, (0, 0, 3), mat="cloth")
            patch(m, 0.7, 0.7, (-2.6, 5.0, 0.12), PLUM, (0, 0, -10), mat="cloth")
            patch(m, 0.7, 0.6, (1.9, 2.9, 0.12), MINT, (0, 0, 12), mat="cloth")
        for x in (-3.5, 3.5):                                    # (props behind, and a rope in front)
            m.tube([(x, 3.6, -0.05), (x * 0.92, 0, -1.9)], 0.07, m.tone(WOOD), "wood", sides=5)
        rope(m, [(-3.4, 5.4, 0.1), (-4.3, 0.0, 1.7)], 0.02)
        m.tube([(-3.42, 3.5, 0.1), (-3.2, 3.6, 0.62), (-3.18, 3.5, 0.66)], 0.03, SOOT, "paint", sides=4)       # (a hook for the lamp: it lights the screen)
        site.lamp((-3.18, 2.74, 0.66))
        solid_here(m, (0.3, 6.0, 0.3), (-3.45, 3.0, 0.1), middle=True)
        solid_here(m, (0.3, 5.8, 0.3), (3.4, 2.9, -0.1), middle=True)
        solid_here(m, (6.4, 3.8, 0.12), (0, 3.9, 0.08), middle=True)
        site.spot("heavy", (0.4, 0, -1.5), 80)                   # (behind the screen)
        site.spot("small", (-1.6, 0, -1.2), 30)
    with m.moved((1.7, 0, 0.9), (0, 172, 0)), scaled(m, 1.2):    # (the sofa, a spring through its seat)
        for x in (-0.95, 0.95):
            for z in (-0.3, 0.3):
                m.cyl(0.05, 0.12, (x, 0, z), WOOD_DARK, "wood", sides=6)
        m.box((2.2, 0.36, 0.9), (0, 0.10, 0), m.tone(PINK), "cloth", bevel=0.10, wob=0.02, sag=0.06)
        m.box((2.2, 0.8, 0.28), (0, 0.42, -0.38), m.tone(PINK), "cloth", (-9, 0, 0), bevel=0.11, taper=0.92, sag=0.08)
        for x in (-1.04, 1.04):
            m.box((0.26, 0.34, 0.86), (x, 0.40, 0.03), m.tone(PINK), "cloth", (0, 0, x * 4), bevel=0.11)
        m.box((0.66, 0.14, 0.6), (-0.6, 0.46, 0.08), m.tone(YELLOW), "cloth", (0, 8, 3), bevel=0.06)
        m.tube([(0.75 + math.cos(a * 2.2) * 0.07, 0.44 + a * 0.05, 0.1 + math.sin(a * 2.2) * 0.07) for a in range(9)], 0.014, TIN, "paint", sides=3)
        site.spot("two_hands", (0.1, 0.48, 0.1), 0)
        solid_here(m, (2.2, 0.46, 0.9), (0, 0.23, 0), middle=True)
        solid_here(m, (2.2, 0.76, 0.28), (0, 0.84, -0.42), middle=True)
    with m.moved((0.2, 0, 3.7), (0, 12, 0)):                     # (the projector, up on two crates so it clears their heads)
        crate(m, (1.15, 0.95, 1.1), (0, 0, 0), WOOD_PALE, (0, 6, 0))
        crate(m, (0.85, 0.75, 0.8), (-0.08, 0.95, 0.05), WOOD, (0, -9, 0))
        with m.moved((-0.2, 1.70, 0.0), (0, 180, 4)):
            m.box((0.34, 0.36, 0.56), (0, 0, 0), NAVY, "paint", bevel=0.03)
            m.cyl(0.09, 0.26, (0, 0.2, 0.4), TIN, "paint", sides=8, lie="z", bevel=0.01)
            for z, y in ((-0.12, 0.62), (0.2, 0.52)):
                m.cyl(0.25, 0.05, (0.0, y, z), m.tone(SOOT, 0.2), "paint", sides=10, lie="x", bevel=0.0)
                m.cyl(0.05, 0.09, (0.0, y, z), RED, "paint", sides=6, lie="x", bevel=0.0)
            m.tube([(0, 0.36, -0.12), (0, 0.62, -0.12)], 0.025, TIN, "paint", sides=4)
            m.tube([(0, 0.36, 0.2), (0, 0.52, 0.2)], 0.025, TIN, "paint", sides=4)
        site.spot("small", (0.2, 1.72, 0.12), 20, high=True)
        solid_here(m, (1.15, 0.95, 1.1), (0, 0.475, 0), middle=True)
        solid_here(m, (0.85, 0.75, 0.8), (-0.08, 1.325, 0.05), middle=True)
    site.also("drive_in_things")
    site.spot("small", (-2.2, 0.53, 1.1), 180)                   # (on a car seat)
    site.spot("two_hands", (4.3, 0, 3.6), -30)
    site.spot("two_hands", (-3.6, 0, 3.6), 20)


@bits()
def drive_in_things(m):
    """Three car seats in a row, the popcorn cart on its side, the string of lights, the way in."""
    m.rounds = 1
    for k, (x, color, turn) in enumerate(((-3.5, RED, 168), (-2.2, TEAL, 184), (-0.9, CARD, 176))):
        with m.moved((x, 0, 1.0 + (k % 2) * 0.15), (0, turn, 0)), scaled(m, 1.3):
            car_seat(m, color)
    with m.moved((4.5, 0.42, 1.4), (0, 30, 0)), m.moved((0, 0, 0), (0, 0, 96)):                 # (the popcorn cart, on its side)
        m.box((1.0, 0.8, 0.7), (0, 0, 0), RED, "paint", bevel=0.03)
        for k in range(4):
            m.box((0.22, 0.5, 0.72), (-0.36 + k * 0.24, 0.84, 0), CREAM if k % 2 else RED, "paint", bevel=0.0)
        m.box((1.1, 0.06, 0.8), (0, 1.36, 0), YELLOW, "paint", (0, 0, 3), bevel=0.01)
        for x in (-0.46, 0.46):
            for z in (-0.32, 0.32):
                m.tube([(x, 0.8, z), (x, 1.36, z)], 0.02, TIN, "paint", sides=4)
        m.tube([(0.5, 0.6, -0.3), (0.95, 0.75, -0.3), (0.95, 0.75, 0.3), (0.5, 0.6, 0.3)], 0.025, TIN, "paint", sides=4)
        for z in (-0.4, 0.4):
            bike_wheel(m, (-0.1, -0.32, z), r=0.34)
    m.solid((1.5, 0.8, 1.2), (4.3, 0, 1.4))
    for k in range(16):                                                                          # (what it spilled)
        a, far = m.rnd.uniform(0, math.tau), m.rnd.uniform(0.2, 1.1)
        ball(m, m.rnd.uniform(0.06, 0.09), (3.6 + math.cos(a) * far, 0.04, 2.6 + math.sin(a) * far * 0.7), CREAM if k % 3 else YELLOW, "paint", sides=5, rings=3)
    # The string of lights, from the screen to a pole by the projector.
    post(m, 0.14, 3.6, (2.2, 0, 4.6), WOOD, (5, -4), taper=0.7)
    line = [(-3.3, 5.6, -3.7), (-2.0, 4.3, -1.6), (-0.4, 3.5, 0.6), (1.0, 3.2, 2.8), (2.0, 3.5, 4.5)]
    rope(m, line, 0.025, SOOT)
    for k in range(9):
        t = (k + 0.5) / 9 * (len(line) - 1)
        a, b = line[int(t)], line[min(int(t) + 1, len(line) - 1)]
        f = t - int(t)
        ball(m, 0.14, (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f - 0.14, a[2] + (b[2] - a[2]) * f), (RED, YELLOW, TEAL, CREAM)[k % 4], "paint", sides=6, rings=4, squash=1.3)
    round_here(m, 0.09, 3.4, (2.2, 0, 4.6))
    # How it sits in the land: the ruts of the cars that came, the way to the seats, bottles round the sofa.
    for off in (-0.85, 0.85):
        trail(m, [(-4.4 + off, 6.4), (-4.6 + off, 4.8), (-4.8 + off, 3.2)], 0.34)
    trail(m, [(1.6, 6.4), (1.9, 5.2), (1.2, 2.2)], 0.6)
    for x, z in ((0.1, 0.5), (3.3, 0.6), (3.5, 0.2), (-4.3, 0.6)):
        m.lathe([(0.05, 0), (0.055, 0.16), (0.02, 0.22), (0.022, 0.3)], (x, 0, z), m.tone(TEAL, 0.1), "paint", (m.stray(8), 0, m.stray(8)), sides=6)


# --- The boards at the road ---------------------------------------------------------------------------

@sign()
def drive_in_sign(m):
    top = arrow_board(m, ["TONIGHT", "SAND"], PLUM, YELLOW)
    with m.moved((0, top + 0.05, 0), (0, 0, -7)):               # (a reel of film on the top, its end loose)
        for z in (-0.1, 0.1):
            m.cyl(0.5, 0.04, (0, 0.5, z), m.tone(SOOT, 0.2), "paint", sides=12, lie="z", bevel=0.0)
        m.cyl(0.3, 0.2, (0, 0.5, 0), CARD, "paint", sides=10, lie="z", bevel=0.0)
        m.cyl(0.08, 0.3, (0, 0.5, 0), RED, "paint", sides=6, lie="z", bevel=0.0)
        m.tube([(-0.3, 0.5, 0), (-0.5, 0.1, 0.02), (-0.42, -0.5, 0.05), (-0.55, -1.0, 0.0)], 0.035, CARD, "paint", sides=4)


@sign()
def prospector_sign(m):
    top = arrow_board(m, ["RICH SOON", "ASK MULE"], ORANGE, CREAM)
    m.cyl(0.045, 1.4, (0, top - 0.2, 0), WOOD_PALE, "wood", (0, 0, -22), sides=6)                # (his other pick, driven into the top; his pan, with what he found)
    with m.moved((0, top - 0.2, 0), (0, 0, -22)):
        m.tube([(-0.6, 1.14, 0), (-0.3, 1.32, 0), (0, 1.38, 0), (0.3, 1.32, 0), (0.6, 1.14, 0)], 0.055, SOOT, "paint", sides=5)
    for z, turn in ((0.17, 90), (-0.17, -90)):
        m.lathe([(0.02, 0), (0.26, 0.03), (0.42, 0.16), (0.46, 0.16), (0.28, 0.0)], (-0.16, top - 0.02, z), TIN, "paint", (turn, 0, 0), sides=10)
        for k in range(3):
            ball(m, 0.06, (-0.24 + k * 0.1, top - 0.12 + (k % 2) * 0.1, z * 1.35), YELLOW, "paint", sides=5, rings=3)


@sign()
def hermit_sign(m):
    top = arrow_board(m, ["GO AWAY", "PLEASE"], BOARD_RED, YELLOW)
    m.cyl(0.04, 0.6, (0, top - 0.2, 0), WOOD_PALE, "wood", (0, 0, 6), sides=5)                    # (a small sun of his own, grinning both ways)
    with m.moved((-0.05, top + 0.72, 0), (0, 0, 8)):
        m.cyl(0.42, 0.1, (0, 0, 0), YELLOW, "paint", sides=12, lie="z", bevel=0.0)
        for k in range(9):
            with m.moved((0, 0, 0), (0, 0, k * 40 + m.stray(6))):
                m.box((0.13, 0.3, 0.05), (0, 0.5, 0), m.tone(YELLOW, 0.06), "paint", bevel=0.0, taper=0.3)
        for z in (0.06, -0.06):
            for x in (-0.15, 0.15):
                m.cyl(0.05, 0.03, (x, 0.12, z), PLUM, "paint", sides=6, lie="z", bevel=0.0)
            m.tube([(math.cos(a) * 0.26, math.sin(a) * 0.26 + 0.04, z) for a in (math.radians(d) for d in range(205, 340, 22))], 0.03, PLUM, "paint", sides=4)


@sign()
def sky_watchers_sign(m):
    top = arrow_board(m, ["SAUCERS", "PARK FREE"], MINT, PLUM)
    m.tube([(0, top - 0.2, 0), (-0.06, top + 0.3, 0.0), (-0.22, top + 0.62, 0.0)], 0.03, TIN, "paint", sides=4)      # (one of foil on a wire, to show them what is meant)
    with m.moved((-0.22, top + 0.62, 0), (10, 0, 16)):
        m.lathe([(0.02, -0.1), (0.32, -0.08), (0.8, 0.0), (0.32, 0.1), (0.02, 0.12)], (0, 0, 0), FOIL, "paint", sides=12)
        m.lathe([(0.3, 0.08), (0.24, 0.26), (0.02, 0.34)], (0, 0, 0), TEAL, "paint", sides=8)
        for k in range(6):
            a = k * math.tau / 6
            ball(m, 0.06, (math.cos(a) * 0.56, 0.06, math.sin(a) * 0.56), YELLOW if k % 2 else RED, "paint", sides=5, rings=3)


@sign()
def cowboy_camp_sign(m):
    top = arrow_board(m, ["HOT BEANS", "COLD NOW"], TEAL, CREAM)
    boot = [(-0.24, -0.12), (-0.04, -0.12), (-0.02, 0.0), (0.44, 0.0), (0.52, 0.1), (0.44, 0.24), (0.16, 0.34), (0.18, 0.86), (-0.24, 0.92)]
    with m.moved((0.02, top + 1.1, 0), (0, 0, 168)), scaled(m, 1.45):          # (a boot on the post, sole to the sky, the way it is done; and a shoe for luck)
        m.extrude(boot, 0.28, (0, 0, 0), WOOD_DARK, "paint", bevel=0.03)
        m.box((0.5, 0.05, 0.3), (0.2, -0.03, 0), CREAM, "paint", bevel=0.01)
        m.box((0.44, 0.1, 0.3), (-0.03, 0.74, 0), BRICK, "paint", bevel=0.02)
        m.cyl(0.09, 0.03, (-0.3, 0.06, 0), YELLOW, "paint", sides=6, lie="z", bevel=0.0)        # (its spur)
    for z in (0.2, -0.2):
        m.cyl(0.03, 0.1, (0, top - 0.26, z * 0.8), PLUM, "paint", sides=5, lie="z", bevel=0.0)
        m.tube([(math.cos(a) * 0.27 - 0.02, top - 0.52 + math.sin(a) * 0.3, z) for a in (math.radians(d) for d in range(-60, 241, 30))], 0.05, TIN, "paint", sides=4)
