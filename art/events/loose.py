"""What the dust devil carries, a tumbleweed, and the wreck at the bottom of the ravine. Godot's axes."""
from parts import *
TWIG = ((.80, .62, .36), (.68, .49, .30), (.88, .72, .46), (.58, .40, .28))
def tumbleweed(m, R=.46):
    """A ball of dry twigs that all start at one broken root. Origin: its middle; it rolls."""
    r = m.rnd
    def on(a, h, k): c = math.cos(h); return (math.cos(a) * c * R * k, math.sin(h) * R * k * .92, math.sin(a) * c * R * k)
    twig = lambda P, q, c: trunk(m, P, [q, q, q * .8, q * .35], c, 3, .105, 'cloth', 130, 0.)
    for i in range(13):                                                       # the ribs, from the root right over the top
        a, turn, k = i * 2.4, r.uniform(.5, 1.3) * (1 if i % 3 else -1), (1.0, .92, .80)[i % 3]; top = r.uniform(1.2, 1.75)
        twig([(0, -R * .74, 0)] + [on(a + turn * t, -1.2 + (top + 1.2) * t, k * r.uniform(.94, 1.05)) for t in (.16, .4, .65, .85, 1)], .019, TWIG[i % 4])
    for i in range(24):                                                       # and a tangle of curls through them
        a, h, k, l, up = r.uniform(0, 6.3), r.uniform(-.8, 1.1), r.uniform(.55, 1.07), r.uniform(.8, 1.7) * r.choice((-1, 1)), r.uniform(-.9, .9); twig([on(a + l * t, h + up * t + .22 * math.sin(t * 5 + i), k + .10 * math.sin(t * 4 + i)) for t in (0, .33, .66, 1)], .013, TWIG[(i + 1) % 4])
    m.tube([(0, -R * .62, 0), (.02, -R * .85, .01), (.05, -R * 1.02, .03)], .032, WOOD_DARK, 'cloth', sides=5)
def hat(m):
    """A straw hat somebody will miss. Origin: the middle of its brim."""
    n = 14; vs = []
    for q, y, dip in ((.20, .0, 0), (.235, .012, 0), (.33, .012, 1), (.35, .0, 1), (.33, -.016, 1), (.17, -.012, 0)): vs += [(math.cos(a) * q * 1.0, y + dip * .055 * math.cos(2 * a), math.sin(a) * q * 1.08) for a in [2 * math.pi * k / n for k in range(n)]]
    m._part(vs, [(j * n + k, (j + 1) * n + k, (j + 1) * n + (k + 1) % n, j * n + (k + 1) % n) for j in range(5) for k in range(n)], (0, 0, 0), STRAW, 'cloth', (0, 0, 0), 0., sharp=math.radians(120))
    m.lathe([(.205, 0), (.195, .10), (.165, .19), (.09, .205)], (0, -.01, 0), STRAW, 'cloth', sides=12, bevel=0); m.lathe([(.212, 0), (.207, .055)], (0, .006, 0), RED, 'cloth', sides=12, bevel=0)
def newspaper(m):
    """An open double page, bent by the wind, with two sides."""
    cols, rows, w, h = 8, 3, .62, .42; pt = lambda i, j: ((i / cols - .5) * w * .96, .07 * abs(math.sin((i / cols - .5) * 3.6)) + .03 * math.sin(j * 1.7 + i * .6), (j / rows - .5) * h)
    vs = [pt(i, j) for j in range(rows + 1) for i in range(cols + 1)]; f = [(j * (cols + 1) + i, (j + 1) * (cols + 1) + i, (j + 1) * (cols + 1) + i + 1, j * (cols + 1) + i + 1) for j in range(rows) for i in range(cols)]
    m._part(vs, f, (0, 0, 0), CREAM, 'cloth', (0, 0, 0), 0., sharp=3); m._part([(x, y - .004, z) for x, y, z in vs], [q[::-1] for q in f], (0, 0, 0), CREAM, 'cloth', (0, 0, 0), 0., sharp=3)
    ink = (.42, .36, .42)
    def bar(i0, i1, z, d):
        q = []
        for i in np.linspace(i0, i1, 4): a = pt(i, 0); b = [(1 - t) * p + t * s for t, (p, s) in [((z / h + .5) * rows % 1, (pt(i, int((z / h + .5) * rows))[1], pt(i, min(rows, int((z / h + .5) * rows) + 1))[1]))]][0]; q.append((a[0], b))
        for s, o in ((1, .006), (-1, -.010)): m._part([(x, y + o, z + e * d / 2) for e in (-1, 1) for x, y in q], [((k, 4 + k, 5 + k, k + 1) if s > 0 else (k, k + 1, 5 + k, 4 + k)) for k in range(3)], (0, 0, 0), ink, 'cloth', (0, 0, 0), 0., sharp=3)
    bar(.5, 3.6, -.155, .045)
    for z in (-.08, -.03, .02, .07, .12): bar(.5, 1.9, z, .018); bar(2.2, 3.6, z, .018); bar(4.5, 7.5, z + .01, .018)
    bar(4.5, 7.5, -.13, .10)
def wreck(m):
    """A truck like theirs that did not make it: on its back, wheels up, with what fell with it. To be seen from 50 m up. Origin: the ground."""
    RUST = (.56, .30, .22); r = m.rnd
    with m.moved((0, 0, 0), (4, 0, 7)):
        m.box((2.0, .75, 1.75), (0, .02, .55), RED, 'paint', bevel=.16, taper=1.10, wob=.06); m.box((1.7, .52, .10), (0, .10, 1.40), PLUM, 'paint', rot=(-8, 0, 0), bevel=.03)     # the crushed cab, its windows
        m.box((1.75, .62, 1.75), (0, .48, 2.1), RED, 'paint', bevel=.18, taper=.92, wob=.05); m.box((1.5, .42, .12), (0, .52, 2.98), IRON_, 'steel', bevel=.03)
        for x in (-.42, .42): m.box((.16, .22, 6.2), (x, 1.08, -.15), IRON_, 'steel', bevel=.03)
        for z in (-2.9, -1.6, .2): m.box((.9, .14, .14), (0, 1.10, z), IRON_, 'steel', bevel=.02)
        m.box((2.3, .14, 3.6), (0, .86, -1.75), WOOD_DARK, 'wood', bevel=.03); m.box((.42, .30, 1.1), (.05, 1.02, 1.7), RUST, 'steel', bevel=.08)
        for z, t in ((2.0, 0), (-2.0, 1)):
            m.cyl(.09, 2.1, (0, 1.30, z), IRON_, 'steel', sides=6, lie='x')
            for s in (-1, 1):
                if z > 0 and s > 0: continue                                          # one wheel is gone
                with m.moved((s * 1.0, 1.36, z), (0, 0, s * (6 if z > 0 else -4))): m.cyl(.50, .30, (0, 0, 0), PLUM, 'rubber', sides=14, lie='x', bevel=.07); m.cyl(.27, .34, (0, 0, 0), CREAM if z > 0 else RUST, 'paint', sides=10, lie='x', bevel=.03)
        for s in (-1, 1): m.box((.05, .52, 3.5), (s * 1.12, .32, -1.75), WOOD, 'wood', rot=(0, 0, s * 14), bevel=.015)
    m.cyl(.50, .28, (2.7, .0, 3.0), PLUM, 'rubber', rot=(9, 0, 12), sides=14, bevel=.07); m.cyl(.27, .31, (2.7, .0, 3.0), CREAM, 'paint', rot=(9, 0, 12), sides=10, bevel=.03)
    m.box((.95, .06, 1.15), (-2.1, .05, 1.0), RED, 'paint', rot=(6, 24, 0), bevel=.03)
    for x, z, a, l in ((1.9, -1.2, 20, 3.2), (2.4, .4, -50, 2.4), (-1.9, -2.2, 70, 2.8), (-2.6, -.6, 12, 1.7), (.6, -4.6, -30, 3.3)): m.box((.30, .09, l), (x, .02, z), WOOD_PALE if l > 3 else WOOD, 'wood', rot=(r.uniform(-3, 3), a, r.uniform(-5, 5)), bevel=.02)
IRON_ = (.36, .30, .36)
def build(which=None): return pieces({k: v for k, v in dict(tumbleweed=tumbleweed, hat=hat, newspaper=newspaper, wreck=wreck).items() if not which or k in which})
def put(P, name, at, yaw=0, tilt=(0, 0), scale=1.):
    """A copy, in Blender's axes."""
    o = P[name].copy(); bpy.context.scene.collection.objects.link(o); o.location = at; o.rotation_euler = (math.radians(tilt[0]), math.radians(tilt[1]), math.radians(yaw)); o.scale = (scale,) * 3; o.hide_render = False; return o
def hide(P):
    for o in P.values(): o.hide_render = True
