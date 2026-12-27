"""Loose things that have no model of their own (group "things"). The others' are art/props's: tools/make_props.sh.
What lies about is modelled lying down, as it comes to rest. Origin under its middle."""
from look import piece
from palette import *  # noqa: F403


@piece("things", shadow=False)
def hay_clump(m):
    for k in range(16):
        m.box((m.rnd.uniform(0.16, 0.30), 0.016, 0.016), (m.rnd.uniform(-0.06, 0.06), 0.02 + k * 0.006, m.rnd.uniform(-0.06, 0.06)), STRAW, "cloth", (m.rnd.uniform(-16, 16), m.rnd.uniform(0, 180), m.rnd.uniform(-16, 16)), bevel=0)
    m.box((0.22, 0.10, 0.18), (0, 0, 0), STRAW, "cloth", bevel=0.03)
    m.solid((0.26, 0.12, 0.22))


@piece("things", shadow=False)
def slat(m):
    """What is left of a crate."""
    m.box((0.56, 0.026, 0.11), (0, 0, 0), WOOD, "wood", bevel=0.009, wob=0.006)
    m.solid((0.56, 0.026, 0.11))
