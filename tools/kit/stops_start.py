"""The pit stop where a run starts, Scenic View (group "stops"): a water tower on crooked legs and not much else."""
import math

from look import piece
from palette import *  # noqa: F403
from stops import FLOOR, T, _bands, _open_door, _posts, _shell, _solid_front, _solid_shell
from stops_parts import (DARK_GLASS, RUST, WHITE, awning, ball, bend, board, both_sides, crooked, flat_roof, made_of, patch, planks, post, ring, rounded, tall_sign, tiles,
                         tin, tyre, wall, window, words)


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
