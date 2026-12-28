"""The pit stop where a run starts, Scenic View (group "stops"): a water tower on crooked legs and not much else."""
import math

from look import piece
from palette import *  # noqa: F403
from stops import FLOOR, T, _bands, _open_door, _posts, _shell, _solid_front, _solid_shell
from stops_parts import (DARK_GLASS, RUST, WHITE, awning, ball, bend, board, both_sides, crooked, flat_roof, grown, made_of, patch, planks, post, ring, rounded, tall_sign, tiles,
                         tin, tyre, wall, window, words)


# --- The start: Scenic View ----------------------------------------------------------------------

TIN = (0.62, 0.66, 0.62)


def _larger(size):
    """Drawn at a handy size, built larger, what is solid too."""
    def wrap(build):
        def bigger(m):
            with grown(m, size):
                build(m)
        bigger.__name__ = build.__name__
        bigger.__doc__ = build.__doc__
        return bigger
    return wrap


@piece("stops")
@_larger(1.2)
@made_of(plaster="paint")
def tank_tower(m):
    """What a run sets out from, and what is seen of the place from far off: a wooden tank on four legs that don't agree,
    SCENIC VIEW painted round it (read from the road and from the lot: +z and -x), and a big arrow hanging off it by one corner, pointing at nothing."""
    foot, head, deck = 1.9, 1.35, 6.3
    m.rounds = 2
    for sx in (-1, 1):
        for sz in (-1, 1):
            lean = (-sx * 5.0 + m.rnd.uniform(-1.2, 1.2), -sz * 5.0 + m.rnd.uniform(-1.2, 1.2))
            post(m, (sx * foot, 0, sz * foot), deck + 0.05, 0.16, m.rnd.choice((WOOD_DARK, WOOD)), "wood", lean, square=True, solid=False, top=0.8)
            m.box((0.6, 0.12, 0.6), (sx * foot, 0, sz * foot), CONCRETE, "plaster", (0, m.rnd.uniform(0, 40), 0), bevel=0.03)
    m.rounds = 1
    for turn in (0, 90, 180, 270):       # (braces: none of them the same)
        with m.moved((0, 0, 0), (0, turn, 0)):
            for low, high, way in ((0.5, 3.0, 1), (0.6, 3.1, -1), (3.2, 5.9, m.rnd.choice((-1, 1)))):
                if m.rnd.random() < 0.2:
                    continue
                wide = foot * 2 - (low + high) / 2 * (foot - head) * 2 / deck
                long = math.hypot(wide, high - low)
                m.box((0.07, long, 0.14), (-way * wide / 2, low, foot - (low + high) / 2 * (foot - head) / deck + 0.04), m.rnd.choice((WOOD, WOOD_PALE, WOOD_DARK)), "wood",
                      (-4.5, 0, -way * math.degrees(math.atan2(wide, high - low)) + m.rnd.uniform(-3, 3)), bevel=0.012)
            m.box((head * 2 + 0.5, 0.14, 0.12), (0, 3.1 + m.rnd.uniform(-0.1, 0.1), foot - 3.1 * (foot - head) / deck + 0.02), WOOD_DARK, "wood", (0, 0, m.rnd.uniform(-3, 3)), bevel=0.02)
    for k in range(7):      # (bulbs along the deck: the tower is what is seen of the place at night)
        ball(m, 0.11, (-1.8 + k * 0.6, deck - 0.1 + m.rnd.uniform(-0.03, 0.03), 2.02), WARM, "glow", 8, 5)
        ball(m, 0.11, (-2.02, deck - 0.1 + m.rnd.uniform(-0.03, 0.03), -1.8 + k * 0.6), WARM, "glow", 8, 5)
    for k in range(9):      # (the deck)
        m.box((0.42, 0.09, 3.9 + m.rnd.uniform(-0.3, 0.35)), (-1.74 + k * 0.435, deck, m.rnd.uniform(-0.1, 0.1)), m.rnd.choice((WOOD, WOOD_PALE)), "wood", bevel=0.015)
    m.rounds = 2
    low, r, tall = deck + 0.09, 1.95, 3.0
    for k in range(18):       # (staves, some a hand's width longer)
        a = k * math.tau / 18
        tone = tuple(c * m.rnd.uniform(0.86, 1.08) for c in ((0.16, 0.58, 0.62) if k % 5 else (0.30, 0.66, 0.62)))
        m.box((0.70, tall + m.rnd.uniform(-0.04, 0.22), 0.12), (math.sin(a) * r, low, math.cos(a) * r), tone, "paint", (0, math.degrees(a), 0), bevel=0.02, wob=0.015)
    for y in (0.35, 1.5, 2.65):
        ring(m, r + 0.07, 0.05, (0, low + y + m.rnd.uniform(-0.04, 0.04), 0), CAGE, "steel", (m.rnd.uniform(-1.5, 1.5), 0, m.rnd.uniform(-1.5, 1.5)), sides=18, around=6)
    for row, (text, tall_of, y) in enumerate((("SCENIC", 0.80, 2.05), ("VIEW", 0.80, 1.0))):
        each = 15.0
        for k, letter in enumerate(text):
            a = math.radians((k - (len(text) - 1) / 2) * each + (-4 if row else 3) - 30)      # (turned to where a run begins, between the road and the lot)
            lit = tuple(c * 0.85 for c in (CREAM if row == 0 else YELLOW))      # (the letters are lit: by day the paint they were, at night what is seen from far)
            words(m, letter, tall_of, (math.sin(a) * (r + 0.065), low + y, math.cos(a) * (r + 0.065)), lit, (0, math.degrees(a), m.rnd.uniform(-5, 5)), thick=0.03, mat="glow")
    patch(m, 0.9, 0.7, (math.sin(2.2) * (r + 0.08), low + 1.3, math.cos(2.2) * (r + 0.08)), TIN, (0, math.degrees(2.2), 9), mat="steel")
    patch(m, 0.7, 0.9, (math.sin(-1.9) * (r + 0.08), low + 2.0, math.cos(-1.9) * (r + 0.08)), RUST, (0, math.degrees(-1.9), -6), mat="steel")
    with m.moved((0.12, low + tall - 0.05, -0.08), (4, 0, -6)):       # (the lid sits crooked)
        m.lathe([(2.42, 0.0), (2.36, 0.10), (0.30, 1.35), (0.05, 1.42)], (0, 0, 0), RUST, "steel", sides=12)
        ball(m, 0.16, (0, 1.5, 0), YELLOW, "paint", 10, 6)
    # the ladder up one leg: rungs are missing
    with m.moved((foot + 0.1, 0, 0.5), (0, 0, 4.6)):
        for z in (-0.24, 0.24):
            m.box((0.07, deck + 1.0, 0.07), (0, 0.2, z), WOOD_PALE, "wood", bevel=0.015)
        for k in range(15):
            if k not in (4, 5, 11):
                m.box((0.05, 0.05, 0.56), (0, 0.6 + k * 0.42, 0), WOOD, "wood", (m.rnd.uniform(-6, 6), 0, 0), bevel=0.012)
    m.tube([(-0.6, low - 0.1, 0.5), (-0.62, low - 0.9, 0.52), (-0.5, low - 1.5, 0.6), (-0.52, low - 2.4, 0.62)], 0.07, CAGE, "steel", sides=8)      # (the spout)
    # the arrow: hung from the deck's corner by one bolt, the other chain let go long ago
    with m.moved((-1.9, deck - 0.25, 2.12), (0, 0, -24)):
        arrow = [(-0.3, 0.55), (-3.0, 0.55), (-3.0, 1.05), (-4.6, 0.0), (-3.0, -1.05), (-3.0, -0.55), (-0.3, -0.55), (0.3, 0.0)]
        m.extrude(arrow, 0.16, (0, -0.55, 0), tuple(c * 0.85 for c in YELLOW), "glow", bevel=0.05)
        words(m, "VIEW", 0.62, (-1.75, -0.55, 0.085), PLUM, thick=0.03, wide=2.3, crooked=4)
        with m.moved((0, 0, 0), (0, 180, 0)):
            words(m, "VIEW", 0.62, (1.75, -0.55, 0.085), PLUM, thick=0.03, wide=2.3, crooked=4)
        for k in range(5):
            ball(m, 0.10, (-0.55 - k * 0.55, 0.06, 0.0), WARM, "glow", 8, 5)
        ball(m, 0.09, (0.05, -0.5, 0.1), CAGE, "steel", 8, 5)
    m.tube([(-0.2, deck, 2.1), (-0.6, deck - 0.5, 2.14), (-0.75, deck - 1.4, 2.16)], 0.025, CAGE, "steel", sides=5)      # (the chain that let go)
    bend(m, lean=(4.5, -2.0), twist=7)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.solid((0.34, deck, 0.34), (sx * (foot + head) / 2, 0, sz * (foot + head) / 2), (sz * 5, 0, -sx * 5))
    m.solid((4.0, 0.15, 4.0), (0.5, deck, -0.22))
    m.solid_round(2.0, tall, (0.62, low, -0.28))


@piece("stops")
@made_of(steel="paint")
def picnic_shelter(m):
    """A pitched roof on four posts over a slab: it has been leaning this way for years, and a board is gone."""
    w, d = 5.4, 4.2
    m.box((w, FLOOR, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0.02)
    m.rounds = 2
    for x in (-1, 1):
        for z in (-1, 1):
            m.box((0.24, 2.6, 0.24), (x * 2.3, 0, z * 1.6), CREAM, "paint", bevel=0.04, taper=0.8)
            m.solid((0.2, 2.6, 0.2), (x * 2.3, 0, z * 1.6))
        m.box((0.16, 0.2, d - 0.5), (x * 2.3, 2.5, 0), CREAM, "wood", bevel=0.03)
    for z in (-1, 1):
        m.extrude([(-2.75, 2.62), (2.75, 2.62), (0, 3.62)], 0.10, (0, 0, z * 1.6), CREAM, "wood", bevel=0.02)
    slope = 20
    tones = (MINT, tuple(c * 0.9 for c in MINT), (0.52, 0.78, 0.62), TEAL, MINT, RUST)
    for x in (-1, 1):
        for k in range(4):
            if x > 0 and k == 1:
                continue        # (the one that blew away)
            m.box((3.15 + m.rnd.uniform(-0.1, 0.3), 0.14, d / 4 + 0.12), (x * 1.45, 3.14, -d * 0.40 + k * (d / 4 + 0.07)), tones[(k * 2 + (x > 0) * 3) % 6], "paint",
                  (0, m.rnd.uniform(-2, 2), -x * slope + m.rnd.uniform(-1.5, 1.5)), bevel=0.04)
        m.solid((2.8, 0.12, d), (x * 1.38 - 0.12, 2.84, 0.1), (0, 0, -x * slope))
    m.box((0.3, 0.14, d + 0.55), (0, 3.68, 0), CREAM, "paint", (0, 3, 0), bevel=0.05)
    m.box((0.16, 0.07, 1.5), (0, 2.58, 0.2), WARM, "glow", (0, 8, 0), bevel=0.02)       # (a strip lamp under the cross beam)
    m.box((0.12, 0.12, d - 0.6), (0, 2.62, 0), CREAM, "wood", bevel=0.02)
    patch(m, 0.9, 0.7, (-1.5, 3.3, 0.9), (0.62, 0.66, 0.62), (-90, 0, slope), mat="paint")
    bend(m, lean=(-4.0, 2.5), sag=0.3, twist=4)
    m.solid((w, FLOOR, d))


@piece("stops")
def sign_start(m):
    """At the way in: YOU ARE HERE, and an arrow straight down to make sure. Boards on two posts that have had enough.
    Faces +z and -z."""
    for x, tall, lean in ((-1.7, 5.6, (2.5, 1.0)), (1.75, 5.1, (-4.0, -1.0))):
        post(m, (x, 0, 0), tall, 0.15, WOOD_DARK, "wood", lean, square=True, top=0.8)
    for turn in (0, 180):
        with m.moved((0, 0, 0), (0, turn, 0)):
            with m.moved((0, 3.3, 0.2), (0, 0, 3 if turn == 0 else -3)):
                planks(m, 4.5, 1.9, (0, 0, 0), TEAL, 5, ragged=0.3, thick=0.08)
                words(m, "YOU ARE", 0.62, (0, 1.38, 0.045), CREAM, thick=0.03, wide=3.8, crooked=4)
                words(m, "HERE", 0.74, (0, 0.52, 0.045), YELLOW, thick=0.03, wide=3.8, crooked=5)
    with m.moved((0.25, 2.95, 0), (0, 0, -97)):
        arrow = [(-1.15, 0.2), (0.3, 0.2), (0.3, 0.55), (1.15, 0.0), (0.3, -0.55), (0.3, -0.2), (-1.15, -0.2)]
        m.extrude(arrow, 0.5, (0, 0, 0), YELLOW, "paint", bevel=0.05)
    for k in range(6):
        ball(m, 0.10, (-1.9 + k * 0.76, 5.32 - k * 0.012, 0.0), WARM, "glow", 8, 5)
    m.tube([(-1.95, 5.3, 0), (0, 5.22, 0), (1.9, 5.25, 0)], 0.02, CAGE, "steel", sides=5)
    bend(m, lean=(-3.0, 0.0), twist=6)
    m.solid((4.5, 1.9, 0.4), (0, 3.3, 0))


@piece("stops")
def view_rail(m):
    """A rail between you and the view: three posts and what is left of two rails. Along x."""
    for k, x in enumerate((-2.6, -0.1, 2.5)):
        post(m, (x, 0, 0), 1.25 + m.rnd.uniform(-0.1, 0.15), 0.10, WOOD_DARK, "wood", (m.rnd.uniform(-7, 7), m.rnd.uniform(-7, 7)), square=True, top=0.85)
    m.box((2.7, 0.14, 0.07), (-1.35, 0.95, 0.09), WOOD, "wood", (0, 0, 2.5), bevel=0.015)
    m.box((2.75, 0.14, 0.07), (1.2, 0.93, 0.09), WOOD_PALE, "wood", (0, 0, -3), bevel=0.015)
    m.box((2.7, 0.14, 0.07), (-1.35, 0.5, 0.09), WOOD_PALE, "wood", (0, 0, -2), bevel=0.015)
    m.box((2.4, 0.14, 0.07), (1.5, 0.22, 0.12), WOOD, "wood", (0, 0, -13), bevel=0.015)      # (one end has come off)
    with m.moved((1.25, 0.52, 0.14), (0, 0, -4)):       # (somebody's idea of a joke)
        planks(m, 1.7, 0.62, (0, 0, 0), CREAM, 2, ragged=0.1, thick=0.04)
        words(m, "DO NOT FEED", 0.17, (0, 0.44, 0.022), RED, thick=0.012, wide=1.5, crooked=3)
        words(m, "THE VIEW", 0.19, (0, 0.16, 0.022), PLUM, thick=0.012, wide=1.5, crooked=4)
    m.solid((5.4, 1.0, 0.16), (0, 0.1, 0.05))


@piece("stops")
@crooked(lean=(1.5, -2.5), twist=4, sag=0.05)
def picnic_table(m):
    m.rounds = 2
    for k in range(4):
        m.box((2.0, 0.07, 0.19), (0, 0.72, -0.30 + k * 0.20), WOOD_PALE if k % 2 else WOOD, "wood", bevel=0.02)
    for s in (-1, 1):
        for k in range(2):
            m.box((2.0, 0.06, 0.16), (0, 0.42, s * (0.66 + k * 0.17)), WOOD_PALE if k else WOOD, "wood", bevel=0.02)
    for x in (-0.72, 0.72):
        for s in (-1, 1):
            m.box((0.09, 0.88, 0.10), (x, -0.02, s * 0.58), WOOD_DARK, "wood", (-s * 28, 0, 0), bevel=0.015)
        m.box((0.08, 0.10, 1.66), (x + 0.06, 0.34, 0), WOOD_DARK, "wood", bevel=0.015)
        m.box((0.08, 0.08, 0.76), (x + 0.06, 0.65, 0), WOOD_DARK, "wood", bevel=0.015)
    m.solid((2.0, 0.09, 0.8), (0, 0.70, 0))
    for s in (-1, 1):
        m.solid((2.0, 0.08, 0.34), (0, 0.41, s * 0.745))
    m.solid((1.6, 0.6, 0.3), (0, 0.1, 0))


@piece("stops")
@crooked(lean=(5.5, -3.0), twist=5, swell=0.05)
def phone_box(m):
    """Glass on three sides, open at the front (+z)."""
    m.rounds = 2
    frame = TEAL
    for x in (-0.45, 0.45):
        for z in (-0.45, 0.45):
            m.box((0.09, 2.2, 0.09), (x, 0, z), frame, "paint", bevel=0.02)
        for y in (0.08, 0.95, 2.08):
            m.box((0.06, 0.09, 0.84), (x, y, 0), frame, "paint", bevel=0.015)
        m.box((0.03, 0.84, 0.82), (x, 0.14, 0), frame, "paint", bevel=0)
        m.sheet(0.82, 1.06, (x, 1.03, 0), (0.55, 0.78, 0.82), "glass", (0, 90, 0))
    for y in (0.08, 0.95, 2.08):
        m.box((0.84, 0.09, 0.06), (0, y, -0.45), frame, "paint", bevel=0.015)
    m.box((0.82, 0.84, 0.03), (0, 0.14, -0.45), frame, "paint", bevel=0)
    m.sheet(0.82, 1.06, (0, 1.03, -0.45), (0.55, 0.78, 0.82), "glass")
    m.box((1.06, 0.34, 1.06), (0, 2.15, 0), WHITE, "paint", bevel=0.07)
    for rot in (0, 90, 180, 270):
        with m.moved((0, 2.32, 0), (0, rot, 0)):
            words(m, "PHONE", 0.19, (0, 0, 0.53), TEAL, thick=0.02, wide=0.8)
    m.box((0.34, 0.52, 0.16), (0, 1.12, -0.34), PLUM, "toy", bevel=0.04)     # (the phone)
    m.box((0.20, 0.20, 0.02), (0.04, 1.22, -0.26), (0.74, 0.74, 0.78), "toy", bevel=0.01)
    m.tube([(-0.12, 1.54, -0.24), (-0.14, 1.48, -0.20), (-0.14, 1.28, -0.20), (-0.12, 1.22, -0.24)], 0.03, RED, "toy", sides=8)
    m.box((1.0, 0.05, 1.0), (0, 0, 0), CONCRETE, "paint", bevel=0.01)
    for x in (-0.45, 0.45):
        m.solid((0.09, 2.2, 0.96), (x, 0, 0))
    m.solid((0.9, 2.2, 0.09), (0, 0, -0.45))
    m.solid((1.06, 0.34, 1.06), (0, 2.15, 0))


@piece("stops")
@crooked(lean=(-5.0, 3.0))
@made_of(steel="paint", rubber="eye", toy="eye")
def viewer(m):
    """Coin binoculars with a round face, looking at nothing to +z."""
    m.rounds = 3
    m.cyl(0.24, 0.10, (0, 0, 0), CONCRETE, "plaster", sides=18, bevel=0.03)
    m.cyl(0.075, 1.12, (0, 0.05, 0), STEEL, "steel", sides=14, top=0.06)
    with m.moved((0, 1.38, 0), (-4, 0, 0)):
        ball(m, 0.27, (0, 0, 0), STEEL, "paint", 24, 14, squash=0.92)
        m.rounds = 2
        for x in (-0.115, 0.115):
            m.cyl(0.085, 0.24, (x, 0.05, 0.22), STEEL, "paint", sides=18, lie="z", bevel=0.02)
            m.cyl(0.066, 0.25, (x, 0.05, 0.225), DARK_GLASS, "eye", sides=18, lie="z", bevel=0.008)
            m.cyl(0.045, 0.16, (x * 0.7, 0.05, -0.27), PLUM, "rubber", sides=14, lie="z", bevel=0.01)
        m.box((0.12, 0.03, 0.05), (0, -0.14, 0.23), PLUM, "toy", bevel=0.01)
    m.solid_round(0.1, 1.15)
    m.solid((0.5, 0.45, 0.6), (0, 1.15, 0))


@piece("stops")
@made_of(steel="paint", plaster="paint")
def kiosk(m):
    """SOUVENIRS, boarded up since the view went. The hatch (+z) is nailed shut; round the back the door is gone, and
    whatever was left is still in there."""
    w, d, h = 3.4, 2.6, 2.45
    m.box((w, 0.05, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0)
    planks(m, w, 1.0, (0, 0, d / 2), CREAM, 4, ragged=0.18, thick=0.07)
    planks(m, w, 0.5, (0, 1.95, d / 2), CREAM, 2, ragged=0.2, thick=0.07)
    m.box((w - 0.3, 1.0, 0.03), (0, 0.98, d / 2 - 0.05), PLUM, "paint", bevel=0)
    for k, turn in enumerate((7, -5, 3)):
        m.box((w - 0.2 + m.rnd.uniform(-0.3, 0.2), 0.2, 0.05), (m.rnd.uniform(-0.1, 0.1), 1.08 + k * 0.29, d / 2 + 0.05), m.rnd.choice((WOOD, WOOD_PALE, WOOD_DARK)), "wood", (0, 0, turn), bevel=0.012)
    m.box((w + 0.3, 0.07, 0.55), (0, 0.98, d / 2 + 0.22), WOOD, "wood", (4, 0, -2), bevel=0.02)
    for x in (-1, 1):
        planks(m, d, h, (x * w / 2, 0, 0), CREAM, 8, (0, 90, 0), upright=True, ragged=0.14, thick=0.07)
        planks(m, 1.0, h, (x * (w / 2 - 0.5), 0, -d / 2), CREAM, 3, upright=True, ragged=0.14, thick=0.07)
        m.box((0.16, h + 0.1, 0.16), (x * (w / 2 - 0.02), 0, d / 2), TEAL, "paint", (0, 0, x * 1.5), bevel=0.03)
    m.box((1.6, 0.34, 0.07), (0, h - 0.36, -d / 2), WOOD_DARK, "wood", (0, 0, -3), bevel=0.012)
    m.box((w - 0.3, 0.06, 0.45), (0, 0.85, -0.2 + d / 2 - 0.6), WOOD_PALE, "wood", bevel=0.012)       # (the counter inside)
    m.box((w + 0.7, 0.1, d + 0.9), (0, h + 0.12, 0.1), TEAL, "paint", (7, 0, -2), bevel=0.03)
    patch(m, 0.9, 0.7, (-0.8, h + 0.2, 0.2), RUST, (-83, 15, 0))
    with m.moved((0, h + 0.42, d / 2 + 0.3), (0, 0, 4)):
        planks(m, 3.3, 0.8, (0, 0, 0), CREAM, 2, ragged=0.22, thick=0.07)
        words(m, "SOUVENIRS", 0.5, (0, 0.4, 0.04), RED, thick=0.03, wide=3.0, crooked=4)
        with m.moved((0.9, 0.02, 0.08), (0, 0, -13)):
            m.box((1.5, 0.4, 0.04), (0, -0.2, 0), CARD, "wood", bevel=0.008)
            words(m, "NONE LEFT", 0.24, (0, 0, 0.025), PLUM, thick=0.012, wide=1.35, crooked=6)
        for k in range(6):
            ball(m, 0.10, (-1.5 + k * 0.6, 0.88 + m.rnd.uniform(-0.04, 0.04), 0.03), WARM, "glow", 8, 5)
    bend(m, lean=(-4.0, 2.5), sag=0.12, twist=3)
    m.solid((w, 0.05, d))
    m.solid((w, h, 0.1), (0, 0, d / 2))
    for x in (-1, 1):
        m.solid((0.1, h, d), (x * w / 2, 0, 0))
        m.solid((1.0, h, 0.1), (x * (w / 2 - 0.5), 0, -d / 2))
    m.solid((1.5, 0.4, 0.1), (0, h - 0.4, -d / 2))
    m.solid((w - 0.3, 0.9, 0.45), (0, 0, d / 2 - 0.8))
    m.solid((w + 0.6, 0.1, d + 0.8), (0, h + 0.12, 0.1), (7, 0, -2))


@piece("stops")
def lookout(m):
    """A deck on four legs for a better view of the same thing. The ladder comes up its -x side; the other three have a
    rail, and the front one a board that says what it costs."""
    w, up = 3.0, 3.0
    m.rounds = 2
    for sx in (-1, 1):
        for sz in (-1, 1):
            post(m, (sx * 1.45, 0, sz * 1.45), up + (1.05 if sx > 0 or sz > 0 else 0.0) + m.rnd.uniform(0, 0.2), 0.11, m.rnd.choice((WOOD, WOOD_DARK)), "wood",
                 (-sx * 3.0 + m.rnd.uniform(-1, 1), -sz * 3.0 + m.rnd.uniform(-1, 1)), square=True, solid=False, top=0.85)
    m.rounds = 1
    for turn in (0, 90, 180, 270):
        with m.moved((0, 0, 0), (0, turn, 0)):
            way = m.rnd.choice((-1, 1))
            m.box((0.07, 3.6, 0.13), (-way * 1.3, 0.35, 1.42), m.rnd.choice((WOOD, WOOD_PALE)), "wood", (0, 0, -way * 46 + m.rnd.uniform(-3, 3)), bevel=0.012)
            m.box((w + 0.3, 0.16, 0.12), (0, up - 0.22, 1.33), WOOD_DARK, "wood", (0, 0, m.rnd.uniform(-2, 2)), bevel=0.02)
    for k in range(8):
        m.box((0.37, 0.08, w + 0.2 + m.rnd.uniform(-0.25, 0.3)), (-1.33 + k * 0.38, up - 0.08, m.rnd.uniform(-0.08, 0.08)), m.rnd.choice((WOOD, WOOD_PALE)), "wood", bevel=0.015)
    for at, rot in (((0, up + 0.95, 1.42), (0, 0, 2.5)), ((1.42, up + 0.9, 0), (0, 90, -3)), ((0, up + 1.0, -1.42), (0, 0, -2))):
        m.box((w + 0.1, 0.09, 0.09), at, WOOD_PALE, "wood", rot, bevel=0.015)
        m.box((w - 0.1, 0.07, 0.06), (at[0], at[1] - 0.45, at[2]), WOOD, "wood", (rot[0], rot[1], -rot[2] * 1.5), bevel=0.012)
    with m.moved((0.2, up + 0.15, 1.5), (0, 0, -5)):
        planks(m, 2.3, 0.72, (0, 0, 0), CREAM, 2, ragged=0.2, thick=0.06)
        words(m, "BETTER VIEW", 0.3, (0, 0.5, 0.035), TEAL, thick=0.02, wide=2.0, crooked=4)
        words(m, "25 CENTS", 0.2, (0, 0.16, 0.035), RED, thick=0.015, wide=1.4, crooked=5)
    for k in range(6):
        ball(m, 0.10, (-1.3 + k * 0.52, up + 1.08 + m.rnd.uniform(-0.03, 0.03), 1.44), WARM, "glow", 8, 5)
    bend(m, lean=(2.5, -3.0), twist=5)
    m.solid((w + 0.1, 0.12, w + 0.1), (0, up - 0.12, 0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.solid((0.22, up, 0.22), (sx * 1.4, 0, sz * 1.4))
    m.solid((w, 1.0, 0.08), (0, up, 1.45))
    m.solid((0.08, 1.0, w), (1.45, up, 0))
    m.solid((w, 1.0, 0.08), (0, up, -1.45))
