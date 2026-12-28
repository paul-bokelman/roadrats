"""The gas station, Last Drop (group "stops"): everything leans, the canopy sags, and a giant oil can lies on it."""
import math

from look import piece
from palette import *  # noqa: F403
from stops import FLOOR, T, _bands, _open_door, _posts, _shell, _solid_front, _solid_shell
from stops_parts import (DARK_GLASS, RUST, WHITE, awning, ball, bend, board, both_sides, crooked, flat_roof, made_of, patch, planks, post, ring, rounded, tall_sign, tiles,
                         tin, tyre, wall, window, words)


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
