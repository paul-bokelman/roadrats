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


# --- The mechanic: Mostly Fixed ------------------------------------------------------------------

# --- The stall: Totally Legal --------------------------------------------------------------------

# --- The stage -----------------------------------------------------------------------------------

@piece("stops", scene=None)
def stage_land(m):
    """Flat desert with a straight road along x, for stops/stage.tscn only. 0 is the middle of a stop's ground."""
    m.sheet(1600, 1600, (0, 0, 800), SAND, "sand", (-90, 0, 0))
    m.sheet(12, 1600, (-800, 0.02, 22.5), SAND, "asphalt", (-90, -90, 0))
