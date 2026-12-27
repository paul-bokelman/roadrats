"""Loose things people carry, throw and break (group "things"): godot/things/defs says what each one is like.
What lies about is modelled lying down, as it comes to rest. Origin under its middle."""
import math

from look import piece
from palette import *  # noqa: F403
from stops_parts import RUST, WHITE, ball, ring, tyre

AMBER = (0.62, 0.32, 0.12)
ROPE = (0.80, 0.66, 0.44)
NOTE = (0.55, 0.70, 0.48)
WATER = (0.42, 0.70, 0.86)
PILLS = (0.94, 0.52, 0.16)


@piece("things")
def hay_bale(m):
    """Stand-in for art/truck's."""
    m.rounds = 2
    m.box((1.0, 0.42, 0.52), (0, 0, 0), STRAW, "cloth", bevel=0.05, wob=0.012)
    for x in (-0.24, 0.24):
        m.box((0.035, 0.43, 0.53), (x, -0.004, 0), RUST, "cloth", bevel=0.01, wob=0)
    for k in range(46):
        a, b = m.rnd.uniform(-0.46, 0.46), m.rnd.uniform(-0.22, 0.22)
        m.box((m.rnd.uniform(0.08, 0.16), 0.012, 0.012), (a, 0.415, b), (0.96, 0.82, 0.48), "cloth", (m.rnd.uniform(-20, 20), m.rnd.uniform(0, 180), m.rnd.uniform(-14, 14)), bevel=0)
    m.solid((1.0, 0.42, 0.52))


@piece("things", shadow=False)
def hay_clump(m):
    for k in range(16):
        m.box((m.rnd.uniform(0.16, 0.30), 0.016, 0.016), (m.rnd.uniform(-0.06, 0.06), 0.02 + k * 0.006, m.rnd.uniform(-0.06, 0.06)), STRAW, "cloth", (m.rnd.uniform(-16, 16), m.rnd.uniform(0, 180), m.rnd.uniform(-16, 16)), bevel=0)
    m.box((0.22, 0.10, 0.18), (0, 0, 0), STRAW, "cloth", bevel=0.03)
    m.solid((0.26, 0.12, 0.22))


@piece("things", shadow=False)
def crate(m):
    a, b, h = 0.58, 0.46, 0.40
    for x in (-1, 1):
        for z in (-1, 1):
            m.box((0.05, h, 0.05), (x * (a / 2 - 0.03), 0, z * (b / 2 - 0.03)), WOOD_DARK, "wood", bevel=0.008)
    for k in range(3):
        y = 0.015 + k * 0.128
        for z in (-1, 1):
            m.box((a, 0.112, 0.026), (0, y, z * b / 2), WOOD, "wood", bevel=0.009)
        for x in (-1, 1):
            m.box((0.026, 0.112, b), (x * a / 2, y, 0), WOOD, "wood", bevel=0.009)
    for k in range(4):
        m.box((a + 0.01, 0.024, 0.108), (0, h - 0.012, -0.17 + k * 0.1135), WOOD_PALE, "wood", bevel=0.008)
    m.box((a - 0.04, 0.02, b - 0.04), (0, 0.01, 0), WOOD_DARK, "wood", bevel=0)
    m.solid((a + 0.02, h + 0.01, b + 0.02))


@piece("things", shadow=False)
def slat(m):
    """What is left of a crate."""
    m.box((0.56, 0.026, 0.11), (0, 0, 0), WOOD, "wood", bevel=0.009, wob=0.006)
    m.solid((0.56, 0.026, 0.11))


@piece("things", shadow=False)
def cooler_box(m):
    """The cooler without its lid (cooler_lid): hollow, its floor on 0.05."""
    m.rounds = 2
    for z in (-1, 1):
        m.box((0.62, 0.34, 0.045), (0, 0, z * 0.18), RED, "toy", bevel=0.018, wob=0)
    for x in (-1, 1):
        m.box((0.045, 0.34, 0.34), (x * 0.29, 0, 0), RED, "toy", bevel=0.018, wob=0)
        m.tube([(x * 0.31, 0.27, -0.10), (x * 0.36, 0.22, -0.09), (x * 0.36, 0.22, 0.09), (x * 0.31, 0.27, 0.10)], 0.015, CREAM, "toy", sides=6)
    m.box((0.58, 0.05, 0.36), (0, 0, 0), CREAM, "toy", bevel=0)
    for z in (-1, 1):
        m.box((0.64, 0.03, 0.05), (0, 0.315, z * 0.18), CREAM, "toy", bevel=0.01, wob=0)
    m.solid((0.62, 0.05, 0.40))
    for z in (-1, 1):
        m.solid((0.62, 0.29, 0.045), (0, 0.05, z * 0.18))
    for x in (-1, 1):
        m.solid((0.045, 0.29, 0.32), (x * 0.29, 0.05, 0))


@piece("things", shadow=False)
def cooler_lid(m):
    """Its origin is its hinge: the middle of its back edge, underneath."""
    m.rounds = 3
    m.box((0.68, 0.075, 0.455), (0, 0, 0.215), CREAM, "toy", bevel=0.03, wob=0)
    m.solid((0.66, 0.07, 0.44), (0, 0, 0.215))


@piece("things", shadow=False)
def water_jug(m):
    """Off a water cooler."""
    m.lathe([(0.125, 0), (0.14, 0.02), (0.14, 0.13), (0.132, 0.145), (0.14, 0.16), (0.14, 0.27), (0.12, 0.31), (0.045, 0.36), (0.04, 0.40)], (0, 0, 0), WATER, "eye", sides=18)
    m.cyl(0.047, 0.035, (0, 0.395, 0), NAVY, "toy", sides=14, bevel=0.008)
    m.solid_round(0.14, 0.31)
    m.solid_round(0.047, 0.12, (0, 0.31, 0))


@piece("things", shadow=False)
def pill_bottle(m):
    m.lathe([(0.038, 0), (0.042, 0.006), (0.042, 0.085)], (0, 0, 0), PILLS, "eye", sides=14)
    m.cyl(0.0425, 0.045, (0, 0.022, 0), WHITE, "toy", sides=14, bevel=0)
    m.rounds = 2
    m.cyl(0.045, 0.030, (0, 0.085, 0), WHITE, "toy", sides=16, bevel=0.008)
    m.solid_round(0.043, 0.115)


@piece("things")
def spare_tyre(m):
    """Lies flat; on its edge it rolls."""
    tyre(m, (0, 0, 0), (0, 0, 0), 0.40, 0.26, STEEL)
    m.solid_round(0.40, 0.26)


@piece("things", shadow=False)
def rope_coil(m):
    for k in range(4):
        ring(m, 0.16 + 0.012 * (k % 2), 0.024, (0.004 * k, 0.026 + k * 0.034, 0.0), ROPE, "cloth", (m.rnd.uniform(-3, 3), 0, m.rnd.uniform(-3, 3)), sides=20, around=6)
    m.box((0.05, 0.15, 0.075), (0.166, 0, 0), ROPE, "cloth", (0, 0, 0), bevel=0.018)
    m.solid_round(0.195, 0.155)


@piece("things")
def shovel(m):
    """Along x, its blade at +x."""
    m.cyl(0.019, 1.02, (-0.10, 0.03, 0), WOOD, "wood", sides=10, bevel=0.004, lie="x")
    m.box((0.030, 0.034, 0.16), (-0.62, 0.013, 0), WOOD_DARK, "wood", bevel=0.011)
    m.cyl(0.026, 0.16, (0.38, 0.03, 0), STEEL, "steel", sides=10, bevel=0.005, lie="x")
    m.extrude([(0.42, -0.10), (0.47, -0.125), (0.62, -0.115), (0.74, 0.0), (0.62, 0.115), (0.47, 0.125), (0.42, 0.10)], 0.022, (0, 0.012, 0), STEEL, "steel", bevel=0.007, along="y")
    m.solid((1.06, 0.042, 0.042), (-0.11, 0.009, 0))
    m.solid((0.32, 0.034, 0.24), (0.58, 0.006, 0))


@piece("things")
def plank(m):
    m.box((1.50, 0.045, 0.18), (0, 0, 0), WOOD, "wood", bevel=0.010, wob=0.006)
    for x in (-0.66, 0.66):
        for z in (-0.05, 0.05):
            m.cyl(0.008, 0.006, (x, 0.043, z), RUST, "steel", sides=8, bevel=0)
    m.solid((1.50, 0.045, 0.18))


@piece("things", shadow=False)
def rock(m):
    m.rounds = 2
    m.box((0.24, 0.17, 0.20), (0, 0, 0), ROCK, "plaster", (0, 12, 0), bevel=0.055, wob=0.022, taper=0.82)
    m.box((0.13, 0.12, 0.13), (0.055, 0, 0.045), ROCK_PALE, "plaster", (0, 40, 0), bevel=0.035, wob=0.015, taper=0.8)
    m.solid((0.22, 0.165, 0.19))


@piece("things", shadow=False)
def traffic_cone(m):
    m.rounds = 2
    m.box((0.38, 0.045, 0.38), (0, 0, 0), ORANGE, "rubber", bevel=0.016, wob=0)
    m.lathe([(0.135, 0.04), (0.098, 0.20)], (0, 0, 0), ORANGE, "rubber", sides=18)
    m.lathe([(0.100, 0.20), (0.069, 0.33)], (0, 0, 0), WHITE, "rubber", sides=18)
    m.lathe([(0.068, 0.33), (0.034, 0.48), (0.026, 0.50)], (0, 0, 0), ORANGE, "rubber", sides=18)
    m.solid((0.37, 0.045, 0.37))
    m.solid_round(0.115, 0.17, (0, 0.045, 0))
    m.solid_round(0.062, 0.28, (0, 0.215, 0))


@piece("things", shadow=False)
def cash(m):
    """The shared wad: everybody's money, in a rubber band."""
    m.rounds = 2
    for k in range(5):
        m.box((0.200, 0.016, 0.092), (m.rnd.uniform(-0.006, 0.006), k * 0.0155, m.rnd.uniform(-0.004, 0.004)), NOTE if k % 2 else (0.64, 0.77, 0.55), "cloth", (0, m.rnd.uniform(-3.5, 3.5), 0), bevel=0.003, wob=0)
    m.box((0.026, 0.085, 0.098), (0.012, -0.002, 0), RED, "rubber", bevel=0.006, wob=0)
    m.solid((0.20, 0.08, 0.095))


@piece("things", shadow=False)
def bottle_neck(m):
    """What is left of a beer in one's hand."""
    m.lathe([(0.045, 0.03), (0.045, 0.08), (0.018, 0.145), (0.016, 0.195)], (0, 0, 0), AMBER, "eye", sides=12)
    for k in range(5):
        a = k * math.tau / 5
        m.box((0.022, 0.035, 0.007), (math.cos(a) * 0.038, 0.004, math.sin(a) * 0.038), AMBER, "eye", (0, -math.degrees(a) + 90, m.rnd.uniform(-20, 20)), bevel=0)
    m.solid_round(0.042, 0.19)
