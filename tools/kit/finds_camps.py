"""Camps: where somebody lived out here for a while, and what he left."""
import contextlib
import math

from mathutils import Matrix, Vector

from finds import *  # noqa: F403
from finds import bits, find

SOOT = (0.30, 0.26, 0.30)
FOIL = (0.80, 0.82, 0.86)
TENT_RED = (0.80, 0.34, 0.25)
BOARD_RED = (0.82, 0.30, 0.24)


# --- Tools of this file ------------------------------------------------------------------------------

def solid_at(m, size, centre, rot=(0, 0, 0)):
    """A collision box with its middle on `centre`, inside whatever `m.moved` or `scaled` is open (which may only turn about y)."""
    here = m.stack[-1] @ Vector(centre)
    grown = m.stack[-1].to_scale().x
    yaw = math.degrees(m.stack[-1].to_3x3().normalized().to_euler("YXZ").y)
    m.solids.append(("box", tuple(v * grown for v in size), tuple(here), (rot[0], rot[1] + yaw, rot[2])))


def round_at(m, r, h, at):
    """A collision cylinder standing on `at`, inside whatever `m.moved` or `scaled` is open."""
    here = m.stack[-1] @ Vector(at)
    grown = m.stack[-1].to_scale().x
    m.solids.append(("cylinder", (r * grown, h * grown), (here.x, here.y + h * grown / 2, here.z), (0, 0, 0)))


@contextlib.contextmanager
def scaled(m, by):
    """`with scaled(m, 1.4):` everything built inside is that much bigger, about the place `m.moved` put it."""
    m.stack.append(m.stack[-1] @ Matrix.Scale(by, 4))
    try:
        yield
    finally:
        m.stack.pop()


def cloth(m, outline, depth, at, color, rot=(0, 0, 0), bevel=0.012):
    m.extrude(outline, depth, at, tone(m, color, 0.05), "cloth", rot, bevel)


def sack(m, r, at, color=CANVAS, squash=0.75, rot=(0, 0, 0)):
    ball(m, r, at, tone(m, color), "cloth", sides=10, rings=5, squash=squash, rot=rot)


def stone(m, r, at, color=ROCK, squash=0.7):
    ball(m, r, at, tone(m, color, 0.1), "rock", sides=7, rings=4, squash=squash, rot=(m.rnd.uniform(-12, 12), m.rnd.uniform(0, 180), m.rnd.uniform(-12, 12)))


def ridge_tent(m, deep, half, high, color, patches):
    """A sagging ridge tent, open at +z, its ridge along z and its middle on the ground at 0."""
    knee = (half * 0.55, high * 0.43)
    outer = [(-half, 0), (-knee[0], knee[1]), (0, high), (knee[0], knee[1]), (half, 0)]
    inner = [(half - 0.09, 0), (knee[0] - 0.07, knee[1] - 0.05), (0, high - 0.12), (-knee[0] + 0.07, knee[1] - 0.05), (-half + 0.09, 0)]
    cloth(m, outer + inner, deep, (0, 0, 0), color)
    cloth(m, inner, 0.05, (0, 0, -deep / 2 + 0.08), color, bevel=0.0)
    for side in (-1, 1):       # (the door flaps, pulled aside)
        flap = [(side * (half - 0.08), 0), (side * 0.72, 0), (side * 0.06, high - 0.2), (side * (knee[0] - 0.05), knee[1])]
        cloth(m, flap, 0.04, (0, 0, deep / 2 - 0.02), color, (0, side * 9, 0), bevel=0.0)
    post(m, 0.13, high + 0.3, (0.03, 0, deep / 2 + 0.06), WOOD, lean=(2, 3), taper=0.7)
    post(m, 0.13, high + 0.22, (-0.02, 0, -deep / 2 - 0.06), WOOD_DARK, lean=(-3, -3), taper=0.7)
    m.cyl(0.06, deep + 0.6, (0, high - 0.03, 0), tone(m, WOOD), "wood", (2, 0, 0), sides=6, lie="z")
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
        solid_at(m, (length, 0.08, deep), (side * half / 2, high / 2, 0), (0, 0, -side * slope))


# --- The prospector -------------------------------------------------------------------------------

def _mule(m, site):
    """What is left of his mule, head to +x, still standing under everything he owned."""
    for x, z, lean in ((0.62, 0.2, -3), (0.60, -0.2, 2), (-0.66, 0.2, 3), (-0.70, -0.2, -4)):
        m.cyl(0.06, 0.09, (x, 0, z), tone(m, BONE), "toy", sides=7, top=0.045)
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
        m.box((0.14, 0.54, 0.20), (-0.21, 0.10, 0), tone(m, BONE), "toy", (0, 0, 8), bevel=0.03, taper=0.6)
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
        m.box((1.04, 0.07, 0.82), (0, 0.36, 0), tone(m, TEAL, 0.12), "paint", bevel=0.02)
        m.box((0.10, 0.12, 0.03), (0, 0.26, 0.40), YELLOW, "paint", bevel=0.01)
        with m.moved((0, 0.50, 0), (0, -8, -6)):
            m.cyl(0.21, 1.05, (0.12, 0.21, 0.16), tone(m, MINT), "cloth", sides=10, lie="x", bevel=0.05)     # (bedrolls)
            m.cyl(0.19, 0.95, (0.06, 0.19, -0.22), tone(m, CANVAS), "cloth", sides=10, lie="x", bevel=0.05)
            sack(m, 0.26, (-0.42, 0.0, 0.0), CARD)
            with m.moved((0.04, 0.40, 0), (0, 14, 7)):
                crate(m, (0.74, 0.44, 0.60), (0, 0, 0), WOOD)
                m.lathe([(0.02, 0.0), (0.16, 0.02), (0.24, 0.07), (0.25, 0.08), (0.17, 0.035), (0.02, 0.02)], (-0.40, 0.14, 0.1), SOOT, "paint", (0, 0, 84), sides=10)   # (a pan, hung on)
                with m.moved((-0.02, 0.44, 0), (0, -20, -7)):
                    sack(m, 0.33, (0.05, 0, 0), CANVAS, 0.8)
                    m.cyl(0.15, 0.36, (-0.30, 0, 0.12), tone(m, ORANGE), "paint", sides=10, bevel=0.03)                 # (a keg)
                    with m.moved((0.05, 0.50, 0), (0, 10, 5)):
                        m.box((0.52, 0.27, 0.36), (0, 0, 0), YELLOW, "paint", bevel=0.04)     # (the strongbox, on top of it all)
                        m.box((0.56, 0.06, 0.40), (0, 0.24, 0), tone(m, YELLOW, 0.1), "paint", bevel=0.02)
                        site.spot("small", (0, 0.31, 0), 30, high=True)
        m.cyl(0.028, 2.5, (0.40, 0.1, -0.30), WOOD_DARK, "wood", (0, 0, -9), sides=6)       # (a shovel, stuck through the ropes)
        m.box((0.26, 0.34, 0.04), (0.78, 2.50, -0.30), SOOT, "paint", (0, 0, -9), bevel=0.012, taper=0.8)
        for x in (-0.3, 0.28):
            rope(m, [(x, 0.0, 0.42), (x, 0.52, 0.42), (x + 0.03, 1.0, 0.36), (x + 0.05, 1.42, 0.2), (x + 0.05, 1.46, -0.2), (x + 0.03, 1.0, -0.36), (x, 0.52, -0.42), (x, 0.0, -0.42)], 0.018)
    solid_at(m, (1.9, 1.24, 0.9), (0.0, 0.62, 0))
    solid_at(m, (1.1, 1.0, 0.9), (-0.02, 1.76, 0))
    solid_at(m, (0.8, 1.14, 0.7), (0.05, 2.83, 0))


@find("camp", "Gone Prospecting")
def prospector(m, site):
    """His tent, his fire, and his mule, which is still waiting."""
    m.rounds = 2
    with m.moved((-2.9, 0, -1.2), (0, 16, 0)):
        patches = [(1, 0.9, 0.55, 0.7, 0.6, CANVAS), (1, -0.8, 0.3, 0.6, 0.7, TEAL), (-1, 0.2, 0.5, 0.8, 0.56, MINT), (1, 1.2, 0.2, 0.46, 0.4, YELLOW), (-1, -1.0, 0.3, 0.56, 0.5, CANVAS)]
        ridge_tent(m, 4.2, 1.9, 2.4, TENT_RED, patches)
        m.cyl(0.2, 1.9, (-0.8, 0.2, -0.6), tone(m, MINT), "cloth", sides=10, lie="z", bevel=0.05)        # (his bed)
        sack(m, 0.24, (-0.8, 0.0, -1.6), CREAM, 0.55)
        site.spot("small", (0.55, 0.0, -0.9), 20)
        site.spot("two_hands", (0.6, 0.0, 0.6), -40)
    with m.moved((3.0, 0, -1.9), (0, -28, 0)), scaled(m, 1.5):
        _mule(m, site)
        site.spot("heavy", (0.3, 0.0, 1.2), 60)
    site.also("prospector_fire")
    site.spot("small", (-0.95, 0.66, 3.45), 10)
    site.spot("small", (2.24, 0.08, 4.62), 0)
    site.spot("two_hands", (3.4, 0.0, 2.4), -70)
    site.lamp((-1.27, 0.66, 3.7))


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
            m.cyl(0.05, 0.7, (fire[0], 0.07, fire[2]), tone(m, SOOT, 0.15), "wood", (0, k * 62 + 10, 0), sides=6, lie="x")
        top = (fire[0] + 0.04, 1.62, fire[2])
        for k in range(3):
            a = k * math.tau / 3 + 0.4
            foot = (fire[0] + math.cos(a) * 0.85, 0, fire[2] + math.sin(a) * 0.85)
            m.tube([foot, (top[0] - math.cos(a) * 0.08, top[1], top[2] - math.sin(a) * 0.08)], 0.035, tone(m, WOOD), "wood", sides=5)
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
        round_at(m, 0.75, 0.3, fire)
        solid_at(m, (0.8, 0.5, 0.56), (-0.7, 0.25, 2.75), (0, 14, 0))
        round_at(m, 0.45, 0.3, (2.3, 0, 3.9))


# --- The hermit -----------------------------------------------------------------------------------

def door(m, at, color, rot=(0, 0, 0), w=0.92, h=2.05):
    """Somebody's front door, standing on `at` and facing +z: a wall now."""
    with m.moved(at, (rot[0], rot[1], rot[2] + m.rnd.uniform(-2.5, 2.5))):
        m.box((w, h, 0.08), (0, 0, 0), tone(m, color), "paint", bevel=0.02, wob=0.02)
        dark = tuple(c * 0.86 for c in color)
        m.box((w * 0.66, h * 0.36, 0.03), (0, h * 0.10, 0.04), dark, "paint", bevel=0.012)
        m.box((w * 0.66, h * 0.36, 0.03), (0, h * 0.55, 0.04), dark, "paint", bevel=0.012)
        ball(m, 0.05, (w * 0.38, h * 0.47, 0.07), YELLOW, "paint", sides=6, rings=4)


def _billboard(m):
    """Seven metres of a grinning sun that sold something once."""
    for x, lean in ((-2.7, (1.5, 1.0)), (2.7, (-1.0, 1.5))):
        post(m, 0.38, 7.0, (x, 0, -2.25), WOOD_DARK, lean, taper=0.8)
        m.tube([(x, 4.6, -2.4), (x * 1.06, 0.0, -4.4)], 0.09, tone(m, WOOD), "wood", sides=5)
    with m.moved((0, 2.85, -1.95), (4, 0, -2.2)):
        boards(m, 3.7, 3.4, (-1.8, 0, 0), BOARD_RED, 6, upright=False, thick=0.07, ragged=0.16, lean=1.2)
        boards(m, 3.5, 3.4, (1.85, 0, 0), BOARD_RED, 6, upright=False, thick=0.07, ragged=0.2, lean=1.6, missing=(5,))
        m.box((3.3, 0.5, 0.07), (2.5, 2.25, 0.12), tone(m, BOARD_RED, 0.12), "wood", (0, 0, -38), bevel=0.014)      # (one hangs by a nail)
        for y in (0.3, 3.0):
            m.box((7.0, 0.2, 0.14), (0, y, -0.12), tone(m, WOOD), "wood", bevel=0.03)
        cx, cy = -0.3, 1.62
        m.cyl(1.08, 0.06, (cx, cy, 0.07), YELLOW, "paint", sides=20, lie="z", bevel=0.0)
        for k in range(11):
            with m.moved((cx, cy, 0.05), (0, 0, k * 360 / 11 + 8)):
                m.box((0.34, 0.5 + (k % 2) * 0.16, 0.05), (0, 1.2, 0), tone(m, YELLOW, 0.05), "paint", bevel=0.012, taper=0.25)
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
    boards(m, 6.7, 1.15, (0, 2.74, -0.85), WOOD_PALE, 15, rot=(-90, 0, 0), thick=0.07, ragged=0.1, lean=1.5)
    for x in (-2.6, 0.0, 2.6):
        m.box((0.12, 0.14, 1.3), (x, 2.60, -1.45), tone(m, WOOD), "wood", bevel=0.02)
        m.tube([(x, 2.62, -0.95), (x, 1.9, -2.05)], 0.05, WOOD_DARK, "wood", sides=5)
    m.solid((6.7, 0.14, 1.15), (0, 2.63, -1.42))
    m.box((1.95, 0.18, 0.82), (-1.5, 2.80, -1.42), tone(m, CREAM), "cloth", (0, 3, 0), bevel=0.06)
    m.box((1.15, 0.10, 0.90), (-1.15, 2.95, -1.40), tone(m, MINT), "cloth", (0, -4, 2), bevel=0.04, wob=0.03)
    sack(m, 0.22, (-2.2, 2.96, -1.42), WHITE, 0.5)
    m.box((0.42, 0.26, 0.30), (0.55, 2.80, -1.45), TEAL, "paint", (0, 12, 0), bevel=0.03)                    # (his tin box)
    site.spot("small", (0.55, 3.07, -1.45), 12, high=True)
    site.spot("two_hands", (1.55, 2.82, -1.4), -20, high=True)
    for x in (2.42, 2.98):
        m.tube([(x, 0, -0.58), (x + 0.02, 3.5, -0.90)], 0.045, tone(m, WOOD), "wood", sides=5)
    for k in range(8):
        y = 0.35 + k * 0.4
        m.cyl(0.032, 0.62, (2.71, y, -0.60 - y * 0.09), tone(m, WOOD_PALE), "wood", (0, 0, m.rnd.uniform(-4, 4)), sides=5, lie="x")
    site.rail((0.7, 2.86, 0.08), (2.7, 0, -0.42))
    # The lean-to: doors and tin under it.
    for k, color in enumerate((TEAL, CREAM, MINT)):
        door(m, (-3.4, 0, -1.4 + k * 0.98), color, (0, -90, 0))
    for k, color in enumerate((YELLOW, WOOD)):
        door(m, (-2.9 + k * 0.98, 0, 1.3), color)
    tin_sheet(m, 3.3, 2.15, (0.7, 0, -0.3), RUST, (0, 90, 2))
    boards(m, 4.2, 2.7, (-1.35, 0, -1.9), WOOD_DARK, 12, ragged=0.1)
    post(m, 0.16, 2.2, (-3.4, 0, 1.36), WOOD, (-2, 3))
    post(m, 0.16, 2.25, (-1.35, 0, 1.36), WOOD_DARK, (3, 2))
    post(m, 0.16, 2.2, (0.7, 0, 1.36), WOOD, (4, -2))
    m.box((4.4, 0.12, 0.14), (-1.35, 2.06, 1.36), tone(m, WOOD), "wood", (0, 0, 1.5), bevel=0.02)
    tin_sheet(m, 2.25, 2.6, (-2.4, 2.10, 1.62), MINT, (-76, 0, 1.5))
    tin_sheet(m, 2.25, 2.7, (-0.25, 2.12, 1.66), TIN, (-75, 0, -2))
    m.box((1.3, 0.06, 0.34), (-3.18, 1.15, -0.4), tone(m, WOOD_PALE), "wood", (0, 90, 0), bevel=0.012)       # (a shelf)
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
    site.lamp((-0.35, 2.78, -1.02))


@bits()
def hermit_things(m):
    """His armchair, his television, his washing."""
    m.rounds = 1
    with m.moved((3.4, 0, 3.4), (0, -50, 0)):                                                 # (the armchair, its stuffing coming out)
        for x in (-0.38, 0.38):
            for z in (-0.3, 0.3):
                m.cyl(0.05, 0.12, (x, 0, z), WOOD_DARK, "wood", sides=6)
        m.box((1.05, 0.40, 0.92), (0, 0.10, 0), tone(m, MINT), "cloth", bevel=0.10, wob=0.02)
        m.box((1.05, 0.85, 0.30), (0, 0.42, -0.38), tone(m, MINT), "cloth", (-9, 0, 0), bevel=0.11, taper=0.9)
        for x in (-0.46, 0.46):
            m.box((0.28, 0.34, 0.86), (x, 0.42, 0.03), tone(m, MINT), "cloth", bevel=0.11)
        m.box((0.56, 0.14, 0.60), (0, 0.48, 0.08), tone(m, YELLOW), "cloth", (0, 6, 0), bevel=0.06)
        for at, r in (((0.46, 0.70, 0.30), 0.13), ((0.50, 0.62, 0.42), 0.10), ((-0.2, 1.22, -0.42), 0.12), ((-0.34, 1.16, -0.36), 0.09)):
            ball(m, r, at, WHITE, "cloth", sides=7, rings=4)
        solid_at(m, (1.05, 0.5, 0.92), (0, 0.25, 0))
        solid_at(m, (1.05, 0.8, 0.3), (0, 0.85, -0.4))
    with m.moved((1.9, 0, 4.4), (0, 125, 0)):                                                 # (the television it faces)
        crate(m, (0.7, 0.45, 0.5), (0, 0, 0), WOOD_PALE, (0, 6, 0))
        m.box((0.78, 0.58, 0.46), (0, 0.45, 0), tone(m, WOOD), "wood", (0, -5, 0), bevel=0.06)
        m.box((0.46, 0.38, 0.04), (-0.10, 0.55, 0.22), (0.30, 0.38, 0.40), "eye", (0, -5, 0), bevel=0.012)
        for y in (0.62, 0.78):
            m.cyl(0.04, 0.04, (0.27, y, 0.21), CREAM, "paint", sides=8, lie="z")
        m.tube([(0, 1.03, 0), (-0.34, 1.62, 0)], 0.014, TIN, "paint", sides=4)
        m.tube([(0, 1.03, 0), (0.30, 1.56, 0.05)], 0.014, TIN, "paint", sides=4)
        solid_at(m, (0.78, 1.0, 0.5), (0, 0.5, 0))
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
            m.box((0.22, 0.72, 0.03), (x, -1.06, 0), tone(m, RED), "cloth", (0, 0, x * 20), bevel=0.012, taper=1.2)
    with m.moved((4.05, 1.92, 1.77), (0, 8, 4)):                                              # (a towel and a sock)
        m.box((0.5, 0.8, 0.03), (0, -0.8, 0), TEAL, "cloth", bevel=0.012, wob=0.03)
    m.box((0.14, 0.34, 0.03), (4.62, 1.72, 1.85), YELLOW, "cloth", (0, 8, -6), bevel=0.012)
    drum(m, (4.9, 0, -0.9), ORANGE, (0, 0, 0))
    round_at(m, 0.3, 0.88, (4.9, 0, -0.9))
    round_at(m, 0.08, 2.4, (5.3, 0, 1.9))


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
    post(m, 0.26, 4.1, (0, 0, 0), WOOD_DARK, (1.5, -1), taper=0.8)
    feet = []
    for k in range(3):
        a = math.radians(90 + k * 120 + 60)
        foot = (math.cos(a) * 1.55, 0, math.sin(a) * 1.55)
        feet.append(foot)
        m.tube([foot, (math.cos(a) * 0.12, 3.45, math.sin(a) * 0.12)], 0.11, tone(m, WOOD), "wood", sides=5)
    for k in range(3):
        a, b = feet[k], feet[(k + 1) % 3]
        m.tube([(a[0] * 0.62, 1.3, a[2] * 0.62), (b[0] * 0.62, 1.42, b[2] * 0.62)], 0.07, tone(m, WOOD_PALE), "wood", sides=5)
    patch(m, 0.7, 0.6, (0.55, 2.1, 0.5), RED, (0, 50, 0))
    patch(m, 0.6, 0.7, (0.05, 1.5, 0.2), TIN, (0, 0, 0))
    turn = (52, 48, 0)
    with m.moved((0.0, 3.95, 0.0), turn):                                                     # (the dish, turned to the sky over the track)
        m.lathe([(0.08, 0.0), (0.62, 0.10), (1.02, 0.34), (1.22, 0.60), (1.25, 0.65), (1.16, 0.63), (0.96, 0.40), (0.58, 0.17), (0.08, 0.08)], (0, 0, 0), TIN, "paint", sides=14)
        m.tube([(math.cos(k * math.tau / 14) * 1.25, 0.65, math.sin(k * math.tau / 14) * 1.25) for k in range(15)], 0.07, RED, "paint", sides=5)
        for k, color in enumerate((RED, YELLOW, MINT, RUST, TEAL)):
            a = k * 1.26 + 0.9
            with m.moved((math.cos(a) * 0.80, 0.27, math.sin(a) * 0.80), (0, 90 - math.degrees(a), 0)):
                m.box((0.52, 0.03, 0.44), (0, 0, 0), tone(m, color), "paint", (-31, m.rnd.uniform(-12, 12), 0), bevel=0.01, wob=0.03)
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
    round_at(m, 0.15, 4.0, (0, 0, 0))
    for foot in feet:
        solid_at(m, (0.34, 1.2, 0.34), (foot[0] * 0.82, 0.6, foot[2] * 0.82))
    # The look-out and the ladder up to it.
    boards(m, 1.4, 1.25, (-1.1, 3.0, 1.3), WOOD_PALE, 6, rot=(-90, 0, 0), thick=0.07, ragged=0.1, lean=2.5)
    for z in (0.2, 1.15):
        m.box((1.5, 0.12, 0.12), (-1.05, 2.86, z), tone(m, WOOD), "wood", (0, 0, 2), bevel=0.02)
        m.tube([(-1.7, 2.9, z), (-0.2, 1.75, z * 0.3)], 0.06, WOOD_DARK, "wood", sides=5)
    crate(m, (0.5, 0.36, 0.4), (-0.75, 3.07, 0.45), TEAL, (0, 20, 0))
    solid_at(m, (1.4, 0.12, 1.25), (-1.1, 2.99, 0.68))
    site.spot("small", (-0.75, 3.45, 0.45), 20, high=True)
    site.spot("small", (-1.35, 3.07, 0.8), -30, high=True)
    for x in (-0.34, 0.34):
        m.tube([(x - 1.2, 0, 1.92), (x - 1.2, 3.75, 1.42)], 0.06, tone(m, WOOD), "wood", sides=5)
    for k in range(9):
        y = 0.35 + k * 0.4
        m.cyl(0.04, 0.76, (-1.2, y, 1.92 - y * 0.133), tone(m, WOOD_PALE), "wood", (0, 0, m.rnd.uniform(-5, 5)), sides=5, lie="x")
    site.rail((0.76, 3.1, 0.08), (-1.2, 0, 2.05))


def _visitor(m):
    """A visitor from the sky cut out of plywood, so the real ones know they are welcome. Faces +z, stands on 0."""
    m.tube([(0, 1.3, -0.04), (0, 0, -0.9)], 0.04, WOOD, "wood", sides=5)
    head = [(math.cos(a) * 0.42 * (1.0 + 0.22 * math.sin(a)), 1.72 + math.sin(a) * 0.36) for a in (k * math.tau / 14 for k in range(14))]
    m.extrude(head, 0.05, (0, 0, 0), MINT, "paint", bevel=0.012)
    m.box((0.16, 0.26, 0.05), (0, 1.22, 0), MINT, "paint", bevel=0.012)
    m.box((0.46, 0.66, 0.05), (0, 0.62, 0), tone(m, MINT), "paint", bevel=0.012, taper=0.7)
    for x in (-0.13, 0.13):
        m.box((0.13, 0.68, 0.05), (x, 0, 0), MINT, "paint", (0, 0, x * 30), bevel=0.012)
        m.cyl(0.1, 0.03, (x * 1.45, 1.74, 0.04), PLUM, "paint", (0, 0, x * 160), sides=8, lie="z", bevel=0.0)
    m.box((0.11, 0.62, 0.05), (0.2, 1.18, 0), MINT, "paint", (0, 0, -128), bevel=0.012)          # (one arm down)
    m.box((0.11, 0.72, 0.05), (-0.2, 1.14, 0), MINT, "paint", (0, 0, 38), bevel=0.012)           # (one waving)
    for k in range(3):
        m.box((0.05, 0.22, 0.05), (-0.63, 1.68, 0), MINT, "paint", (0, 0, 38 + (k - 1) * 28), bevel=0.01)
    solid_at(m, (0.7, 1.9, 0.1), (0, 0.95, 0))


def dome_tent(m, r, high, color, door):
    """A round tent that zips up; its door is to +z."""
    profile = [(r * math.cos(a), high * math.sin(a)) for a in (k * math.pi / 2 / 5 for k in range(6))]
    profile[-1] = (0.03, high)
    m.lathe(profile, (0, 0, 0), color, "cloth", sides=12)
    for k in range(3):
        a = k * math.pi / 3
        arc = [(math.cos(a) * r * 1.01 * math.cos(b), high * 1.01 * math.sin(b) + 0.01, math.sin(a) * r * 1.01 * math.cos(b)) for b in (j * math.pi / 8 for j in range(9))]
        m.tube(arc, 0.03, CREAM, "cloth", sides=4)
    arch = [(math.cos(a) * 0.5, math.sin(a) * 0.95) for a in (k * math.pi / 8 for k in range(9))]
    m.extrude(arch, 0.06, (0, 0.0, r + 0.02), door, "cloth", (-12, 0, 0), bevel=0.0)
    round_at(m, r * 0.9, high * 0.85, (0, 0, 0))


@find("camp", "They Are Coming")
def sky_watchers(m, site):
    """They built a tower to listen, laid out a place to land, and sat down to wait."""
    m.rounds = 1
    with m.moved((-3.3, 0, -2.7), (0, 10, 0)), scaled(m, 1.15):
        _listening_tower(m, site)
        site.spot("two_hands", (0.3, 0, 1.5), 40)
    with m.moved((3.6, 0, -3.3), (0, -24, 0)):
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
    site.lamp((0.5, 0, -1.9))


def lawn_chair(m, color):
    """A folding chair of tube and striped cloth, facing +z."""
    for x in (-0.3, 0.3):
        m.tube([(x, 0, 0.34), (x, 0.40, -0.12), (x, 1.02, -0.42)], 0.03, TIN, "paint", sides=4)
        m.tube([(x, 0, -0.34), (x, 0.40, 0.14), (x, 0.42, 0.34)], 0.03, TIN, "paint", sides=4)
        m.box((0.06, 0.03, 0.46), (x, 0.60, -0.16), WOOD_PALE, "wood", bevel=0.01)
        m.tube([(x, 0.61, 0.06), (x, 0.42, 0.14)], 0.016, TIN, "paint", sides=4)
    for k in range(4):
        tint = color if k % 2 else CREAM
        m.box((0.145, 0.03, 0.50), (-0.218 + k * 0.145, 0.39, 0.10), tone(m, tint, 0.04), "cloth", (4, 0, 0), bevel=0.0)
        m.box((0.145, 0.62, 0.03), (-0.218 + k * 0.145, 0.42, -0.14), tone(m, tint, 0.04), "cloth", (-26, 0, 0), bevel=0.0)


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
        solid_at(m, (0.8, 0.36 if fallen else 0.5, 0.8), (x, 0.18 if fallen else 0.25, 4.95 if fallen else 4.4))
    m.lathe([(0.02, 0.0), (0.2, 0.02), (0.02, 0.42)], (0.75, 0.0, 3.6), FOIL, "paint", sides=8)                  # (a hat of foil)
    with m.moved((3.9, 0, 3.5), (0, 30, 0)), scaled(m, 1.3):                                    # (the telescope)
        for k in range(3):
            a = k * math.tau / 3
            m.tube([(math.cos(a) * 0.5, 0, math.sin(a) * 0.5), (0, 1.25, 0)], 0.04, WOOD, "wood", sides=5)
        m.cyl(0.085, 1.15, (0, 1.32, 0), TEAL, "paint", (-52, 0, 0), sides=10, lie="z", bevel=0.02)
        m.cyl(0.11, 0.2, (0, 1.32 + 0.39, -0.30), YELLOW, "paint", (-52, 0, 0), sides=10, lie="z", bevel=0.02)
        round_at(m, 0.3, 1.3, (0, 0, 0))
    with m.moved((-2.7, 0, 4.1), (0, 20, 0)), scaled(m, 1.25):                                  # (the cool box)
        m.box((0.78, 0.38, 0.48), (0, 0, 0), RED, "paint", bevel=0.05)
        m.box((0.82, 0.11, 0.52), (0, 0.38, 0), CREAM, "paint", (0, 4, 0), bevel=0.04)
        solid_at(m, (0.78, 0.48, 0.48), (0, 0.24, 0))


# --- The cowboy's camp ----------------------------------------------------------------------------

def wagon_wheel(m, at, r, rot=(0, 0, 0), color=RED, missing=()):
    """A wooden wheel standing on `at` and facing +z; missing: the spokes that have gone."""
    with m.moved((at[0], at[1] + r, at[2]), rot):
        m.tube([(math.cos(k * math.tau / 12) * r, math.sin(k * math.tau / 12) * r, 0) for k in range(13)], 0.07, tone(m, color), "wood", sides=5)
        m.cyl(0.15, 0.34, (0, 0, 0), tone(m, WOOD_DARK), "wood", sides=8, lie="z", bevel=0.03)
        for k in range(8):
            if k not in missing:
                a = k * math.tau / 8 + 0.2
                m.tube([(math.cos(a) * 0.1, math.sin(a) * 0.1, 0), (math.cos(a) * r, math.sin(a) * r, 0)], 0.04, tone(m, color), "wood", sides=4)


def hood(m, x0, x1, half, high, color, a0=0.0, a1=180.0, steps=7, sag=0.05):
    """Canvas over two hoops of a wagon (which runs along x), from one angle over the top to another, sagging between."""
    rows = []
    for layer in (0.0, -0.04):
        for x, dip in ((x0, 0.0), ((x0 + x1) / 2, sag), (x1, 0.0)):
            rows.append([(x, (high + layer - dip) * math.sin(math.radians(a0 + (a1 - a0) * j / steps)), (half + layer - dip * 0.5) * math.cos(math.radians(a0 + (a1 - a0) * j / steps))) for j in range(steps + 1)])
    verts = [v for row in rows for v in row]
    n = steps + 1
    faces = []
    for row in (0, 1):
        faces += [(row * n + j, row * n + j + 1, (row + 1) * n + j + 1, (row + 1) * n + j) for j in range(steps)]
        faces += [((row + 4) * n + j, (row + 4) * n + j + 1, (row + 3) * n + j + 1, (row + 3) * n + j) for j in range(steps)]
    m._part(verts, faces, (0, 0, 0), tone(m, color, 0.05), "cloth", (0, 0, 0), 0.0)


def _chuck_wagon(m, site):
    """The cook's wagon, its front to +x, down on one corner."""
    body = TEAL
    m.box((3.5, 0.12, 1.34), (0, 0.88, 0), tone(m, WOOD), "wood", bevel=0.02)
    for side in (-1, 1):
        boards(m, 3.5, 0.66, (0, 0.98, side * 0.66), body, 3, upright=False, thick=0.07, ragged=0.08, lean=1.0)
        m.box((3.3, 0.14, 0.14), (0, 0.72, side * 0.5), tone(m, WOOD_DARK), "wood", bevel=0.02)
    boards(m, 1.3, 0.66, (1.72, 0.98, 0), body, 3, rot=(0, 90, 0), upright=False, thick=0.07, ragged=0.04, lean=1.0)
    for x, r in ((-1.15, 0.78), (1.2, 0.62)):                                                   # (axles and wheels: one has gone)
        m.cyl(0.07, 1.9, (x, r, 0), WOOD_DARK, "wood", sides=6, lie="z")
        wagon_wheel(m, (x, 0, -0.9), r)
        if x < 0:
            wagon_wheel(m, (x, 0, 0.9), r)
    for k in range(5):                                                                           # (the hoops and what is left of the hood)
        x = -1.6 + k * 0.8
        m.tube([(x + (k - 2) * 0.03, 1.6 + 2.0 * math.sin(a), 0.70 * math.cos(a)) for a in (j * math.pi / 8 for j in range(9))], 0.04, tone(m, WOOD_PALE), "wood", sides=4)
    with m.moved((0, 1.6, 0)):
        hood(m, -1.6, -0.8, 0.72, 2.02, WHITE)
        hood(m, -0.8, 0.0, 0.72, 2.02, WHITE, 0, 115)
        hood(m, 0.8, 1.6, 0.72, 2.02, WHITE, 40, 180)
        hood(m, 0.0, 0.8, 0.72, 2.02, WHITE, 125, 180, steps=3)
        patch(m, 0.6, 0.55, (-1.2, 1.0, 0.66), RED, (-20, 0, 0), mat="cloth")
    m.box((0.5, 0.08, 1.2), (1.5, 1.72, 0), tone(m, WOOD_PALE), "wood", bevel=0.02)             # (the seat)
    m.tube([(1.75, 0.6, 0.0), (3.6, 0.2, 0.3)], 0.07, WOOD, "wood", sides=5)                 # (the pole)
    with m.moved((-1.98, 0.94, 0)):                                                              # (the chuck box at the back)
        m.box((0.55, 1.25, 1.34), (0, 0, 0), tone(m, WOOD_PALE), "wood", bevel=0.03)
        for row in range(3):
            for col in range(3):
                color = (YELLOW, RED, CREAM, MINT)[(row * 3 + col) % 4]
                m.box((0.05, 0.3, 0.36), (-0.29, 0.12 + row * 0.38, -0.42 + col * 0.42), tone(m, color), "paint", bevel=0.015)
                ball(m, 0.03, (-0.33, 0.24 + row * 0.38, -0.42 + col * 0.42), PLUM, "paint", sides=5, rings=3)
        m.box((0.95, 0.07, 1.3), (-0.75, 0.0, 0), tone(m, WOOD), "wood", (0, 0, 2), bevel=0.02)   # (its table, let down)
        post(m, 0.09, 0.98, (-1.1, -0.96, 0.3), WOOD_DARK, (3, 2))
        m.lathe([(0.10, 0.0), (0.13, 0.03), (0.11, 0.22), (0.06, 0.26), (0.07, 0.28)], (-0.8, 0.08, -0.3), NAVY, "paint", sides=8)      # (a coffee pot)
        site.spot("small", (-0.75, 0.09, 0.25), 90)
        site.spot("small", (0.0, 1.27, -0.2), 90, high=True)
        site.lamp((-0.95, 0.09, -0.05))
        solid_at(m, (0.55, 1.25, 1.34), (0, 0.62, 0))
        solid_at(m, (0.95, 0.08, 1.3), (-0.75, 0.03, 0))
    m.lathe([(0.26, 0.0), (0.33, 0.2), (0.34, 0.4), (0.31, 0.62), (0.25, 0.74), (0.02, 0.74)], (0.3, 0.9, 0.98), tone(m, WOOD), "wood", sides=10)      # (the water barrel)
    for y in (1.05, 1.5):
        m.tube([(0.3 + math.cos(k * math.tau / 10) * 0.335, y, 0.98 + math.sin(k * math.tau / 10) * 0.335) for k in range(11)], 0.02, TIN, "paint", sides=4)
    m.box((0.8, 0.07, 0.5), (0.3, 0.83, 0.95), WOOD_DARK, "wood", bevel=0.02)
    site.spot("small", (0.3, 1.65, 0.98), 0)
    site.spot("two_hands", (0.4, 1.01, 0.0), 0)
    solid_at(m, (3.5, 0.62, 1.34), (0, 0.66, 0))
    for side in (-1, 1):
        solid_at(m, (3.5, 0.66, 0.1), (0, 1.3, side * 0.66))
    round_at(m, 0.33, 0.74, (0.3, 0.9, 0.98))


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
        m.cyl(0.06, 0.8, (fire[0], 0.08, fire[2]), tone(m, SOOT, 0.15), "wood", (0, k * 62 + 10, 0), sides=6, lie="x")
    m.lathe([(0.13, 0.0), (0.17, 0.04), (0.14, 0.30), (0.08, 0.35), (0.09, 0.37)], (fire[0] + 0.1, 0.14, fire[2]), NAVY, "paint", (0, 0, 6), sides=8)
    m.tube([(fire[0] + 0.24, 0.3, fire[2]), (fire[0] + 0.38, 0.36, fire[2]), (fire[0] + 0.42, 0.44, fire[2])], 0.025, NAVY, "paint", sides=4)
    m.solid_round(0.85, 0.3, fire)
    with m.moved((1.4, 0, 3.4), (0, 40, 0)):                                                    # (his bedroll, and his hat)
        m.cyl(0.24, 1.3, (0, 0.24, 0), tone(m, RED), "cloth", sides=10, lie="x", bevel=0.06)
        m.box((1.6, 0.06, 0.8), (0.9, 0, 0), tone(m, MINT), "cloth", (0, 4, 0), bevel=0.02, wob=0.03)
        m.lathe([(0.36, 0.0), (0.38, 0.03), (0.17, 0.06), (0.16, 0.22), (0.10, 0.26), (0.01, 0.26)], (1.0, 0.06, 0.1), CARD, "cloth", (0, 0, 5), sides=10)
        solid_at(m, (1.3, 0.3, 0.5), (0, 0.15, 0))
    with m.moved((-3.9, 0, 1.6), (0, 72, 0)), scaled(m, 1.25):                                  # (the rail, a saddle on it)
        post(m, 0.2, 1.3, (-1.3, 0, 0), WOOD_DARK, (3, 2))
        post(m, 0.2, 1.25, (1.3, 0, 0), WOOD, (-4, -2))
        m.cyl(0.08, 3.1, (0, 1.12, 0), tone(m, WOOD_PALE), "wood", (0, 0, 2), sides=6, lie="x")
        with m.moved((0.3, 1.18, 0), (0, 0, 2)):
            m.box((0.7, 0.14, 0.9), (0, 0, 0), tone(m, WOOD_DARK), "cloth", bevel=0.06, taper=0.8)
            m.box((0.16, 0.26, 0.4), (0.3, 0.1, 0), WOOD_DARK, "cloth", bevel=0.06, taper=0.7)
            m.box((0.14, 0.22, 0.2), (-0.3, 0.1, 0), WOOD_DARK, "cloth", bevel=0.05, taper=0.6)
            for z in (-0.46, 0.46):
                m.box((0.44, 0.5, 0.05), (0, -0.44, z), tone(m, WOOD), "cloth", bevel=0.02, taper=1.2)
                m.tube([(0, -0.42, z * 1.08), (0, -0.78, z * 1.1)], 0.02, CARD, "cloth", sides=4)
                m.box((0.2, 0.06, 0.12), (0, -0.84, z * 1.12), TIN, "paint", bevel=0.015)
            m.box((0.9, 0.05, 1.1), (0, -0.03, 0), RED, "cloth", bevel=0.015, wob=0.03)
        solid_at(m, (3.1, 1.25, 0.2), (0, 0.62, 0))
