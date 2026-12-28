"""The hanging bridge over the ravine, as loose parts, and how they go together over any span (30 to 60 m).
Perfectly imperfect: nothing in it is straight, level or of one length, and it looks as if it should not hold."""
from parts import *
import random
W, PITCH, BAY = 3.46, .34, 4            # a plank's length, planks from middle to middle, planks in a bay
POST, TOP, LOW = 2.02, 4.05, .95        # the gate's posts from the middle, where the cables lie on it, how near the cable comes to the deck
# (darker and warmer than the palette's: the game's shader pales what is round and thin, and what faces the sun)
ROPE, ROPE_OLD, IRON = (.78, .57, .27), (.58, .40, .23), (.36, .30, .36)
WOOD, WOOD_DARK, WOOD_PALE = (.61, .38, .23), (.41, .24, .16), (.78, .58, .38)
GREYED, BLEACHED, UMBER = (.48, .33, .26), (.78, .58, .36), (.34, .20, .15)
BARN, TIN = (.72, .25, .19), (.20, .54, .54)
ROUGH = (-.02, .05, .024)               # how far a plank lies under or over the curve, and how much its neighbour may differ, under a wheel
WHEEL = 1.2                             # metres from the middle that a wheel runs

def board(m, L, w, t, color, mat='wood', bow=0., curve=0., taper=1., skew=(0., 0.), n=4, bevel=.018, at=(0, 0, 0)):
    """A plank along x that no saw cut straight: bowed (up in the middle), curved (to +z), tapering, its ends cut askew.
    Its underside is at 0 where the wheels run."""
    r = m.rnd; vs = []
    for i in range(n + 1):
        s = i / n; k = 1 - (2 * s - 1) ** 2; x = (s - .5) * L; y = bow * (k - .52); wide = w * (1 + (taper - 1) * s) * (1 + r.uniform(-.035, .035)); z = curve * k + r.uniform(-.005, .005)
        sk = skew[0] * (1 - s) ** 6 - skew[1] * s ** 6; th = t * (1 + r.uniform(-.06, .06))
        vs += [(x + sk, y, z + wide / 2), (x - sk, y, z - wide / 2), (x - sk, y + th, z - wide / 2), (x + sk, y + th, z + wide / 2)]
    fs = [(a * 4 + k, a * 4 + (k + 1) % 4, a * 4 + 4 + (k + 1) % 4, a * 4 + 4 + k) for a in range(n) for k in range(4)] + [(3, 2, 1, 0), tuple(range(n * 4, n * 4 + 4))]
    m._part(vs, fs, at, color, mat, (0, 0, 0), bevel)

def _jag(m, x0, x1, w, right, seed):
    """An outline (x, z) of a plank whose one end is splintered."""
    r = random.Random(seed); n = 7; teeth = [(x1 - (r.uniform(.0, .10) if k % 2 else r.uniform(.18, .46)), w * (k / (n - 1) - .5)) for k in range(n)]
    pts = [(x0, w / 2)] + [(x0, -w / 2)] + teeth; return pts if right else [(-x, z) for x, z in pts][::-1]
def _nails(m, xs, w, y=.098, z=.07):
    for x in xs:
        for s in (-1, 1): m.cyl(.026, .014, (x + m.rnd.uniform(-.04, .04), y, s * z + m.rnd.uniform(-.02, .02)), IRON, 'steel', sides=5, bevel=0)
def _plank(color, L=W, w=.29, t=.095, nails=True, **how):
    def f(m):
        board(m, L, w, t, color, **how)
        if nails: _nails(m, (-1.0, 1.0), w, t + .004)
    return f
def plank_d(m):
    """A dark old sleeper, mended with a strip of tin."""
    board(m, 3.58, .31, .11, UMBER, curve=.022, taper=1.07, skew=(.05, -.03)); _nails(m, (-1.0, 1.0), .31, .114)
    m.box((.62, .03, .20), (.45, .106, .01), WOOD_PALE, 'wood', rot=(0, 7, 0), bevel=.008, wob=.012)
    for x, z in ((.20, -.07), (.70, .09), (.22, .08), (.68, -.06)): m.cyl(.020, .012, (x, .136, z), IRON, 'steel', sides=5, bevel=0)
def plank_red(m):
    """A board off a barn: red paint, and the bare end that was in the ground."""
    board(m, 2.75, .30, .09, BARN, 'paint', curve=-.015, taper=.95, skew=(.04, 0), at=(-.40, 0, 0)); board(m, .86, .285, .088, WOOD_PALE, n=2, skew=(0, .05), at=(1.37, 0, -.006)); _nails(m, (-1.0, 1.0), .30, .094)
def plank_sign(m):
    """A barrier board from some road works: cream with red slashes."""
    board(m, 3.50, .30, .075, CREAM, 'paint', bow=.010, taper=.97, skew=(.03, .03))
    for i in range(7):
        x = -1.50 + i * .50 + m.rnd.uniform(-.03, .03); m.extrude([(x, -.128), (x + .20, -.128), (x + .36, .128), (x + .16, .128)], .006, (0, .076, 0), RED, 'paint', along='y')
    _nails(m, (-1.0, 1.0), .30, .082)
def plank_tin(m):
    """A strip of corrugated roof, laid over a hole."""
    n = 30; L = 3.52; top = [(-L / 2 + L * i / n, .052 + .017 * (1 if i % 2 else -1)) for i in range(n + 1)]
    m.extrude(top + [(x, y - .034) for x, y in reversed(top)], .33, (0, 0, 0), TIN, 'paint')
    for x in (-1.02, 1.0):
        for z in (-.09, .09): m.cyl(.030, .014, (x, .066, z), IRON, 'steel', sides=5, bevel=0)
def plank_half_l(m): m.extrude(_jag(m, -W / 2, .10, .29, True, 4), .095, (0, 0, 0), WOOD, 'wood', bevel=.012, along='y'); _nails(m, (-1.0,), .29)
def plank_half_r(m): m.extrude(_jag(m, -W / 2, .16, .29, False, 9), .095, (0, 0, 0), WOOD, 'wood', bevel=.012, along='y'); _nails(m, (1.0,), .29)
def plank_cracked(m):
    with m.moved((-W / 2, 0, 0), (0, 0, -6)): m.extrude([(x + W / 2, z) for x, z in _jag(m, -W / 2, .20, .29, True, 14)], .095, (0, 0, 0), BLEACHED, 'wood', bevel=.012, along='y')
    with m.moved((W / 2, 0, 0), (0, 0, 6)): m.extrude([(x - W / 2, z) for x, z in _jag(m, -W / 2, .12, .29, False, 21)], .095, (0, -.012, 0), BLEACHED, 'wood', bevel=.012, along='y')
    _nails(m, (-1.0, 1.0), .28, .05)
def plank_door(m):
    """Somebody's front door, laid flat: three planks wide."""
    m.box((2.10, .075, .95), (.10, .01, 0), MINT, 'paint', bevel=.018, wob=.022)
    for x, w in ((-.44, .62), (.52, .74)):
        for z in (-.22, .21): m.box((w, .022, .27), (x + .10, .078, z), (.36, .64, .55), 'paint', bevel=.010, wob=.008)
    m.cyl(.055, .06, (1.0, .085, .0), YELLOW, 'chrome', sides=8, top=.04)
    for x in (-.55, .75): m.box((.10, .06, 1.06), (x, -.05, 0), UMBER, 'wood', bevel=.012, wob=.01)
def bearer(m):
    """The crossbeam that hangs from two ropes and carries a bay: a crooked pole, too long on one side."""
    trunk(m, [(-2.16, .02, .02), (-.7, -.03, -.03), (.8, -.005, .03), (2.03, .03, 0)], [.090, .112, .104, .082], UMBER, 7, 1.0)
    for s in (-1, 1): wrap(m, (s * 1.86, .01, 0), .118, 1, .06, ROPE, .044, 'x')
def stringer(m): trunk(m, [(0, -.105, -BAY * PITCH / 2 - .10), (.025, -.11, -.1), (-.02, -.10, .3), (0, -.10, BAY * PITCH / 2 + .09)], [.088, .095, .086, .090], WOOD_DARK, 7, .5)
def guard(m):
    L = BAY * PITCH / 2 + .07; trunk(m, [(0, .092, -L), (.030, .104, -.25), (-.022, .096, .28), (.006, .090, L)], [.098, .088, .100, .084], GREYED, 7, .5)
    wrap(m, (0, .085, -.40), .114, 1, .05, ROPE, .034, 'z')
def cable(m): rope(m, [(0, 0, -.5), (0, 0, 0), (0, 0, .5)], .074, ROPE, .50, 6, .125)
def rope_(m): rope(m, [(0, 0, -.5), (0, 0, 0), (0, 0, .5)], .041, ROPE, .40, 4, .14)
def knot(m):
    """A big knot, and the end that was left over."""
    wrap(m, (0, 0, 0), .078, 2, .13, (.68, .48, .24), .050, 'y')
    m.tube([(.05, -.03, .06), (.10, -.14, .11), (.07, -.27, .13)], .030, ROPE_OLD, 'cloth', sides=4)
def rope_end(m):
    """A snapped end: it hangs down from its origin, its strands undone."""
    rope(m, [(0, 0, 0), (.03, -.35, .01), (-.02, -.74, .0)], .041, ROPE, .30, 4, .09)
    for k in range(4): a = k * 1.6 + .4; m.tube([(-.02, -.72, 0), (math.cos(a) * .07, -.83, math.sin(a) * .07), (math.cos(a) * .13, -.98 - .04 * k, math.sin(a) * .13)], .017, ROPE_OLD, 'cloth', sides=4)

def gate(m):
    """Two trunks that never grew straight, one a head taller, and what was hung on them. Stand it 0.45 back from the edge; the road
    goes through it towards -z, and whoever comes sees its +z face."""
    trunk(m, [(2.24, -.6, .10), (2.10, .6, .02), (1.95, 1.8, -.10), (2.07, 3.0, .0), (2.03, 4.05, .03), (2.15, 5.3, .13), (2.34, 6.60, .28)], [.35, .31, .26, .25, .23, .205, .16], WOOD_DARK)
    trunk(m, [(-1.84, -.6, -.06), (-1.94, .7, 0), (-2.15, 1.7, .10), (-2.11, 2.8, .04), (-2.02, 4.05, 0), (-1.96, 4.72, -.08)], [.33, .295, .255, .245, .24, .22], (.47, .28, .18))
    trunk(m, [(2.10, 3.20, .0), (2.36, 3.72, .05), (2.66, 4.42, .10)], [.14, .12, .085], WOOD_DARK, 7)                 # a branch that was left on
    trunk(m, [(-2.16, 2.20, .06), (-2.50, 2.52, .10), (-2.70, 2.60, .12)], [.12, .10, .09], (.47, .28, .18), 7)
    for x, y, q, n, c in ((2.03, 3.98, .245, 5, ROPE), (-2.02, 3.92, .255, 5, ROPE), (1.98, 1.05, .30, 2, ROPE_OLD), (-2.13, 1.86, .275, 3, ROPE), (-2.11, 1.02, .30, 2, ROPE)): wrap(m, (x, y, 0), q, n, .075 * n, c, .042)
    m.box((.19, 1.45, .08), (-2.20, .78, .27), BLEACHED, 'wood', rot=(-3, 0, 3), bevel=.016, wob=.012)       # a splint where the left one cracked
    m.box((.15, 1.5, .14), (1.98, 2.70, -.04), GREYED, 'wood', rot=(0, 0, 41), bevel=.02, wob=.012)           # a prop that props nothing
    trunk(m, [(2.42, 4.9, .26), (2.52, 6.6, .33), (2.36, 8.75, .24)], [.07, .062, .042], BLEACHED, 6, .7)        # a pole, and the rag on it
    wrap(m, (2.30, 5.6, .22), .25, 3, .18, ROPE_OLD, .040)
    m.extrude([(0, 0), (.80, -.10), (1.70, -.03), (1.32, -.34), (1.78, -.60), (1.02, -.66), (1.14, -.94), (.03, -.84)], .016, (2.37, 8.62, .24), RED, 'cloth', rot=(0, 0, -7), bevel=0)
    with m.moved((-1.98, 4.42, -.03), (14, 0, -11)):                                                                # an old tyre, hung over the short one
        m.tube([(math.cos(a) * .40, 0, math.sin(a) * .40) for a in [k * math.tau / 12 for k in range(13)]], .135, PLUM, 'rubber', sides=7)
    with m.moved((-2.06, 2.92, .285), (0, 0, 45 + 19)):                                                              # a warning, off one nail
        m.box((.66, .66, .035), (0, -.33, 0), YELLOW, 'paint', bevel=.012, wob=.02); m.cyl(.03, .02, (0, .26, .03), IRON, 'steel', rot=(90, 0, 0), sides=5, bevel=0)
    words(m, '!', .50, (-2.06, 2.92, .325), PLUM, 12)
def gate_beam(m):
    """The beam across the top: it sags, and it is only tied on, so it can be knocked off. Origin: its middle."""
    trunk(m, [(-3.50, .24, -.03), (-2.1, .08, .02), (-1.0, -.06, .03), (0, -.13, 0), (1.3, -.05, -.03), (2.95, .16, .02)], [.12, .16, .178, .17, .182, .138], GREYED, 9, .6)
    for s in (-1, 1): wrap(m, (s * POST, .04, 0), .205, 4, .30, ROPE, .040, 'x')
    with m.moved((.42, -.03, .19), (0, 0, 7)):                                       # what is left of a longhorn
        m.box((.30, .25, .18), (0, -.14, 0), CREAM, 'plaster', bevel=.07); m.box((.20, .34, .15), (0, -.42, .01), CREAM, 'plaster', bevel=.055, taper=1.35)
        for x in (-1, 1): m.box((.08, .07, .03), (x * .085, -.07, .085), PLUM, 'plaster', bevel=.02)
        m.tube([(.11, .04, 0), (.40, .07, .02), (.66, .19, .05), (.74, .44, .08)], .042, CREAM, 'plaster', sides=6); m.tube([(-.11, .04, 0), (-.36, .02, .02), (-.56, -.06, .05), (-.70, .06, .08)], .040, CREAM, 'plaster', sides=6)      # lopsided
    m.tube([(-1.25, -.14, .02), (-1.27, -.42, .03), (-1.24, -.62, .02)], .022, ROPE_OLD, 'cloth', sides=4)             # a bell, for whoever is too tall
    m.lathe([(.11, 0), (.10, .10), (.055, .19), (.03, .21)], (-1.24, -.82, .02), YELLOW, 'chrome', sides=8, bevel=.012)
    m.tube([(-3.22, .10, -.02), (-3.20, -.45, 0), (-3.24, -.95, .01)], .026, ROPE_OLD, 'cloth', sides=4)             # and a bucket, for nobody
    m.lathe([(.15, 0), (.21, .36)], (-3.24, -1.32, .01), TIN, 'paint', rot=(9, 0, -6), sides=9, bevel=.02)
def anchor(m):
    """A fat stump driven in, leaning away, with the cable's end round it. Origin: the ground. The cable comes from -z."""
    with m.moved((0, -.35, 0), (21, 0, 4)):
        m.lathe([(.27, 0), (.235, .7), (.25, 1.18), (.21, 1.30)], (0, 0, 0), WOOD_DARK, 'wood', sides=10, bevel=.04); wrap(m, (0, .78, 0), .265, 4, .30, ROPE, .042)
    for x, z, w, h in ((.42, -.22, .70, .40), (-.44, -.12, .52, .30), (.04, .44, .74, .34)): m.lathe([(w * .50, 0), (w * .58, h * .45), (w * .32, h)], (x, -.06, z), ROCK if x > 0 else ROCK_PALE, 'rock', rot=(m.rnd.uniform(-9, 9), m.rnd.uniform(0, 90), m.rnd.uniform(-9, 9)), sides=7, bevel=.06)
def abutment(m):
    """What the bridge starts from: sleepers on piled rock. Origin: the deck's height, right at the edge; it goes back (+z) 1.9 and down 3.2."""
    r = m.rnd; y = -.50
    for i, (h, out) in enumerate(((.62, .10), (.72, .30), (.66, .12), (.80, .40))):
        x = -2.75
        while x < 2.5:
            w = r.uniform(.85, 1.8); w = min(w, 2.85 - x); c = (ROCK, ROCK_PALE, (.76, .44, .33), ROCK_RED)[r.randrange(4)]
            m.box((w - .03, h, 1.75 + out), (x + w / 2, y - h + .02, .95 - out / 2 + r.uniform(-.12, .12)), c, 'rock', rot=(0, r.uniform(-5, 5), r.uniform(-2.5, 2.5)), bevel=.12, wob=.08); x += w
        y -= h
    for z, c, l in ((.16, WOOD_DARK, 5.3), (.62, GREYED, 4.7), (1.08, UMBER, 5.5), (1.54, GREYED, 4.9)): m.box((l, .30, .40), (r.uniform(-.25, .25), -.48, z), c, 'wood', rot=(0, r.uniform(-3.5, 3.5), 0), bevel=.045, wob=.025)
    m.box((3.9, .17, 1.95), (0, -.20, .90), DIRT, 'dirt' if 'dirt' in MATERIALS else 'sand', bevel=.06, wob=.02)
def sign(m):
    """LIMIT 5 TONS; the 5 is crossed out, a 2 painted beside it. It hangs off its last nail, and somebody has added a board.
    Origin: the ground; it faces +z."""
    with m.moved((0, -.25, 0), (-6, 0, 9)):
        m.box((.17, 2.75, .13), (0, 0, 0), GREYED, 'wood', bevel=.025, wob=.012, taper=.82)
        m.cyl(.026, .014, (-.62, 2.34, .16), IRON, 'steel', rot=(90, 0, 0), sides=5, bevel=0)                  # the nail that let go
        with m.moved((.60, 2.20, 0), (0, 0, -19)):                                                             # it turns about the one that holds
            for y, h, w, x in ((-.14, .30, 1.44, .0), (-.60, .455, 1.56, -.06), (-.91, .30, 1.36, .03)): m.box((w, h - .015, .06), (x - .60, y, .09), CREAM, 'paint', bevel=.016, wob=.014)
            words(m, 'LIMIT', .29, (-.57, .005, .154), PLUM); words(m, '5', .46, (-.96, -.385, .155), PLUM); words(m, 'TONS', .27, (-.57, -.765, .154), PLUM)
            for a, w in ((40, .62), (-32, .56)): m.box((w, .042, .010), (-.96, -.40, .160), RED, 'paint', rot=(0, 0, a), bevel=0, wob=.006)
            words(m, '2', .54, (-.30, -.375, .158), RED, -8)
            m.cyl(.030, .016, (0, 0, .15), IRON, 'steel', rot=(90, 0, 0), sides=5, bevel=0)
            m.tube([(-1.10, -.89, .10), (-1.12, -1.06, .10)], .016, ROPE, 'cloth', sides=4)                    # one string of two still holds the board
            with m.moved((-.66, -1.20, .08), (0, 0, 27)): m.box((1.10, .27, .05), (0, -.135, 0), BLEACHED, 'wood', bevel=.012, wob=.014); words(m, 'probably', .20, (0, 0, .054), RED, 1)
KIT = dict(plank_a=_plank(WOOD, bow=.012, curve=.020, taper=.93, skew=(.04, .02)), plank_b=_plank(BLEACHED, 3.68, .32, .085, curve=-.028, taper=1.06, skew=(-.05, .03)), plank_c=_plank(GREYED, 3.30, .265, .11, bow=-.008, taper=.88, skew=(.02, -.06)),
           plank_d=plank_d, plank_red=plank_red, plank_sign=plank_sign, plank_tin=plank_tin, plank_cracked=plank_cracked, plank_half_l=plank_half_l, plank_half_r=plank_half_r, plank_door=plank_door, bearer=bearer, stringer=stringer, guard=guard,
           cable=cable, rope=rope_, rope_end=rope_end, knot=knot, gate=gate, gate_beam=gate_beam, anchor=anchor, abutment=abutment, sign=sign)
LONG = dict(plank_a=3.46, plank_b=3.68, plank_c=3.30, plank_d=3.58, plank_red=3.61, plank_sign=3.50, plank_tin=3.52)       # which may be stretched, and how long each is

def layout(span, seed=5):
    """Where every part goes: [(part, place 4x4 in Godot's axes, bay)]. The middle of the bridge is the origin, the road's height 0, along z.
    A part of length 1 along z (cable, rope) is stretched to fit. bay: which stretch it falls with; None stands on land.
    A plank's place is what a wheel feels: it lies a little over or under the curve and tilts (ROUGH)."""
    from mathutils import Vector
    r = random.Random(seed); half = span / 2; sag = .055 * span; out = []; put = lambda n, M, b=None: out.append((n, M, b)); T, Ro = Matrix.Translation, Matrix.Rotation; deg = math.radians
    deck = lambda z: -sag * (1 - (z / half) ** 2); slope = lambda z: math.atan(2 * sag * z / half ** 2)
    def line(n, a, b, bay=None):
        a, b = Vector(a), Vector(b); d = b - a; put(n, T((a + b) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4() @ Matrix.Diagonal((1, 1, d.length, 1)), bay)
    bays = round(span / (PITCH * BAY)); pitch = span / (bays * BAY); step = span / bays; n = bays * BAY; k = 0; door = int(n * .62); at = lambda *q: {int(n * x) + k for x, k in q}
    gone = at((.12, 0), (.23, 0), (.23, 1), (.42, 0), (.50, 0), (.50, 1), (.72, 0), (.72, 1), (.82, 0), (.91, 0)); crack = at((.08, 0), (.30, 0), (.46, 0), (.57, 0), (.78, 0), (.95, 0)); stubs = at((.16, 0), (.34, 0), (.35, 1), (.67, 1), (.87, 0))
    odd = {int(n * x): p for x, p in ((.05, 'plank_tin'), (.19, 'plank_sign'), (.27, 'plank_tin'), (.39, 'plank_red'), (.54, 'plank_sign'), (.76, 'plank_tin'), (.89, 'plank_red'))}
    lo, hi, most = ROUGH; hl = hr = .01
    while k < n:
        z = -half + (k + .5) * pitch; bay = k // BAY
        hl = min(hi, max(lo, hl + r.uniform(-most, most))); hr = min(hi, max(lo, hr + r.uniform(-most, most))); lift = (hl + hr) / 2; roll = math.atan2(hr - hl, 2 * WHEEL)
        nod = deg(max(-2.5, min(2.5, r.gauss(0, 1.2)))); yaw = deg(r.gauss(0, 2.2) + (r.random() < .12) * r.choice((-6, 6)))
        if k == door: z += pitch; put('plank_door', T((0, deck(z) + lift, z)) @ Ro(-slope(z), 4, 'X') @ Ro(roll, 4, 'Z') @ Ro(deg(5.5), 4, 'Y'), bay); k += 3; continue
        part = ('plank_half_l', 'plank_half_r')[k % 2] if k in stubs else 'plank_cracked' if k in crack else None if k in gone else odd.get(k) or r.choices(('plank_a', 'plank_b', 'plank_c', 'plank_d'), (5, 4, 3, 3))[0]
        if part in LONG:
            long = LONG[part] * r.uniform(.92, 1.16); long = min(max(long, 3.3), 4.15); room = min(.24, long / 2 - 1.62, 2.12 - long / 2); x = r.uniform(-room, room) if room > 0 else 0.
            put(part, T((x, deck(z) + lift, z)) @ Ro(-slope(z) + nod, 4, 'X') @ Ro(roll, 4, 'Z') @ Ro(yaw + math.pi * r.randrange(2), 4, 'Y') @ Matrix.Diagonal((long / LONG[part], 1, 1, 1)), bay)
        elif part: put(part, T((r.uniform(-.06, .06), deck(z) + lift, z)) @ Ro(-slope(z) + nod, 4, 'X') @ Ro(roll, 4, 'Z') @ Ro(yaw * .6, 4, 'Y'), bay)
        k += 1
    # The cables: the right one hangs lower than the left, and neither hangs evenly.
    low = {-1: LOW + .12, 1: LOW - .17}; wander = {(s, b): (r.uniform(-.07, .07) if 0 < b < bays else 0.) for s in (-1, 1) for b in range(bays + 1)}
    hang = lambda s, b: (deck(0) + low[s]) + (TOP - deck(0) - low[s]) * (abs(-half + b * step) / (half + .45)) ** 2 + wander[(s, b)]
    lost, snapped = {int(bays * .4)}, {int(bays * .55): 1, int(bays * .20): -1}; mended = {int(bays * .3), int(bays * .8), int(bays * .65)}
    hold = {(s, b): .93 + r.uniform(-.09, .08) for s in (-1, 1) for b in range(bays + 1)}                    # how high the hand rope is tied
    for b in range(bays + 1):
        z = -half + b * step; y = deck(z); own = min(b, bays - 1)
        if b in (int(bays * .25), int(bays * .5) + 1, int(bays * .75), bays - 3): put('rope_end', T(((-1.98, 2.0)[b % 2], y - .30, z)) @ Ro(b, 4, 'Y'), own)       # what once held something
        if 0 < b < bays: put('bearer', T((r.uniform(-.10, .10), y - .25, z)) @ Ro(deg(r.uniform(-3, 3)), 4, 'Y') @ Ro(deg(r.uniform(-2, 2)), 4, 'Z') @ Ro(math.pi * r.randrange(2), 4, 'Y'), own)
        for s in (-1, 1):
            if 0 < b < bays:
                line('rope', (s * POST * .985, hang(s, b), z), (s * 1.90, y - .22, z), own); put('knot', T((s * POST * .985, hang(s, b) - .08, z)) @ Ro(r.uniform(0, 6), 4, 'Y'), own)
            if b < bays:
                z2 = z + step; zm = z + step / 2; line('cable', (s * POST, hang(s, b), z), (s * POST, hang(s, b + 1), z2), own)
                put('stringer', T((s * 1.0 + r.uniform(-.05, .05), deck(zm) - .012, zm)) @ Ro(-slope(zm), 4, 'X') @ Ro(deg(r.uniform(-2, 2)), 4, 'Y'), own)
                if (b * 2 + (s > 0)) not in {x * 2 for x in lost} | {int(bays * .7) * 2 + 1}: put('guard', T((s * 1.675, deck(zm) + .085, zm)) @ Ro(-slope(zm), 4, 'X') @ Ro(deg(r.uniform(-3.5, 3.5)), 4, 'Y') @ Ro(math.pi * r.randrange(2), 4, 'Y'), own)
                a = (s * 1.94, y + hold[(s, b)], z); c = (s * 1.94, deck(z2) + hold[(s, b + 1)], z2)
                if snapped.get(b) == s: put('rope_end', T(a), own); put('rope_end', T(c) @ Ro(2, 4, 'Y'), own)
                else:                                                                                   # it droops between its ties, each stretch as it likes
                    droop = r.uniform(.05, .24); mid = (s * (1.94 + r.uniform(-.03, .05)), (a[1] + c[1]) / 2 - droop, zm + r.uniform(-.12, .12)); line('rope', a, mid, own); line('rope', mid, c, own)
                    if b in mended and s > 0: put('knot', T(mid) @ Ro(math.pi / 2, 4, 'X'), own)       # where it broke before
    for e in (-1, 1):
        F = Matrix.Identity(4) if e > 0 else Ro(math.pi, 4, 'Y'); at = lambda x, y, z: F @ T((x, y, z)); put('abutment', at(0, 0, half)); put('gate', at(0, 0, half + .45)); put('gate_beam', at(0, 3.98, half + .62) @ Ro(deg(5.5 if e < 0 else -4.0), 4, 'Z'))
        for s in (-1, 1): put('anchor', at(s * 2.75, 0, half + 6.2) @ Ro(deg(r.uniform(-25, 25)), 4, 'Y')); line('cable', F @ Vector((s * POST, TOP, half + .45)), F @ Vector((s * 2.72, .46, half + 6.05)))
    put('sign', Ro(math.pi, 4, 'Y') @ T((3.75, 0, half + 7.6)) @ Ro(deg(-14), 4, 'Y')); return out       # on the right of whoever comes from -z
G2B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
def assemble(P, span, seed=5):
    made = []
    for n, M, b in layout(span, seed): o = P[n].copy(); bpy.context.scene.collection.objects.link(o); o.matrix_world = G2B @ M @ G2B.inverted(); o['bay'] = -1 if b is None else b; o.hide_render = False; made.append(o)
    for o in P.values(): o.hide_render = True
    print('SIZE bridge', span, 'm:', len(made), 'parts', sum(tris(o) for o in made), 'triangles'); return made
