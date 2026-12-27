"""What the keepers at the stops have in their hands (group "things"). Standing on its bristles, as it is held."""
from look import piece
from palette import *  # noqa: F403


@piece("things", scene=False, shadow=True)
def broom(m):
    """A fat farm broom: bristles down, 1.45 m."""
    m.rounds = 2
    for k in range(9):
        x = (k - 4) * 0.043
        m.box((0.05, 0.30, 0.10), (x * 1.18, 0, 0), STRAW, "cloth", (0, 0, x * 34), bevel=0.018, wob=0.006)
    m.box((0.34, 0.05, 0.115), (0, 0.20, 0), RED, "cloth", bevel=0.015)
    m.box((0.27, 0.10, 0.10), (0, 0.29, 0), WOOD, "wood", bevel=0.03)
    m.cyl(0.021, 1.09, (0, 0.36, 0), WOOD, "wood", sides=10, bevel=0.008)
