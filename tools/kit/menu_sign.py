"""The start menu's sign (godot/ui/kit/ui_world_sign.gd puts the words on it): models only, put together there, because the
boards swing on their nails and the scraps are stuck on as the menu arrives. All of them face +z."""
import math

from look import piece
from palette import *  # noqa: F403
from stops_parts import ball, post

TAPE = (0.88, 0.80, 0.58)
NAME_PAINT = (0.86, 0.30, 0.18)


@piece("stops", scene=None)
def start_sign_posts(m):
    """What stands: two posts that have had enough, a rail that sags between them, a second one that has come off at one
    end, the old boards the scraps are taped to, and a nest on the taller post. Stands on its origin."""
    post(m, (-1.66, 0, -0.12), 4.35, 0.12, WOOD_DARK, "wood", (6.5, -2.0), square=True, solid=False, top=0.68)
    post(m, (1.55, 0, -0.12), 3.7, 0.11, WOOD, "wood", (-7.5, 2.5), square=True, solid=False, top=0.7)
    m.box((3.35, 0.15, 0.07), (-0.05, 3.62, -0.04), WOOD_PALE, "wood", (0, 0, -4.0), bevel=0.015, sag=0.17)
    m.box((2.3, 0.13, 0.06), (0.75, 0.5, -0.04), WOOD, "wood", (0, 0, 13), bevel=0.015)
    m.planks((2.05, 2.3, 0.04), (-0.55, 0.1, -0.05), WOOD_PALE, "wood", run="y", uneven=0.17, skip=0.12)
    top = (-1.66 + 4.35 * math.sin(math.radians(6.5)), 4.3, -0.12 - 4.35 * math.sin(math.radians(2.0)))
    m.cyl(0.17, 0.12, top, STRAW, "cloth", sides=9, top=0.27, bevel=0.03, lean=(4, 3))
    for k in range(7):                                                        # (what it is made of sticks out)
        turn = k * 0.9 + m.stray(0.3)
        out = (math.cos(turn), math.sin(turn))
        m.tube([(top[0] + out[0] * 0.12, top[1] + 0.05, top[2] + out[1] * 0.12), (top[0] + out[0] * m.uneven(0.36, 0.2), top[1] + m.uneven(0.14, 0.5), top[2] + out[1] * 0.34)],
               0.014, m.tone(BRUSH if k % 3 else STRAW, 0.1), "cloth", sides=4)
    for x, z in ((-0.06, 0.02), (0.06, -0.03)):
        ball(m, 0.055, (top[0] + x, top[1] + 0.13, top[2] + z), CREAM, "toy", 8, 5, squash=1.25)


@piece("stops", scene=None)
def start_sign_name(m):
    """The board with the name: three planks of three lengths, shot at, mended with a tin plate. Its origin is the one nail
    that still holds it, near its top left corner; the board lies to the right of it and below."""
    m.planks((3.5, 1.2, 0.06), (1.45, -1.0, 0), NAME_PAINT, "paint", run="x", count=3, uneven=0.075, gap=0.02)
    m.cyl(0.055, 0.05, (0, 0, 0.06), CAGE, "steel", sides=7, lie="z", bevel=0.012)
    for x, y, r in ((3.0, -0.12, 0.045), (2.82, -0.3, 0.035), (3.08, -0.38, 0.04)):
        m.cyl(r, 0.012, (x, y, 0.066), PLUM, "steel", sides=7, lie="z", bevel=0)
    m.patch(0.5, 0.34, (0.02, -0.82, 0.05), TIN, "steel")


@piece("stops", scene=None)
def start_sign_play(m):
    """The one board that matters: an arrow sawn out by hand, whitewashed, pointing at the truck (+x). The word is lettered
    on it. Its origin is its middle."""
    arrow = [(-1.22, 0.3), (-0.5, 0.36), (0.62, 0.33), (0.6, 0.55), (1.32, 0.02), (0.66, -0.56), (0.64, -0.34), (-0.4, -0.38), (-1.2, -0.31), (-1.12, 0.0)]
    m.extrude(arrow, 0.06, (0, 0, 0), WHITE, "paint", bevel=0.014, twist=3)
    for x, y in ((-0.98, 0.14), (0.86, -0.06)):
        m.cyl(0.045, 0.04, (x, y, 0.05), CAGE, "steel", sides=7, lie="z", bevel=0.01)
    m.patch(0.3, 0.2, (-0.95, -0.02, 0.04), NAME_PAINT, "paint")


@piece("stops", scene=None)
def start_sign_scrap(m):
    """A scrap torn off a cardboard box, with one of the small choices to be lettered on it, and the tape that holds it.
    Its origin is its middle."""
    m.box((1.04, 0.3, 0.016), (0, -0.15, 0), CARD, "cloth", bevel=0.004, wob=0.01, taper=0.9)
    m.box((0.3, 0.1, 0.008), (-0.5, 0.06, 0.012), m.tone(TAPE, 0.05), "cloth", (0, 0, 52), bevel=0.002)
