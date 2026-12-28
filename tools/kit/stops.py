"""The buildings and the tall signs of the places along the road (group "stops"). What stands in them: stops_things.py.
One storey, flat roofs, white walls and one strong trim colour for each place; the sign is bigger than the house."""
import math

from look import piece
from palette import *  # noqa: F403
from stops_parts import (DARK_GLASS, RUST, WHITE, awning, ball, bend, board, both_sides, crooked, flat_roof, made_of, patch, planks, post, ring, rounded, tall_sign, tiles,
                         tin, tyre, wall, window, words)

T = 0.2          # a wall's thickness
FLOOR = 0.05
LANE = 0.55       # the way through the mechanic's shed runs this far to its back


def _shell(m, w, d, h, color, inside, front, sides=((), ()), back=(), floor=CONCRETE):
    """Four walls on a floor: white outside, another colour inside. Openings as wall() takes them; sides: left, right,
    seen from outside."""
    f, s = d / 2 - T / 2, w / 2 - T / 2
    m.box((w, FLOOR, d), (0, 0, 0), floor, "plaster", bevel=0.01, wob=0)
    for z, rot, holes, wide in ((f, 0, front, w), (-f, 180, back, w)):
        wall(m, -wide / 2, wide / 2, 0, h, T, color, holes, (0, 0, z), (0, rot, 0))
    for x, rot, holes in ((-s, -90, sides[0]), (s, 90, sides[1])):
        wall(m, -d / 2 + 0.02, d / 2 - 0.02, 0, h, T, color, holes, (x, 0, 0), (0, rot, 0))
    # (the lining)
    for z, rot, holes, wide in ((f - T / 2 - 0.02, 0, front, w - 2 * T), (-f + T / 2 + 0.02, 180, back, w - 2 * T)):
        wall(m, -wide / 2, wide / 2, FLOOR, h, 0.03, inside, holes, (0, 0, z), (0, rot, 0), bevel=0)
    for x, rot, holes in ((-s + T / 2 + 0.02, -90, sides[0]), (s - T / 2 - 0.02, 90, sides[1])):
        wall(m, -d / 2 + T, d / 2 - T, FLOOR, h, 0.03, inside, holes, (x, 0, 0), (0, rot, 0), bevel=0)


def _bands(m, w, d, rows, front, sides=((), ()), back=()):
    """Painted stripes right round the house, a finger proud of the wall. rows: [(from, to, colour), ...]."""
    f, s = d / 2 - T / 2, w / 2 - T / 2
    for low, high, color in rows:
        for z, rot, holes in ((f, 0, front), (-f, 180, back)):
            wall(m, -w / 2 - 0.02, w / 2 + 0.02, low, high, T + 0.05, color, holes, (0, 0, z), (0, rot, 0), mat="paint", bevel=0.012)
        for x, rot, holes in ((-s, -90, sides[0]), (s, 90, sides[1])):
            wall(m, -d / 2, d / 2, low, high, T + 0.05, color, holes, (x, 0, 0), (0, rot, 0), mat="paint", bevel=0.012)


def _solid_front(m, w, z, h, door):
    """The front wall players bump into: whole but for the doorway."""
    m.solid((door[0] + w / 2, h, T), ((door[0] - w / 2) / 2, 0, z))
    m.solid((w / 2 - door[1], h, T), ((door[1] + w / 2) / 2, 0, z))
    m.solid((door[1] - door[0], h - door[3], T), ((door[0] + door[1]) / 2, door[3], z))


def _solid_shell(m, w, d, h, door):
    m.solid((w, FLOOR, d))
    m.solid((w, h, T), (0, 0, -d / 2 + T / 2))
    for x in (-1, 1):
        m.solid((T, h, d), (x * (w / 2 - T / 2), 0, 0))
    _solid_front(m, w, d / 2 - T / 2, h, door)
    m.solid((w, 0.4, d), (0, h, 0))


def _open_door(m, x, z, tall, color, wide=1.3, pane=True):
    """A door folded back flat against the wall, hinged at x, reaching to +x."""
    holes = [(0.2, wide - 0.2, 1.15, tall - 0.25)] if pane else []
    wall(m, 0, wide, 0.06, tall, 0.07, color, holes, (x, 0, z), mat="paint", bevel=0.02)
    m.box((wide - 0.44, 0.62, 0.03), (x + wide / 2, 0.34, z + 0.03), tuple(c * 0.88 for c in color), bevel=0.012)
    if pane:
        m.sheet(wide - 0.4, tall - 1.4, (x + wide / 2, 1.15, z), (0.55, 0.78, 0.82), "glass")
    ball(m, 0.05, (x + wide - 0.1, 1.05, z + 0.07), YELLOW, "paint", 10, 6)


def _posts(m, xs, tall, color, z=0.0, r=0.11, foot=True):
    for x in xs:
        m.cyl(r, tall, (x, 0, z), color, sides=16, bevel=0.02)
        if foot:
            m.cyl(r * 2.1, 0.28, (x, 0, z), CONCRETE, "plaster", sides=16, top=r * 1.8, bevel=0.05)
        m.solid_round(r, tall, (x, 0, z))


# --- The gas station: Last Drop ------------------------------------------------------------------

@piece("stops")
@crooked(lean=(2.5, -2), sag=0.22, swell=0.06, wave=0.04)
def gas_shop(m):
    w, d, h = 8.4, 5.4, 3.0
    door = (1.0, 2.5, 0, 2.4)
    big = (-3.5, 0.3, 0.9, 2.4)
    side = (-1.4, 1.4, 1.0, 2.3)
    _shell(m, w, d, h, WHITE, CREAM, [door, big], ([side], []))
    _bands(m, w, d, [(0, 0.42, YELLOW)], [door])
    window(m, *big, (0, 0, d / 2 - 0.1), bars=2, frame=RED)
    window(m, *side, (-w / 2 + 0.1, 0, 0), bars=1, rot=(0, -90, 0), frame=RED)
    for k, (text, ink) in enumerate((("MEAT", RED), ("BEER", RED), ("ICE", TEAL))):    # (painted on the side the traffic sees)
        words(m, text, 0.62, (w / 2 - 0.005, 2.42 - k * 0.78, 0), ink, (0, 90, 0), thick=0.02, gap=1.06)
    wall(m, door[0] - 0.12, door[1] + 0.12, 0, door[3] + 0.12, 0.28, RED, [(door[0], door[1], -1, door[3])], (0, 0, d / 2 - 0.1), mat="paint", bevel=0.02)
    _open_door(m, door[1] + 0.12, d / 2 + 0.06, 2.35, RED, 1.35)
    words(m, "NO REFUNDS", 0.36, (-2.3, 2.55, -d / 2 + T + 0.03), RED, thick=0.02, gap=1.05)
    m.rounds = 2
    flat_roof(m, w, d, h, WHITE, YELLOW, over=0.3, tall=0.55, band=0.2)
    m.box((1.0, 0.55, 0.8), (-2.4, h + 0.5, -1.2), STEEL, "steel")       # (the cooler on the roof)
    m.cyl(0.32, 0.08, (-2.4, h + 1.05, -1.2), CAGE, "steel", sides=16)
    _solid_shell(m, w, d, h, door)


@piece("stops")
def gas_canopy(m):
    """Over the pumps and one lane. Its back edge rests on the shop."""
    w, d, y = 9.4, 9.6, 4.0
    m.rounds = 2
    with m.moved((0, y, 0), (-2.5, 0, 0)):
        m.box((w, 0.5, d), (0, 0, 0), WHITE, "plaster", bevel=0.14, wob=0)
        m.box((w + 0.08, 0.2, d + 0.08), (0, 0.21, 0), YELLOW, "paint", bevel=0.05, wob=0)
        m.rounds = 1
        for x in (-2.3, 2.3):
            m.box((0.5, 0.05, 2.2), (x, -0.04, 1.4), CREAM, "paint", bevel=0.015)
            m.box((0.34, 0.03, 2.0), (x, -0.06, 1.4), WARM, "glow", bevel=0)
    for x in (-3.9, 3.9):
        for z in (0.0,):
            m.cyl(0.13, y + 0.05, (x, 0, z), YELLOW, sides=18)
            m.cyl(0.27, 0.32, (x, 0, z), CONCRETE, "plaster", sides=18, top=0.24, bevel=0.06)
            m.solid_round(0.15, y, (x, 0, z))
    m.solid((w, 0.4, d), (0, y + 0.05, 0), (-2.5, 0, 0))


@piece("stops")
def pump_island(m):
    m.rounds = 2
    m.box((6.2, 0.16, 1.15), (0, 0, 0), CONCRETE, "plaster", bevel=0.06)
    for x in (-2.75, 2.75):
        m.cyl(0.09, 0.95, (x, 0.1, 0), YELLOW, sides=14, bevel=0.03)
        m.cyl(0.095, 0.14, (x, 0.72, 0), RED, sides=14, bevel=0)
        m.solid_round(0.1, 0.95, (x, 0.1, 0))
    m.solid((6.2, 0.16, 1.15))


def _pump(m, body, trim, ink, works):
    m.rounds = 3
    m.box((0.78, 1.42, 0.56), (0, 0, 0), body, bevel=0.11, wob=0)
    m.box((0.70, 0.46, 0.50), (0, 1.40, 0), trim, bevel=0.12, wob=0)
    m.box((0.84, 0.13, 0.62), (0, 0, 0), CAGE, "steel", bevel=0.03, wob=0)
    m.rounds = 1
    m.cyl(0.055, 0.12, (0, 1.84, 0), STEEL, "steel", sides=12)
    m.rounds = 2
    m.cyl(0.25, 0.13, (0, 2.18, 0), trim, sides=24, lie="z", bevel=0.03)
    m.cyl(0.215, 0.17, (0, 2.18, 0), WHITE, "toy", sides=24, lie="z", bevel=0.02)
    m.rounds = 1

    def face():
        with m.moved((0, 0, 0.275)):
            m.box((0.56, 0.36, 0.03), (0, 0.98, 0), CREAM, "toy", bevel=0.012)
            for k in range(3):
                m.box((0.13, 0.17, 0.02), (-0.16 + k * 0.16, 1.10, 0.02), PLUM, "toy", bevel=0.005)
                m.box((0.022, 0.10, 0.012), (-0.16 + k * 0.16, 1.135, 0.035), CREAM, "toy", bevel=0)
            m.box((0.44, 0.045, 0.02), (0, 1.02, 0.02), ink, "toy", bevel=0.005)
            m.box((0.5, 0.05, 0.03), (0, 0.78, 0), STEEL, "steel", bevel=0.012)
        words(m, "GAS", 0.15, (0, 2.18, 0.085), ink, thick=0.012, wide=0.34)
    both_sides(m, face)
    m.box((0.07, 0.24, 0.16), (0.42, 1.0, 0), CAGE, "steel", bevel=0.02)   # (where the nozzle hangs)
    if not works:
        with m.moved((0.02, 0.62, 0.30), (0, 0, -7)):
            m.box((0.62, 0.30, 0.025), (0, 0, 0), CARD, "wood", bevel=0.006)
            words(m, "NOPE", 0.17, (0, 0.15, 0.014), PLUM, thick=0.008, crooked=6, wide=0.52)
    m.solid((0.82, 1.86, 0.6))


@piece("stops")
def gas_pump(m):
    _pump(m, RED, WHITE, RED, True)


@piece("stops")
def gas_pump_dead(m):
    """Its hose is gone and there is a note on it."""
    _pump(m, (0.86, 0.80, 0.70), RUST, RUST, False)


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
@crooked(lean=(-3, 0), twist=6, swell=0.1)
@tall_sign
def sign_gas(m):
    """A fat drop over a big yellow GAS. Its faces look up and down the road (+z and -z here)."""
    m.rounds = 2
    _posts(m, (-1.15, 1.15), 8.4, WHITE, r=0.14)
    drop = []
    for k in range(15):
        a = math.radians(-215 + 250 * k / 14)
        drop.append((math.cos(a) * 1.05, math.sin(a) * 1.05))
    drop += [(0.42, 1.42), (0.0, 2.35), (-0.42, 1.42)]
    m.extrude(drop, 0.34, (0, 8.75, 0), RED, "paint", bevel=0.09)
    board(m, 4.7, 2.3, 0.42, (0, 7.0, 0), YELLOW, WHITE, rim=0.14, r=0.42)
    board(m, 3.6, 0.95, 0.34, (0, 5.05, 0), RED, None, r=0.28)

    def face():
        words(m, "GAS", 1.55, (0, 7.0, 0.23), PLUM, thick=0.09, wide=4.0)
        words(m, "LAST DROP", 0.55, (0, 5.05, 0.17), WHITE, thick=0.06, wide=3.2)
        ball(m, 0.17, (-0.42, 9.15, 0.10), WHITE, "toy", 12, 6)
    both_sides(m, face)
    m.solid((4.7, 5.6, 0.4), (0, 4.6, 0))


@piece("stops", shadow=False)
def roof_name_gas(m):
    """LAST DROP in letters along the front edge of the canopy."""
    words(m, "LAST DROP", 0.62, (0, 0.40, 0), RED, thick=0.10, gap=1.06)
    for x in (-1.7, 0, 1.7):
        m.box((0.05, 0.3, 0.05), (x, 0, 0.02), CAGE, "steel", bevel=0)
    m.solid((3.6, 0.6, 0.1), (0, 0.1, 0.05))


# --- The mechanic: Mostly Fixed ------------------------------------------------------------------

@piece("stops")
def tin_shed(m):
    """A roof to drive through, along z: open at both ends and all along -x. At +x a wall, up to where the workshop joins it.
    Tall enough for a loaded truck with people on it."""
    w, d, h, top = 7.4, 8.4, 4.0, 5.7
    closed = 3.4
    slope = math.degrees(math.atan2(top - h, w / 2))
    side = w / 2 / math.cos(math.radians(slope)) + 0.45
    m.box((w, FLOOR, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0)
    for k, tone in enumerate((RUST, (0.60, 0.66, 0.62), (0.55, 0.62, 0.60))):
        tin(m, closed / 3 + 0.05, h, (w / 2, 0, -d / 2 + closed * (k + 0.5) / 3), tone, (0, 90, 0))
    for x in (-1, 1):     # (where the wheels go)
        m.box((0.14, 0.008, d - 0.6), (LANE + x * 1.55, FLOOR, 0), YELLOW, "paint", bevel=0, wob=0)
    for z in (-d / 2 + 0.35, d / 2 - 0.35):   # (the gables)
        m.extrude([(-w / 2, h - 0.05), (w / 2, h - 0.05), (0, top - 0.02)], 0.08, (0, 0, z), WOOD, "wood", bevel=0.01)
    for x in (-1, 1):
        with m.moved((0, top + 0.03, 0), (0, 0, -x * slope)):
            for k in range(3):
                tone = (RUST, ORANGE, (0.76, 0.42, 0.24))[(k + (x > 0) * 2) % 3]
                with m.moved((x * side / 2, 0, -d / 3 - 0.05 + k * (d / 3 + 0.05)), (0, 0, 0)):
                    with m.moved((-x * side / 2, 0, 0), (0, -90 if x < 0 else 90, 0)):
                        with m.moved((0, 0, 0), (90, 0, 0)):
                            tin(m, d / 3 + 0.35, side, (0, 0, 0), tone)
        for z in (d / 2 - 0.35, 0, -d / 2 + 0.35):
            m.box((side - 0.3, 0.14, 0.12), (x * (w / 4), (h + top) / 2 - 0.14, z), WOOD_DARK, "wood", (0, 0, -x * slope), bevel=0.02)
    fall = 0.32 * math.tan(math.radians(slope))      # (a cap on the ridge: the sun came through between the two sides' waves in a row of dots)
    m.extrude([(-0.32, top + 0.07 - fall), (0, top + 0.07), (0.32, top + 0.07 - fall), (0.32, top + 0.10 - fall), (0, top + 0.11), (-0.32, top + 0.10 - fall)], d + 0.5, (0, 0, 0), RUST, "steel", bevel=0.008)
    for z in (d / 2 - 0.35, 0, -d / 2 + 0.35):
        m.box((w, 0.16, 0.13), (0, h - 0.10, z), WOOD_DARK, "wood", bevel=0.02)
    m.rounds = 2
    for x in (-w / 2 + 0.05, w / 2 - 0.05):
        for z in (-d / 2 + 0.3, d / 2 - 0.3):
            m.box((0.24, h, 0.24), (x, 0, z), WOOD_DARK, "wood", bevel=0.04)
            m.solid((0.24, h, 0.24), (x, 0, z))
    m.rounds = 1
    m.solid((w, FLOOR, d))
    m.solid((0.12, h, closed), (w / 2, 0, -d / 2 + closed / 2))
    for x in (-1, 1):
        m.solid((side, 0.1, d + 0.4), (x * w / 4, (h + top) / 2 - 0.05, 0), (0, 0, -x * slope))


@piece("stops", shadow=False)
def name_scrap(m):
    """MOSTLY FIXED on three boards, over the shed's front edge."""
    planks(m, 4.3, 1.05, (0, 0, 0), CREAM, 3, ragged=0.12, thick=0.07)
    words(m, "MOSTLY", 0.50, (-1.05, 0.52, 0.035), ORANGE, thick=0.03, wide=1.95, crooked=3)
    words(m, "FIXED", 0.62, (1.07, 0.50, 0.035), PLUM, thick=0.03, wide=1.85, crooked=5)
    m.solid((4.2, 1.0, 0.08))


@piece("stops")
def lean_to(m):
    """The workshop beside the shed: a low tin roof on two posts, a back wall of boards. Open at the front."""
    w, d = 4.6, 4.6
    m.box((w, FLOOR, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0)
    planks(m, w, 2.5, (0, 0, -d / 2 + 0.05), WOOD, 13, upright=True, thick=0.07)
    planks(m, d - 0.1, 2.4, (w / 2 - 0.05, 0, 0), WOOD, 13, (0, 90, 0), upright=True, thick=0.07)
    drop = 7
    with m.moved((0, 2.98, d / 2 + 0.45), (0, 0, 0)):
        with m.moved((0, 0, 0), (-90 + drop, 0, 0)):
            for k in range(3):
                tin(m, w / 3 + 0.12, d + 0.7, (-w / 3 + k * w / 3, 0, 0), (ORANGE, RUST, (0.76, 0.42, 0.24))[k])
    for x in (-w / 2 + 0.12, w / 2 - 0.12):
        m.box((0.18, 2.88, 0.18), (x, 0, d / 2 - 0.12), WOOD_DARK, "wood", bevel=0.03)
    m.box((w + 0.1, 0.16, 0.12), (0, 2.78, d / 2 - 0.12), WOOD_DARK, "wood", bevel=0.02)
    m.solid((w, FLOOR, d))
    m.solid((w, 2.5, 0.12), (0, 0, -d / 2 + 0.06))
    m.solid((0.12, 2.4, d), (w / 2 - 0.06, 0, 0))
    m.solid((w, 0.08, d + 0.6), (0, 2.62, 0.05), (drop, 0, 0))
    for x in (-w / 2 + 0.12, w / 2 - 0.12):
        m.solid((0.18, 2.8, 0.18), (x, 0, d / 2 - 0.12))


@piece("stops")
@tall_sign
def sign_scrap(m):
    """A pole, a board, and on top a whole car (wreck_car, put there by the scene). Faces +z and -z."""
    m.rounds = 2
    m.cyl(0.26, 6.6, (0, 0, 0), RUST, "steel", sides=18, top=0.2)
    m.cyl(0.6, 0.35, (0, 0, 0), CONCRETE, "plaster", sides=18, top=0.5, bevel=0.07)
    m.box((3.2, 0.16, 1.5), (0, 6.5, 0), CAGE, "steel", bevel=0.04)
    for x in (-1, 1):
        m.tube([(x * 0.12, 5.75, 0), (x * 1.3, 6.55, 0)], 0.07, CAGE, "steel", sides=8)
    board(m, 4.4, 1.9, 0.54, (0, 4.55, 0), ORANGE, CREAM, rim=0.12, r=0.16)
    board(m, 3.0, 0.7, 0.60, (0, 3.1, 0), CREAM, None, r=0.12, rot=(0, 0, -3))

    def face():
        words(m, "MOSTLY", 0.66, (0, 4.95, 0.29), CREAM, thick=0.07, wide=3.6)
        words(m, "FIXED", 0.80, (0, 4.13, 0.29), PLUM, thick=0.07, wide=3.6)
    both_sides(m, face)
    with m.moved((0, 3.1, 0), (0, 0, -3)):
        words(m, "MECHANIC", 0.42, (0, 0, 0.30), PLUM, thick=0.04, wide=2.6)
    with m.moved((0, 3.1, 0), (0, 180, 3)):
        words(m, "MECHANIC", 0.42, (0, 0, 0.30), PLUM, thick=0.04, wide=2.6)
    m.solid_round(0.26, 6.5)
    m.solid((4.4, 2.6, 0.3), (0, 2.8, 0))
    m.solid((3.2, 0.16, 1.5), (0, 6.5, 0))


@piece("stops")
def tin_fence(m):
    """A length of yard fence out of old roofing."""
    for k, tone in enumerate((RUST, (0.60, 0.66, 0.62), (0.76, 0.42, 0.24), (0.55, 0.62, 0.60))):
        tin(m, 1.2, 1.9 + m.rnd.uniform(-0.18, 0.22), (-1.65 + k * 1.1, 0, 0.02 * (k % 2)), tone, (0, 0, m.rnd.uniform(-2, 2)))
    for y in (0.4, 1.4):
        m.box((4.5, 0.1, 0.08), (0, y, -0.09), WOOD_DARK, "wood", bevel=0.015)
    m.solid((4.4, 1.9, 0.14))


# --- The diner: Not Bad --------------------------------------------------------------------------

@piece("stops")
def diner_box(m):
    w, d, h = 10.4, 6.2, 3.1
    door = (1.5, 3.0, 0, 2.4)
    left, right = (-4.7, 0.9, 1.05, 2.4), (3.6, 4.8, 1.05, 2.4)
    side = (-1.9, 1.9, 1.05, 2.4)
    front = [door, left, right]
    m.rounds = 1
    _shell(m, w, d, h, WHITE, (0.70, 0.86, 0.80), front, ([side], [side]), floor=CREAM)
    _bands(m, w, d, [(0, 0.24, RED), (0.62, 0.72, RED), (0.80, 1.0, RED), (2.52, 2.86, RED), (2.94, 3.02, RED)], front, ([side], [side]))
    tiles(m, w - 0.5, d - 0.5, FLOOR + 0.004, 0.62, RED)
    window(m, *left, (0, 0, d / 2 - 0.1), bars=3)
    window(m, *right, (0, 0, d / 2 - 0.1), bars=0)
    for x, rot in ((-w / 2 + 0.1, -90), (w / 2 - 0.1, 90)):
        window(m, *side, (x, 0, 0), bars=2, rot=(0, rot, 0))
    wall(m, door[0] - 0.1, door[1] + 0.1, 0, door[3] + 0.1, 0.3, STEEL, [(door[0], door[1], -1, door[3])], (0, 0, d / 2 - 0.1), mat="paint", bevel=0.02)
    awning(m, 6.0, (-1.9, 2.92, d / 2 + 0.03), RED, WHITE, out=0.95, drop=0.42, stripes=14)
    awning(m, 1.5, (4.2, 2.92, d / 2 + 0.03), RED, WHITE, out=0.95, drop=0.42, stripes=4)
    m.rounds = 2
    flat_roof(m, w, d, h, WHITE, RED, over=0.16, tall=0.6, band=0.16)
    _solid_shell(m, w, d, h, door)


@piece("stops")
@tall_sign
def sign_diner(m):
    """A fried egg the size of a car over NOT BAD. Stands on two posts; its faces look up and down the road."""
    m.rounds = 2
    _posts(m, (-1.3, 1.3), 8.2, RED, r=0.14)
    egg = []
    for k in range(28):
        a = k * math.tau / 28
        r = 1.0 + 0.13 * math.sin(3 * a + 0.6) + 0.07 * math.sin(5 * a + 2.0)
        egg.append((math.cos(a) * r * 1.85, math.sin(a) * r * 1.15))
    m.extrude(egg, 0.30, (0, 9.1, 0), (1.0, 0.98, 0.93), "toy", bevel=0.11)
    board(m, 5.0, 1.9, 0.42, (0, 6.95, 0), RED, WHITE, rim=0.13, r=0.36)
    board(m, 3.7, 1.0, 0.34, (0, 5.3, 0), WHITE, RED, rim=0.09, r=0.24)

    def face():
        ball(m, 0.62, (0.18, 9.12, 0.10), YELLOW, "toy", 20, 10, rot=(90, 0, 0), squash=0.55)
        words(m, "NOT BAD", 1.05, (0, 6.95, 0.235), WHITE, thick=0.08, wide=4.3)
        words(m, "DINER", 0.64, (0, 5.3, 0.195), RED, thick=0.06, wide=3.0, gap=1.1)
    both_sides(m, face)
    m.solid((5.0, 5.2, 0.4), (0, 4.85, 0))


@piece("stops")
def name_diner(m):
    """NOT BAD on a fin on the diner's roof, for the front."""
    m.rounds = 2
    m.box((3.9, 1.35, 0.5), (0, 0, 0), WHITE, "plaster", bevel=0.10, wob=0)
    m.box((3.98, 0.14, 0.58), (0, 1.12, 0), RED, "paint", bevel=0.04, wob=0)
    m.box((3.98, 0.14, 0.58), (0, 0.06, 0), RED, "paint", bevel=0.04, wob=0)
    words(m, "NOT BAD", 0.66, (0, 0.66, 0.25), RED, thick=0.07, wide=3.4)
    m.solid((3.9, 1.35, 0.5))


# --- The stall: Totally Legal --------------------------------------------------------------------

@piece("stops")
@tall_sign
def sign_stall(m):
    """Boards nailed to two crooked poles, painted by hand, with a firework as big as a man. Faces +z and -z."""
    for x, lean in ((-1.4, 2), (1.35, -1.5)):
        m.box((0.2, 5.9, 0.2), (x, 0, 0), WOOD_DARK, "wood", (0, 0, lean), bevel=0.03)
        m.solid_round(0.12, 5.6, (x, 0, 0))
    boards = [("TOTALLY", 4.2, 1.05, 4.62, -2, RED), ("LEGAL", 3.7, 1.15, 3.42, 1.5, NAVY), ("COLD BEER", 3.2, 0.62, 2.62, -1, TEAL)]
    for text, w, h, y, turn, ink in boards:
        rows = 3 if h > 0.8 else 2
        with m.moved((0, y, 0), (0, 0, turn)):
            with m.moved((0, 0, 0.14)):
                planks(m, w, h, (0, 0, 0), CREAM, rows, ragged=0.14, thick=0.07)
                words(m, text, h * 0.74, (0, h * 0.5, 0.035), ink, thick=0.03, wide=w * 0.86, crooked=5)
            with m.moved((0, 0, -0.14), (0, 180, 0)):
                planks(m, w, h, (0, 0, 0), CREAM, rows, ragged=0.14, thick=0.07)
                words(m, text, h * 0.74, (0, h * 0.5, 0.035), ink, thick=0.03, wide=w * 0.86, crooked=5)
    m.rounds = 2
    with m.moved((0.2, 5.5, 0), (0, 0, -14)):   # (the firework)
        m.cyl(0.42, 2.1, (0, 0.2, 0), RED, sides=20, bevel=0.03)
        for y in (0.55, 1.15, 1.75):
            m.cyl(0.43, 0.22, (0, y, 0), YELLOW, sides=20, bevel=0.01)
        m.lathe([(0.56, 2.3), (0.50, 2.42), (0.06, 3.25), (0.01, 3.28)], (0, 0, 0), YELLOW, sides=20)
        for k in range(3):
            m.box((0.05, 0.75, 0.42), (math.sin(k * 2.094) * 0.55, 0.0, math.cos(k * 2.094) * 0.55), TEAL, "paint", (0, k * 120, 0), bevel=0.015, taper=0.5)
    m.solid((4.0, 3.1, 0.35), (0, 2.6, 0))


@piece("stops")
@made_of(steel="paint", toy="eye")
def van(m):
    """An old round delivery van, nose to -x, its near side (+z) open: that is where the goods come out."""
    body, low = (0.93, 0.56, 0.56), CREAM
    m.rounds = 3
    # (the shell: a side with a round roof, given width; the open door is a wall with a hole)
    side = [(-2.45, 0.55), (-2.50, 1.02), (-2.36, 1.20), (-1.90, 1.34), (-1.50, 2.00), (-1.22, 2.22), (-0.80, 2.32), (2.00, 2.32), (2.26, 2.24), (2.38, 2.02), (2.42, 0.55)]
    m.extrude(side, 0.16, (0, 0, -0.88), body, "paint", bevel=0.06)
    # near side, in two parts with the doorway between them
    m.extrude([(-2.45, 0.55), (-2.50, 1.02), (-2.36, 1.20), (-1.90, 1.34), (-1.50, 2.00), (-1.22, 2.22), (-0.80, 2.32), (-0.55, 2.32), (-0.55, 0.55)], 0.16, (0, 0, 0.88), body, "paint", bevel=0.05)
    m.extrude([(1.25, 0.55), (1.25, 2.32), (2.00, 2.32), (2.26, 2.24), (2.38, 2.02), (2.42, 0.55)], 0.16, (0, 0, 0.88), body, "paint", bevel=0.05)
    m.rounds = 2
    roof = [(-1.90, 1.34), (-1.50, 2.00), (-1.22, 2.22), (-0.80, 2.32), (2.00, 2.32), (2.26, 2.24), (2.38, 2.02), (2.38, 0.6)]
    _strip(m, roof, 1.72, 0.05, WHITE, skip=(0,))
    _strip(m, [(-1.90, 1.34), (-1.50, 2.00)], 1.62, 0.03, DARK_GLASS, mat="eye")
    _strip(m, [(-2.45, 0.55), (-2.50, 1.02), (-2.36, 1.20), (-1.90, 1.34)], 1.80, 0.05, body)
    m.box((4.75, 0.20, 1.76), (-0.02, 0.42, 0), CAGE, "steel", bevel=0.05)
    m.box((4.0, 0.05, 1.64), (0.3, 0.62, 0), WOOD, "wood", bevel=0.01)
    m.box((0.08, 1.62, 1.62), (-0.62, 0.62, 0), CREAM, "paint", bevel=0.01)       # (behind the seats)
    for z in (-0.97, 0.97):    # (side windows of the cab)
        s = 1 if z > 0 else -1
        with m.moved((0, 0, z), (0, 0 if s > 0 else 180, 0)):
            outline = [(-1.72, 1.38), (-1.38, 1.96), (-0.78, 1.98), (-0.78, 1.38)]
            m.extrude([(x * s, y) for x, y in outline], 0.03, (0, 0, 0), DARK_GLASS, "eye", bevel=0.01)
        m.box((4.3 if z < 0 else 1.5, 0.13, 0.03), (0.05 if z < 0 else -1.32, 1.14, z), low, "paint", bevel=0.01, wob=0)
        if z > 0:
            m.box((1.1, 0.13, 0.03), (1.82, 1.14, z), low, "paint", bevel=0.01, wob=0)
        for x in (-1.55, 1.50):
            with m.moved((x, 0.38, z * 0.90), (90 * s, 0, 0)):
                tyre(m, (0, -0.10, 0), r=0.38, wide=0.22, hub=CREAM)
            arch = [(x + math.cos(a) * 0.46, 0.40 + math.sin(a) * 0.46) for a in (math.pi * k / 12 for k in range(13))]
            m.extrude(arch, 0.06, (0, 0, z), PLUM, "rubber", bevel=0)
    # the door, slid back along the side
    m.rounds = 2
    wall(m, 1.30, 2.20, 0.66, 2.10, 0.06, body, [(1.44, 2.06, 1.36, 1.92)], (0, 0, 1.02), mat="paint", bevel=0.02)
    m.box((0.62, 0.56, 0.02), (1.75, 1.36, 1.0), DARK_GLASS, "eye", bevel=0)
    m.box((0.96, 0.13, 0.03), (1.75, 1.14, 1.045), low, "paint", bevel=0.01, wob=0)
    for z in (-0.62, 0.62):
        m.cyl(0.17, 0.10, (-2.47, 0.86, z), CREAM, "steel", sides=18, lie="x")
        m.cyl(0.13, 0.14, (-2.48, 0.86, z), (1.0, 0.95, 0.80), "eye", sides=18, lie="x")
        m.box((0.05, 0.22, 0.12), (2.43, 0.9, z * 1.15), RED, "toy", bevel=0.02)
    m.box((0.05, 0.16, 0.72), (-2.51, 0.72, 0), CAGE, "steel", bevel=0.015)
    m.box((0.14, 0.15, 1.9), (-2.55, 0.42, 0), CREAM, "steel", bevel=0.05)
    m.box((0.14, 0.15, 1.9), (2.50, 0.42, 0), CREAM, "steel", bevel=0.05)
    m.solid((4.9, 0.25, 1.8), (0, 0.42, 0))
    m.solid((4.0, 1.7, 0.16), (0.35, 0.6, -0.88))
    m.solid((1.9, 1.0, 1.8), (-1.5, 0.6, 0))
    m.solid((1.1, 0.8, 1.7), (-1.05, 1.5, 0))
    m.solid((1.1, 1.7, 0.16), (1.8, 0.6, 0.88))
    m.solid((0.12, 1.7, 1.8), (2.34, 0.6, 0))
    m.solid((3.0, 0.1, 1.8), (0.7, 2.24, 0))


@piece("stops")
def van_cone(m):
    """What the van used to sell, on its roof: a cone as tall as a man, and the old sign with one more word. 0: the roof."""
    m.rounds = 2
    with m.moved((-0.55, 0.0, 0), (0, 0, 9)):
        m.lathe([(0.10, 0.0), (0.16, 0.02), (0.47, 1.02), (0.50, 1.10), (0.44, 1.12)], (0, 0, 0), ORANGE, "toy", sides=20)
        for k in range(4):
            r = 0.21 + k * 0.083
            m.lathe([(r + 0.020, 0.14 + k * 0.26), (r + 0.040, 0.17 + k * 0.26), (r + 0.030, 0.20 + k * 0.26)], (0, 0, 0), WOOD, "toy", sides=20)
        for k, (r, y, tone) in enumerate(((0.62, 1.32, WHITE), (0.50, 1.72, (0.96, 0.62, 0.66)), (0.34, 2.06, WHITE))):
            ball(m, r, (0.03 * (k % 2), y, 0), tone, "toy", 20, 10, squash=0.66)
        ball(m, 0.15, (0, 2.36, 0), RED, "toy", 14, 8)
    with m.moved((1.25, 0.12, 0.62)):
        board(m, 2.5, 0.80, 0.12, (0, 0.44, 0), CREAM, TEAL, rim=0.07, r=0.16)
        words(m, "ICE CREAM", 0.42, (0.0, 0.42, 0.085), TEAL, thick=0.03, wide=2.1)
        with m.moved((-0.95, 0.66, 0.11), (0, 0, 11)):
            planks(m, 1.05, 0.44, (0, 0, 0), WOOD_PALE, 1, thick=0.05)
            words(m, "NOT", 0.34, (0, 0.21, 0.025), RED, thick=0.025, crooked=5)
        for x in (-0.9, 0.9):
            m.box((0.07, 0.5, 0.07), (x, -0.14, -0.10), WOOD_DARK, "wood", bevel=0.01)
    m.solid_round(0.45, 2.3, (-0.6, 0, 0))
    m.solid((2.5, 0.85, 0.15), (1.25, 0.14, 0.62))


def _strip(m, path, wide, thick, color, mat="paint", skip=()):
    """A bent sheet along (x, y) points, wide in z, its thickness inwards (to the right of the way)."""
    n = len(path)
    inner = []
    for i, (x, y) in enumerate(path):
        ax, ay = path[max(0, i - 1)]
        bx, by = path[min(n - 1, i + 1)]
        long = math.hypot(bx - ax, by - ay)
        inner.append((x + (by - ay) / long * thick, y - (bx - ax) / long * thick))
    first = 1 if 0 in skip else 0
    out, back = path[first:], inner[first:]
    outline = out + back[::-1]
    k = len(outline)
    verts = [(x, y, wide / 2) for x, y in outline] + [(x, y, -wide / 2) for x, y in outline]
    half = len(out)
    faces = []
    for i in range(half - 1):
        a, b, c, d = i, i + 1, k - 2 - i, k - 1 - i
        faces.append((d, c, b, a))
        faces.append((a + k, b + k, c + k, d + k))
    faces += [(i, (i + 1) % k, (i + 1) % k + k, i + k) for i in range(k)]
    m._part(verts, faces, (0, 0, 0), color, mat, (0, 0, 0), 0.0, sharp=math.radians(50))


# --- The buyer: Nothing To See Here --------------------------------------------------------------

@piece("stops")
def hangar(m):
    """Half a tin barrel, open at the front (+z), dark inside."""
    r, d = 4.7, 9.0
    def shell(radius, tones, inward, waves):
        """The tin's waves run round the arch, over and down the other side."""
        parts, around = len(tones), 22
        steps = waves * 4 // parts
        for p in range(parts):
            verts, faces = [], []
            for j in range(steps + 1):
                q = radius + (0, 0.055, 0, -0.055)[j % 4]
                z = -d / 2 + d * (p + j / steps) / parts
                verts += [(math.cos(math.pi * i / around) * q, math.sin(math.pi * i / around) * q, z) for i in range(around + 1)]
            for j in range(steps):
                for i in range(around):
                    k = j * (around + 1) + i
                    f = (k, k + 1, k + around + 2, k + around + 1)
                    faces.append(tuple(reversed(f)) if inward else f)
            m._part(verts, faces, (0, 0, 0), tones[p], "steel", (0, 0, 0), 0.0, sharp=math.radians(70))
    shell(r, [(0.40, 0.38, 0.46)], False, 10)
    shell(r - 0.14, [(0.68, 0.70, 0.70), (0.60, 0.64, 0.66), (0.70, 0.71, 0.70), (0.66, 0.50, 0.42), (0.64, 0.67, 0.68)], True, 20)
    m.rounds = 2
    arch = [(math.cos(math.pi * k / 24), math.sin(math.pi * k / 24)) for k in range(25)]
    ringed = [(x * (r + 0.16), y * (r + 0.16)) for x, y in arch] + [(x * (r - 0.22), y * (r - 0.22)) for x, y in reversed(arch)]
    n = len(ringed)
    verts = [(x, y, 0.15) for x, y in ringed] + [(x, y, -0.15) for x, y in ringed]
    half = n // 2
    faces = [(i, i + 1, n - 2 - i, n - 1 - i) for i in range(half - 1)]
    faces += [tuple(k + n for k in reversed(f)) for f in faces[:half - 1]]
    faces += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    m._part(verts, faces, (0, 0, d / 2), PLUM, "paint", (0, 0, 0), 0.05)
    m.rounds = 1
    back = [(x * (r - 0.03), y * (r - 0.03)) for x, y in arch]
    m.extrude(back, 0.10, (0, 0, -d / 2 + 0.05), (0.52, 0.50, 0.56), "steel")
    m.box((r * 2 - 0.16, FLOOR, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0)
    m.solid((r * 2, FLOOR, d))
    m.solid((r * 2 - 1.2, 3.0, 0.12), (0, 0, -d / 2 + 0.06))
    long = math.tan(math.pi / 16) * (r - 0.12) * 2
    for k in range(8):
        a = math.pi * (k + 0.5) / 8
        m.solid((0.16, long, d), (math.cos(a) * (r - 0.12), math.sin(a) * (r - 0.12) - long / 2, 0), (0, 0, math.degrees(a)))


@piece("stops")
@tall_sign
def sign_buyer(m):
    """Says what it says, both ways."""
    m.rounds = 2
    _posts(m, (-1.7, 1.7), 5.6, PLUM, r=0.13)
    board(m, 5.4, 2.5, 0.36, (0, 4.6, 0), CREAM, PLUM, rim=0.12, r=0.2)

    def face():
        words(m, "NOTHING", 0.78, (0, 5.18, 0.205), PLUM, thick=0.06, wide=4.5)
        words(m, "TO SEE HERE", 0.60, (0, 4.18, 0.205), RED, thick=0.06, wide=4.5)
    both_sides(m, face)
    m.solid((5.4, 2.5, 0.36), (0, 3.35, 0))


@piece("stops")
def windsock(m):
    """Orange and white, half full of wind."""
    m.rounds = 2
    m.cyl(0.13, 8.6, (0, 0, 0), WHITE, sides=16, top=0.08)
    for y in (1.0, 3.0, 5.0):
        m.cyl(0.135 - y * 0.005, 0.95, (0, y, 0), RED, sides=16, top=0.13 - y * 0.0055, bevel=0)
    m.cyl(0.4, 0.3, (0, 0, 0), CONCRETE, "plaster", sides=16, top=0.32, bevel=0.06)
    ball(m, 0.14, (0, 8.65, 0), RED, "paint")
    path = [(0.18, 8.25, 0), (0.85, 8.28, 0.03), (1.55, 8.18, 0.08), (2.2, 7.92, 0.13), (2.8, 7.5, 0.15), (3.25, 6.98, 0.13)]
    radii = [0.50, 0.47, 0.42, 0.36, 0.30, 0.24]
    for k in range(5):
        a, b = path[k], path[k + 1]
        way = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        long = math.dist(a[:2], b[:2])
        with m.moved(a, (0, 0, way - 90)):
            m.lathe([(radii[k], -0.02), (radii[k + 1], long + 0.02)], (0, 0, 0), ORANGE if k % 2 == 0 else WHITE, "cloth", sides=18)
    ring(m, 0.50, 0.03, (0.18, 8.25, 0), CAGE, "steel", (0, 0, 92), sides=18, around=6)
    m.solid_round(0.13, 8.5)


@piece("stops")
@made_of(wood="paint", steel="paint")
def plane(m):
    """The way out for whoever buys a tiger: a fat little plane, nose to +z."""
    body = CREAM
    m.rounds = 2
    with m.moved((0, 1.42, 0), (-8, 0, 0)):
        cowl = [(1.45, 0.635, 0.665, -0.035), (1.6, 0.645, 0.665, -0.04), (2.1, 0.60, 0.60, -0.05), (2.30, 0.50, 0.50, -0.05), (2.38, 0.36, 0.36, -0.05)]
        _loft(m, cowl, RED, "paint", 20)
        rows = [(-3.6, 0.10, 0.16, 0.30), (-2.8, 0.22, 0.30, 0.20), (-1.6, 0.44, 0.52, 0.08), (-0.4, 0.62, 0.72, 0.02), (0.6, 0.66, 0.74, 0.0),
                (1.5, 0.62, 0.64, -0.04), (2.1, 0.56, 0.56, -0.05), (2.35, 0.42, 0.42, -0.05)]
        _loft(m, rows, body, "paint", 20)
        m.lathe([(0.26, 0), (0.24, 0.12), (0.14, 0.30), (0.02, 0.38)], (0, -0.05, 2.36), RED, "paint", (90, 0, 0), 18)
        for a in (20, 200):
            with m.moved((0, -0.05, 2.52), (0, 0, a)):
                m.box((0.17, 1.02, 0.05), (0, 0.12, 0), WOOD_DARK, "wood", (0, 14, 0), bevel=0.02, taper=0.8)
        _loft(m, [(-0.75, 0.30, 0.10, 0.62), (-0.3, 0.44, 0.40, 0.70), (0.45, 0.46, 0.46, 0.68), (1.05, 0.40, 0.12, 0.62)], DARK_GLASS, "eye", 16)
        for z in (-0.12, 0.42):
            m.tube([(-0.47, 0.70, z), (-0.40, 1.02, z), (0, 1.17, z), (0.40, 1.02, z), (0.47, 0.70, z)], 0.035, body, "paint", sides=8)
        # wings below, tail
        wing = [(-0.70, -0.62), (0.45, -0.62), (0.62, 0.0), (0.45, 4.2), (0.25, 4.45), (-0.35, 4.45), (-0.55, 4.2)]
        for s in (-1, 1):
            m.extrude([(s * z, -x) for x, z in wing], 0.17, (0, -0.42, 0.55), body, "paint", (0, 0, s * 4), bevel=0.06, along="y")
            m.extrude([(s * 4.47, -0.27), (s * 4.47, 0.38), (s * 3.6, 0.50), (s * 3.6, -0.52)], 0.19, (0, -0.43, 0.55), RED, "paint", (0, 0, s * 4), bevel=0.05, along="y")
            m.extrude([(s * 0.05, 0.42), (s * 1.35, 0.30), (s * 1.42, -0.15), (s * 0.05, -0.32)], 0.10, (0, 0.28, -3.35), body, "paint", bevel=0.03, along="y")
        m.extrude([(0.75, 0.30), (0.10, 1.35), (-0.35, 1.42), (-0.42, 0.30)], 0.11, (0, 0, -3.3), RED, "paint", (0, -90, 0), bevel=0.04)
    for s in (-1, 1):
        m.box((0.10, 0.75, 0.16), (s * 0.95, 0.38, 0.95), body, "paint", (0, 0, s * 10), bevel=0.03)
        with m.moved((s * 1.02, 0.30, 0.95), (0, 0, 90)):
            tyre(m, (0, -0.09, 0), r=0.30, wide=0.18, hub=RED, sides=16)
        m.extrude([(-0.42, 0.26), (-0.30, 0.52), (0.0, 0.66), (0.30, 0.52), (0.44, 0.26)], 0.30, (s * 1.02, 0, 0.95), RED, "paint", (0, 90, 0), bevel=0.08)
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
    """The buyer's piece of runway: 0 is the middle of the box where the trailer comes to stand; in front of it (+z) the
    marks for the photo. The truck goes on to -x."""
    m.box((21.0, 0.04, 7.2), (-3.5, 0, 0), (0.50, 0.46, 0.50), "plaster", bevel=0.01, wob=0)
    with m.moved((0, 0.045, 0)):
        for x in (-2.9, 2.9):
            m.box((0.14, 0.006, 3.6), (x, 0, 0), YELLOW, "paint", bevel=0, wob=0)
        for z in (-1.8, 1.8):
            m.box((5.94, 0.006, 0.14), (0, 0, z), YELLOW, "paint", bevel=0, wob=0)
        for k in range(3):
            m.box((1.1, 0.006, 0.14), (-5.6 - k * 2.4, 0, 0), YELLOW, "paint", bevel=0, wob=0)
        words(m, "GOODS HERE", 0.62, (0, 0, 3.0), YELLOW, (-90, 0, 0), thick=0.006)
        for x in (-1.85, -1.05, 1.05, 1.85):       # (GroupPhoto.PLACES for four, to both sides of the cage: CageTuning.stands_at)
            words(m, "X", 0.42, (0.82 + x, 0, 2.1), WHITE, (-90, 0, 0), thick=0.006)
    m.solid((21.0, 0.04, 7.2), (-3.5, 0, 0))


# --- The start: Scenic View ----------------------------------------------------------------------

@piece("stops")
def picnic_shelter(m):
    """A pitched roof on four posts over a slab."""
    w, d = 5.4, 4.2
    m.box((w, FLOOR, d), (0, 0, 0), CONCRETE, "plaster", bevel=0.01, wob=0)
    m.rounds = 2
    for x in (-1, 1):
        for z in (-1, 1):
            m.box((0.2, 2.6, 0.2), (x * 2.3, 0, z * 1.6), CREAM, "paint", bevel=0.04)
            m.solid((0.2, 2.6, 0.2), (x * 2.3, 0, z * 1.6))
        m.box((0.16, 0.2, d - 0.5), (x * 2.3, 2.5, 0), CREAM, "wood", bevel=0.03)
    for z in (-1, 1):
        m.extrude([(-2.75, 2.62), (2.75, 2.62), (0, 3.62)], 0.10, (0, 0, z * 1.6), CREAM, "wood", bevel=0.02)
    slope = 20
    for x in (-1, 1):
        for k in range(4):
            m.box((3.15, 0.14, d / 4 + 0.12), (x * 1.45, 3.14, -d * 0.40 + k * (d / 4 + 0.07)), MINT if k % 2 == 0 else tuple(c * 0.93 for c in MINT), "paint", (0, 0, -x * slope), bevel=0.04)
        m.solid((3.1, 0.12, d + 0.3), (x * 1.45, 3.12, 0), (0, 0, -x * slope))
    m.box((0.3, 0.14, d + 0.55), (0, 3.68, 0), CREAM, "paint", bevel=0.05)
    m.solid((w, FLOOR, d))


@piece("stops")
@tall_sign
def sign_start(m):
    """SCENIC VIEW, and an arrow at nothing. Faces +z and -z; the arrow points to the desert behind the stop on both."""
    m.rounds = 2
    _posts(m, (-1.2, 1.2), 5.4, WHITE, r=0.13)
    board(m, 4.6, 2.1, 0.38, (0, 5.3, 0), TEAL, WHITE, rim=0.13, r=0.36)
    arrow = [(-1.5, -0.22), (0.7, -0.22), (0.7, -0.62), (1.75, 0.0), (0.7, 0.62), (0.7, 0.22), (-1.5, 0.22)]
    m.extrude(arrow, 0.30, (0, 3.55, 0), YELLOW, "paint", bevel=0.06)

    def face():
        words(m, "SCENIC", 0.72, (0, 5.74, 0.215), WHITE, thick=0.07, wide=3.7, gap=1.05)
        words(m, "VIEW", 0.72, (0, 4.86, 0.215), YELLOW, thick=0.07, wide=3.7, gap=1.05)
    both_sides(m, face)
    m.solid((4.6, 2.1, 0.38), (0, 4.25, 0))


# --- The stage -----------------------------------------------------------------------------------

@piece("stops", scene=None)
def stage_land(m):
    """Flat desert with a straight road along x, for stops/stage.tscn only. 0 is the middle of a stop's ground."""
    m.sheet(1600, 1600, (0, 0, 800), SAND, "sand", (-90, 0, 0))
    m.sheet(12, 1600, (-800, 0.02, 22.5), SAND, "asphalt", (-90, -90, 0))
