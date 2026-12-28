"""The gas station, Last Drop (group "stops"): everything leans, the canopy sags, and a giant oil can lies on it."""
import math

from look import piece
from palette import *  # noqa: F403
from stops import FLOOR, T, _bands, _open_door, _posts, _shell, _solid_front, _solid_shell
from stops_parts import (DARK_GLASS, RUST, WHITE, awning, ball, bend, board, both_sides, crooked, flat_roof, grown, made_of, patch, planks, post, ring, rounded, tall_sign, tiles,
                         tin, tyre, wall, window, words)


# --- The gas station: Last Drop ------------------------------------------------------------------

LEAN = (2.5, -2.0)      # the shop and the false front nailed to it lean together
SOOT, ASH = (0.13, 0.11, 0.15), (0.25, 0.21, 0.25)
GOLD = (0.98, 0.70, 0.16)


def _lit(color, by=0.85):
    """The colour for a panel lit from inside (`glow`): by day it is the paint it was, at night it is what is seen from far."""
    return tuple(c * by for c in color)


@piece("stops")
@made_of(steel="paint", cloth="paint", wood="paint")
def gas_shop(m):
    w, d, h = 8.4, 5.4, 3.0
    door = (1.0, 2.5, 0, 2.4)
    big = (-3.5, 0.3, 0.9, 2.4)
    side = (-1.4, 1.4, 1.0, 2.3)
    back = (-0.45, 0.75, 0, 2.3)        # (the back door, as its own wall sees it: in the shop's metres it is x -0.75 to 0.45)
    _shell(m, w, d, h, WHITE, CREAM, [door, big], ([side], []), [back])
    _bands(m, w, d, [(0, 0.42, YELLOW)], [door], back=[back])
    wall(m, back[0] - 0.1, back[1] + 0.1, 0, back[3] + 0.1, 0.28, RED, [(back[0], back[1], -1, back[3])], (0, 0, -d / 2 + 0.1), (0, 180, 0), mat="paint", bevel=0.02)
    with m.moved((0.52, 0, -d / 2 - 0.06), (0, 200, 0)):      # (its door stands open, off one hinge)
        planks(m, 1.15, 2.2, (0.6, 0.05, 0), (0.80, 0.30, 0.22), 4, (0, 0, 2.5), upright=True, ragged=0.08, thick=0.05)
    window(m, *big, (0, 0, d / 2 - 0.1), bars=2, frame=RED, glass=False)       # (its pane: gas_shop_glass)
    window(m, *side, (-w / 2 + 0.1, 0, 0), bars=1, rot=(0, -90, 0), frame=RED)
    for k, (text, ink) in enumerate((("MEAT", RED), ("BEER", RED), ("ICE", TEAL))):    # (painted on the side the traffic sees)
        words(m, text, 0.62, (w / 2 - 0.005, 2.42 - k * 0.78, 0), ink, (0, 90, 0), thick=0.02, gap=1.06, crooked=5)
    wall(m, door[0] - 0.12, door[1] + 0.12, 0, door[3] + 0.12, 0.28, RED, [(door[0], door[1], -1, door[3])], (0, 0, d / 2 - 0.1), mat="paint", bevel=0.02)
    _open_door(m, door[1] + 0.12, d / 2 + 0.06, 2.35, RED, 1.35)
    words(m, "NO REFUNDS", 0.36, (-2.3, 2.5, -d / 2 + T + 0.10), RED, thick=0.02, gap=1.05, crooked=4)
    awning(m, 4.5, (-1.6, 2.92, d / 2 + 0.03), (0.93, 0.66, 0.16), WHITE, out=1.05, drop=0.55, stripes=9)       # (it has seen better summers)
    for x, long in ((-3.75, 0.62), (0.55, 0.48)):
        m.box((0.05, long, 0.05), (x, 2.35 - long * 0.4, d / 2 + 0.95), WOOD_DARK, "paint", (-35, 0, 0), bevel=0.01)
    # (lit in the window, day and night)
    with m.moved((-1.6, 1.62, d / 2 - 0.22), (0, 0, -5)):
        m.box((1.5, 0.62, 0.05), (0, 0, 0), PLUM, "paint", bevel=0.02)
        words(m, "OPEN", 0.40, (0, 0.31, 0.03), (1.0, 0.42, 0.26), thick=0.03, mat="glow", wide=1.3)
    for at, size, tone, turn in (((-3.3, 2.75, d / 2 + 0.11), (1.1, 0.7), (0.90, 0.84, 0.70), 0), ((3.6, 1.5, d / 2 + 0.11), (0.9, 1.1), RUST, 0),
                                 ((w / 2 + 0.11, 0.95, -1.6), (1.2, 0.8), (0.62, 0.66, 0.62), 90), ((-w / 2 - 0.11, 2.75, 1.9), (0.8, 0.6), YELLOW, -90)):
        patch(m, *size, at, tone, (0, turn, m.rnd.uniform(-9, 9)))
    m.rounds = 2
    flat_roof(m, w, d, h, WHITE, YELLOW, over=0.3, tall=0.55, band=0.2)
    m.box((1.0, 0.55, 0.8), (-2.4, h + 0.5, -1.2), (0.62, 0.66, 0.62), "paint", (0, 14, 5))       # (the cooler on the roof)
    m.cyl(0.32, 0.08, (-2.4, h + 1.05, -1.2), CAGE, "paint", sides=16)
    bend(m, lean=LEAN, sag=0.16, swell=0.07, wave=0.04)
    f = d / 2 - T / 2
    m.solid((w, FLOOR, d))
    m.solid((w, 0.4, d), (0, h, 0))
    for x in (-1, 1):
        m.solid((T, h, d), (x * (w / 2 - T / 2), 0, 0))
    for x0, x1 in ((-w / 2, -0.75), (0.45, w / 2)):       # (the back wall, but for its door)
        m.solid((x1 - x0, h, T), ((x0 + x1) / 2, 0, -f))
    m.solid((1.2, h - 2.3, T), (-0.15, 2.3, -f))
    for x0, x1, y0, y1 in ((-w / 2, big[0], 0, 2.4), (big[0], big[1], 0, big[2]), (big[1], door[0], 0, 2.4), (door[1], w / 2, 0, 2.4), (-w / 2, w / 2, 2.4, h)):
        m.solid((x1 - x0, y1 - y0, T), ((x0 + x1) / 2, y0, f))      # (the front, but for its door and the big window)


@piece("stops", shadow=False, see_through=True)
def gas_shop_glass(m):
    """The big window's pane, a piece of its own: eyes go through it, the keeper's too; people and bottles don't. The shop's place."""
    d = 5.4
    m.box((3.74, 1.44, 0.06), (-1.6, 0.93, d / 2 - T / 2), (0.55, 0.78, 0.82), "glass", bevel=0, wob=0)
    m.solid((3.74, 1.44, 0.06), (-1.6, 0.93, d / 2 - T / 2))


@piece("stops", shadow=False)
@made_of(steel="wood")
def ladder(m):
    """A ladder nobody trusts, 4.3 m, against whatever stands behind it (-z): two rungs gone, one stile mended with a board.
    Only its picture: where one stands, the stop's scene has a rail to climb by."""
    tall = 4.3
    with m.moved((0, 0, 0.5), (-7, 0, 2)):
        for x, tone in ((-0.27, WOOD_PALE), (0.27, WOOD)):
            m.box((0.09, tall + m.rnd.uniform(-0.2, 0.25), 0.07), (x, 0, 0), tone, "wood", (0, 0, m.rnd.uniform(-1.2, 1.2)), bevel=0.015)
        for k in range(11):
            if k not in (3, 8):
                m.box((0.62 + m.rnd.uniform(-0.04, 0.1), 0.055, 0.06), (m.rnd.uniform(-0.02, 0.02), 0.35 + k * 0.36, 0.0), m.rnd.choice((WOOD, WOOD_PALE, WOOD_DARK)), "wood",
                      (0, 0, m.rnd.uniform(-5, 5)), bevel=0.012)
        patch(m, 0.17, 0.5, (0.27, 2.1, 0.045), WOOD_DARK, (0, 0, 4), mat="wood")
    m.solid((0.6, 0.2, 0.08), (0, 0, 0.5))      # (only its foot: the way up is the scene's rail)


@piece("stops")
@made_of(steel="wood", paint="wood")
def outhouse(m):
    """One seat, a moon in the door, and a lean it has had for years. The door (+z) hangs open on one hinge."""
    w, d, h = 1.4, 1.45, 2.35
    planks(m, w, h, (0, 0, -d / 2), WOOD, 5, upright=True, ragged=0.14, thick=0.06)
    for x in (-1, 1):
        planks(m, d, h + 0.1, (x * w / 2, 0, 0), WOOD, 5, (0, 90, 0), upright=True, ragged=0.16, thick=0.06)
    for x in (-w / 2 + 0.13, w / 2 - 0.13):
        m.box((0.26, h, 0.06), (x, 0, d / 2), WOOD_DARK, "wood", bevel=0.012)
    m.box((w, 0.3, 0.06), (0, h - 0.3, d / 2), WOOD_DARK, "wood", (0, 0, 2), bevel=0.012)
    with m.moved((-w / 2 + 0.28, 0.06, d / 2 + 0.03), (0, -62, 3)):
        planks(m, 0.86, 1.95, (0.43, 0, 0), WOOD_PALE, 4, upright=True, ragged=0.07, thick=0.05)
        for y in (0.4, 1.5):
            m.box((0.9, 0.1, 0.03), (0.43, y, 0.04), WOOD_DARK, "wood", (0, 0, 4), bevel=0.01)
        moon = [(math.cos(a) * 0.16, math.sin(a) * 0.16) for a in (math.radians(70 + 220 * k / 8) for k in range(9))]
        moon += [(0.07 + math.cos(a) * 0.13, math.sin(a) * 0.13) for a in (math.radians(255 - 150 * k / 6) for k in range(7))]
        m.extrude(moon, 0.02, (0.43, 1.25, 0.035), PLUM, "paint")
    m.box((w - 0.14, 0.5, 0.62), (0, 0, -d / 2 + 0.36), WOOD_PALE, "wood", bevel=0.02)
    m.cyl(0.17, 0.02, (0, 0.5, -d / 2 + 0.38), PLUM, "paint", sides=12)
    m.box((w + 0.5, 0.07, d + 0.7), (0, h + 0.12, 0.1), RUST, "paint", (9, 0, 3), bevel=0.02)
    patch(m, 0.7, 0.5, (0.3, h + 0.2, 0.3), (0.62, 0.66, 0.62), (-81, 20, 0))
    with m.moved((0.1, h - 0.02, d / 2 + 0.05), (0, 0, -7)):
        m.box((1.1, 0.3, 0.03), (0, 0, 0), CARD, "wood", bevel=0.006)
        words(m, "OCCUPIED", 0.17, (0, 0.15, 0.02), RED, thick=0.01, wide=0.95, crooked=5)
    bend(m, lean=(5.0, 3.0), twist=5)
    m.solid((w, h, 0.08), (0, 0, -d / 2))
    for x in (-1, 1):
        m.solid((0.08, h, d), (x * w / 2, 0, 0))
    m.solid((w - 0.14, 0.5, 0.62), (0, 0, -d / 2 + 0.36))
    m.solid((w + 0.4, 0.08, d + 0.6), (0, h + 0.1, 0.1), (9, 0, 3))


@piece("stops")
@made_of(plaster="paint", steel="paint", rubber="paint")
def fuel_tank(m):
    """A tank of something, lying on a cradle of timbers that were never the same length, with planks along its top to stand
    on. It runs along x; its name is on the +z side."""
    r, long, up = 1.05, 4.3, 1.7
    m.rounds = 2
    for x in (-1.45, 1.45):
        for z, lean in ((-0.95, 5.0), (0.95, -5.0)):
            post(m, (x + m.rnd.uniform(-0.1, 0.1), 0, z), up + 0.5 + m.rnd.uniform(-0.1, 0.5), 0.11, m.rnd.choice((WOOD, WOOD_DARK)), "wood", (m.rnd.uniform(-3, 3), lean),
                 square=True, solid=False, top=0.85)
        m.box((0.18, 0.18, 2.5), (x, up - 0.18, 0), WOOD_DARK, "wood", (0, m.rnd.uniform(-4, 4), m.rnd.uniform(-3, 3)), bevel=0.03)
        m.box((0.07, 2.4, 0.13), (x + 0.12, 0.2, -0.85), WOOD_PALE, "wood", (40, 0, 0), bevel=0.012)
    for k, tone in enumerate(((0.62, 0.66, 0.62), RUST, (0.86, 0.80, 0.70))):
        m.cyl(r + (0.015 if k == 1 else 0), long / 3 + 0.02, (-long / 3 + k * long / 3, up + r, 0), tone, "paint", sides=16, lie="x", bevel=0.05)
    for x in (-long / 2, long / 2):
        m.cyl(r * 0.6, 0.12, (x, up + r, 0), (0.50, 0.52, 0.52), "paint", sides=12, lie="x", bevel=0.04)
    words(m, "GAS", 0.62, (-0.75, up + r + 0.05, r + 0.012), PLUM, thick=0.03, crooked=5)
    with m.moved((1.05, up + r - 0.02, r + 0.03), (0, 0, -9)):
        m.box((1.5, 0.46, 0.03), (0, -0.23, 0), CARD, "wood", bevel=0.006)
        words(m, "MAYBE", 0.3, (0, 0, 0.02), RED, thick=0.012, wide=1.3, crooked=6)
    patch(m, 0.7, 0.55, (-1.4, up + r - 0.5, r * 0.97), YELLOW, (-12, 0, 10))
    for k, z in enumerate((-0.33, 0.0, 0.33)):
        m.box((long - 0.3 + m.rnd.uniform(-0.3, 0.4), 0.06, 0.3), (m.rnd.uniform(-0.15, 0.15), up + 2 * r - 0.03, z), m.rnd.choice((WOOD, WOOD_PALE)), "wood", (0, m.rnd.uniform(-2, 2), 0), bevel=0.012)
    m.tube([(long / 2 - 0.3, up + 0.1, 0.5), (long / 2 - 0.25, up - 0.5, 0.7), (long / 2 - 0.4, 0.5, 0.9), (long / 2 - 0.9, 0.06, 1.1), (long / 2 - 1.5, 0.05, 0.9)], 0.04, PLUM, "rubber", sides=6)
    bend(m, lean=(-2.5, 1.5), drop=0.22)
    m.solid((long, 2 * r, 1.6), (0, up, 0))
    m.solid((long, 0.1, 1.05), (0, up + 2 * r - 0.07, 0))
    for x in (-1.45, 1.45):
        for z in (-0.95, 0.95):
            m.solid((0.24, up, 0.24), (x, 0, z))


def _false_front(m, x, y, z):
    """Boards in steps along the canopy's front edge, taller than the shop, with the place's name painted on by hand and
    two timbers behind to keep it up. x, y, z: the middle of its foot."""
    tiers = ((0.0, 1.05, 7.8, 4), (1.05, 1.45, 6.0, 5), (2.5, 0.8, 2.7, 3))      # from, tall, wide, boards
    with m.moved((x, y, z)):
        for low, tall, wide, count in tiers:
            planks(m, wide, tall, (0, low, 0), (0.93, 0.86, 0.72), count, ragged=0.24, thick=0.09)
            m.box((wide + 0.3, 0.14, 0.24), (m.rnd.uniform(-0.1, 0.1), low + tall - 0.03, 0), YELLOW, "paint", (0, 0, m.rnd.uniform(-2.5, 2.5)), bevel=0.03)
        words(m, "LAST DROP", 0.88, (0, 1.76, 0.05), RED, thick=0.05, wide=5.3, crooked=4, gap=1.04)
        words(m, "LAST GAS FOR A WHILE", 0.42, (-0.25, 0.52, 0.05), PLUM, thick=0.03, wide=6.3, crooked=1.5, gap=1.08)
        drop = [(math.cos(a) * 0.24, math.sin(a) * 0.24 - 0.08) for a in (math.radians(-215 + 250 * k / 10) for k in range(11))] + [(0.10, 0.22), (0.0, 0.46), (-0.10, 0.22)]
        m.extrude(drop, 0.06, (0, 2.84, 0.06), RED, "paint", bevel=0.02)
        patch(m, 0.62, 0.7, (3.5, 0.62, 0.06), RUST, (0, 0, 7))
        patch(m, 0.7, 0.5, (0.85, 2.92, 0.06), (0.62, 0.66, 0.62), (0, 0, -8))
        for bx in (-2.4, 2.2):       # (what keeps it standing)
            m.box((0.16, 3.1, 0.16), (bx, 0.0, -2.2), WOOD_DARK, "wood", (44, 0, m.rnd.uniform(-3, 3)), bevel=0.03)
        for k in range(7):     # (bulbs on a wire along the first step)
            ball(m, 0.10, (-3.6 + k * 1.2, 1.2 + m.rnd.uniform(-0.04, 0.04), 0.16), WARM, "glow", 8, 5)


def _fascia(m, long, at, rot, y=0.2):
    """A band of painted tin round a roof's edge, in lengths that don't match; one is gone."""
    x = -long / 2
    k = 0
    while x < long / 2 - 0.05:
        each = min(m.rnd.uniform(1.2, 2.6), long / 2 - x)
        tone = (YELLOW, (0.99, 0.80, 0.30), YELLOW, RUST, (0.93, 0.66, 0.16), None)[(k * 5 + int(abs(at[2]) * 3)) % 6]
        if tone:
            with m.moved(at, rot):
                m.box((each - 0.03, 0.24, 0.07), (x + each / 2, y + m.rnd.uniform(-0.03, 0.02), 0), _lit(tone), "glow", (0, 0, m.rnd.uniform(-1.5, 1.5)), bevel=0.02)      # (a lit band round the roof)
        x += each
        k += 1


@piece("stops")
@made_of(steel="paint")
def gas_canopy(m):
    """Over the pumps and one lane, far too big for its two posts: it sags, and its +x end hangs on a timber somebody
    wedged under it. Its back edge rests on the shop; along its front edge stands a false front of boards with the name."""
    w, d, y = 11.6, 9.4, 4.25
    m.rounds = 2
    with m.moved((0, y, 0.15), (-2.5, 0, 0)):
        m.box((w, 0.5, d), (0, 0, 0), WHITE, "plaster", bevel=0.14, wob=0.05)
        m.rounds = 1
        for z in (-d / 2 - 0.02, d / 2 + 0.02):
            _fascia(m, w + 0.1, (0, 0, z), (0, 0, 0))
        for x in (-w / 2 - 0.02, w / 2 + 0.02):
            _fascia(m, d + 0.1, (x, 0, 0), (0, 90, 0))
        for x, turn in ((-2.3, 4), (2.3, -7)):
            m.box((0.5, 0.05, 2.2), (x, -0.04, 1.4), CREAM, "paint", (0, turn, 0), bevel=0.015)
            m.box((0.34, 0.03, 2.0), (x, -0.06, 1.4), WARM, "glow", (0, turn, 0), bevel=0)
        patch(m, 1.6, 1.1, (3.2, -0.012, -2.0), RUST, (90, 20, 0))
        patch(m, 1.1, 0.9, (-3.6, -0.012, 2.4), (0.62, 0.66, 0.62), (90, -15, 0))
        _false_front(m, -1.3, 0.42, d / 2 - 0.3)
        for k in range(10):     # (bulbs under the front edge: at dusk they draw the roof)
            ball(m, 0.11, (-5.4 + k * 1.2, -0.06 + m.rnd.uniform(-0.03, 0.03), d / 2 + 0.02), WARM, "glow", 8, 5)
    m.rounds = 2
    for x, lean in ((-3.9, (1.5, 0.6)), (3.9, (-1.0, -0.8))):
        post(m, (x, 0, 0), y + 0.06, 0.17, YELLOW, "paint", lean, solid=False, top=0.75)
        m.cyl(0.34, 0.36, (x, 0, 0), CONCRETE, "plaster", sides=14, top=0.26, bevel=0.06)
        m.solid_round(0.17, y, (x, 0, 0))
    post(m, (5.55, 0, -0.9), y + 0.02, 0.12, WOOD_DARK, "wood", (-3.0, 2.0), square=True, top=0.9)      # (the wedged timber)
    m.box((0.7, 0.07, 0.3), (5.42, y - 0.06, -0.78), WOOD, "wood", (0, 20, 4), bevel=0.02)
    m.box((0.5, 0.10, 0.5), (5.56, 0, -0.9), WOOD, "wood", (0, 30, 0), bevel=0.02)
    bend(m, lean=(1.0, 0.0), sag=0.34, drop=0.55, wave=0.03)
    m.solid((w, 0.4, d), (0, y - 0.25, 0.15), (-2.5, 0, 0))
    m.solid((7.8, 2.4, 0.2), (-1.3, y + 0.5, d / 2 - 0.15))


@piece("stops")
@made_of(steel="toy")
def giant_can(m):
    """A fibreglass gas can as big as a car, fallen over on the canopy, one fat drop hanging from its spout. 0 is the edge it
    fell over, on the roof: it lies to +x from there, its face with the X to +z."""
    with grown(m, 1.25):
        m.rounds = 3
        with m.moved((0, 0.06, 0), (0, 0, -86)):
            m.box((2.3, 2.95, 1.2), (-1.15, 0, 0), RED, "toy", bevel=0.24, wob=0.09)
            m.rounds = 2
            for turn in (-38, 38):
                for z in (0.6, -0.6):
                    m.box((0.22, 2.75, 0.12), (-1.15 + math.sin(math.radians(turn)) * 1.36, 1.5 - 1.36 * math.cos(math.radians(turn)), z), tuple(c * 0.9 for c in RED), "toy", (0, 0, turn), bevel=0.05)
            for z in (-0.3, 0.0, 0.3):     # (the handle)
                m.tube([(-1.95, 2.9, z), (-1.85, 3.32, z), (-0.95, 3.32, z), (-0.85, 2.9, z)], 0.085, RED, "toy", sides=8)
            m.cyl(0.26, 0.2, (-0.38, 2.9, 0), GOLD, "toy", sides=14, bevel=0.04)
            m.tube([(-0.38, 3.0, 0), (-0.36, 3.3, 0), (-0.15, 3.58, 0.02), (0.22, 3.72, 0.04)], 0.15, GOLD, "toy", sides=10)
            patch(m, 0.8, 0.6, (-1.5, 2.25, 0.615), (0.93, 0.50, 0.40), (0, 0, 12), mat="toy")
        # (the drop, straight down from the spout's mouth whatever the can does)
        m.lathe([(0.02, -0.80), (0.19, -0.76), (0.27, -0.60), (0.25, -0.44), (0.14, -0.22), (0.06, -0.08), (0.03, 0.0)], (3.75, -0.12, 0.04), (0.92, 0.66, 0.16), "glow", sides=14)      # (lit from inside: at night it is what you steer for)
        m.solid((2.95, 2.3, 1.2), (1.5, 0.05, 0))


@piece("stops")
@made_of(steel="paint", plaster="paint")
def air_post(m):
    """FREE AIR, on a post that leans, with a meter that has a face like the pumps and a hose nobody has coiled since."""
    m.rounds = 2
    post(m, (0, 0, 0), 2.5, 0.09, (0.86, 0.80, 0.70), "paint", (0, 0), top=0.85)
    m.cyl(0.26, 0.2, (0, 0, 0), CONCRETE, "plaster", sides=12, top=0.2, bevel=0.05)
    m.box((0.46, 0.6, 0.3), (0, 1.25, 0.02), RED, "paint", bevel=0.08, wob=0.02)
    m.cyl(0.19, 0.06, (0, 1.6, 0.18), WHITE, "toy", sides=18, lie="z", bevel=0.015)
    m.box((0.02, 0.15, 0.015), (0.02, 1.6, 0.215), PLUM, "toy", (0, 0, -40), bevel=0)
    m.tube([(0.2, 1.4, 0.05), (0.34, 1.3, 0.08), (0.36, 0.7, 0.1), (0.3, 0.25, 0.14), (0.42, 0.06, 0.3), (0.75, 0.04, 0.42), (0.95, 0.04, 0.2), (0.8, 0.04, -0.05), (0.55, 0.04, 0.1)], 0.028, PLUM, "rubber", sides=6)
    for turn in (0, 180):
        with m.moved((0, 2.05, 0), (0, turn, 0)):
            with m.moved((0.05, 0, 0.1), (0, 0, 6)):
                planks(m, 1.5, 0.8, (0, 0, 0), CREAM, 3, ragged=0.12, thick=0.05)
                words(m, "FREE AIR", 0.26, (0, 0.56, 0.03), TEAL, thick=0.015, wide=1.3, crooked=4)
                words(m, "NOT TODAY", 0.2, (0, 0.2, 0.03), RED, thick=0.015, wide=1.3, crooked=6)
    bend(m, lean=(-6.0, 3.0))
    m.solid_round(0.12, 2.4)
    m.solid((0.5, 0.6, 0.34), (0, 1.25, 0.02))


@piece("stops")
def pump_island(m):
    m.rounds = 2
    m.box((6.2, 0.16, 1.15), (0, 0, 0), CONCRETE, "plaster", bevel=0.06, wob=0.03)
    for x, lean in ((-2.75, (-6, 3)), (2.75, (4, -5))):
        post(m, (x, 0.1, 0), 0.95, 0.10, YELLOW, "paint", lean, solid=False, top=0.9)
        m.cyl(0.105, 0.14, (x + math.tan(math.radians(lean[0])) * 0.66, 0.72, math.tan(math.radians(lean[1])) * 0.66), RED, sides=10, rot=(lean[1], 0, -lean[0]), bevel=0)
        m.solid_round(0.1, 0.95, (x, 0.1, 0))
    m.solid((6.2, 0.16, 1.15))


def _pump(m, body, trim, ink, works, lean):
    """A fat body, a small waist and a big round head."""
    m.rounds = 3
    m.box((0.80, 1.42, 0.58), (0, 0, 0), body, bevel=0.11, wob=0.02, taper=0.92)
    m.box((0.70, 0.46, 0.50), (0, 1.40, 0), trim, bevel=0.12, wob=0.015)
    m.box((0.86, 0.13, 0.64), (0, 0, 0), CAGE, "steel", bevel=0.03, wob=0)
    m.rounds = 1
    m.cyl(0.06, 0.12, (0, 1.84, 0), STEEL, "steel", sides=12)
    m.rounds = 2
    m.cyl(0.32, 0.14, (0, 2.24, 0), trim, sides=24, lie="z", bevel=0.03)
    m.cyl(0.28, 0.19, (0, 2.24, 0), WHITE, "toy", sides=24, lie="z", bevel=0.02)
    m.rounds = 1

    def face():
        with m.moved((0, 0, 0.27)):
            m.box((0.56, 0.36, 0.03), (0, 0.98, 0), CREAM, "toy", bevel=0.012)
            for k in range(3):
                m.box((0.13, 0.17, 0.02), (-0.16 + k * 0.16, 1.10, 0.02), PLUM, "toy", (0, 0, m.rnd.uniform(-4, 4)), bevel=0.005)
                m.box((0.022, 0.10, 0.012), (-0.16 + k * 0.16, 1.135, 0.035), CREAM, "toy", bevel=0)
            m.box((0.44, 0.045, 0.02), (0, 1.02, 0.02), ink, "toy", bevel=0.005)
            m.box((0.5, 0.05, 0.03), (0, 0.78, 0), STEEL, "steel", bevel=0.012)
        words(m, "GAS", 0.20, (0, 2.24, 0.095), ink, thick=0.012, wide=0.44)
    both_sides(m, face)
    m.box((0.07, 0.24, 0.16), (0.42, 1.0, 0), CAGE, "steel", bevel=0.02)   # (where the nozzle hangs)
    if not works:
        with m.moved((0.02, 0.62, 0.31), (0, 0, -9)):
            m.box((0.62, 0.30, 0.025), (0, 0, 0), CARD, "wood", bevel=0.006)
            words(m, "NOPE", 0.17, (0, 0.15, 0.014), PLUM, thick=0.008, crooked=6, wide=0.52)
    bend(m, lean=lean, swell=0.07)
    m.solid((0.82, 1.86, 0.6))


@piece("stops")
@made_of(steel="paint")
def gas_pump(m):
    _pump(m, RED, WHITE, RED, True, (0.0, 2.5))      # (the nozzle's place must stay where it is: it leans to the front only)


@piece("stops")
@made_of(steel="paint", wood="paint")
def gas_pump_dead(m):
    """Its hose is gone and there is a note on it."""
    _pump(m, (0.86, 0.80, 0.70), RUST, RUST, False, (-5.0, -2.0))


@piece("stops")
def gas_pump_burnt(m):
    """What is left of the pump that worked once the truck has been through it: the same foot, a split black stump with
    something still glowing inside."""
    m.rounds = 2
    m.box((0.86, 0.13, 0.64), (0, 0, 0), SOOT, "steel", bevel=0.03, wob=0)
    for s, tall, lean, tone in ((-1, 1.05, 13, ASH), (1, 0.66, -21, SOOT)):       # (burst down the middle)
        m.box((0.40, tall, 0.56), (s * 0.21, 0.06, 0), tone, "paint", (m.rnd.uniform(-5, 5), 0, lean), bevel=0.06, wob=0.06, taper=0.78)
    for k in range(6):       # (torn tin standing out of it)
        a = k * 1.05 + 0.3
        m.box((0.05, m.rnd.uniform(0.45, 0.95), m.rnd.uniform(0.16, 0.32)), (math.cos(a) * 0.27, 0.35, math.sin(a) * 0.2), ASH if k % 2 else SOOT, "paint",
              (m.rnd.uniform(-25, 25), math.degrees(-a), m.rnd.uniform(-34, 34)), bevel=0.012, wob=0.03, taper=0.35)
    m.tube([(0.02, 0.5, 0), (0.0, 1.05, 0.03), (0.12, 1.42, 0.10), (0.40, 1.52, 0.2)], 0.035, SOOT, "steel", sides=6)      # (what held the head)
    m.box((0.30, 0.34, 0.30), (0, 0.12, 0), (1.0, 0.45, 0.12), "glow", (0, 30, 0), bevel=0.06, wob=0.04)
    m.box((0.14, 0.2, 0.14), (0.05, 0.38, 0.03), (1.0, 0.72, 0.2), "glow", (0, 10, 12), bevel=0.04, wob=0.03)
    m.solid((0.82, 1.0, 0.6))


@piece("stops", shadow=False)
def pump_hose(m):
    """Hanging from the pump's side to its nozzle: whoever takes the nozzle hides it and draws his own. The pump's place."""
    m.tube([(0.40, 1.52, 0), (0.50, 1.50, 0), (0.60, 1.30, 0.03), (0.66, 0.90, 0.08), (0.65, 0.50, 0.10), (0.60, 0.34, 0.09), (0.53, 0.36, 0.07),
            (0.49, 0.55, 0.05), (0.475, 0.80, 0.03), (0.475, 0.92, 0.02)], 0.028, PLUM, "rubber", sides=8)
    m.solid((0.1, 1.1, 0.1), (0.58, 0.36, 0.05))


@piece("stops", shadow=False)
def pump_nozzle(m):
    """In the hand: the grip at 0, the spout forward (+z) and down."""
    m.rounds = 2
    m.box((0.07, 0.11, 0.20), (0, -0.03, 0.02), RED, "paint", bevel=0.025)
    m.tube([(0, -0.16, -0.10), (0, -0.06, -0.09), (0, 0.02, -0.03)], 0.032, PLUM, "rubber", sides=8)
    m.tube([(0, 0.03, 0.10), (0, 0.04, 0.20), (0, -0.02, 0.30), (0, -0.10, 0.36)], 0.02, STEEL, "steel", sides=8)
    m.tube([(0, -0.03, 0.10), (0, -0.09, 0.08), (0, -0.13, -0.02), (0, -0.12, -0.08)], 0.010, STEEL, "steel", sides=6)
    m.solid((0.07, 0.16, 0.42), (0, -0.12, 0.1))


@piece("stops")
@made_of(steel="paint", plaster="paint")
def sign_gas(m):
    """Taller than anything for miles: G, A and S each on a panel of its own, the last hanging by one bolt, a fat drop on
    top, bulbs along the beam. Its faces look up and down the road (+z and -z here); from behind the G is the one that hangs."""
    m.rounds = 2
    for x, tall, lean in ((-2.5, 12.7, (1.2, 0.5)), (2.5, 12.1, (-0.8, -0.6))):
        post(m, (x, 0, 0), tall, 0.24, WHITE, "paint", lean, top=0.7)
        m.cyl(0.55, 0.5, (x, 0, 0), CONCRETE, "plaster", sides=14, top=0.4, bevel=0.08)
        for y in (2.0, 4.0):
            m.cyl(0.245 - y * 0.006, 0.7, (x + math.tan(math.radians(lean[0])) * y, y, 0), RED, sides=10, bevel=0)
    m.box((6.2, 0.26, 0.26), (0, 11.55, 0), RED, "paint", (0, 0, 2.2), bevel=0.05)
    m.box((5.8, 0.22, 0.22), (0, 8.35, 0), RED, "paint", (0, 0, -1.5), bevel=0.05)
    drop = [(math.cos(a) * 0.86, math.sin(a) * 0.86) for a in (math.radians(-215 + 250 * k / 14) for k in range(15))] + [(0.36, 1.16), (0.06, 1.96), (-0.30, 1.16)]
    m.extrude(drop, 0.36, (0.1, 12.55, 0), _lit(RED), "glow", (0, 0, -6), bevel=0.10)
    w, h = 1.8, 2.35
    panels = (((-1.95, 9.95, 0), 5, False), ((0.0, 10.12, 0), -3, False), ((1.12, 11.25, 0), -31, True))
    for k, (at, turn, hangs) in enumerate(panels):
        with m.moved(at, (0, 0, turn)):
            with m.moved((w / 2 - 0.2, -h / 2 + 0.2, 0) if hangs else (0, 0, 0)):
                board(m, w, h, 0.34, (0, 0, 0), _lit(m.rnd.choice((YELLOW, (0.99, 0.80, 0.30), (0.93, 0.66, 0.16)))), _lit(WHITE), rim=0.13, r=0.3, mat="glow")       # (lit from inside)
                words(m, "GAS"[k], 1.62, (0, 0, 0.195), PLUM, thick=0.09, wide=1.45)
                with m.moved((0, 0, 0), (0, 180, 0)):
                    words(m, "GAS"[2 - k], 1.62, (0, 0, 0.195), PLUM, thick=0.09, wide=1.45)
            if hangs:
                for z in (-0.2, 0.2):
                    ball(m, 0.09, (0, 0, z), CAGE, "steel", 8, 5)
    with m.moved((0.1, 7.25, 0), (0, 0, -3.5)):
        board(m, 4.7, 1.05, 0.34, (0, 0, 0), RED, None, r=0.3)

        def name():
            words(m, "LAST DROP", 0.62, (0, 0, 0.17), WHITE, thick=0.06, wide=4.1)
        both_sides(m, name)
    with m.moved((-0.2, 5.3, 0), (0, 0, 5)):      # (nailed on later, by hand)
        for turn in (0, 180):
            with m.moved((0, 0, 0), (0, turn, 0)):
                planks(m, 3.5, 1.2, (0, 0, 0.13), CREAM, 4, ragged=0.2, thick=0.07)
                words(m, "NEXT GAS", 0.36, (0, 0.86, 0.17), PLUM, thick=0.025, wide=3.0, crooked=5)
                words(m, "NO IDEA", 0.42, (0, 0.33, 0.17), RED, thick=0.025, wide=3.0, crooked=6)
    for k in range(8):      # (bulbs along the beam, both faces)
        for z in (-0.19, 0.19):
            ball(m, 0.16, (-2.6 + k * 0.75, 11.56 + (k - 3.5) * 0.029, z * 1.2), WARM, "glow", 8, 5)
    bend(m, lean=(-2.2, 0.0), twist=5, swell=0.05)
    m.solid((5.9, 4.0, 0.4), (-0.15, 8.3, 0))
    m.solid((4.7, 3.0, 0.36), (0, 5.2, 0))
