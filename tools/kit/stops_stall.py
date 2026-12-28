"""The stall, Totally Legal (group "stops"): a van that is NOT ICE CREAM, a rocket as tall as a house for a sign, and
whatever fell off a lorry on a table that bows under it. Hand-painted, tied on, propped up."""
import math

from look import piece
from palette import *  # noqa: F403
from stops_parts import DARK_GLASS, WHITE, ball, board, crooked, grown, made_of, planks, tall_sign, tyre, wall, words

PINK = (0.93, 0.55, 0.55)
RUST_PIPE = (0.68, 0.36, 0.24)
FADED = ((0.90, 0.42, 0.36), (0.96, 0.86, 0.72), (0.50, 0.68, 0.62), (0.92, 0.76, 0.40))     # what the sun left of four parasols


# --- The sign ------------------------------------------------------------------------------------

@piece("stops")
@tall_sign
def sign_stall(m):
    """A firework as tall as a house, tied to its stick, and the stick is the sign's post: boards painted by hand on it and
    on a second pole, the last one hanging by a nail. Its fuse glows. Faces +z and -z: up and down the road."""
    boards = [("TOTALLY", 4.4, 1.15, 4.75, -3, RED), ("LEGAL", 3.9, 1.25, 3.42, 2.5, NAVY), ("COLD BEER", 3.3, 0.66, 2.62, -13, TEAL)]
    with m.crooked((5.0, 12.0, 0.8), lean=(4.0, 0), twist=3):
        m.box((0.34, 7.9, 0.34), (1.15, 0, 0), m.tone(WOOD_DARK), "wood", bevel=0.05, taper=0.8)
        m.box((0.26, 6.0, 0.26), (-1.75, 0, 0), m.tone(WOOD_DARK), "wood", (0, 0, -2.5), bevel=0.04, taper=0.8)
        for text, w, h, y, turn, ink in boards:
            for side in (0, 180):
                with m.moved((-0.3, y, 0), (0, side, -turn if side else turn)):
                    m.planks((w, h, 0.07), (0, 0, 0.2), CREAM, run="x", count=3 if h > 0.8 else 2, uneven=0.035)
                    words(m, text, h * 0.74, (0, h * 0.5, 0.24), ink, thick=0.03, wide=w * 0.84, crooked=5, mat="glow" if text == "TOTALLY" else "paint")
                    if text != "COLD BEER":
                        for k in range(7):
                            ball(m, 0.2, (-1.9 + k * 0.63, h + 0.13 if text == "TOTALLY" else -0.1, 0.22), WARM, "glow", 8, 5)
        m.rounds = 2
        with m.moved((0.2, 6.5, 0), (0, 0, -5)):      # (the rocket)
            m.cyl(0.8, 3.4, (0, 0, 0), RED, sides=18, bevel=0.05)
            for y, tone in ((0.45, YELLOW), (1.45, CREAM), (2.45, YELLOW)):
                m.cyl(0.815, 0.45, (0, y, 0), tone, sides=18, bevel=0.01)
            m.lathe([(1.02, 3.4), (0.95, 3.62), (0.1, 5.2), (0.01, 5.25)], (0, 0, 0), YELLOW, sides=18)
            for k in range(3):
                a = k * math.tau / 3 + 0.5
                m.box((0.08, 1.3, 0.8), (math.sin(a) * 1.08, -0.3, math.cos(a) * 1.08), TEAL, "paint", (0, math.degrees(a), 0), bevel=0.02, taper=0.5)
            for y in (0.9, 2.9):       # (what holds it to its stick)
                m.cyl(0.84, 0.1, (0, y, 0), WOOD_PALE, "wood", sides=18, bevel=0.01)
                for k in range(8):       # (and a ring of lamps on each band, so it is found at night)
                    a = k * math.tau / 8 + y
                    ball(m, 0.2, (math.sin(a) * 0.9, y + 0.05, math.cos(a) * 0.9), WARM, "glow", 8, 5)
            m.tube([(-0.3, 0.0, 0), (-1.1, -0.15, 0), (-2.0, -0.1, 0.05), (-2.7, -0.5, 0.05), (-2.95, -1.0, 0.0)], 0.05, CREAM, "wood", sides=6)
            ball(m, 0.3, (-2.97, -1.16, 0.0), ORANGE, "glow", 10, 6)
    m.solid_round(0.2, 7.4, (1.15, 0, 0))
    m.solid_round(0.15, 5.7, (-1.75, 0, 0))
    m.solid((4.4, 3.4, 0.5), (-0.3, 2.6, 0))


# --- The van -------------------------------------------------------------------------------------

@piece("stops")
@crooked(sag=0.13, drop=0.08, lean=(0, 2.5))
@made_of(steel="paint", toy="eye", wood="paint")
def van(m):
    """An old round delivery van, nose to -x, its near side (+z) open: that is where the goods come out. Its back is
    broken: it hangs in the middle and at the tail."""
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
    m.sheet(2.9, 1.5, (0.85, 0.7, -0.79), (0.74, 0.54, 0.32), "glow")                 # (a lamp is on in there)
    m.sheet(2.9, 1.5, (0.85, 2.25, -0.75), (0.74, 0.54, 0.32), "glow", (90, 0, 0))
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
    m.solid((2.8, 0.1, 1.7), (0.7, 2.0, 0))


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


@piece("stops")
def van_cone(m):
    """What the van used to sell, on its roof: a cone taller than the van, tipping over its nose, and the old sign with one
    more word. 0: the roof."""
    m.rounds = 2
    with m.moved((-0.7, -0.05, 0), (5, 0, 15)):
        with grown(m, 1.5):
            m.lathe([(0.10, 0.0), (0.16, 0.02), (0.47, 1.02), (0.50, 1.10), (0.44, 1.12)], (0, 0, 0), ORANGE, "toy", sides=20)
            for k in range(4):
                r = 0.21 + k * 0.083
                m.lathe([(r + 0.020, 0.14 + k * 0.26), (r + 0.040, 0.17 + k * 0.26), (r + 0.030, 0.20 + k * 0.26)], (0, 0, 0), WOOD, "toy", sides=20)
            for k, (r, y, tone) in enumerate(((0.62, 1.32, WHITE), (0.50, 1.72, (0.96, 0.62, 0.66)), (0.34, 2.06, WHITE))):
                ball(m, r, (0.05 * (k % 2) - 0.04 * k, y, 0.03 * k), tone, "toy", 20, 10, squash=0.66)
            ball(m, 0.15, (-0.12, 2.36, 0.06), RED, "toy", 14, 8)
    with m.moved((1.25, 0.12, 0.62), (0, 0, -3)):
        board(m, 2.5, 0.80, 0.12, (0, 0.44, 0), CREAM, TEAL, rim=0.07, r=0.16)
        words(m, "ICE CREAM", 0.42, (0.0, 0.42, 0.085), TEAL, thick=0.03, wide=2.1)
        with m.moved((-0.95, 0.70, 0.11), (0, 0, 13)):
            planks(m, 1.05, 0.44, (0, 0, 0), WOOD_PALE, 1, thick=0.05)
            words(m, "NOT", 0.34, (0, 0.21, 0.025), RED, thick=0.025, crooked=5)
        for x in (-0.9, 0.9):
            m.box((0.07, 0.5, 0.07), (x, -0.14, -0.10), WOOD_DARK, "wood", bevel=0.01)
    m.solid_round(0.6, 3.3, (-0.9, 0, 0))
    m.solid((2.5, 0.85, 0.15), (1.25, 0.14, 0.62))


@piece("stops")
def parasol(m):
    """Eight panels from four parasols, stuck in a tyre on a pole that gave up standing straight; one panel hangs."""
    tyre(m, (0, 0, 0), r=0.36, wide=0.2, hub=CONCRETE)
    m.tube([(0, 0.05, 0), (0.03, 1.2, 0.02), (0.13, 2.2, 0.07), (0.2, 2.8, 0.11)], 0.038, WHITE, "paint", sides=8)
    with m.moved((0.2, 2.74, 0.11), (9, 0, -9)):
        n, r = 8, 1.9
        for k in range(n):
            a, b = k * math.tau / n, (k + 1) * math.tau / n
            mid = (a + b) / 2
            tone = m.tone(FADED[(0, 1, 0, 2, 0, 1, 3, 1)[k]], 0.05)
            hang = 0.3 if k == 5 else 0.0
            top = (0, 0.12, 0)
            rows = [top]
            pts = []
            for share, y in ((0.55, -0.08 - hang * 0.3), (1.0, -0.42 - hang)):
                for ang, tuck in ((a, 1.0), (mid, 0.955), (b, 1.0)):
                    pts.append((math.cos(ang) * r * share * tuck, y, math.sin(ang) * r * share * tuck))
            for ang, tuck in ((a, 1.0), (mid, 0.955), (b, 1.0)):
                pts.append((math.cos(ang) * r * tuck, -0.56 - hang, math.sin(ang) * r * tuck))
            over = [top] + pts
            under = [(x * 0.985, y - 0.02, z * 0.985) for x, y, z in over]
            faces = [(0, 2, 1), (0, 3, 2), (1, 2, 5, 4), (2, 3, 6, 5), (4, 5, 8, 7), (5, 6, 9, 8)]
            full = faces + [tuple(i + 10 for i in reversed(f)) for f in faces]
            m._part(over + under, full, (0, 0, 0), tone, "cloth", (0, 0, 0), 0.0, sharp=math.radians(50))
        ball(m, 0.05, (0, 0.15, 0), RED, "paint", 10, 6)
    m.solid_round(0.36, 0.2)
    m.solid_round(0.05, 2.7)

# --- What stands about ---------------------------------------------------------------------------

@piece("stops")
def stall_awning(m):
    """Four poles nobody cut to length and a roof sewn from other people's tarpaulins, hanging full of last year's rain.
    A board hangs from its front (+z): NO QUESTIONS."""
    w, d = 6.4, 4.2
    tall = {(-1, 1): 3.35, (1, 1): 3.55, (-1, -1): 2.75, (1, -1): 2.95}
    for (x, z), h in tall.items():
        m.box((0.24, h + 0.25, 0.24), (x * (w / 2 - 0.1), 0, z * (d / 2 - 0.1)), m.tone(WOOD_DARK), "wood", bevel=0.035, taper=0.75, lean=(m.stray(2) + x * 4.5, m.stray(2) + z * 2.5))
        m.solid_round(0.12, h, (x * (w / 2 - 0.1), 0, z * (d / 2 - 0.1)))
    slope = math.degrees(math.atan2(0.6, d))
    with m.crooked((w, 0.6, d), (0, 2.9, 0), sag=0.6):
        with m.moved((0, 3.12, 0), (slope, 0, 1.6)):
            x = -w / 2 - 0.2
            for k, share in enumerate((0.3, 0.18, 0.27, 0.25)):
                wide = (w + 0.4) * share
                tone = m.tone(FADED[k], 0.05)
                m.box((wide + 0.06, 0.06, d + 0.5 + m.stray(0.25)), (x + wide / 2, 0.012 * (k % 2), m.stray(0.1)), tone, "cloth", (0, m.stray(2), 0), bevel=0.02)
                m.box((wide + 0.02, 0.34 + m.stray(0.06), 0.035), (x + wide / 2, -0.34, d / 2 + 0.24), tone, "cloth", (m.stray(5), 0, 0), bevel=0.01)
                x += wide
            with m.moved((0.9, 0.04, 0.5), (-90, 0, 0)):
                m.patch(0.9, 0.7, (0, 0, 0), m.tone(FADED[1]), "cloth")
            with m.moved((-1.9, 0.04, -0.9), (-90, 20, 0)):
                m.patch(0.6, 0.6, (0, 0, 0), m.tone(FADED[3]), "cloth")
            for k in range(13):      # (what is left of its fringe)
                if k not in (4, 9):
                    px = -w / 2 + 0.1 + k * 0.52
                    m.extrude([(px - 0.24, -0.3), (px + 0.24, -0.3), (px + m.stray(0.05), -0.66)], 0.02, (0, 0, d / 2 + 0.25), m.tone(FADED[(k + 1) % 4], 0.05), "cloth")
        for z in (-1, 1):
            m.box((w, 0.1, 0.1), (0, 3.08 + z * 0.3, z * (d / 2 - 0.1)), m.tone(WOOD), "wood", (0, 0, 1.6), bevel=0.02)
    with m.moved((0.1, 3.62, d / 2 - 0.02), (-4, 0, 3.5)):      # (the name, stood on the front beam and propped from behind)
        m.planks((4.6, 1.0, 0.06), (0, 0, 0), CREAM, run="x", count=3, uneven=0.035)
        words(m, "NO QUESTIONS", 0.6, (0, 0.5, 0.035), RED, thick=0.025, wide=4.1, crooked=5, mat="glow")
        for x in (-1.7, 1.6):
            m.box((0.08, 1.5, 0.08), (x, -0.4, -0.3), m.tone(WOOD_DARK), "wood", (-24, 0, 0), bevel=0.015)
    m.solid((4.6, 1.0, 0.1), (0.1, 3.62, d / 2 - 0.02))


def _hoarding(m, lines, w, h, lean, inks):
    """Boards on two posts that lean, painted by hand in a hurry: what is for sale, more or less. Its face is +z."""
    with m.crooked((w, h + 2.3, 0.5), lean=lean, twist=4):
        for x in (-w / 2 + 0.3, w / 2 - 0.35):
            m.box((0.18, h + 1.95 + m.stray(0.3), 0.18), (x, 0, -0.1), m.tone(WOOD_DARK), "wood", bevel=0.03, taper=0.78, lean=(m.stray(3), 0))
            m.solid_round(0.11, h + 1.7, (x, 0, -0.1))
        m.planks((w, h, 0.06), (0, 1.8, 0), CREAM, run="x", uneven=0.045)
        each = h / len(lines)
        for k, text in enumerate(lines):
            words(m, text, each * 0.66, (m.stray(0.1), 1.8 + h - each * (k + 0.5), 0.035), inks[k % len(inks)], (0, 0, m.stray(3)), thick=0.025, wide=w * 0.84, crooked=6)
        m.box((0.1, h + 1.2, 0.1), (0.2, 0, -1.0), m.tone(WOOD), "wood", (19, 0, 0), bevel=0.02)     # (propped from behind)
    m.solid((w - 0.7, h - 0.2, 0.1), (0, 1.8, 0))


@piece("stops")
def hoarding_fireworks(m):
    _hoarding(m, ["FIREWORKS"], 4.4, 1.2, (3.5, -4), [RED])
    for k in range(6):
        ball(m, 0.11, (-1.9 + k * 0.76, 3.14, 0.03), WARM, "glow", 8, 5)


@piece("stops")
def hoarding_pills(m):
    _hoarding(m, ["FUN", "PILLS"], 2.6, 2.0, (-4.5, -3), [NAVY, RED])


@piece("stops")
def hoarding_meat(m):
    _hoarding(m, ["MEAT", "PROBABLY"], 3.3, 1.9, (4, 3), [RED, TEAL])


@piece("stops")
def stall_table(m):
    """Planks on two legs and a pile of crates, bowed under what is on it: its top is 0.81 high at the ends and 0.75 in
    the middle."""
    with m.crooked((2.5, 0.1, 0.95), (0, 0.75, 0), sag=0.06):
        m.planks((2.5, 0.95, 0.05), (0, 0.785, 0.475), WOOD_PALE, rot=(-90, 0, 0), run="x", count=4, uneven=0.04)
        for z in (-0.3, 0.3):
            m.box((2.3, 0.09, 0.07), (0, 0.67, z), m.tone(WOOD), "wood", bevel=0.015)
    for z in (-0.33, 0.33):
        m.box((0.1, 0.7, 0.1), (-1.0, 0, z), m.tone(WOOD_DARK), "wood", bevel=0.02, taper=0.8, lean=(m.stray(4), m.stray(4) + z * 12))
    m.box((0.56, 0.36, 0.5), (0.92, 0, 0.02), m.tone(WOOD), "wood", (0, 8, 0), bevel=0.02)
    m.box((0.5, 0.33, 0.46), (0.95, 0.36, 0.0), m.tone(WOOD_PALE), "wood", (0, -14, 0), bevel=0.02)
    for y in (0.08, 0.25, 0.42, 0.6):
        m.box((0.58 if y < 0.3 else 0.52, 0.04, 0.03), (0.93, y, 0.26 if y < 0.3 else 0.23), m.tone(WOOD_DARK), "wood", (0, 8 if y < 0.3 else -14, 0), bevel=0.008)
    m.solid((2.5, 0.07, 0.95), (0, 0.72, 0))
    m.solid((2.0, 0.7, 0.5))


@piece("stops")
def crate_stack(m):
    """Six crates one on the other, by somebody in a hurry."""
    y = 0.0
    with m.crooked((0.9, 3.3, 0.9), lean=(5, -3), bend=(0.14, 0.0)):
        for k in range(6):
            w, h = m.uneven(0.74, 0.1), m.uneven(0.52, 0.12)
            with m.moved((m.stray(0.07), y, m.stray(0.07)), (0, m.stray(24), 0)):
                m.box((w, h, w), (0, 0, 0), m.tone((WOOD, WOOD_PALE, WOOD)[k % 3], 0.08), "wood", bevel=0.02)
                for s in (-1, 1):
                    m.box((w + 0.035, 0.09, w + 0.035), (0, h * (0.5 + s * 0.33) - 0.045, 0), m.tone(WOOD_DARK), "wood", bevel=0.01)
                if k % 2 == 0:
                    m.label(0.32, 0.2, (0, h * 0.3, w / 2 + 0.004), (RED, TEAL, NAVY)[k // 2 % 3])
            y += h
    m.solid((0.8, y, 0.8))


@piece("stops")
@crooked(lean=(-4, 2.5))
def bunting(m):
    """Eight metres of pennants from a pole at 0 (3.1 high) to a hook at 8, 2.35."""
    m.cyl(0.09, 3.15, (0, 0, 0), WOOD_DARK, "wood", sides=10, top=0.05, bevel=0.01)

    def at(x):
        return 3.1 - x * 0.094 - 0.62 * (1 - ((x - 4) / 4) ** 2)
    m.tube([(k * 0.5, at(k * 0.5), 0) for k in range(17)], 0.014, CREAM, "cloth", sides=5)
    tones = (RED, YELLOW, TEAL, WHITE, ORANGE)
    for k in range(16):
        x = 0.42 + k * 0.48
        m.extrude([(x - 0.17, at(x - 0.17)), (x + 0.17, at(x + 0.17)), (x, at(x) - 0.42)], 0.014, (0, 0, 0), tones[k % 5], "cloth")
    m.solid_round(0.05, 3.1)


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
@crooked(lean=(4, 0), twist=5)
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
@crooked(lean=(5, 0), twist=4)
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


# --- Round the back ------------------------------------------------------------------------------

@piece("stops")
@made_of(steel="wood")
def fireworks_hut(m):
    """Where the big ones are kept: a plank hut open at its front (+z) with a way out at the back, and through its roof the
    rockets that were too long to go in. BANG is lit."""
    w, d, h = 3.4, 2.8, 2.5
    tones = ((RED, YELLOW), (TEAL, WHITE), (ORANGE, NAVY), (PINK, RED), (YELLOW, RED), (NAVY, YELLOW))
    with m.crooked((w, h + 0.8, d), lean=(4.5, -3.0), twist=4):
        for x in (-1, 1):
            m.planks((d, h + (0.3 if x > 0 else 0), 0.06), (x * w / 2, 0, 0), PINK if x < 0 else FADED[1], rot=(0, 90 * x, 0), uneven=0.1)
        m.planks((1.5, h + 0.2, 0.06), (-w / 2 + 0.75, 0, -d / 2), FADED[2], rot=(0, 180, 0), uneven=0.1)
        m.planks((0.7, h + 0.2, 0.06), (w / 2 - 0.35, 0, -d / 2), FADED[3], rot=(0, 180, 0), uneven=0.1)
        m.planks((1.5, 0.95, 0.06), (-w / 2 + 0.8, 0, d / 2 - 0.1), FADED[0], run="x", count=3, uneven=0.05)       # (the counter)
        m.box((1.7, 0.07, 0.5), (-w / 2 + 0.85, 0.95, d / 2 - 0.15), m.tone(WOOD_PALE), "wood", bevel=0.02, sag=0.04)
        for x, z in ((-1, 1), (1, 1), (-1, -1), (1, -1)):
            m.box((0.2, h + 0.5 + m.stray(0.2), 0.2), (x * w / 2, 0, z * d / 2), m.tone(WOOD_DARK), "wood", bevel=0.03, taper=0.75, lean=(m.stray(3), m.stray(3)))
        with m.crooked((w + 0.6, 0.6, d + 0.6), (0, h, 0), sag=0.3):
            with m.moved((0, h + 0.62, d / 2 + 0.3), (-90 + 10, 0, 0)):
                x = -w / 2 - 0.3
                for k, share in enumerate((0.28, 0.2, 0.3, 0.22)):
                    wide = (w + 0.6) * share
                    m.box((wide + 0.05, d + 0.6 + m.stray(0.25), 0.05), (x + wide / 2, 0, 0.012 * (k % 2)), m.tone(FADED[(k + 1) % 4], 0.06), "cloth", (0, 0, m.stray(2)), bevel=0.015)
                    x += wide
        for k, (x, z, tilt, size) in enumerate(((0.5, -0.3, (-6, 0, -9), 10.5), (-0.4, 0.2, (5, 40, 7), 8.0), (1.1, 0.4, (9, 80, -16), 6.5), (-1.0, -0.6, (-11, 10, 12), 5.5))):
            _rocket(m, (x, 1.0, z), tones[k], tilt, size)
        with m.moved((0.1, h + 0.75, d / 2 + 0.34), (-6, 0, 4)):
            m.planks((2.6, 0.9, 0.06), (0, 0, 0), CREAM, run="x", count=3, uneven=0.05)
            words(m, "BANG", 0.62, (0, 0.46, 0.035), WARM, thick=0.03, wide=2.2, crooked=7, mat="glow")
            for k in range(6):
                ball(m, 0.14, (-1.15 + k * 0.46, 1.0, 0.03), WARM, "glow", 8, 5)
    for x in (-1, 1):
        m.solid((0.1, h, d), (x * w / 2, 0, 0))
    m.solid((1.5, h, 0.1), (-w / 2 + 0.75, 0, -d / 2))
    m.solid((0.7, h, 0.1), (w / 2 - 0.35, 0, -d / 2))
    m.solid((1.7, 1.0, 0.5), (-w / 2 + 0.85, 0, d / 2 - 0.15))
    m.solid((w + 0.4, 0.1, d + 0.4), (0, h + 0.3, 0))


@piece("stops")
@crooked(lean=(0, -3), drop=0.14, sag=0.05)
@made_of(steel="paint", toy="eye", wood="paint")
def stall_caravan(m):
    """Where he sleeps: an egg of a caravan on blocks, its door (+z) open and a light on. Its drawbar is to -x."""
    m.rounds = 3
    side = [(-2.0, 0.62), (-2.12, 1.3), (-1.85, 2.1), (-1.1, 2.5), (1.0, 2.52), (1.8, 2.14), (2.1, 1.3), (2.0, 0.62)]
    m.extrude(side, 2.0, (0, 0, 0), CREAM, "paint", bevel=0.14)
    m.extrude([(-2.03, 0.6), (-2.14, 1.22), (2.12, 1.22), (2.03, 0.6)], 2.05, (0, 0, 0), PINK, "paint", bevel=0.06)
    m.rounds = 2
    m.box((0.78, 1.7, 0.05), (0.7, 0.66, 1.02), PLUM, "eye", bevel=0)                                   # (the doorway)
    m.box((0.78, 1.7, 0.05), (1.15, 0.66, 1.4), m.tone(PINK), "paint", (0, 70, 0), bevel=0.02)             # (and its door)
    m.box((1.0, 0.7, 0.06), (-0.8, 1.42, 1.0), m.tone(TEAL), "paint", bevel=0.02)
    m.box((0.84, 0.54, 0.07), (-0.8, 1.5, 1.01), WARM, "glow", bevel=0)
    m.box((0.06, 0.6, 0.9), (-2.1, 1.45, 0), WARM, "glow", bevel=0)
    m.patch(0.8, 0.8, (1.5, 2.05, -1.03), YELLOW, "paint", (0, 180, 0))
    m.patch(0.7, 0.5, (-1.3, 2.2, 1.03), FADED[2], "paint")
    m.cyl(0.07, 0.7, (0.2, 2.45, -0.4), RUST_PIPE, "paint", sides=8, lean=(4, 5))
    for z in (-1, 1):
        with m.moved((0.1, 0.42, z * 0.95), (90 * z, 0, 0)):
            tyre(m, (0, -0.1, 0), r=0.4, wide=0.22, hub=CREAM, sides=12)
    m.tube([(-2.0, 0.7, 0.4), (-3.0, 0.55, 0), (-2.0, 0.7, -0.4)], 0.05, CAGE, "paint", sides=6)
    m.box((0.4, 0.5, 0.4), (-2.9, 0, 0), CONCRETE, "paint", bevel=0.04)
    m.box((0.6, 0.22, 0.7), (0.7, 0, 1.45), m.tone(WOOD_PALE), "wood", bevel=0.02)                          # (a step)
    m.solid((4.2, 2.0, 2.0), (0, 0.5, 0))
    m.solid((0.6, 0.22, 0.7), (0.7, 0, 1.45))


@piece("stops")
@crooked(lean=(-3, -4), twist=3)
def can_gallery(m):
    """3 THROWS: a plank on two drums and a board painted with rings behind it. What stands on the plank (1.07 high) is real."""
    for x in (-1.2, 1.2):
        m.lathe([(0.29, 0), (0.30, 0.02), (0.30, 0.3), (0.315, 0.32), (0.30, 0.34), (0.30, 0.62), (0.315, 0.64), (0.30, 0.66), (0.30, 0.98), (0.28, 1.0)],
                (x, 0, 0), m.tone(FADED[0 if x < 0 else 2]), "paint", sides=14, lean=(m.stray(3), m.stray(3)))
    m.box((3.3, 0.07, 0.36), (0, 1.0, 0), m.tone(WOOD_PALE), "wood", bevel=0.02, sag=0.05)
    for x in (-1.5, 1.45):
        m.box((0.16, 2.9 + m.stray(0.2), 0.16), (x, 0, -0.7), m.tone(WOOD_DARK), "wood", bevel=0.03, taper=0.78, lean=(m.stray(3), m.stray(2)))
    m.planks((3.5, 1.7, 0.06), (0, 1.0, -0.6), CREAM, run="x", count=5, uneven=0.05)
    for k, (r, tone) in enumerate(((0.62, RED), (0.42, CREAM), (0.22, RED))):
        m.cyl(r, 0.012, (-0.7, 1.85, -0.56 + k * 0.012), tone, "paint", sides=20, lie="z", bevel=0)
    words(m, "3", 0.7, (0.55, 2.2, -0.56), NAVY, thick=0.02, crooked=5)
    words(m, "THROWS", 0.36, (1.0, 1.72, -0.56), NAVY, thick=0.02, wide=1.3, crooked=6)
    words(m, "NO PRIZES", 0.2, (0.95, 1.3, -0.56), RED, thick=0.015, wide=1.4, crooked=6)
    m.solid((3.3, 1.07, 0.5))
    m.solid((3.5, 1.9, 0.1), (0, 0.95, -0.6))
