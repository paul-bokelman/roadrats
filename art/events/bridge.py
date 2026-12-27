"""The hanging bridge over the ravine, as loose parts, and how they go together over any span (30 to 60 m)."""
from parts import *
import random
W, PITCH, BAY = 3.46, .34, 4            # a plank's length, planks from middle to middle, planks in a bay
POST, TOP, LOW = 2.02, 4.05, .95        # the gate's posts from the middle, where the cables lie on it, how near the cable comes to the deck
ROPE, ROPE_OLD, IRON = (.80, .66, .43), (.68, .52, .36), (.36, .30, .36)
GREYED, BLEACHED = (.60, .45, .36), (.80, .65, .48)

def _jag(m, x0, x1, w, right, seed):
    """An outline (x, z) of a plank whose one end is splintered."""
    r = random.Random(seed); n = 7; teeth = [(x1 - (r.uniform(.0, .10) if k % 2 else r.uniform(.16, .40)), w * (k / (n - 1) - .5)) for k in range(n)]
    pts = [(x0, w / 2)] + [(x0, -w / 2)] + teeth; return pts if right else [(-x, z) for x, z in pts][::-1]
def _nails(m, xs, w, y=.088, z=.07):
    for x in xs:
        for s in (-1, 1): m.cyl(.020, .012, (x, y, s * z + m.rnd.uniform(-.015, .015)), IRON, 'steel', sides=5, bevel=0)
def _plank(color, w=.29, extra=0., nails=True):
    def f(m):
        m.box((W + extra, .085, w), (0, 0, 0), color, 'wood', bevel=.018, wob=.010)
        if nails: _nails(m, (-1.0, 1.0), w)
    return f
def plank_half_l(m): m.extrude(_jag(m, -W / 2, .10, .29, True, 4), .085, (0, 0, 0), WOOD, 'wood', bevel=.010, along='y'); _nails(m, (-1.0,), .29)
def plank_half_r(m): m.extrude(_jag(m, -W / 2, .16, .29, False, 9), .085, (0, 0, 0), WOOD, 'wood', bevel=.010, along='y'); _nails(m, (1.0,), .29)
def plank_cracked(m):
    with m.moved((-W / 2, 0, 0), (0, 0, -5)): m.extrude([(x + W / 2, z) for x, z in _jag(m, -W / 2, .20, .28, True, 14)], .085, (0, 0, 0), BLEACHED, 'wood', bevel=.010, along='y')
    with m.moved((W / 2, 0, 0), (0, 0, 5)): m.extrude([(x - W / 2, z) for x, z in _jag(m, -W / 2, .12, .28, False, 21)], .085, (0, -.012, 0), BLEACHED, 'wood', bevel=.010, along='y')
    _nails(m, (-1.0, 1.0), .28, .04)
def plank_door(m):
    """Somebody's front door, laid flat: three planks wide."""
    m.box((2.02, .07, .92), (.10, .01, 0), MINT, 'paint', bevel=.016, wob=.004)
    for x, w in ((-.42, .62), (.52, .72)):
        for z in (-.21, .21): m.box((w, .022, .27), (x + .10, .072, z), (.36, .64, .55), 'paint', bevel=.010, wob=0)
    m.cyl(.045, .05, (.98, .08, .0), YELLOW, 'chrome', sides=8, top=.035)
    for x in (-.55, .75): m.box((.09, .05, 1.02), (x, -.045, 0), WOOD_DARK, 'wood', bevel=.012)
def bearer(m):
    """The crossbeam that hangs from two ropes and carries a bay."""
    trunk(m, [(-2.01, 0, 0), (0, -.02, .01), (2.01, 0, 0)], [.080, .092, .078], WOOD_DARK, 7, 1.4)
    for s in (-1, 1): wrap(m, (s * 1.86, 0, 0), .098, 1, .05, ROPE, .028, 'x')
def stringer(m): m.box((.17, .15, BAY * PITCH + .16), (0, -.15, 0), WOOD_DARK, 'wood', bevel=.022, wob=.006)
def guard(m):
    L = BAY * PITCH / 2 + .05; trunk(m, [(0, .070, -L), (.012, .078, 0), (0, .072, L)], [.078, .070, .076], GREYED, 7, 1.)
    for z in (-.45, .45): wrap(m, (0, .06, z), .088, 1, .04, ROPE, .020, 'z')
def cable(m): rope(m, [(0, 0, -.5), (0, 0, 0), (0, 0, .5)], .058, ROPE, .34, 6, .085)
def rope_(m): rope(m, [(0, 0, -.5), (0, 0, 0), (0, 0, .5)], .030, ROPE, .26, 4, .065)
def knot(m): wrap(m, (0, 0, 0), .058, 2, .10, ROPE_OLD, .034, 'y')
def rope_end(m):
    """A snapped end: it hangs down from its origin, its strands undone."""
    rope(m, [(0, 0, 0), (.02, -.35, .01), (-.01, -.72, .0)], .030, ROPE, .26, 4, .065)
    for k in range(4): a = k * 1.6 + .4; m.tube([(-.01, -.70, 0), (math.cos(a) * .06, -.80, math.sin(a) * .06), (math.cos(a) * .10, -.94 - .03 * k, math.sin(a) * .10)], .013, ROPE, 'cloth', sides=4)

def gate(m):
    """Two crooked trunks. Stand it 0.45 back from the edge; the road goes through it towards -z."""
    trunk(m, [(2.16, -.5, .05), (2.02, .5, 0), (1.94, 1.7, -.10), (2.08, 3.0, .02), (1.98, 4.1, 0), (2.06, 4.62, .05)], [.25, .215, .195, .20, .175, .17], WOOD_DARK)
    trunk(m, [(-1.96, -.5, -.02), (-2.00, .6, 0), (-2.16, 1.5, .10), (-2.10, 2.4, .02), (-1.98, 4.0, 0), (-1.90, 4.42, -.05)], [.23, .205, .19, .185, .185, .175], (.46, .31, .24))
    for x, y, q, n, c in ((2.0, 3.98, .20, 4, ROPE), (-1.99, 3.86, .205, 4, ROPE), (1.97, 1.05, .222, 2, ROPE_OLD), (-2.12, 1.86, .225, 3, ROPE), (-2.10, 1.10, .225, 2, ROPE)): wrap(m, (x, y, 0), q, n, .056 * n, c, .030)
    m.box((.16, 1.35, .07), (-2.16, .82, .235), BLEACHED, 'wood', rot=(-3, 0, 2), bevel=.015)          # a splint where the left one cracked
    m.box((.13, 1.35, .13), (1.99, 2.78, -.02), GREYED, 'wood', rot=(0, 0, 40), bevel=.02)
def gate_beam(m):
    """The beam across the top. It is apart, so it can be knocked off. Origin: its middle."""
    m.lathe([(.135, 0), (.155, 1.0), (.140, 2.6), (.158, 4.0), (.130, 5.1)], (0, 0, 0), GREYED, 'wood', sides=9, bevel=.03, lie='x')
    for s in (-1, 1): wrap(m, (s * POST, 0, 0), .172, 3, .20, ROPE, .030, 'x')
    with m.moved((.35, -.02, .16), (0, 0, 4)):                                       # what is left of a longhorn
        m.box((.26, .22, .16), (0, -.12, 0), CREAM, 'plaster', bevel=.06); m.box((.17, .30, .13), (0, -.36, .01), CREAM, 'plaster', bevel=.05, taper=1.35)
        for x in (-1, 1): m.box((.07, .06, .03), (x * .075, -.06, .075), PLUM, 'plaster', bevel=.02); m.tube([(x * .10, .04, 0), (x * .34, .07, .02), (x * .52, .16, .05), (x * .58, .34, .08)], .036, CREAM, 'plaster', sides=6)
def anchor(m):
    """A trunk driven in, leaning away, with the cable's end round it. Origin: the ground. The cable comes from -z."""
    with m.moved((0, -.35, 0), (17, 0, 0)):
        m.lathe([(.20, 0), (.185, .8), (.20, 1.22)], (0, 0, 0), WOOD_DARK, 'wood', sides=10, bevel=.03); wrap(m, (0, .74, 0), .215, 4, .24, ROPE, .034)
    for x, z, w, h in ((.34, -.22, .55, .34), (-.36, -.14, .46, .28), (.02, .36, .6, .30)): m.lathe([(w * .52, 0), (w * .56, h * .5), (w * .34, h)], (x, -.06, z), ROCK if x > 0 else ROCK_PALE, 'rock', sides=7, bevel=.05)
def abutment(m):
    """What the bridge starts from: sleepers on piled rock. Origin: the deck's height, right at the edge; it goes back (+z) 1.9 and down 3.2."""
    r = m.rnd; y = -.50
    for i, (h, out) in enumerate(((.62, .10), (.72, .28), (.66, .12), (.80, .36))):
        x = -2.75
        while x < 2.5:
            w = r.uniform(.95, 1.7); w = min(w, 2.85 - x); c = (ROCK, ROCK_PALE, (.76, .44, .33), ROCK_RED)[r.randrange(4)]
            m.box((w - .03, h, 1.75 + out), (x + w / 2, y - h + .02, .95 - out / 2 + r.uniform(-.08, .08)), c, 'rock', bevel=.11, wob=.05); x += w
        y -= h
    for z, c in ((.16, WOOD_DARK), (.62, GREYED), (1.08, WOOD_DARK), (1.54, GREYED)): m.box((5.0 + r.uniform(-.3, .4), .30, .40), (r.uniform(-.12, .12), -.48, z), c, 'wood', rot=(0, r.uniform(-1.5, 1.5), 0), bevel=.04, wob=.012)
    m.box((3.9, .17, 1.95), (0, -.20, .90), DIRT, 'dirt' if 'dirt' in MATERIALS else 'sand', bevel=.06, wob=.02)
def sign(m):
    """LIMIT 5 TONS; the 5 is crossed out, a 2 painted beside it, and somebody has added a board. Origin: the ground; it faces +z."""
    with m.moved((0, -.25, 0), (-5, 0, 7)):
        m.box((.13, 2.5, .11), (0, 0, 0), GREYED, 'wood', bevel=.02)
        for y, h, w, x in ((2.06, .30, 1.40, .03), (1.60, .455, 1.50, -.03), (1.29, .30, 1.38, .03)): m.box((w, h - .015, .06), (x, y, .09), CREAM, 'paint', bevel=.016, wob=.008)
        words(m, 'LIMIT', .29, (.03, 2.205, .154), PLUM); words(m, '5', .46, (-.36, 1.815, .155), PLUM); words(m, 'TONS', .27, (.03, 1.435, .154), PLUM)
        for a, w in ((40, .62), (-32, .56)): m.box((w, .042, .010), (-.36, 1.80, .160), RED, 'paint', rot=(0, 0, a), bevel=0, wob=.006)
        words(m, '2', .54, (.30, 1.825, .158), RED, -8)
        for x in (-.55, .55): m.tube([(x * .8, 1.31, .10), (x * .8, 1.16, .10)], .014, ROPE, 'cloth', sides=4)
        with m.moved((.02, .92, .08), (0, 0, -5)): m.box((1.06, .25, .045), (0, 0, 0), BLEACHED, 'wood', bevel=.012, wob=.01); words(m, 'probably', .20, (0, .135, .050), RED, 1)
        for x, y in ((-.58, 2.2), (.62, 2.2), (-.58, 1.43), (.62, 1.43)): m.cyl(.020, .012, (x, y, .15), IRON, 'steel', rot=(90, 0, 0), sides=5, bevel=0)
KIT = dict(plank_a=_plank(WOOD), plank_b=_plank(BLEACHED, .31, .14), plank_c=_plank(GREYED, .27, -.10), plank_cracked=plank_cracked, plank_half_l=plank_half_l, plank_half_r=plank_half_r, plank_door=plank_door, bearer=bearer, stringer=stringer, guard=guard,
           cable=cable, rope=rope_, rope_end=rope_end, knot=knot, gate=gate, gate_beam=gate_beam, anchor=anchor, abutment=abutment, sign=sign)

def layout(span, seed=5):
    """Where every part goes: [(part, place 4x4 in Godot's axes, bay)]. The middle of the bridge is the origin, the road's height 0, along z.
    A part of length 1 along z (cable, rope) is stretched to fit. bay: which stretch it falls with; None stands on land."""
    from mathutils import Vector
    r = random.Random(seed); half = span / 2; sag = .055 * span; out = []; put = lambda n, M, b=None: out.append((n, M, b)); T, Ro = Matrix.Translation, Matrix.Rotation
    deck = lambda z: -sag * (1 - (z / half) ** 2); slope = lambda z: math.atan(2 * sag * z / half ** 2); hang = lambda z: (deck(0) + LOW) + (TOP - deck(0) - LOW) * (abs(z) / (half + .45)) ** 2
    def line(n, a, b, bay=None):
        a, b = Vector(a), Vector(b); d = b - a; put(n, T((a + b) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4() @ Matrix.Diagonal((1, 1, d.length, 1)), bay)
    bays = round(span / (PITCH * BAY)); pitch = span / (bays * BAY); step = span / bays; n = bays * BAY; k = 0; door = int(n * .62); at = lambda *q: {int(n * x) + k for x, k in q}; gone = at((.12, 0), (.23, 0), (.23, 1), (.42, 0), (.50, 0), (.50, 1), (.72, 0), (.72, 1), (.82, 0), (.91, 0)); crack = at((.08, 0), (.30, 0), (.46, 0), (.57, 0), (.78, 0), (.95, 0)); stubs = at((.16, 0), (.34, 0), (.35, 1), (.67, 1), (.87, 0))
    while k < n:
        z = -half + (k + .5) * pitch; bay = k // BAY; M = T((r.uniform(-.12, .12), deck(z) + r.uniform(-.010, .010), z)) @ Ro(-slope(z), 4, 'X') @ Ro(math.radians(r.gauss(0, 1.6) + (r.random() < .10) * r.choice((-5, 5))), 4, 'Y')
        if k == door: z += pitch; put('plank_door', T((0, deck(z), z)) @ Ro(-slope(z), 4, 'X') @ Ro(math.radians(2.5), 4, 'Y'), bay); k += 3; continue
        if k in stubs: put(('plank_half_l', 'plank_half_r')[k % 2], M, bay)
        elif k in crack: put('plank_cracked', M, bay)
        elif k not in gone: put(r.choices(('plank_a', 'plank_b', 'plank_c'), (5, 3, 3))[0], M @ Ro(math.pi * r.randrange(2), 4, 'Y'), bay)
        k += 1
    lost, snapped = {int(bays * .4)}, int(bays * .55)
    for b in range(bays + 1):
        z = -half + b * step; y = deck(z); own = min(b, bays - 1)
        if 0 < b < bays: put('bearer', T((r.uniform(-.05, .05), y - .24, z)), own)
        for s in (-1, 1):
            if 0 < b < bays:
                line('rope', (s * POST * .985, hang(z), z), (s * 1.90, y - .22, z), own); put('knot', T((s * POST * .985, hang(z) - .06, z)), own)
            if b < bays:
                z2 = z + step; zm = z + step / 2; line('cable', (s * POST, hang(z), z), (s * POST, hang(z2), z2), own); R = T((s * 1.0, deck(zm) - .012, zm)) @ Ro(-slope(zm), 4, 'X'); put('stringer', R, own)
                if (b * 2 + (s > 0)) not in {x * 2 for x in lost} | {int(bays * .7) * 2 + 1}: put('guard', T((s * 1.675, deck(zm) + .085, zm)) @ Ro(-slope(zm), 4, 'X') @ Ro(math.radians(r.uniform(-1.5, 1.5)), 4, 'Y'), own)
                if not (s > 0 and b == snapped): line('rope', (s * 1.94, y + .92 + (.0 if b % 2 else .05), z), (s * 1.94, deck(z2) + .92 + (.05 if b % 2 else .0), z2), own)
                else: put('rope_end', T((1.94, y + .95, z)), own); put('rope_end', T((1.94, deck(z2) + .95, z2)) @ Ro(2, 4, 'Y'), own)
    for e in (-1, 1):
        F = Matrix.Identity(4) if e > 0 else Ro(math.pi, 4, 'Y'); at = lambda x, y, z: F @ T((x, y, z)); put('abutment', at(0, 0, half)); put('gate', at(0, 0, half + .45)); put('gate_beam', at(0, 3.98, half + .62) @ Ro(math.radians(4.0 if e < 0 else -2.5), 4, 'Z'))
        for s in (-1, 1): put('anchor', at(s * 2.75, 0, half + 6.2)); line('cable', F @ Vector((s * POST, TOP, half + .45)), F @ Vector((s * 2.72, .42, half + 6.05)))
    put('sign', Ro(math.pi, 4, 'Y') @ T((3.75, 0, half + 7.6)) @ Ro(math.radians(-14), 4, 'Y')); return out       # on the right of whoever comes from -z
G2B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
def assemble(P, span, seed=5):
    made = []
    for n, M, b in layout(span, seed): o = P[n].copy(); bpy.context.scene.collection.objects.link(o); o.matrix_world = G2B @ M @ G2B.inverted(); o['bay'] = -1 if b is None else b; o.hide_render = False; made.append(o)
    for o in P.values(): o.hide_render = True
    print('SIZE bridge', span, 'm:', len(made), 'parts', sum(tris(o) for o in made), 'triangles'); return made
