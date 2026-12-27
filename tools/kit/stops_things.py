"""What stands in the places along the road (group "stops"): counters, shelves, junk, and the goods people buy or take."""
import math

from look import piece
from palette import *  # noqa: F403
from stops_parts import DARK_GLASS, RUST, WHITE, ball, made_of, planks, ring, tyre, wall, words

PINK = (0.93, 0.55, 0.55)
MEAT = (0.80, 0.24, 0.26)
FAT = (0.96, 0.78, 0.70)
BROWN = (0.52, 0.27, 0.16)
BUN = (0.87, 0.58, 0.28)
AMBER = (0.62, 0.32, 0.12)
GREEN = (0.32, 0.58, 0.34)


def rounded(outline, steps=3):
    """The same outline, as a smooth curve through its points."""
    n, out = len(outline), []
    for i in range(n):
        a, b, c, d = (outline[(i + k) % n] for k in (-1, 0, 1, 2))
        for t in (k / steps for k in range(steps)):
            out.append(tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    return out


# --- Goods: the handful of things somebody carries off -------------------------------------------

@piece("stops", shadow=False)
def meat(m):
    """A steak with a bone, as big as a head. Lies flat."""
    m.rounds = 2
    out = [(-0.24, -0.02), (-0.20, 0.13), (-0.05, 0.19), (0.12, 0.17), (0.24, 0.06), (0.25, -0.08), (0.13, -0.16), (-0.03, -0.12), (-0.14, -0.15)]
    out = rounded(out)
    m.extrude(out, 0.09, (0, 0, 0), FAT, "toy", bevel=0.03, along="y")
    m.extrude([(x * 0.84, z * 0.80) for x, z in out], 0.105, (0.004, 0, 0.002), MEAT, "eye", bevel=0.012, along="y")
    m.cyl(0.045, 0.118, (0.10, 0, 0.0), FAT, "toy", sides=12, bevel=0.01)
    m.tube([(-0.12, 0.106, 0.06), (-0.03, 0.108, 0.02), (0.02, 0.106, -0.06)], 0.010, FAT, "toy", sides=5)
    m.solid((0.48, 0.1, 0.32))


def _bottle(m, at, tilt=(0, 0, 0)):
    with m.moved(at, tilt):
        m.lathe([(0.040, 0), (0.045, 0.02), (0.045, 0.15), (0.018, 0.215), (0.016, 0.265)], (0, 0, 0), AMBER, "eye", sides=12)
        m.cyl(0.020, 0.018, (0, 0.262, 0), YELLOW, "paint", sides=10, bevel=0.004)
        m.cyl(0.0465, 0.075, (0, 0.05, 0), CREAM, "toy", sides=12, bevel=0)


@piece("stops", shadow=False)
def beer(m):
    _bottle(m, (0, 0, 0))
    m.solid_round(0.046, 0.27)


@piece("stops", shadow=False)
def beer_crate(m):
    """Yellow, twelve bottles."""
    wall(m, -0.24, 0.24, 0, 0.17, 0.025, YELLOW, [(-0.08, 0.08, 0.10, 0.14)], (0, 0, 0.17), mat="toy", bevel=0.008)
    wall(m, -0.24, 0.24, 0, 0.17, 0.025, YELLOW, [(-0.08, 0.08, 0.10, 0.14)], (0, 0, -0.17), mat="toy", bevel=0.008)
    for x in (-0.23, 0.23):
        m.box((0.025, 0.17, 0.34), (x, 0, 0), YELLOW, "toy", bevel=0.008)
    m.box((0.46, 0.02, 0.33), (0, 0, 0), YELLOW, "toy", bevel=0)
    for i in range(4):
        for k in range(3):
            _bottle(m, (-0.165 + i * 0.11, 0.02, -0.105 + k * 0.105))
    m.solid((0.48, 0.28, 0.36))


@piece("stops", shadow=False)
def gas_can(m):
    """The old kind: a flat red can with an X pressed in it."""
    m.rounds = 3
    m.box((0.36, 0.44, 0.17), (0, 0, 0), RED, "paint", bevel=0.045, wob=0)
    m.rounds = 2
    for turn in (-44, 44):
        for z in (0.085, -0.085):
            m.box((0.036, 0.40, 0.02), (math.sin(math.radians(turn)) * 0.20, 0.225 - 0.20 * math.cos(math.radians(turn)), z), RED, "paint", (0, 0, turn), bevel=0.008)
    for z in (-0.045, 0.0, 0.045):
        m.tube([(-0.12, 0.43, z), (-0.10, 0.50, z), (0.05, 0.50, z), (0.07, 0.43, z)], 0.013, RED, "paint", sides=6)
    m.tube([(0.13, 0.42, 0), (0.15, 0.49, 0), (0.24, 0.54, 0)], 0.026, CAGE, "rubber", sides=8)
    m.solid((0.36, 0.5, 0.17))


@piece("stops", shadow=False)
def pill_jar(m):
    """A sweet jar, but no."""
    m.lathe([(0.10, 0), (0.115, 0.02), (0.115, 0.20), (0.085, 0.245), (0.085, 0.262)], (0, 0, 0), (0.55, 0.78, 0.82), "glass", sides=16)
    m.rounds = 2
    m.cyl(0.095, 0.05, (0, 0.258, 0), RED, "paint", sides=18, bevel=0.014)
    tones = (PINK, YELLOW, MINT, WHITE, TEAL)
    for k in range(20):
        a = k * 2.4
        r = 0.082 * math.sqrt((k % 7 + 0.4) / 7)
        m.rounds = 1
        ball(m, 0.034, (math.cos(a) * r, 0.036 + (k // 7) * 0.052 + m.rnd.uniform(0, 0.012), math.sin(a) * r), tones[k % 5], "toy", 12, 7, squash=0.66)
    m.solid_round(0.115, 0.3)


@piece("stops", shadow=False)
def burger(m):
    """On a plate, with fries."""
    m.lathe([(0.10, 0), (0.17, 0.018), (0.172, 0.026), (0.12, 0.018), (0.01, 0.016)], (0, 0, 0), WHITE, "eye", sides=22)
    with m.moved((-0.045, 0.016, 0)):
        m.lathe([(0.075, 0), (0.086, 0.012), (0.084, 0.03), (0.07, 0.034)], (0, 0, 0), BUN, "toy", sides=18)
        m.lathe([(0.088, 0.034), (0.093, 0.045), (0.088, 0.06)], (0, 0, 0), BROWN, "toy", sides=18)
        m.box((0.155, 0.008, 0.155), (0, 0.060, 0), YELLOW, "toy", (0, 38, 0), bevel=0.003)
        m.lathe([(0.090, 0.066), (0.098, 0.074), (0.088, 0.080)], (0, 0, 0), GREEN, "toy", sides=14)
        m.lathe([(0.084, 0.078), (0.089, 0.094), (0.076, 0.122), (0.045, 0.140), (0.01, 0.146)], (0, 0, 0), BUN, "toy", sides=18)
        for k in range(9):
            a, r = k * 2.4, 0.02 + 0.045 * (k / 9)
            ball(m, 0.007, (math.cos(a) * r, 0.143 - r * r * 4.5, math.sin(a) * r), CREAM, "toy", 6, 3, squash=0.6)
    for k in range(11):
        m.box((0.014, 0.014, 0.085), (0.095 + m.rnd.uniform(-0.025, 0.03), 0.022 + (k % 4) * 0.012, m.rnd.uniform(-0.06, 0.06)), YELLOW, "toy",
              (m.rnd.uniform(-12, 12), m.rnd.uniform(0, 180), 0), bevel=0.003)
    m.solid((0.32, 0.16, 0.32))


@piece("stops", shadow=False)
def hammer(m):
    m.rounds = 2
    m.box((0.036, 0.03, 0.34), (0, 0.012, 0.02), WOOD_PALE, "wood", bevel=0.012)
    m.cyl(0.036, 0.13, (-0.03, 0.036, -0.15), CAGE, "steel", sides=14, lie="x", bevel=0.01)
    m.box((0.12, 0.05, 0.05), (0.07, 0.012, -0.15), CAGE, "steel", bevel=0.014, taper=0.6)
    m.solid((0.2, 0.07, 0.36), (0, 0, 0))


@piece("stops")
def water_barrel(m):
    """Blue, full to the brim, a dipper bucket hanging on it."""
    m.rounds = 2
    m.lathe([(0.34, 0), (0.355, 0.03), (0.355, 0.27), (0.372, 0.30), (0.355, 0.33), (0.355, 0.60), (0.372, 0.63), (0.355, 0.66), (0.355, 0.92), (0.37, 0.95), (0.33, 0.95), (0.325, 0.86)],
            (0, 0, 0), TEAL, "paint", sides=26)
    m.cyl(0.326, 0.01, (0, 0.865, 0), (0.42, 0.72, 0.86), "eye", sides=26, bevel=0)
    with m.moved((0, 0.48, 0)):
        for k, letter in enumerate("WATER"):
            a = math.radians((k - 2) * 19)
            words(m, letter, 0.17, (math.sin(a) * 0.355, 0, math.cos(a) * 0.355), WHITE, (0, math.degrees(a), 0), thick=0.012)
    m.solid_round(0.36, 0.95)


# --- In the shops --------------------------------------------------------------------------------

@piece("stops")
def shelf(m):
    """Three boards, open at the front (+z)."""
    for x in (-0.86, 0.86):
        m.box((0.07, 1.62, 0.46), (x, 0, 0), WOOD, "wood", bevel=0.015)
    for y in (0.12, 0.62, 1.12, 1.56):
        m.box((1.70, 0.05, 0.46), (0, y, 0), WOOD_PALE, "wood", bevel=0.012)
    m.box((1.72, 1.5, 0.03), (0, 0.1, -0.21), WOOD, "wood", bevel=0)
    for y in (0.12, 0.62, 1.12):
        m.box((1.70, 0.05, 0.42), (0, y, 0.0), WOOD_PALE, "wood", bevel=0)
    m.solid((1.8, 0.17, 0.46))
    m.solid((1.8, 0.06, 0.46), (0, 0.61, 0))
    m.solid((1.8, 0.06, 0.46), (0, 1.11, 0))
    m.solid((1.8, 0.06, 0.46), (0, 1.55, 0))
    m.solid((1.8, 1.6, 0.06), (0, 0, -0.2))


@piece("stops", shadow=False)
def groceries(m):
    """A row for a shelf board: tins and boxes, no words."""
    x = -0.76
    kinds = ["tin", "tin", "box", "tin", "jar", "box", "box", "tin"]
    tones = (RED, TEAL, YELLOW, RED, ORANGE, MINT, NAVY, YELLOW)
    for kind, tone in zip(kinds, tones):
        if kind == "tin":
            for z in (0.08, -0.08):
                m.cyl(0.066, 0.19, (x + 0.07, 0, z), STEEL, "steel", sides=14, bevel=0.008)
                m.cyl(0.0675, 0.13, (x + 0.07, 0.03, z), tone, "toy", sides=14, bevel=0)
            x += 0.165
        elif kind == "jar":
            m.lathe([(0.07, 0), (0.075, 0.02), (0.075, 0.17), (0.05, 0.2)], (x + 0.09, 0, 0.05), tone, "eye", sides=14)
            m.cyl(0.055, 0.035, (x + 0.09, 0.2, 0.05), WHITE, "paint", sides=14, bevel=0.008)
            x += 0.20
        else:
            tall = m.rnd.uniform(0.25, 0.34)
            m.box((0.19, tall, 0.11), (x + 0.11, 0, 0.05), tone, "toy", (0, m.rnd.uniform(-7, 7), 0), bevel=0.01)
            m.box((0.15, tall * 0.36, 0.006), (x + 0.11, tall * 0.36, 0.108), CREAM, "toy", bevel=0)
            x += 0.23
    m.solid((1.45, 0.2, 0.24))


@piece("stops")
def shop_counter(m):
    """With a till on it. Customers stand at +z."""
    m.rounds = 2
    m.box((2.4, 0.92, 0.62), (0, 0, 0), YELLOW, "paint", bevel=0.04, wob=0)
    m.box((2.5, 0.09, 0.74), (0, 0.92, 0), WOOD, "wood", bevel=0.03)
    m.box((2.44, 0.14, 0.66), (0, 0, 0), CAGE, "paint", bevel=0.02, wob=0)
    with m.moved((-0.72, 1.01, -0.02)):
        m.box((0.44, 0.15, 0.42), (0, 0, 0), RED, "paint", bevel=0.04)
        m.box((0.40, 0.30, 0.22), (0, 0.12, 0.05), RED, "paint", bevel=0.06, taper=0.86)
        m.box((0.28, 0.12, 0.05), (0, 0.40, 0.05), WHITE, "toy", bevel=0.02)
        for i in range(4):
            for k in range(3):
                m.cyl(0.021, 0.03, (-0.10 + i * 0.066, 0.17 + k * 0.05, -0.08 - (2 - k) * 0.035), WHITE, "toy", sides=8, bevel=0.005)
    m.solid((2.45, 1.0, 0.72))
    m.solid((0.44, 0.45, 0.4), (-0.72, 1.0, 0))


@piece("stops", shadow=False)
def slush_machine(m):
    """Two tanks of something bright, for the counter. Front +z."""
    m.rounds = 2
    m.box((0.86, 0.34, 0.46), (0, 0, 0), WHITE, "paint", bevel=0.05, wob=0)
    m.box((0.80, 0.05, 0.20), (0, 0, 0.27), STEEL, "steel", bevel=0.015)
    for x, tone in ((-0.21, RED), (0.21, TEAL)):
        m.box((0.36, 0.46, 0.38), (x, 0.34, 0), tone, "toy", bevel=0.10, wob=0)
        m.box((0.38, 0.10, 0.40), (x, 0.78, 0), WHITE, "paint", bevel=0.04, wob=0)
        m.box((0.07, 0.13, 0.09), (x, 0.20, 0.25), tone, "toy", bevel=0.02)
    m.solid((0.86, 0.88, 0.5))


@piece("stops", shadow=False)
def big_fish(m):
    """On its board on the wall, longer than whoever caught it, in a desert. 0: the wall, the board's middle; front +z."""
    m.rounds = 2
    skin, belly = (0.34, 0.60, 0.58), (0.96, 0.84, 0.66)
    m.extrude([(math.cos(k * math.tau / 24) * 1.30, math.sin(k * math.tau / 24) * 0.50) for k in range(24)], 0.07, (0, 0, 0.035), WOOD, "wood", bevel=0.02)
    back = [(-1.02, -0.02), (-0.80, 0.20), (-0.30, 0.33), (0.25, 0.28), (0.75, 0.12), (0.98, 0.06), (0.98, -0.08), (0.75, -0.12), (0.25, -0.26), (-0.30, -0.32), (-0.80, -0.20)]
    m.extrude(back, 0.30, (0, 0, 0.21), skin, "toy", bevel=0.11)
    m.extrude([(-0.92, -0.09), (-0.30, -0.08), (0.45, -0.08), (0.70, -0.11), (0.25, -0.25), (-0.30, -0.31), (-0.78, -0.20)], 0.32, (0, 0, 0.21), belly, "toy", bevel=0.10)
    m.extrude([(0.90, 0.05), (1.38, 0.44), (1.24, 0.0), (1.38, -0.42), (0.90, -0.06)], 0.09, (0, 0, 0.21), ORANGE, "toy", bevel=0.03)
    m.extrude([(-0.35, 0.28), (-0.10, 0.56), (0.42, 0.46), (0.45, 0.20)], 0.07, (0, 0, 0.20), ORANGE, "toy", bevel=0.025)
    m.extrude([(-0.42, -0.06), (-0.02, -0.22), (0.02, -0.02)], 0.05, (0, 0, 0.40), ORANGE, "toy", (0, -14, 0), bevel=0.02)
    ball(m, 0.105, (-0.70, 0.07, 0.35), WHITE, "toy", 16, 8)
    ball(m, 0.052, (-0.715, 0.07, 0.435), PLUM, "eye", 12, 6)
    ring(m, 0.115, 0.045, (-1.02, -0.05, 0.21), (0.90, 0.52, 0.48), "toy", (0, 0, 68), 14, 6)
    m.solid((2.6, 0.9, 0.4), (0, -0.45, 0.2))


@piece("stops")
def cooler(m):
    """A chest of cold things with its lid slid open: meat lies in it. The bottom inside is 0.62 up."""
    m.rounds = 2
    wall(m, -0.75, 0.75, 0, 0.92, 0.08, WHITE, (), (0, 0, 0.36), mat="paint", bevel=0.03)
    wall(m, -0.75, 0.75, 0, 0.92, 0.08, WHITE, (), (0, 0, -0.36), mat="paint", bevel=0.03)
    for x in (-0.72, 0.72):
        m.box((0.08, 0.92, 0.72), (x, 0, 0), WHITE, "paint", bevel=0.03)
    m.box((1.4, 0.06, 0.68), (0, 0.56, 0), (0.78, 0.90, 0.95), "toy", bevel=0)
    for z in (-0.36, 0.36):
        m.box((1.56, 0.07, 0.11), (0, 0.90, z), RED, "paint", bevel=0.025)
    for x in (-0.73, 0.73):
        m.box((0.11, 0.07, 0.8), (x, 0.90, 0), RED, "paint", bevel=0.025)
    for k in range(16):
        m.box((0.10, 0.08, 0.10), (m.rnd.uniform(-0.6, 0.6), 0.59, m.rnd.uniform(-0.26, 0.26)), (0.86, 0.95, 0.98), "eye", (0, m.rnd.uniform(0, 90), m.rnd.uniform(-20, 20)), bevel=0.02)
    words(m, "MEAT", 0.34, (0, 0.46, 0.40), RED, thick=0.025, gap=1.08)
    m.solid((1.54, 0.62, 0.8))
    for z in (-0.36, 0.36):
        m.solid((1.54, 0.35, 0.09), (0, 0.6, z))
    for x in (-0.72, 0.72):
        m.solid((0.09, 0.35, 0.72), (x, 0.6, 0))


@piece("stops")
def ice_box(m):
    """Outside every gas station there is."""
    m.rounds = 3
    m.box((1.7, 1.55, 0.86), (0, 0.10, 0), WHITE, "paint", bevel=0.09, wob=0)
    m.rounds = 2
    m.box((1.6, 0.14, 0.78), (0, 0, 0), CAGE, "steel", bevel=0.02)
    for x in (-0.40, 0.40):
        m.box((0.70, 0.62, 0.06), (x, 0.24, 0.42), (0.88, 0.90, 0.88), "paint", bevel=0.03)
        m.box((0.05, 0.22, 0.06), (x - math.copysign(0.26, x), 0.44, 0.47), STEEL, "steel", bevel=0.02)
    m.box((1.52, 0.56, 0.05), (0, 0.98, 0.42), TEAL, "paint", bevel=0.02)
    words(m, "ICE", 0.42, (0, 1.26, 0.445), WHITE, thick=0.035, gap=1.25)
    m.solid((1.7, 1.65, 0.9))


@piece("stops")
def soda_machine(m):
    m.rounds = 3
    m.box((0.95, 1.85, 0.75), (0, 0.05, 0), RED, "paint", bevel=0.10, wob=0)
    m.rounds = 2
    m.box((0.85, 0.1, 0.65), (0, 0, 0), CAGE, "steel", bevel=0.02)
    m.box((0.78, 0.60, 0.05), (0, 1.16, 0.36), WHITE, "toy", bevel=0.03)
    words(m, "POP", 0.34, (0, 1.46, 0.385), RED, thick=0.025, wide=0.62)
    for k in range(4):
        m.box((0.13, 0.09, 0.04), (-0.27 + k * 0.18, 0.96, 0.37), (YELLOW, TEAL, WHITE, ORANGE)[k], "toy", bevel=0.015)
    m.box((0.58, 0.24, 0.04), (0, 0.42, 0.36), PLUM, "toy", bevel=0.02)
    m.box((0.62, 0.05, 0.10), (0, 0.38, 0.38), STEEL, "steel", bevel=0.015)
    m.solid((0.95, 1.9, 0.78))


@piece("stops")
def diner_counter(m):
    """Red, steel-topped. Guests sit at +z."""
    m.rounds = 2
    m.box((5.2, 0.94, 0.56), (0, 0, 0), RED, "paint", bevel=0.05, wob=0)
    m.box((5.24, 0.16, 0.60), (0, 0, 0), NAVY, "paint", bevel=0.02, wob=0)
    for y in (0.24, 0.32, 0.40):
        m.box((5.22, 0.035, 0.585), (0, y, 0), WHITE, "paint", bevel=0.008, wob=0)
    m.box((5.36, 0.09, 0.80), (0, 0.94, 0.03), WHITE, "eye", bevel=0.035, wob=0)
    m.box((5.39, 0.045, 0.83), (0, 0.962, 0.03), (0.78, 0.78, 0.80), "chrome", bevel=0.01, wob=0)
    m.solid((5.3, 1.03, 0.76), (0, 0, 0.03))


@piece("stops", shadow=False)
def stool(m):
    m.rounds = 2
    m.lathe([(0.21, 0), (0.20, 0.03), (0.07, 0.07), (0.045, 0.12), (0.045, 0.60)], (0, 0, 0), (0.74, 0.74, 0.78), "chrome", sides=18)
    m.cyl(0.20, 0.09, (0, 0.60, 0), (0.80, 0.80, 0.83), "chrome", sides=22, bevel=0.012)
    m.lathe([(0.195, 0.69), (0.215, 0.71), (0.21, 0.75), (0.16, 0.775), (0.02, 0.785)], (0, 0, 0), RED, "eye", sides=22)
    m.solid_round(0.2, 0.78)


@piece("stops")
@made_of(steel="chrome", toy="eye")
def booth(m):
    """Two benches and a table between them; the benches face each other along x, the window is at +z."""
    m.rounds = 3
    for s in (-1, 1):
        m.box((0.56, 0.16, 1.24), (s * 0.80, 0.34, 0), RED, "eye", bevel=0.06, wob=0)
        m.box((0.54, 0.34, 1.20), (s * 0.80, 0, 0), WHITE, "paint", bevel=0.02, wob=0)
        for k in range(4):
            m.box((0.16, 0.72, 0.31), (s * 1.03, 0.44, -0.465 + k * 0.31), RED, "eye", (0, 0, -s * 5), bevel=0.055, wob=0)
    m.rounds = 2
    m.box((0.84, 0.06, 1.16), (0, 0.72, 0), WHITE, "eye", bevel=0.025, wob=0)
    m.box((0.86, 0.035, 1.18), (0, 0.73, 0), (0.70, 0.70, 0.74), "steel", bevel=0.01, wob=0)
    m.cyl(0.05, 0.72, (0, 0, 0), (0.74, 0.74, 0.78), "chrome", sides=12)
    m.cyl(0.24, 0.04, (0, 0, 0), (0.74, 0.74, 0.78), "chrome", sides=16)
    with m.moved((0.12, 0.78, 0.40)):      # (ketchup, mustard)
        for x, tone in ((0, RED), (0.09, YELLOW)):
            m.lathe([(0.032, 0), (0.034, 0.10), (0.012, 0.135), (0.006, 0.17)], (x, 0, 0), tone, "toy", sides=10)
    for s in (-1, 1):
        m.solid((0.56, 0.5, 1.24), (s * 0.80, 0, 0))
        m.solid((0.16, 0.7, 1.24), (s * 1.02, 0.44, 0))
    m.solid((0.86, 0.08, 1.18), (0, 0.70, 0))
    m.solid_round(0.06, 0.72)


@piece("stops")
@made_of(toy="eye", paint="eye")
def jukebox(m):
    m.rounds = 3
    arch = [(-0.46, 0.0), (0.46, 0.0), (0.46, 1.05)] + [(math.cos(math.pi * k / 12) * 0.46, 1.05 + math.sin(math.pi * k / 12) * 0.46) for k in range(1, 12)] + [(-0.46, 1.05)]
    m.extrude(arch, 0.56, (0, 0, 0), WOOD_DARK, "wood", bevel=0.07)

    def hoop(r, thick, tone, mat, z):
        path = [(-r, 0.30, z), (-r, 1.05, z)] + [(-math.cos(math.pi * k / 10) * r, 1.05 + math.sin(math.pi * k / 10) * r, z) for k in range(1, 10)] + [(r, 1.05, z), (r, 0.30, z)]
        m.tube(path, thick, tone, mat, sides=8)
    hoop(0.40, 0.035, (1.0, 0.62, 0.25), "glow", 0.28)
    hoop(0.32, 0.030, (0.95, 0.35, 0.35), "glow", 0.28)
    m.extrude([(-0.27, 0.98), (0.27, 0.98), (0.27, 1.05)] + [(math.cos(math.pi * k / 10) * 0.27, 1.05 + math.sin(math.pi * k / 10) * 0.27) for k in range(1, 10)] + [(-0.27, 1.05)],
              0.05, (0, 0, 0.275), DARK_GLASS, "eye", bevel=0.01)
    m.cyl(0.17, 0.02, (0, 1.12, 0.31), PLUM, "eye", sides=20, lie="z", bevel=0)
    m.cyl(0.06, 0.03, (0, 1.12, 0.31), YELLOW, "toy", sides=14, lie="z", bevel=0)
    m.box((0.56, 0.13, 0.10), (0, 0.80, 0.29), CREAM, "toy", (-20, 0, 0), bevel=0.02)
    for k in range(6):
        m.box((0.05, 0.04, 0.03), (-0.20 + k * 0.08, 0.85, 0.345), RED if k % 2 else WHITE, "toy", bevel=0.01)
    for k in range(5):
        m.box((0.035, 0.44, 0.03), (-0.20 + k * 0.10, 0.28, 0.28), YELLOW, "paint", bevel=0.01)
    m.solid((0.92, 1.45, 0.6))


@piece("stops")
@made_of(steel="eye", chrome="eye", toy="paint")
def back_bar(m):
    """Behind the diner's counter: a low cupboard with the coffee machine, a rack of mugs, the pie. Front +z."""
    m.rounds = 2
    m.box((5.2, 0.88, 0.46), (0, 0, 0), CREAM, "paint", bevel=0.03)
    m.box((5.3, 0.07, 0.52), (0, 0.88, 0.02), WHITE, "eye", bevel=0.02)
    for k in range(6):
        m.box((0.74, 0.60, 0.03), (-2.15 + k * 0.86, 0.16, 0.235), RED, "paint", bevel=0.015)
        m.box((0.16, 0.03, 0.03), (-2.15 + k * 0.86, 0.66, 0.26), STEEL, "steel", bevel=0.008)
    for y in (1.55, 1.98):
        m.box((3.0, 0.05, 0.28), (1.0, y, -0.08), WOOD, "wood", bevel=0.012)
    for k in range(11):
        if k != 4:
            x = -0.36 + k * 0.265
            tone = (WHITE, WHITE, RED, WHITE, TEAL)[k % 5]
            m.cyl(0.07, 0.13, (x, 1.60, -0.05), tone, "eye", sides=12, bevel=0.01)
            m.tube([(x + 0.065, 1.70, -0.05), (x + 0.115, 1.69, -0.05), (x + 0.115, 1.63, -0.05), (x + 0.065, 1.62, -0.05)], 0.011, tone, "eye", sides=5)
    for k in range(7):
        m.cyl(0.12, 0.012 * 1.2 * (3 + k % 3), (-0.3 + k * 0.42, 2.03, -0.08), WHITE, "eye", sides=16, bevel=0.006)
    with m.moved((-1.55, 0.95, 0)):        # (the coffee machine)
        m.box((0.90, 0.16, 0.42), (0, 0, 0), CAGE, "steel", bevel=0.03)
        m.box((0.90, 0.60, 0.20), (0, 0.10, -0.10), (0.78, 0.78, 0.80), "chrome", bevel=0.04)
        m.box((0.92, 0.24, 0.42), (0, 0.58, 0), RED, "paint", bevel=0.06)
        words(m, "COFFEE", 0.12, (0, 0.71, 0.21), WHITE, thick=0.015, wide=0.72)
        for x in (-0.23, 0.23):
            m.lathe([(0.095, 0), (0.115, 0.05), (0.115, 0.14), (0.075, 0.22), (0.085, 0.25)], (x, 0.17, 0.06), BROWN, "eye", sides=16)
            m.box((0.03, 0.15, 0.06), (x + 0.12, 0.22, 0.10), PLUM, "toy", bevel=0.01)
    with m.moved((0.6, 0.95, 0.03)):       # (the pie, one slice gone)
        m.cyl(0.20, 0.03, (0, 0, 0), WHITE, "eye", sides=20, bevel=0.008)
        rim = [(0, 0)] + [(math.cos(math.radians(40 + 320 * k / 16)) * 0.16, math.sin(math.radians(40 + 320 * k / 16)) * 0.16) for k in range(17)]
        m.extrude(rim, 0.08, (0, 0.03, 0), BUN, "toy", bevel=0.015, along="y")
        m.lathe([(0.19, 0.03), (0.19, 0.12), (0.13, 0.19), (0.02, 0.215)], (0, 0, 0), (0.55, 0.78, 0.82), "glass", sides=18)
    m.solid((5.25, 0.95, 0.5))
    m.solid((3.0, 0.5, 0.28), (1.0, 1.55, -0.08))
    m.solid((0.92, 0.85, 0.42), (-1.55, 0.95, 0))


@piece("stops", shadow=False)
def mug(m):
    m.cyl(0.045, 0.09, (0, 0, 0), WHITE, "eye", sides=14, bevel=0.008)
    m.cyl(0.036, 0.004, (0, 0.089, 0), BROWN, "eye", sides=12, bevel=0)
    m.tube([(0.042, 0.072, 0), (0.078, 0.068, 0), (0.078, 0.028, 0), (0.042, 0.022, 0)], 0.008, WHITE, "eye", sides=5)
    m.solid_round(0.045, 0.09)


@piece("stops", shadow=False)
def pocket_radio(m):
    """A little transistor radio with its aerial out: it plays on the stall's table. Its face is +z."""
    m.rounds = 3
    m.box((0.24, 0.155, 0.075), (0, 0.006, 0), RED, "paint", bevel=0.022)
    m.box((0.218, 0.133, 0.012), (0, 0.017, 0.034), CREAM, "toy", bevel=0.012)
    m.rounds = 2
    m.cyl(0.050, 0.010, (-0.048, 0.082, 0.040), RED, "toy", sides=20, lie="z", bevel=0.004)
    m.cyl(0.042, 0.012, (-0.048, 0.082, 0.041), PLUM, "toy", sides=20, lie="z", bevel=0)
    for k in range(5):
        y = -0.028 + k * 0.014
        m.box((2 * math.sqrt(0.040 ** 2 - y ** 2), 0.006, 0.006), (-0.048, 0.079 + y, 0.046), CREAM, "toy", bevel=0.002)
    m.box((0.078, 0.036, 0.008), (0.056, 0.098, 0.040), PLUM, "eye", bevel=0.004)
    m.box((0.066, 0.008, 0.004), (0.056, 0.112, 0.043), CREAM, "toy", bevel=0)
    m.box((0.006, 0.026, 0.005), (0.068, 0.103, 0.043), ORANGE, "toy", bevel=0)
    for x in (0.034, 0.078):
        m.cyl(0.017, 0.020, (x, 0.056, 0.047), TEAL, "toy", sides=14, lie="z", bevel=0.005)
        m.box((0.004, 0.012, 0.004), (x, 0.058, 0.0575), CREAM, "toy", bevel=0)
    for x in (-0.085, 0.085):
        m.box((0.035, 0.012, 0.055), (x, 0, 0), PLUM, "toy", bevel=0.004)
    # a handle folded back, and the aerial, long and a bit bent
    m.tube([(-0.095, 0.15, -0.012), (-0.088, 0.186, -0.022), (-0.06, 0.196, -0.024), (0.03, 0.196, -0.024), (0.058, 0.186, -0.022), (0.065, 0.15, -0.012)], 0.008, STEEL, "steel", sides=8)
    m.cyl(0.013, 0.020, (0.100, 0.154, -0.010), STEEL, "steel", sides=12, bevel=0.004)
    m.tube([(0.100, 0.165, -0.010), (0.150, 0.300, -0.020), (0.188, 0.425, -0.024)], 0.006, STEEL, "steel", sides=8)
    ball(m, 0.012, (0.188, 0.428, -0.024), STEEL, "steel", 10, 6)
    m.solid((0.24, 0.16, 0.075))


# --- The yard ------------------------------------------------------------------------------------

@piece("stops")
def tyre_stack(m):
    y = 0.0
    for k in range(5):
        r = 0.42 * m.rnd.uniform(0.94, 1.05)
        tyre(m, (m.rnd.uniform(-0.06, 0.06), y, m.rnd.uniform(-0.06, 0.06)), r=r, wide=0.25)
        y += 0.245
    m.solid_round(0.42, y)


@piece("stops")
def tyre_heap(m):
    """Two stacked, one leaning on them, one lying about."""
    tyre(m, (0, 0, 0), wide=0.26, r=0.44)
    tyre(m, (0.03, 0.255, 0.02), wide=0.25, r=0.42)
    tyre(m, (0.62, 0.36, 0.12), (0, 10, 72), wide=0.24, r=0.41, hub=ORANGE)
    tyre(m, (-0.25, 0, 0.86), wide=0.24, r=0.40, hub=(0.60, 0.66, 0.62))
    m.solid_round(0.43, 0.5)
    m.solid((0.32, 0.7, 0.7), (0.58, 0, 0.1))
    m.solid_round(0.4, 0.24, (-0.25, 0, 0.86))


def _car(m, body, roof, bonnet=True, wheels=True):
    """A small round saloon that has seen things; nose to +x."""
    m.rounds = 3
    low = [(-2.05, 0.30), (-2.12, 0.62), (-2.00, 0.88), (-1.20, 0.96), (1.05, 0.96), (1.90, 0.84), (2.10, 0.62), (2.06, 0.30)]
    m.extrude(low, 1.62, (0, 0, 0), body, "paint", bevel=0.13)
    cab = [(-1.42, 0.90), (-1.06, 1.38), (-0.72, 1.52), (0.28, 1.52), (0.52, 1.42), (0.95, 0.90)]
    m.rounds = 2
    m.extrude([(x * 0.97, y - 0.015) for x, y in cab], 1.34, (0, 0, 0), PLUM, "toy", bevel=0.05)
    m.extrude([(-1.12, 1.36), (-0.72, 1.55), (0.28, 1.55), (0.58, 1.40), (0.28, 1.44), (-0.72, 1.44)], 1.40, (0, 0, 0), roof, "paint", bevel=0.03)
    for z in (-0.66, 0.66):
        for a, b in (((-1.40, 0.92), (-1.02, 1.42)), ((-0.26, 0.92), (-0.26, 1.46)), ((0.92, 0.92), (0.50, 1.43))):
            m.tube([(a[0], a[1], z * 1.04), (b[0], b[1], z)], 0.045, body, "paint", sides=6)
    if bonnet:
        m.box((0.98, 0.06, 1.20), (1.42, 0.90, 0), roof, "paint", (0, 0, -9), bevel=0.03)
    else:
        m.box((0.92, 0.05, 1.10), (1.42, 0.88, 0), PLUM, "toy", (0, 0, -9), bevel=0.02)
        m.box((0.5, 0.24, 0.42), (1.45, 0.78, 0), CAGE, "steel", bevel=0.05)
        m.box((0.06, 0.95, 1.2), (0.92, 0.95, 0), roof, "paint", (0, 0, 16), bevel=0.025)
    for z in (-1, 1):
        for x in (-1.28, 1.28):
            arch = [(x + math.cos(math.pi * k / 10) * 0.45, 0.32 + math.sin(math.pi * k / 10) * 0.45) for k in range(11)]
            m.extrude(arch, 0.05, (0, 0, z * 0.80), PLUM, "rubber")
            if wheels:
                with m.moved((x, 0.33, z * 0.74), (90 * z, 0, 0)):
                    tyre(m, (0, -0.09, 0), r=0.33, wide=0.2, hub=CREAM, sides=16)
        m.cyl(0.13, 0.08, (2.07, 0.64, z * 0.56), CREAM, "steel", sides=16, lie="x")
    m.cyl(0.10, 0.10, (2.08, 0.64, 0.56), (1.0, 0.95, 0.80), "eye", sides=14, lie="x")
    m.box((0.13, 0.13, 1.66), (2.10, 0.34, 0.02), CREAM, "steel", (4, 0, 0), bevel=0.04)
    m.box((0.13, 0.13, 1.66), (-2.10, 0.34, 0), CREAM, "steel", bevel=0.04)
    m.solid((4.2, 0.68, 1.62), (0, 0.28, 0))
    m.solid((2.0, 0.6, 1.36), (-0.25, 0.94, 0))


@piece("stops")
@made_of(toy="eye", steel="paint")
def wreck_car(m):
    _car(m, MINT, (0.80, 0.78, 0.68))


@piece("stops")
@made_of(toy="eye", steel="paint")
def wreck_car_open(m):
    """No wheels, its bonnet up."""
    _car(m, ORANGE, RUST, bonnet=False, wheels=False)


@piece("stops")
def workbench(m):
    m.rounds = 2
    m.box((2.2, 0.10, 0.72), (0, 0.84, 0), WOOD_PALE, "wood", bevel=0.025)
    for x in (-0.95, 0.95):
        for z in (-0.26, 0.26):
            m.box((0.13, 0.85, 0.13), (x, 0, z), WOOD, "wood", bevel=0.02)
    m.box((2.0, 0.06, 0.56), (0, 0.24, 0), WOOD, "wood", bevel=0.015)
    with m.moved((-0.80, 0.94, 0.16)):       # (a vice)
        m.box((0.18, 0.10, 0.22), (0, 0, 0), TEAL, "paint", bevel=0.03)
        m.box((0.16, 0.13, 0.07), (0, 0.09, 0.05), TEAL, "paint", bevel=0.02)
        m.box((0.16, 0.13, 0.07), (0, 0.09, 0.17), TEAL, "paint", bevel=0.02)
        m.cyl(0.018, 0.26, (0, 0.13, 0.26), STEEL, "steel", sides=8, lie="z")
        m.cyl(0.010, 0.2, (0, 0.13, 0.37), STEEL, "steel", sides=6, lie="x")
    m.box((0.46, 0.20, 0.22), (0.72, 0.94, -0.1), RED, "paint", bevel=0.03)      # (a tool box)
    m.tube([(0.56, 1.14, -0.1), (0.58, 1.21, -0.1), (0.86, 1.21, -0.1), (0.88, 1.14, -0.1)], 0.015, CAGE, "steel", sides=6)
    m.box((0.62, 0.30, 0.42), (0.4, 0.30, 0), CARD, "wood", bevel=0.02)
    m.cyl(0.13, 0.28, (-0.45, 0.30, 0), YELLOW, "paint", sides=14)
    m.solid((2.2, 0.94, 0.72))


@piece("stops", shadow=False)
def car_parts(m):
    """A row for a shelf board: what is left of other people's cars."""
    m.rounds = 1
    m.cyl(0.11, 0.09, (-0.62, 0.13, 0.02), CREAM, "steel", sides=16, lie="z", bevel=0.02)
    m.cyl(0.085, 0.12, (-0.62, 0.13, 0.02), (1.0, 0.95, 0.80), "eye", sides=16, lie="z", bevel=0.01)
    with m.moved((-0.28, 0.0, 0)):
        m.lathe([(0.11, 0), (0.11, 0.05), (0.05, 0.06), (0.05, 0.12), (0.09, 0.13), (0.09, 0.18), (0.03, 0.19), (0.03, 0.24)], (0, 0, 0), STEEL, "steel", sides=16)
    m.box((0.30, 0.18, 0.18), (0.10, 0, 0), PLUM, "toy", bevel=0.02)
    for x in (0.02, 0.18):
        m.cyl(0.022, 0.04, (x, 0.18, 0.03), RED if x < 0.1 else TEAL, "toy", sides=8, bevel=0.005)
    for k in range(3):
        ring(m, 0.05, 0.016, (0.45, 0.02 + k * 0.028, 0), STEEL, "steel", sides=12, around=6)
    m.lathe([(0.06, 0), (0.065, 0.02), (0.065, 0.16), (0.02, 0.21), (0.015, 0.24)], (0.66, 0, 0), YELLOW, "toy", sides=12)
    m.solid((1.45, 0.2, 0.2))


@piece("stops")
def drum(m):
    """An oil drum for rubbish."""
    m.rounds = 2
    m.lathe([(0.29, 0), (0.30, 0.02), (0.30, 0.27), (0.315, 0.29), (0.30, 0.31), (0.30, 0.57), (0.315, 0.59), (0.30, 0.61), (0.30, 0.85), (0.312, 0.88), (0.28, 0.88), (0.275, 0.72)],
            (0, 0, 0), ORANGE, "paint", sides=22)
    m.solid_round(0.3, 0.88)


# --- The stall -----------------------------------------------------------------------------------

@piece("stops")
def parasol(m):
    """Faded, eight panels, stuck in a tyre."""
    tyre(m, (0, 0, 0), r=0.36, wide=0.2, hub=CONCRETE)
    m.cyl(0.032, 2.75, (0, 0.05, 0), WHITE, "paint", sides=10)
    with m.moved((0, 2.70, 0), (6, 0, -5)):
        n, r = 8, 1.65
        for k in range(n):
            a, b = k * math.tau / n, (k + 1) * math.tau / n
            mid = (a + b) / 2
            tone = (0.90, 0.42, 0.36) if k % 2 else (0.96, 0.86, 0.72)
            top = (0, 0.12, 0)
            rows = [top]
            pts = []
            for share, y in ((0.55, -0.08), (1.0, -0.42)):
                for ang, tuck in ((a, 1.0), (mid, 0.955), (b, 1.0)):
                    pts.append((math.cos(ang) * r * share * tuck, y, math.sin(ang) * r * share * tuck))
            for ang, tuck in ((a, 1.0), (mid, 0.955), (b, 1.0)):
                pts.append((math.cos(ang) * r * tuck, -0.56, math.sin(ang) * r * tuck))
            over = [top] + pts
            under = [(x * 0.985, y - 0.02, z * 0.985) for x, y, z in over]
            faces = [(0, 2, 1), (0, 3, 2), (1, 2, 5, 4), (2, 3, 6, 5), (4, 5, 8, 7), (5, 6, 9, 8)]
            full = faces + [tuple(i + 10 for i in reversed(f)) for f in faces]
            m._part(over + under, full, (0, 0, 0), tone, "cloth", (0, 0, 0), 0.0, sharp=math.radians(50))
        ball(m, 0.05, (0, 0.15, 0), RED, "paint", 10, 6)
    m.solid_round(0.36, 0.2)
    m.solid_round(0.05, 2.7)


@piece("stops")
def folding_table(m):
    m.rounds = 2
    m.box((1.9, 0.05, 0.78), (0, 0.76, 0), WHITE, "toy", bevel=0.02)
    for x in (-0.72, 0.72):
        for s in (-1, 1):
            m.tube([(x, 0.02, s * 0.30), (x + math.copysign(0.0, x), 0.76, -s * 0.24)], 0.02, STEEL, "steel", sides=6)
    m.tube([(-0.72, 0.38, 0), (0.72, 0.38, 0)], 0.014, STEEL, "steel", sides=6)
    m.solid((1.9, 0.06, 0.78), (0, 0.75, 0))
    m.solid((1.5, 0.7, 0.4), (0, 0, 0))


@piece("stops")
def cool_box(m):
    """Open, full of ice: the beers stand in it, on 0.30."""
    m.rounds = 3
    body = TEAL
    wall(m, -0.40, 0.40, 0, 0.42, 0.06, body, (), (0, 0, 0.24), mat="toy", bevel=0.025)
    wall(m, -0.40, 0.40, 0, 0.42, 0.06, body, (), (0, 0, -0.24), mat="toy", bevel=0.025)
    for x in (-0.38, 0.38):
        m.box((0.06, 0.42, 0.48), (x, 0, 0), body, "toy", bevel=0.025)
    m.rounds = 2
    for z in (-0.24, 0.24):
        m.box((0.84, 0.05, 0.075), (0, 0.40, z), WHITE, "toy", bevel=0.02)
    for x in (-0.38, 0.38):
        m.box((0.075, 0.05, 0.53), (x, 0.40, 0), WHITE, "toy", bevel=0.02)
    m.box((0.74, 0.05, 0.46), (0, 0.25, 0), (0.80, 0.92, 0.97), "toy", bevel=0)
    for k in range(14):
        m.box((0.085, 0.07, 0.085), (m.rnd.uniform(-0.31, 0.31), 0.27, m.rnd.uniform(-0.17, 0.17)), (0.88, 0.96, 0.99), "eye", (0, m.rnd.uniform(0, 90), m.rnd.uniform(-20, 20)), bevel=0.015)
    m.box((0.86, 0.07, 0.56), (0, 0.42, -0.40), WHITE, "toy", (-78, 0, 0), bevel=0.03)
    m.solid((0.82, 0.3, 0.54))
    for z in (-0.24, 0.24):
        m.solid((0.82, 0.14, 0.07), (0, 0.29, z))


@piece("stops")
def fireworks(m):
    """A crate of rockets and a few that got out."""
    m.rounds = 1
    for x in (-0.36, 0.36):
        m.box((0.03, 0.40, 0.50), (x, 0, 0), WOOD, "wood", bevel=0.008)
    for z in (-0.25, 0.25):
        for k in range(3):
            m.box((0.76, 0.115, 0.025), (0, 0.01 + k * 0.13, z), WOOD_PALE, "wood", bevel=0.008)
    m.box((0.7, 0.03, 0.48), (0, 0.02, 0), WOOD, "wood", bevel=0)
    tones = ((RED, YELLOW), (TEAL, WHITE), (ORANGE, NAVY), (PINK, RED), (YELLOW, RED), (NAVY, YELLOW))
    for k in range(9):
        x, z = -0.24 + (k % 3) * 0.23 + m.rnd.uniform(-0.03, 0.03), -0.14 + (k // 3) * 0.14
        _rocket(m, (x, 0.18, z), tones[k % 6], (m.rnd.uniform(-9, 9), k * 40, m.rnd.uniform(-9, 9)), m.rnd.uniform(0.85, 1.1))
    m.solid((0.78, 0.42, 0.54))


def _rocket(m, at, tones, rot, size=1.0):
    with m.moved(at, rot):
        m.cyl(0.055 * size, 0.40 * size, (0, 0, 0), tones[0], "toy", sides=12, bevel=0.006)
        m.cyl(0.057 * size, 0.07 * size, (0, 0.14 * size, 0), tones[1], "toy", sides=12, bevel=0)
        m.lathe([(0.075 * size, 0.40 * size), (0.07 * size, 0.42 * size), (0.01, 0.58 * size)], (0, 0, 0), tones[1], "toy", sides=12)


@piece("stops")
def deckchair(m):
    """Low and striped; whoever sits in it looks to +z."""
    for x in (-0.33, 0.33):
        m.tube([(x, 0.03, 0.45), (x, 0.95, -0.42)], 0.024, WOOD, "wood", sides=8)
        m.tube([(x * 0.9, 0.03, -0.35), (x * 0.9, 0.46, 0.30)], 0.022, WOOD, "wood", sides=8)
    for y, z in ((0.93, -0.41), (0.44, 0.30), (0.05, -0.33), (0.06, 0.43)):
        m.tube([(-0.35, y, z), (0.35, y, z)], 0.02, WOOD, "wood", sides=8)
    line = [(0.93, -0.41), (0.62, -0.26), (0.36, -0.10), (0.28, 0.06), (0.33, 0.20), (0.44, 0.31)]
    for k in range(5):
        tone = (YELLOW, WHITE)[k % 2]
        x0, x1 = -0.29 + k * 0.116, -0.29 + (k + 1) * 0.116
        n = len(line)
        verts = [(x0, y, z) for y, z in line] + [(x1, y, z) for y, z in line]
        faces = [(i + 1, i, i + n, i + 1 + n) for i in range(n - 1)]
        low = [(x, y - 0.012, z - 0.004) for x, y, z in verts]
        m._part(verts + low, faces + [tuple(i + 2 * n for i in reversed(f)) for f in faces], (0, 0, 0), tone, "cloth", (0, 0, 0), 0.0, sharp=math.radians(70))
    m.solid((0.66, 0.4, 0.7), (0, 0, 0))
    m.solid((0.66, 0.5, 0.16), (0, 0.4, -0.32))


@piece("stops")
def bunting(m):
    """Eight metres of pennants from a pole at 0 (3.1 high) to a hook at 8, 2.35."""
    m.cyl(0.05, 3.15, (0, 0, 0), WOOD_DARK, "wood", sides=10, bevel=0.01)

    def at(x):
        return 3.1 - x * 0.094 - 0.62 * (1 - ((x - 4) / 4) ** 2)
    m.tube([(k * 0.5, at(k * 0.5), 0) for k in range(17)], 0.014, CREAM, "cloth", sides=5)
    tones = (RED, YELLOW, TEAL, WHITE, ORANGE)
    for k in range(16):
        x = 0.42 + k * 0.48
        m.extrude([(x - 0.17, at(x - 0.17)), (x + 0.17, at(x + 0.17)), (x, at(x) - 0.42)], 0.014, (0, 0, 0), tones[k % 5], "cloth")
    m.solid_round(0.05, 3.1)


@piece("stops")
def sandwich_board(m):
    """FINE FOR YOU, on a folding board."""
    for s in (0, 180):
        with m.moved((0, 0, 0), (0, s, 0)):
            with m.moved((0, 0, 0.24), (-14, 0, 0)):
                planks(m, 0.74, 1.0, (0, 0.06, 0), CREAM, 3, thick=0.04)
                words(m, "FINE", 0.24, (0, 0.80, 0.02), RED, thick=0.014, wide=0.6, crooked=5)
                words(m, "FOR", 0.17, (0, 0.55, 0.02), NAVY, thick=0.014, wide=0.6, crooked=5)
                words(m, "YOU", 0.24, (0, 0.29, 0.02), RED, thick=0.014, wide=0.6, crooked=5)
    m.solid((0.74, 1.0, 0.4))


# --- The buyer's ---------------------------------------------------------------------------------

@piece("stops", shadow=False)
def cash_case(m):
    """Open, full, and turned to whoever comes from +z."""
    m.rounds = 2
    m.box((0.66, 0.12, 0.46), (0, 0, 0), WOOD_DARK, "toy", bevel=0.03)
    m.box((0.60, 0.02, 0.40), (0, 0.105, 0), RED, "cloth", bevel=0)
    with m.moved((0, 0.11, -0.23), (-14, 0, 0)):
        m.box((0.66, 0.46, 0.09), (0, 0, -0.045), WOOD_DARK, "toy", bevel=0.03)
        m.box((0.58, 0.39, 0.01), (0, 0.035, 0.002), RED, "cloth", bevel=0)
    m.rounds = 1
    for i in range(4):
        for k in range(2):
            with m.moved((-0.21 + i * 0.14, 0.115, -0.09 + k * 0.19), (0, m.rnd.uniform(-5, 5), 0)):
                tall = 0.07 + 0.03 * ((i + k) % 2)
                m.box((0.115, tall, 0.17), (0, 0, 0), (0.55, 0.72, 0.50), "toy", bevel=0.008)
                m.box((0.12, tall + 0.004, 0.05), (0, 0, 0), CREAM, "toy", bevel=0)
    for x in (-0.2, 0.2):
        m.box((0.06, 0.05, 0.02), (x, 0.06, 0.235), YELLOW, "steel", bevel=0.006)
    m.solid((0.66, 0.2, 0.46))
    m.solid((0.66, 0.42, 0.1), (0, 0.11, -0.31))


@piece("stops")
def photo_camera(m):
    """An old box camera on three legs, looking to +z."""
    for a in (90, 210, 330):
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.tube([(x * 0.42, 0, z * 0.42), (x * 0.05, 1.22, z * 0.05)], 0.024, WOOD, "wood", sides=8)
    m.rounds = 2
    m.cyl(0.09, 0.06, (0, 1.20, 0), CAGE, "steel", sides=14)
    m.box((0.40, 0.36, 0.14), (0, 1.25, -0.12), WOOD_DARK, "wood", bevel=0.025)
    for k in range(4):
        s = 0.31 - k * 0.025
        m.box((s, s, 0.05), (0, 1.25 + (0.36 - s) / 2, -0.03 + k * 0.05), PLUM, "rubber", bevel=0.012)
    m.box((0.27, 0.27, 0.05), (0, 1.295, 0.17), WOOD_DARK, "wood", bevel=0.02)
    m.cyl(0.085, 0.10, (0, 1.43, 0.23), YELLOW, "steel", sides=18, lie="z", bevel=0.015)
    m.cyl(0.065, 0.11, (0, 1.43, 0.235), DARK_GLASS, "eye", sides=18, lie="z", bevel=0.01)
    m.solid((0.5, 1.6, 0.5))


@piece("stops")
def lone_chair(m):
    """A kitchen chair on a spread sheet of plastic. Nobody says why."""
    m.rounds = 2
    out = [(-1.2, -0.95), (-0.3, -1.05), (1.15, -0.9), (1.25, 0.1), (1.1, 1.0), (0.1, 0.92), (-1.15, 1.02), (-1.08, 0.1)]
    m.extrude(out, 0.012, (0, 0, 0), (0.46, 0.66, 0.82), "eye", along="y")
    for x in (-0.19, 0.19):
        m.box((0.05, 0.46, 0.05), (x, 0.01, 0.19), CREAM, "paint", bevel=0.012)
        m.box((0.05, 1.0, 0.05), (x, 0.01, -0.19), CREAM, "paint", bevel=0.012)
    m.box((0.46, 0.05, 0.46), (0, 0.45, 0), RED, "eye", bevel=0.02)
    for y in (0.66, 0.84):
        m.box((0.38, 0.11, 0.035), (0, y, -0.19), CREAM, "paint", bevel=0.012)
    m.solid((0.46, 0.5, 0.46))
    m.solid((0.44, 0.5, 0.07), (0, 0.5, -0.19))


@piece("stops", shadow=False)
def bulb(m):
    """A lamp under a tin shade; 0 is where its cord is fastened, it hangs 1.2 down."""
    m.tube([(0, 0, 0), (0, -1.0, 0)], 0.012, PLUM, "rubber", sides=5)
    m.lathe([(0.05, -0.92), (0.07, -1.0), (0.24, -1.13), (0.25, -1.15), (0.20, -1.13)], (0, 0, 0), GREEN, "paint", sides=18)
    ball(m, 0.075, (0, -1.15, 0), WARM, "glow", 12, 8)
    m.solid((0.4, 0.25, 0.4), (0, -1.2, 0))


# --- The rest area -------------------------------------------------------------------------------

@piece("stops")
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
def prickly_pear(m):
    """The flat kind, round pads on pads, a few fruits."""
    m.rounds = 2
    pads = [((0, 0.02, 0), 0.30, 0, 0), ((0.30, 0.0, 0.06), 0.26, 30, -24), ((-0.28, 0.0, 0.10), 0.26, -25, 22), ((0.04, 0.50, 0.02), 0.25, 50, 14),
            ((-0.16, 0.44, 0.02), 0.22, -10, 34), ((0.36, 0.40, 0.08), 0.22, 10, -20), ((-0.38, 0.42, 0.10), 0.20, 40, 12), ((0.0, 0.90, 0.02), 0.19, 20, 8)]
    for k, (at, r, turn, lean) in enumerate(pads):
        with m.moved(at, (0, turn, lean)):
            shape = [(math.cos(a) * r * (0.80 + 0.10 * math.sin(a)), r * 0.98 + math.sin(a) * r) for a in (j * math.tau / 14 for j in range(14))]
            m.extrude(shape, 0.13, (0, 0, 0), CACTUS if k % 2 else (0.38, 0.62, 0.40), "toy", bevel=0.05)
            if k in (3, 4, 5, 6, 7):
                for a in (60, 100, 130):
                    if m.rnd.random() < 0.7:
                        ball(m, 0.042, (math.cos(math.radians(a)) * r * 0.86, r * 0.98 + math.sin(math.radians(a)) * r, 0), (0.90, 0.30, 0.42), "toy", 8, 5, squash=1.3)
    m.solid((0.7, 0.9, 0.3))
