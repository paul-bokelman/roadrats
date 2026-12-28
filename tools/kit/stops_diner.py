"""The diner, Not Bad (group "stops"): a red and white box that leans, a frying pan as big as a car on its roof, and a sign
whose NOT hangs by one bolt. What stands inside it is in stops_things.py."""
import math

from look import piece
from palette import *  # noqa: F403
from stops_parts import WHITE, awning, ball, board, both_sides, crooked, flat_roof, made_of, patch, planks, post, tall_sign, tiles, wall, window, words

T = 0.2          # a wall's thickness
FLOOR = 0.05
MINTY = (0.70, 0.86, 0.80)
FAT = (0.96, 0.78, 0.70)
MEAT = (0.80, 0.24, 0.26)


def _walls(m, w, d, h, color, inside, front, sides, floor):
    """Four walls on a floor: white outside, another colour inside. Openings as wall() takes them."""
    f, s = d / 2 - T / 2, w / 2 - T / 2
    m.box((w, FLOOR, d), (0, 0, 0), floor, "plaster", bevel=0.01, wob=0)
    for z, rot, holes, wide in ((f, 0, front, w), (-f, 180, (), w)):
        wall(m, -wide / 2, wide / 2, 0, h, T, color, holes, (0, 0, z), (0, rot, 0))
    for x, rot, holes in ((-s, -90, sides[0]), (s, 90, sides[1])):
        wall(m, -d / 2 + 0.02, d / 2 - 0.02, 0, h, T, color, holes, (x, 0, 0), (0, rot, 0))
    for z, rot, holes, wide in ((f - T / 2 - 0.02, 0, front, w - 2 * T), (-f + T / 2 + 0.02, 180, (), w - 2 * T)):
        wall(m, -wide / 2, wide / 2, FLOOR, h, 0.03, inside, holes, (0, 0, z), (0, rot, 0), bevel=0)
    for x, rot, holes in ((-s + T / 2 + 0.02, -90, sides[0]), (s - T / 2 - 0.02, 90, sides[1])):
        wall(m, -d / 2 + T, d / 2 - T, FLOOR, h, 0.03, inside, holes, (x, 0, 0), (0, rot, 0), bevel=0)


def _stripes(m, w, d, rows, front, sides):
    """Painted stripes right round the house, a finger proud of the wall, each a little off the level."""
    f, s = d / 2 - T / 2, w / 2 - T / 2
    for low, high, color in rows:
        for z, rot, holes in ((f, 0, front), (-f, 180, ())):
            wall(m, -w / 2 - 0.02, w / 2 + 0.02, low, high, T + 0.05, color, holes, (0, 0, z), (0, rot, m.rnd.uniform(-0.25, 0.25)), mat="paint", bevel=0.012)
        for x, rot, holes in ((-s, -90, sides[0]), (s, 90, sides[1])):
            wall(m, -d / 2, d / 2, low, high, T + 0.05, color, holes, (x, 0, 0), (0, rot, 0), mat="paint", bevel=0.012)


@piece("stops")
@crooked(lean=(-4.0, 2.8), sag=0.42, swell=0.08, wave=0.07)
@made_of(cloth="paint", steel="paint")
def diner_box(m):
    """The house: 10.4 x 6.2 inside its walls, the door right of the middle. Lit from inside: lamps, a tube round the roof."""
    w, d, h = 10.4, 6.2, 3.2
    door = (1.5, 3.0, 0, 2.4)
    left, right = (-4.7, 0.9, 1.05, 2.4), (3.6, 4.8, 1.05, 2.4)
    side = (-1.9, 1.9, 1.05, 2.4)
    front = [door, left, right]
    _walls(m, w, d, h, WHITE, MINTY, front, ([side], [side]), CREAM)
    _stripes(m, w, d, [(0, 0.26, RED), (0.62, 0.74, RED), (0.82, 1.0, RED), (2.56, 2.92, RED), (3.0, 3.1, RED)], front, ([side], [side]))
    tiles(m, w - 0.5, d - 0.5, FLOOR + 0.004, 0.62, RED)
    window(m, *left, (0, 0, d / 2 - 0.1), bars=3)
    window(m, *right, (0, 0, d / 2 - 0.1), bars=0)
    for x, rot in ((-w / 2 + 0.1, -90), (w / 2 - 0.1, 90)):
        window(m, *side, (x, 0, 0), bars=2, rot=(0, rot, 0))
    wall(m, door[0] - 0.12, door[1] + 0.12, 0, door[3] + 0.12, 0.3, STEEL, [(door[0], door[1], -1, door[3])], (0, 0, d / 2 - 0.1), mat="paint", bevel=0.02)
    # mends: a tin sheet where the plaster went, boards over the corner of the big window
    patch(m, 1.5, 1.0, (-w / 2 + 1.3, 1.9, d / 2 + 0.02), (0.60, 0.66, 0.62), (0, 0, 7))
    patch(m, 1.1, 0.8, (w / 2 + 0.02, 1.7, 1.9), (0.68, 0.36, 0.24), (0, 90, -9))
    patch(m, 0.9, 1.3, (-w / 2 - 0.02, 1.5, -2.2), CREAM, (0, -90, 5))
    for k, (turn, y) in enumerate(((-14, 1.55), (9, 2.0))):
        m.box((1.7, 0.2, 0.05), (-4.0, y, d / 2 + 0.06), (WOOD, WOOD_PALE)[k], "paint", (0, 0, turn), bevel=0.012)
    # the awnings hang, each its own way
    with m.moved((-1.9, 2.98, d / 2 + 0.03), (0, 0, -2.5)):
        awning(m, 6.2, (0, 0, 0), RED, WHITE, out=1.15, drop=0.62, stripes=13)
    with m.moved((4.2, 2.98, d / 2 + 0.03), (0, 0, 6)):
        awning(m, 1.6, (0, 0, 0), RED, WHITE, out=1.0, drop=0.5, stripes=4)
    m.rounds = 2
    flat_roof(m, w, d, h, WHITE, RED, over=0.7, tall=0.86, band=0.26)
    top = h + 0.86
    # on the roof: EAT in lit letters on a frame, a stovepipe with a hat, a rusty tank on legs
    with m.moved((3.3, top, d / 2 - 0.5), (0, -6, 4)):
        for x in (-1.3, 0, 1.3):
            m.box((0.1, 1.5, 0.1), (x, 0, -0.16), WOOD_DARK, "paint", (-8, 0, m.rnd.uniform(-4, 4)), bevel=0.02)
        m.box((3.3, 0.12, 0.08), (0, 0.22, -0.1), WOOD, "paint", (0, 0, -2), bevel=0.02)
        words(m, "EAT", 1.15, (0, 0.95, 0), ORANGE, thick=0.16, crooked=8, gap=1.15, mat="glow")
    with m.moved((-4.3, top, -2.0)):
        m.tube([(0, -0.2, 0), (0.05, 1.3, 0), (0.3, 1.75, 0.1), (0.36, 2.9, 0.12)], 0.17, (0.42, 0.40, 0.48), "paint", sides=8)
        m.lathe([(0.45, 0), (0.06, 0.3)], (0.36, 3.0, 0.12), (0.68, 0.36, 0.24), "paint", (0, 0, 10), sides=10)
    with m.moved((-2.2, top, -2.3), (0, 12, -3)):
        for x in (-0.6, 0.6):
            for z in (-0.4, 0.4):
                m.box((0.1, 0.7, 0.1), (x, -0.1, z), WOOD_DARK, "paint", (z * 12, 0, -x * 12), bevel=0.02)
        m.cyl(0.62, 1.9, (0, 1.22, 0), (0.68, 0.36, 0.24), "paint", sides=14, lie="x", bevel=0.08)
        for x in (-0.6, 0.55):
            m.cyl(0.65, 0.1, (x, 1.22, 0), (0.50, 0.33, 0.24), "paint", sides=14, lie="x", bevel=0.02)
        patch(m, 0.7, 0.5, (0.1, 1.3, 0.63), (0.60, 0.66, 0.62), (0, 0, 9))
    # light: OPEN in the small window, three lamps over the counter, a tube round the roof's edge
    words(m, "OPEN", 0.34, (4.2, 1.95, d / 2 - 0.2), ORANGE, thick=0.04, wide=1.0, mat="glow")
    for x in (-4.0, -1.6, 0.8):
        m.box((0.03, 0.5, 0.03), (x, h - 0.5, -0.9), PLUM, "paint", bevel=0)
        ball(m, 0.2, (x, h - 0.62, -0.9), WARM, "glow", 12, 6, squash=0.8)
    for x, rot, long in ((0, 0, w + 0.84), (-w / 2 - 0.42, 90, d + 0.84), (w / 2 + 0.42, 90, d + 0.84)):
        z = d / 2 + 0.42 if rot == 0 else 0
        m.box((long, 0.07, 0.07), (x, h + 0.08, z), WARM, "glow", (0, rot, 0), bevel=0)
    # what is solid
    m.solid((w, FLOOR, d))
    m.solid((w, h, T), (0, 0, -d / 2 + T / 2))
    for x in (-1, 1):
        m.solid((T, h, d), (x * (w / 2 - T / 2), 0, 0))
    z = d / 2 - T / 2
    m.solid((door[0] + w / 2, h, T), ((door[0] - w / 2) / 2, 0, z))
    m.solid((w / 2 - door[1], h, T), ((door[1] + w / 2) / 2, 0, z))
    m.solid((door[1] - door[0], h - door[3], T), ((door[0] + door[1]) / 2, door[3], z))
    m.solid((w + 0.6, 0.6, d + 0.6), (0, h, 0))


@piece("stops")
def roof_pan(m):
    """A frying pan as big as a car with a fried egg and two rashers in it, propped up on the roof and tilted to the road, its
    handle up in the air. 0: on the roof, under its middle."""
    m.rounds = 2
    for x, tall, lean in ((-1.5, 2.6, (7, 10)), (1.4, 2.9, (-6, 8)), (0.1, 3.4, (2, -6))):
        post(m, (x, -0.3, -0.9 if x else -1.6), tall, 0.13, WOOD_DARK, "wood", lean, square=True, solid=False)
    m.box((3.6, 0.16, 0.14), (0, 1.0, -0.75), WOOD, "wood", (0, 0, 5), bevel=0.03)
    with m.moved((0, 2.25, 0.25), (57, 24, 0)):
        iron = (0.22, 0.20, 0.27)
        m.lathe([(0.02, 0), (2.0, 0), (2.32, 0.46), (2.36, 0.52), (2.22, 0.52), (1.94, 0.13), (0.02, 0.13)], (0, 0, 0), iron, "steel", sides=26)
        with m.moved((0, 0.3, 0), (0, -40, 0)):      # (the handle: up and away)
            m.box((3.0, 0.16, 0.52), (-3.55, 0, 0), iron, "steel", (0, 0, -4), bevel=0.05, taper=0.8)
            m.box((1.5, 0.26, 0.62), (-4.55, -0.05, 0), WOOD, "wood", (0, 0, -4), bevel=0.08)
            m.cyl(0.2, 0.3, (-5.05, -0.07, 0), iron, "steel", sides=10, bevel=0.03)
        egg = []
        for k in range(28):
            a = k * math.tau / 28
            r = 1.0 + 0.14 * math.sin(3 * a + 0.6) + 0.08 * math.sin(5 * a + 2.0)
            egg.append((math.cos(a) * r * 1.42 + 0.25, math.sin(a) * r * 1.2 - 0.25))
        m.extrude(egg, 0.16, (0, 0.12, 0), (1.0, 0.98, 0.93), "toy", bevel=0.07, along="y")
        ball(m, 0.56, (0.45, 0.33, 0.1), YELLOW, "toy", 18, 8, squash=0.5)
        for k, (x, z, turn) in enumerate(((-1.25, 0.2, 68), (-0.95, -0.9, 52))):
            m.box((1.7, 0.09, 0.36), (x, 0.13, z), MEAT, "toy", (0, turn, 0), bevel=0.03)
            m.box((1.72, 0.10, 0.09), (x, 0.13, z), FAT, "toy", (0, turn, 0), bevel=0.02)
    m.solid((4.4, 3.6, 2.4), (0.2, 0.3, 0.3))


@piece("stops")
@crooked(lean=(2.2, 0), twist=7, swell=0.08)
@tall_sign
def sign_diner(m):
    """BAD in letters a man high, and the NOT nailed on afterwards, hanging by one bolt. Its faces look up and down the road."""
    m.rounds = 2
    post(m, (-1.5, 0, 0), 10.5, 0.2, RED, "paint", (1.2, 0))
    post(m, (1.45, 0, 0), 8.6, 0.2, RED, "paint", (-1.6, 0))
    for x in (-1.5, 1.45):
        m.cyl(0.46, 0.4, (x, 0, 0), CONCRETE, "plaster", sides=14, top=0.34, bevel=0.07)
    with m.moved((0, 6.75, 0), (0, 0, 2.5)):
        board(m, 5.5, 2.6, 0.44, (0, 0, 0), RED, WHITE, rim=0.15, r=0.42)
        both_sides(m, lambda: words(m, "BAD", 1.62, (0, -0.02, 0.25), WHITE, thick=0.09, wide=4.5))
        for z in (-0.26, 0.26):
            for k in range(9):
                for y in (-1.16, 1.16):
                    ball(m, 0.085, (-2.3 + k * 0.575, y, z), WARM, "glow", 8, 4)
    with m.moved((0.15, 4.6, 0), (0, 0, -4)):
        board(m, 3.9, 1.05, 0.36, (0, 0, 0), WHITE, RED, rim=0.09, r=0.24)
        both_sides(m, lambda: words(m, "DINER", 0.64, (0, 0, 0.205), RED, thick=0.06, wide=3.0, gap=1.1))
    with m.moved((-1.3, 10.0, 0), (0, 0, -19)):      # (from the bolt at the top of the long post)
        planks(m, 3.4, 1.3, (1.5, -1.3, 0), CREAM, 3, ragged=0.2, thick=0.1)
        with m.moved((1.5, -0.65, 0)):
            both_sides(m, lambda: words(m, "NOT", 0.9, (0, 0, 0.055), PLUM, thick=0.04, crooked=4, wide=2.7))
        m.cyl(0.11, 0.3, (0.1, -0.12, 0), CAGE, "paint", sides=8, lie="z", bevel=0.02)
    m.solid((5.5, 2.6, 0.44), (0, 5.45, 0))


@piece("stops", shadow=False)
def diner_lamps(m):
    """Ten metres of lamps on a wire that hangs: from 0 to +x, where it ends 2 m lower. Between a sign and a roof."""
    span, fall, sag = 10.0, -2.0, 1.3
    points = []
    for k in range(21):
        t = k / 20
        points.append((span * t, fall * t - sag * 4 * t * (1 - t), 0.25 * math.sin(t * 5)))
    m.tube(points, 0.018, PLUM, "rubber", sides=4)
    for k in range(1, 20):
        x, y, z = points[k]
        tone = (WARM, WARM, (1.0, 0.45, 0.3), WARM, (0.6, 0.95, 0.8))[k % 5]
        m.cyl(0.035, 0.07, (x, y - 0.08, z), PLUM, "rubber", sides=6, bevel=0)
        ball(m, 0.085, (x, y - 0.15, z), tone, "glow", 8, 5, squash=1.2)


@piece("stops")
@crooked(lean=(4, -3), twist=6)
def menu_board(m):
    """What there is today, on two boards leaning against each other by the door. Its face is +z."""
    for s in (-1, 1):
        with m.moved((0, 0, s * 0.3), (s * 15, 0, 0)):
            planks(m, 0.95, 1.25, (0, 0, 0), CREAM if s > 0 else WOOD_PALE, 5, thick=0.04, ragged=0.08)
            for x in (-0.42, 0.42):
                m.box((0.07, 1.4, 0.05), (x, 0, -s * 0.04), WOOD_DARK, "wood", bevel=0.012)
    with m.moved((0, 0, 0.3), (15, 0, 0)):
        for k, (text, ink, tall) in enumerate((("EGGS", RED, 0.24), ("PIE", TEAL, 0.24), ("MORE EGGS", PLUM, 0.15))):
            words(m, text, tall, (0, 1.03 - k * 0.34, 0.03), ink, thick=0.012, wide=0.8, crooked=6)
    m.solid((0.95, 1.2, 0.7))
