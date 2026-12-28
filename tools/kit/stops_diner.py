"""The diner, Not Bad (group "stops"): a red and white box that leans, a frying pan as big as a car on its roof, and a sign
whose NOT hangs by one bolt. What stands inside it is in stops_things.py."""
import math

from look import piece
from palette import *  # noqa: F403
from stops_parts import DARK_GLASS, WHITE, awning, bend, tin, tyre, ball, board, both_sides, crooked, flat_roof, made_of, patch, planks, post, tall_sign, tiles, wall, window, words

T = 0.2          # a wall's thickness
FLOOR = 0.05
MINTY = (0.70, 0.86, 0.80)
FAT = (0.96, 0.78, 0.70)
MEAT = (0.80, 0.24, 0.26)
BROWN = (0.52, 0.27, 0.16)
BUN = (0.87, 0.58, 0.28)
BACK_DOOR = (2.2, 3.5)      # in the diner's back wall, from its middle: where the kitchen is nailed on
TIN = (0.60, 0.66, 0.62)
RUST = (0.68, 0.36, 0.24)


def _walls(m, w, d, h, color, inside, front, sides, floor, back=()):
    """Four walls on a floor: white outside, another colour inside. Openings as wall() takes them."""
    f, s = d / 2 - T / 2, w / 2 - T / 2
    m.box((w, FLOOR, d), (0, 0, 0), floor, "plaster", bevel=0.01, wob=0)
    for z, rot, holes, wide in ((f, 0, front, w), (-f, 180, back, w)):
        wall(m, -wide / 2, wide / 2, 0, h, T, color, holes, (0, 0, z), (0, rot, 0))
    for x, rot, holes in ((-s, -90, sides[0]), (s, 90, sides[1])):
        wall(m, -d / 2 + 0.02, d / 2 - 0.02, 0, h, T, color, holes, (x, 0, 0), (0, rot, 0))
    for z, rot, holes, wide in ((f - T / 2 - 0.02, 0, front, w - 2 * T), (-f + T / 2 + 0.02, 180, back, w - 2 * T)):
        wall(m, -wide / 2, wide / 2, FLOOR, h, 0.03, inside, holes, (0, 0, z), (0, rot, 0), bevel=0)
    for x, rot, holes in ((-s + T / 2 + 0.02, -90, sides[0]), (s - T / 2 - 0.02, 90, sides[1])):
        wall(m, -d / 2 + T, d / 2 - T, FLOOR, h, 0.03, inside, holes, (x, 0, 0), (0, rot, 0), bevel=0)


def _stripes(m, w, d, rows, front, sides, back=()):
    """Painted stripes right round the house, a finger proud of the wall."""
    f, s = d / 2 - T / 2, w / 2 - T / 2
    for low, high, color in rows:
        for z, rot, holes in ((f, 0, front), (-f, 180, back)):
            wall(m, -w / 2 - 0.02, w / 2 + 0.02, low, high, T + 0.05, color, holes, (0, 0, z), (0, rot, 0), mat="paint", bevel=0.012)
        for x, rot, holes in ((-s, -90, sides[0]), (s, 90, sides[1])):
            wall(m, -d / 2, d / 2, low, high, T + 0.05, color, holes, (x, 0, 0), (0, rot, 0), mat="paint", bevel=0.012)


@piece("stops")
@crooked(lean=(-4.0, 2.8), sag=0.42, swell=0.08)      # (no wave: the stripes and the lining would part from the walls)
@made_of(cloth="paint", steel="paint")
def diner_box(m):
    """The house: 10.4 x 6.2 inside its walls, the door right of the middle. Lit from inside: lamps, a tube round the roof."""
    w, d, h = 10.4, 6.2, 3.2
    door = (1.5, 3.0, 0, 2.4)
    left, right = (-4.7, 0.9, 1.05, 2.4), (3.6, 4.8, 1.05, 2.4)
    side = (-1.9, 1.9, 1.05, 2.4)
    front = [door, left, right]
    back = [(-BACK_DOOR[1], -BACK_DOOR[0], 0, 2.3)]      # (seen from behind: the way out to the kitchen)
    _walls(m, w, d, h, WHITE, MINTY, front, ([side], [side]), CREAM, back)
    _stripes(m, w, d, [(0, 0.26, RED), (0.62, 0.74, RED), (0.82, 1.0, RED), (2.56, 2.92, RED), (3.0, 3.1, RED)], front, ([side], [side]), back)
    wall(m, -BACK_DOOR[1] - 0.1, -BACK_DOOR[0] + 0.1, 0, 2.4, 0.3, WOOD_DARK, [(-BACK_DOOR[1], -BACK_DOOR[0], -1, 2.3)], (0, 0, -d / 2 + 0.1), (0, 180, 0), mat="paint", bevel=0.02)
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
    with m.moved((-3.5, top, d / 2 - 0.45), (0, 7, -4)):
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
    # what is solid: the back with its door, the front with its door and, where the big panes are, only what is under and
    # over them (the panes themselves are diner_panes: eyes go through those)
    m.solid((w, FLOOR, d))
    for a, b in ((-w / 2, BACK_DOOR[0]), (BACK_DOOR[1], w / 2)):
        m.solid((b - a, h, T), ((a + b) / 2, 0, -d / 2 + T / 2))
    for x in (-1, 1):
        m.solid((T, h, d), (x * (w / 2 - T / 2), 0, 0))
    z = d / 2 - T / 2
    m.solid((door[0] + w / 2, left[2], T), ((door[0] - w / 2) / 2, 0, z))
    m.solid((w / 2 - door[1], right[2], T), ((door[1] + w / 2) / 2, 0, z))
    m.solid((w, h - door[3], T), (0, door[3], z))
    m.solid((door[0] - left[1], door[3], T), ((door[0] + left[1]) / 2, 0, z))
    m.solid((right[0] - door[1], door[3], T), ((right[0] + door[1]) / 2, 0, z))
    m.solid((w + 0.6, 0.72, d + 0.6), (0, h, 0))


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
    m.solid((5.0, 2.6, 0.44), (0.25, 5.45, 0))


@piece("stops", shadow=False)
def diner_lamps(m):
    """Eleven metres of lamps on a wire that hangs: from 0 to +x, where it ends 2 m lower. Between a sign and a roof."""
    span, fall, sag = 11.3, -2.0, 1.3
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
    m.solid((0.3, 0.2, 0.3), (span / 2, -2.4, 0.15))      # (where it hangs lowest, far over everybody's head)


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


# --- Inside, and at the door ---------------------------------------------------------------------

@piece("stops")
@crooked(lean=(3.5, -2.5), swell=0.06)
def soda_machine(m):
    m.rounds = 3
    m.box((0.95, 1.85, 0.75), (0, 0.05, 0), RED, "paint", bevel=0.10, wob=0)
    m.rounds = 2
    m.box((0.85, 0.1, 0.65), (0, 0, 0), CAGE, "steel", bevel=0.02)
    m.box((0.78, 0.60, 0.05), (0, 1.16, 0.36), WHITE, "toy", bevel=0.03)
    words(m, "POP", 0.34, (0, 1.46, 0.385), RED, thick=0.025, wide=0.62)
    for k in range(4):
        m.box((0.13, 0.09, 0.04), (-0.27 + k * 0.18, 0.96, 0.37), (YELLOW, TEAL, WHITE, ORANGE)[k], "toy", bevel=0.015)
    m.box((0.58, 0.24, 0.04), (0, 0.42, 0.36), PLUM, "toy", bevel=0.02)
    m.box((0.62, 0.05, 0.10), (0, 0.38, 0.38), STEEL, "steel", bevel=0.015)
    m.solid((0.95, 1.9, 0.78))


@piece("stops")
@crooked(sag=0.05, wave=0.02)
def diner_counter(m):
    """Red, steel-topped. Guests sit at +z."""
    m.rounds = 2
    m.box((5.2, 0.94, 0.56), (0, 0, 0), RED, "paint", bevel=0.05, wob=0)
    m.box((5.24, 0.16, 0.60), (0, 0, 0), NAVY, "paint", bevel=0.02, wob=0)
    for y in (0.24, 0.32, 0.40):
        m.box((5.22, 0.035, 0.585), (0, y, 0), WHITE, "paint", bevel=0.008, wob=0)
    m.box((5.36, 0.09, 0.80), (0, 0.94, 0.03), WHITE, "eye", bevel=0.035, wob=0)
    m.box((5.39, 0.045, 0.83), (0, 0.962, 0.03), (0.78, 0.78, 0.80), "chrome", bevel=0.01, wob=0)
    m.solid((5.3, 1.03, 0.76), (0, 0, 0.03))


@piece("stops", shadow=False)
@crooked(lean=(3, 2), twist=10)
def stool(m):
    m.rounds = 2
    m.lathe([(0.21, 0), (0.20, 0.03), (0.07, 0.07), (0.045, 0.12), (0.045, 0.60)], (0, 0, 0), (0.74, 0.74, 0.78), "chrome", sides=18)
    m.cyl(0.20, 0.09, (0, 0.60, 0), (0.80, 0.80, 0.83), "chrome", sides=22, bevel=0.012)
    m.lathe([(0.195, 0.69), (0.215, 0.71), (0.21, 0.75), (0.16, 0.775), (0.02, 0.785)], (0, 0, 0), RED, "eye", sides=22)
    m.solid_round(0.2, 0.78)


@piece("stops")
@crooked(sag=0.04, lean=(1.5, 0), wave=0.015)
@made_of(steel="chrome", toy="eye")
def booth(m):
    """Two benches and a table between them; the benches face each other along x, the window is at +z."""
    m.rounds = 3
    for s in (-1, 1):
        m.box((0.56, 0.16, 1.24), (s * 0.80, 0.34, 0), RED, "eye", bevel=0.06, wob=0)
        m.box((0.54, 0.34, 1.20), (s * 0.80, 0, 0), WHITE, "paint", bevel=0.02, wob=0)
        for k in range(4):
            m.box((0.16, 0.72, 0.31), (s * 1.03, 0.44, -0.465 + k * 0.31), RED, "eye", (0, 0, -s * 5), bevel=0.055, wob=0)
    m.rounds = 2
    m.box((0.84, 0.06, 1.16), (0, 0.72, 0), WHITE, "eye", bevel=0.025, wob=0)
    m.box((0.86, 0.035, 1.18), (0, 0.73, 0), (0.70, 0.70, 0.74), "steel", bevel=0.01, wob=0)
    m.cyl(0.05, 0.72, (0, 0, 0), (0.74, 0.74, 0.78), "chrome", sides=12)
    m.cyl(0.24, 0.04, (0, 0, 0), (0.74, 0.74, 0.78), "chrome", sides=16)
    with m.moved((0.12, 0.78, 0.40)):      # (ketchup, mustard)
        for x, tone in ((0, RED), (0.09, YELLOW)):
            m.lathe([(0.032, 0), (0.034, 0.10), (0.012, 0.135), (0.006, 0.17)], (x, 0, 0), tone, "toy", sides=10)
    for s in (-1, 1):
        m.solid((0.56, 0.5, 1.24), (s * 0.80, 0, 0))
        m.solid((0.16, 0.7, 1.24), (s * 1.02, 0.44, 0))
    m.solid((0.86, 0.08, 1.18), (0, 0.70, 0))
    m.solid_round(0.06, 0.72)


@piece("stops")
@crooked(lean=(-3, 2), swell=0.08)
@made_of(toy="eye", paint="eye")
def jukebox(m):
    m.rounds = 3
    arch = [(-0.46, 0.0), (0.46, 0.0), (0.46, 1.05)] + [(math.cos(math.pi * k / 12) * 0.46, 1.05 + math.sin(math.pi * k / 12) * 0.46) for k in range(1, 12)] + [(-0.46, 1.05)]
    m.extrude(arch, 0.56, (0, 0, 0), WOOD_DARK, "wood", bevel=0.07)

    def hoop(r, thick, tone, mat, z):
        path = [(-r, 0.30, z), (-r, 1.05, z)] + [(-math.cos(math.pi * k / 10) * r, 1.05 + math.sin(math.pi * k / 10) * r, z) for k in range(1, 10)] + [(r, 1.05, z), (r, 0.30, z)]
        m.tube(path, thick, tone, mat, sides=8)
    hoop(0.40, 0.035, (1.0, 0.62, 0.25), "glow", 0.28)
    hoop(0.32, 0.030, (0.95, 0.35, 0.35), "glow", 0.28)
    m.extrude([(-0.27, 0.98), (0.27, 0.98), (0.27, 1.05)] + [(math.cos(math.pi * k / 10) * 0.27, 1.05 + math.sin(math.pi * k / 10) * 0.27) for k in range(1, 10)] + [(-0.27, 1.05)],
              0.05, (0, 0, 0.275), DARK_GLASS, "eye", bevel=0.01)
    m.cyl(0.17, 0.02, (0, 1.12, 0.31), PLUM, "eye", sides=20, lie="z", bevel=0)
    m.cyl(0.06, 0.03, (0, 1.12, 0.31), YELLOW, "toy", sides=14, lie="z", bevel=0)
    m.box((0.56, 0.13, 0.10), (0, 0.80, 0.29), CREAM, "toy", (-20, 0, 0), bevel=0.02)
    for k in range(6):
        m.box((0.05, 0.04, 0.03), (-0.20 + k * 0.08, 0.85, 0.345), RED if k % 2 else WHITE, "toy", bevel=0.01)
    for k in range(5):
        m.box((0.035, 0.44, 0.03), (-0.20 + k * 0.10, 0.28, 0.28), YELLOW, "paint", bevel=0.01)
    m.solid((0.92, 1.45, 0.6))


@piece("stops")
@crooked(sag=0.06, lean=(-1.2, 0), wave=0.02)
@made_of(steel="eye", chrome="eye", toy="paint")
def back_bar(m):
    """Behind the diner's counter: a low cupboard with the coffee machine, a rack of mugs, the pie. Front +z."""
    m.rounds = 2
    m.box((5.2, 0.88, 0.46), (0, 0, 0), CREAM, "paint", bevel=0.03)
    m.box((5.3, 0.07, 0.52), (0, 0.88, 0.02), WHITE, "eye", bevel=0.02)
    for k in range(6):
        m.box((0.74, 0.60, 0.03), (-2.15 + k * 0.86, 0.16, 0.235), RED, "paint", bevel=0.015)
        m.box((0.16, 0.03, 0.03), (-2.15 + k * 0.86, 0.66, 0.26), STEEL, "steel", bevel=0.008)
    for y in (1.55, 1.98):
        m.box((3.0, 0.05, 0.28), (1.0, y, -0.08), WOOD, "wood", bevel=0.012)
    for k in range(11):
        if k != 4:
            x = -0.36 + k * 0.265
            tone = (WHITE, WHITE, RED, WHITE, TEAL)[k % 5]
            m.cyl(0.07, 0.13, (x, 1.60, -0.05), tone, "eye", sides=12, bevel=0.01)
            m.tube([(x + 0.065, 1.70, -0.05), (x + 0.115, 1.69, -0.05), (x + 0.115, 1.63, -0.05), (x + 0.065, 1.62, -0.05)], 0.011, tone, "eye", sides=5)
    for k in range(7):
        m.cyl(0.12, 0.012 * 1.2 * (3 + k % 3), (-0.3 + k * 0.42, 2.03, -0.08), WHITE, "eye", sides=16, bevel=0.006)
    with m.moved((-1.55, 0.95, 0)):        # (the coffee machine)
        m.box((0.90, 0.16, 0.42), (0, 0, 0), CAGE, "steel", bevel=0.03)
        m.box((0.90, 0.60, 0.20), (0, 0.10, -0.10), (0.78, 0.78, 0.80), "chrome", bevel=0.04)
        m.box((0.92, 0.24, 0.42), (0, 0.58, 0), RED, "paint", bevel=0.06)
        words(m, "COFFEE", 0.12, (0, 0.71, 0.21), WHITE, thick=0.015, wide=0.72)
        for x in (-0.23, 0.23):
            m.lathe([(0.095, 0), (0.115, 0.05), (0.115, 0.14), (0.075, 0.22), (0.085, 0.25)], (x, 0.17, 0.06), BROWN, "eye", sides=16)
            m.box((0.03, 0.15, 0.06), (x + 0.12, 0.22, 0.10), PLUM, "toy", bevel=0.01)
    with m.moved((0.6, 0.95, 0.03)):       # (the pie, one slice gone)
        m.cyl(0.20, 0.03, (0, 0, 0), WHITE, "eye", sides=20, bevel=0.008)
        rim = [(0, 0)] + [(math.cos(math.radians(40 + 320 * k / 16)) * 0.16, math.sin(math.radians(40 + 320 * k / 16)) * 0.16) for k in range(17)]
        m.extrude(rim, 0.08, (0, 0.03, 0), BUN, "toy", bevel=0.015, along="y")
        m.lathe([(0.19, 0.03), (0.19, 0.12), (0.13, 0.19), (0.02, 0.215)], (0, 0, 0), (0.55, 0.78, 0.82), "glass", sides=18)
    m.solid((5.25, 0.95, 0.5))
    m.solid((3.0, 0.5, 0.28), (1.0, 1.55, -0.08))
    m.solid((0.92, 0.85, 0.42), (-1.55, 0.95, 0))


@piece("stops", shadow=False)
def mug(m):
    m.cyl(0.045, 0.09, (0, 0, 0), WHITE, "eye", sides=14, bevel=0.008)
    m.cyl(0.036, 0.004, (0, 0.089, 0), BROWN, "eye", sides=12, bevel=0)
    m.tube([(0.042, 0.072, 0), (0.078, 0.068, 0), (0.078, 0.028, 0), (0.042, 0.022, 0)], 0.008, WHITE, "eye", sides=5)
    m.solid_round(0.045, 0.09)


@piece("stops", shadow=False)
def diner_walk(m):
    """The slabs before the diner's door, 11.6 x 2.6, none of them level any more; 0 is the middle of their back edge."""
    x = -5.8
    for k, wide in enumerate((1.9, 2.2, 1.7, 2.1, 1.8, 1.9)):
        deep = 2.6 + m.rnd.uniform(-0.25, 0.2)
        tone = tuple(c * m.rnd.uniform(0.92, 1.05) for c in CONCRETE)
        m.box((wide - 0.04, 0.07, deep), (x + wide / 2, -0.02, deep / 2), tone, "plaster", (m.rnd.uniform(-1.2, 1.2), m.rnd.uniform(-2, 2), m.rnd.uniform(-1.5, 1.5)), bevel=0.02, wob=0.03)
        x += wide
    for x, z in ((-5.2, 2.5), (4.9, 2.4), (1.2, 2.75)):      # (what broke off)
        m.box((0.5, 0.06, 0.35), (x, -0.02, z), CONCRETE, "plaster", (0, m.rnd.uniform(0, 90), 3), bevel=0.02, wob=0.05)
    m.solid((11.6, 0.04, 2.6), (0, 0, 1.3))


# --- Round the diner: what makes it a place to walk about in ---------------------------------------

@piece("stops", see_through=True, shadow=False)
def diner_panes(m):
    """The glass of the diner's two front windows as something solid that eyes go through: the keeper sees who is outside, and
    nothing walks or flies in. Stands where diner_box stands. All there is to see of it is a putty line under and over each."""
    w, d = 10.4, 6.2
    z = d / 2 - T / 2
    for a, b in ((-w / 2 + T, 0.9), (3.6, w / 2 - T)):
        for y in (1.05, 2.37):
            m.box((b - a, 0.03, 0.03), ((a + b) / 2, y, z), CREAM, "paint", bevel=0)
        m.solid((b - a, 1.35, 0.06), ((a + b) / 2, 1.05, z))
    bend(m, lean=(-4.0, 2.8))


@piece("stops")
@crooked(lean=(3.0, -3.5), sag=0.3, swell=0.05)
@made_of(plaster="wood", rubber="paint", steel="paint")
def diner_kitchen(m):
    """Nailed on behind the diner: a shed of boards under falling tin, a drum for a stove, a door out to the yard that never
    shuts. Its open side (+z) stands against the diner's back door. Beside it (-x) the grill: half a drum on crossed legs."""
    w, d, h = 4.4, 3.2, 2.9
    m.box((w, FLOOR, d), (0, 0, 0), CONCRETE, "wood", bevel=0.01, wob=0)
    planks(m, d, 2.4, (-w / 2 + 0.05, FLOOR, 0), WOOD, 9, (0, -90, 0), thick=0.08, ragged=0.25, upright=True)
    planks(m, d, 2.4, (w / 2 - 0.05, FLOOR, 0), WOOD_PALE, 9, (0, 90, 0), thick=0.08, ragged=0.25, upright=True)
    planks(m, 1.5, 2.3, (-1.45, FLOOR, -d / 2 + 0.05), WOOD, 5, (0, 180, 0), thick=0.08, ragged=0.3, upright=True)
    planks(m, 1.5, 2.3, (1.45, FLOOR, -d / 2 + 0.05), WOOD_DARK, 5, (0, 180, 0), thick=0.08, ragged=0.3, upright=True)
    m.box((1.7, 0.18, 0.12), (0, 2.08, -d / 2 + 0.05), WOOD_DARK, "wood", (0, 0, 3), bevel=0.02)
    with m.moved((0.7, FLOOR, -d / 2 - 0.05), (0, -112, 3)):      # (the door, open for good)
        planks(m, 1.25, 1.95, (-0.63, 0, 0), RED, 4, thick=0.05, ragged=0.08, upright=True)
        for y in (0.4, 1.5):
            m.box((1.2, 0.12, 0.04), (-0.63, y, 0.045), WOOD_DARK, "wood", (0, 0, 12 if y < 1 else -9), bevel=0.01)
    drop = 10
    with m.moved((0, h, d / 2 + 0.1), (-90 - drop, 0, 0)):
        for k, tone in enumerate((RUST, TIN, (0.76, 0.42, 0.24), (0.50, 0.60, 0.66))):
            tin(m, w / 4 + 0.22, d + 0.9 - 0.3 * (k % 2), (-w * 0.375 + k * w / 4, 0, 0.03 * (k % 2)), tone, (0, 0, m.rnd.uniform(-2.5, 2.5)))
    for x in (-w / 2 + 0.05, w / 2 - 0.05):
        m.box((0.14, 0.16, d + 0.3), (x, 2.42, 0), WOOD_DARK, "wood", (drop, 0, 0), bevel=0.02)
    # the stove: a drum with a door cut in it, its pipe out through the roof
    m.rounds = 2
    m.cyl(0.34, 0.95, (1.35, FLOOR, -0.7), RUST, "paint", sides=12, bevel=0.04)
    m.box((0.3, 0.26, 0.04), (1.35, 0.3, -0.36), PLUM, "paint", bevel=0.01)
    m.box((0.22, 0.1, 0.02), (1.35, 0.38, -0.34), ORANGE, "glow", bevel=0)
    m.tube([(1.35, 0.95, -0.7), (1.38, 2.3, -0.72), (1.5, 3.1, -0.8), (1.52, 3.75, -0.82)], 0.11, (0.42, 0.40, 0.48), "paint", sides=7)
    m.lathe([(0.3, 0), (0.05, 0.22)], (1.52, 3.8, -0.82), RUST, "paint", (0, 0, -12), sides=8)
    m.cyl(0.2, 0.22, (1.3, 1.0, -0.72), (0.42, 0.40, 0.48), "paint", sides=10, bevel=0.03)      # (a pot)
    # a shelf of tins along the other wall
    m.box((0.3, 0.05, 2.2), (-w / 2 + 0.28, 1.3, -0.2), WOOD_PALE, "wood", (0, 0, -4), bevel=0.012)
    for k, tone in enumerate((RED, YELLOW, TEAL, CREAM, RED, MINT)):
        m.cyl(0.07, 0.17 + 0.04 * (k % 2), (-w / 2 + 0.28, 1.34, -1.1 + k * 0.36), tone, "paint", sides=8, bevel=0.01)
    # the grill outside
    with m.moved((-3.3, 0, -0.4), (0, 14, 0)):
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.box((0.07, 1.0, 0.07), (sx * 0.42, 0, sz * 0.05), WOOD_DARK, "wood", (sz * 24, 0, -sx * 4), bevel=0.012)
        m.cyl(0.4, 1.15, (0, 0.98, 0), (0.27, 0.25, 0.33), "paint", sides=12, lie="x", bevel=0.05)
        m.box((1.0, 0.03, 0.55), (0, 1.22, 0), ORANGE, "glow", bevel=0)      # (the coals never quite go out)
        with m.moved((0, 1.2, -0.38), (-55, 0, 0)):
            m.cyl(0.41, 1.12, (0, 0.2, 0.2), RUST, "paint", sides=12, lie="x", bevel=0.05)
        m.tube([(0.5, 1.2, -0.2), (0.52, 1.9, -0.25), (0.6, 2.3, -0.3)], 0.07, (0.42, 0.40, 0.48), "paint", sides=6)
    m.rounds = 1
    m.solid((w, FLOOR, d))
    for x in (-1, 1):
        m.solid((0.1, 2.4, d), (x * (w / 2 - 0.05), 0, 0))
        m.solid((1.5, 2.3, 0.1), (x * 1.45, 0, -d / 2 + 0.05))
    m.solid((w + 0.3, 0.08, d + 0.5), (0, 2.6, -0.1), (-drop, 0, 0))
    m.solid_round(0.34, 0.95, (1.35, 0, -0.7))
    m.solid((1.2, 1.3, 0.8), (-3.3, 0, -0.4), (0, 14, 0))


@piece("stops")
@crooked(lean=(-6, 4), twist=7, swell=0.07)
@made_of(steel="paint")
def diner_outhouse(m):
    """The diner's other room, out the back: four walls that disagree, a moon in the door, a roof that will go in the next wind."""
    w, h = 1.35, 2.45
    for k, (rot, tone) in enumerate(((0, WOOD), (90, WOOD_PALE), (180, WOOD), (-90, WOOD_DARK))):
        with m.moved((0, 0, 0), (0, rot, 0)):
            planks(m, w, h - 0.25 * (k == 2), (0, 0, w / 2 - 0.04), tone, 5, thick=0.07, ragged=0.16, upright=True)
    with m.moved((0.33, 0.06, w / 2 + 0.02), (0, 14, 1.5)):      # (the door, a hand open)
        planks(m, 0.78, 1.95, (-0.36, 0, 0), TEAL, 3, thick=0.05, ragged=0.06, upright=True)
        moon = [(math.cos(math.radians(a)) * 0.17, math.sin(math.radians(a)) * 0.17) for a in range(70, 291, 20)]
        moon += [(0.11 + math.cos(math.radians(a)) * 0.16, math.sin(math.radians(a)) * 0.16) for a in range(250, 109, -20)]
        m.extrude(moon, 0.03, (-0.36, 1.5, 0.035), PLUM, "paint")
        m.box((0.05, 0.14, 0.05), (-0.68, 0.95, 0.05), RUST, "paint", bevel=0.01)
    with m.moved((0, h - 0.05, w / 2 + 0.3), (-90 - 14, 0, 0)):
        tin(m, 1.0, w + 0.75, (-0.42, 0, 0), RUST, (0, 0, 3))
        tin(m, 1.0, w + 0.5, (0.42, 0, 0.03), TIN, (0, 0, -4))
    patch(m, 0.5, 0.4, (-w / 2 - 0.02, 1.4, 0.1), TIN, (0, -90, 10))
    m.solid((w, h, w))


@piece("stops")
@crooked(lean=(4, 2), twist=5)
@made_of(steel="paint", plaster="paint", toy="paint")
def propane_tank(m):
    """A fat white tank on two blocks that are not the same height, its long way along x. Somebody wrote on it."""
    m.rounds = 2
    m.box((0.22, 0.72, 1.0), (-0.75, 0, 0), CONCRETE, "plaster", bevel=0.04, wob=0.03)
    m.box((0.22, 0.6, 1.0), (0.75, 0, 0), CONCRETE, "plaster", bevel=0.04, wob=0.03)
    m.box((0.3, 0.12, 0.5), (0.75, 0.6, 0.1), WOOD, "paint", (0, 12, 0), bevel=0.02)
    with m.moved((0, 1.26, 0), (0, 0, 2.5)):
        m.cyl(0.56, 2.1, (0, 0, 0), WHITE, "paint", sides=14, lie="x", bevel=0.0)
        for x in (-1.05, 1.05):
            ball(m, 0.56, (x, 0, 0), WHITE, "paint", 14, 8, squash=1.0, rot=(0, 0, 90))
        for x in (-0.6, 0.6):
            m.cyl(0.575, 0.1, (x, 0, 0), (0.86, 0.80, 0.70), "paint", sides=14, lie="x", bevel=0)
        m.cyl(0.13, 0.22, (0.2, 0.52, 0), RED, "paint", sides=10, bevel=0.03)
        m.cyl(0.2, 0.05, (0.2, 0.74, 0), RED, "paint", sides=10, bevel=0.01)
        words(m, "PROBABLY", 0.2, (0, 0.14, 0.565), RED, thick=0.012, wide=1.5, crooked=5)
        words(m, "FULL", 0.24, (0.05, -0.16, 0.555), PLUM, thick=0.012, wide=1.0, crooked=7)
        patch(m, 0.5, 0.36, (-0.75, 0.2, 0.55), TIN, (0, 0, 14))
    m.solid((3.2, 0.72, 1.0))
    m.solid((3.2, 1.1, 1.1), (0, 0.72, 0))


@piece("stops")
@crooked(sag=0.45, lean=(2.5, 3), twist=4)
@made_of(cloth="paint", steel="paint")
def picnic_shade(m):
    """Shade for whoever eats outside: four posts that lean apart, and a roof of whatever was lying about, hanging in the
    middle. 5.6 x 4.0, its edge 2.7 up."""
    w, d, h = 5.6, 4.0, 2.7
    m.rounds = 2
    for sx, sz, lean in ((-1, -1, (-5, -3)), (1, -1, (6, -2)), (-1, 1, (-3, 5)), (1, 1, (4, 4))):
        post(m, (sx * (w / 2 - 0.3), 0, sz * (d / 2 - 0.3)), h + 0.2, 0.1, WOOD_DARK, "wood", lean, square=True)
    m.rounds = 1
    for sz in (-1, 1):
        m.box((w + 0.4, 0.14, 0.1), (0, h - 0.1, sz * (d / 2 - 0.3)), WOOD, "wood", (0, 0, sz * 1.5), bevel=0.02)
    for sx in (-1, 0, 1):
        m.box((0.1, 0.12, d + 0.3), (sx * (w / 2 - 0.3), h + 0.02, 0), WOOD, "wood", (sx * 1.5, 0, 0), bevel=0.02)
    tones = (RED, CREAM, TIN, STRAW, MINT, RUST)
    for k in range(6):
        x, z = (k % 3 - 1) * (w / 3), (k // 3 - 0.5) * (d / 2)
        if k % 2:
            with m.moved((x, h + 0.14, z + d / 4 + 0.1), (-90, 0, 0)):
                tin(m, w / 3 + 0.2, d / 2 + 0.25, (0, 0, 0), tones[k], (0, 0, m.rnd.uniform(-4, 4)))
        else:
            m.box((w / 3 + 0.15, 0.04, d / 2 + 0.2), (x, h + 0.12, z), tones[k], "cloth", (m.rnd.uniform(-3, 3), m.rnd.uniform(-5, 5), 0), bevel=0.01, wob=0.08)
    m.solid((w, 0.1, d), (0, h + 0.05, 0))


@piece("stops", shadow=False)
def stop_ladder(m):
    """4.6 m of ladder, a rung short, its top leaning to -x: against a wall that stands 0.5 m from its foot. The scene puts
    the hand rail beside it."""
    with m.moved((0, 0, 0), (0, 0, 6)):
        for z in (-0.27, 0.27):
            m.box((0.08, 4.6, 0.08), (0, 0, z), WOOD, "wood", (m.rnd.uniform(-1, 1), 0, 0), bevel=0.015)
        for k in range(10):
            if k != 6:
                m.box((0.05, 0.05, 0.6), (0, 0.4 + k * 0.44, 0), WOOD_PALE, "wood", (m.rnd.uniform(-7, 7), 0, 0), bevel=0.01)
    m.solid((0.1, 0.3, 0.6))
