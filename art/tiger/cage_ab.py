"""Two rickety cages for the tiger. A: third-hand (an old animal cage at the end of its life). B: home-made (built by these guys last weekend).
Built upright, then bent by warp(). Every part has a 'Rack' shape key: 1 = the whole cage leaning over when the tiger throws itself at the side.
Moving parts, as in the old cage: Door, Bolt, Hatch. New: Lock (hangs from the post when undone), Bar1.. (loose bars, hung from their top end). Strap1..4 mark where the straps go."""
from lib import *
import bmesh
from mathutils import Matrix, Vector
L, W, H, FL = 2.0, 1.1, 1.2, .115
hx, hy = W / 2, L / 2
KIND = dict(paint=0, iron=1, wood=2, rope=3, plastic=4, tape=5, brass=6, ink=7, straw=8, sheet=9, bright=10)
RACK = dict(A=.15, B=-.15)          # metres the top moves at Rack = 1, the way it already leans

# ---------- the kit ----------
class Kit:
    def __init__(s):
        s.bm = bmesh.new(); s.vl = {n: s.bm.verts.layers.float_vector.new(n) for n in ('loc', 'half', 'col')}; s.kl = s.bm.verts.layers.float.new('kind'); s.sl = s.bm.verts.layers.float.new('seed'); s.gl = s.bm.faces.layers.int.new('grp')
        s.n = 0; s.g = 0; s.parts = [('Cage', (0, 0, 0), None)]; s.M = Matrix.Identity(4); s.rng = np.random.default_rng(4)
    def part(s, name, pivot=(0, 0, 0), parent='Cage'):
        """Following pieces belong to this moving part. Its pivot is given upright, before the warp."""
        names = [p[0] for p in s.parts]
        if name in names: s.g = names.index(name)
        else: s.parts.append((name, tuple(s.M @ Vector(pivot)), parent)); s.g = len(s.parts) - 1
    def put(s, vs, fs, kind, col, half=(9, 9, 9), loc=None, M=None, smooth=True):
        s.n += 1; T = s.M @ (M or Matrix.Identity(4)); new = []; col = hexc(col) if isinstance(col, str) else col
        for i, v in enumerate(vs):
            q = s.bm.verts.new(T @ Vector(v)); q[s.vl['loc']] = Vector(loc[i] if loc is not None else v); q[s.vl['half']] = Vector(half); q[s.vl['col']] = Vector(col); q[s.kl] = KIND[kind]; q[s.sl] = s.n * .618 % 1; new.append(q)
        for f in fs:
            try: g = s.bm.faces.new([new[i] for i in f]); g[s.gl] = s.g; g.smooth = smooth
            except ValueError: pass
    def beam(s, a, b, w, d, kind, col, bev=.010, seg=1, side=(1, 0, 0), jag=0):
        """Squared length from a to b; w is its size along `side`. jag > 0 snaps the b end into splinters."""
        a, b = Vector(a), Vector(b); z = b - a; n = z.length; z.normalize(); x = Vector(side); x = (x - z * x.dot(z)).normalized(); y = z.cross(x)
        h = np.array([w / 2, d / 2, n / 2]); t = bmesh.new(); bmesh.ops.create_cube(t, size=2)
        for v in t.verts: v.co = Vector(np.array(v.co) * h)
        bmesh.ops.bevel(t, geom=list(t.edges), offset=min(bev, h.min() * .8), segments=seg, affect='EDGES', profile=.5); t.verts.index_update()
        vs = [tuple(v.co) for v in t.verts]
        if jag: vs = [(x_, y_, z_ + (jag * (((x_ * 61 + .3) % 1) - .75) if z_ > 0 else 0)) for x_, y_, z_ in vs]
        s.put(vs, [[v.index for v in f.verts] for f in t.faces], kind, col, h, M=Matrix.Translation((a + b) / 2) @ Matrix((x, y, z)).transposed().to_4x4()); t.free()
    def box(s, c, size, kind, col, bev=.010, seg=1, R=None):
        """Upright block, longest side along the grain."""
        i = int(np.argmax(size)); e = [Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))]; R = R or Matrix.Identity(3); j = (i + 1) % 3; k_ = (i + 2) % 3
        d = R @ e[i] * (size[i] / 2); s.beam(Vector(c) - d, Vector(c) + d, size[j], size[k_], kind, col, bev, seg, R @ e[j])
    def tube(s, path, r, kind, col, seg=7, closed=False, cap=True):
        P = np.asarray(path, float); n = len(P); r = np.broadcast_to(r, n); T = np.roll(P, -1, 0) - np.roll(P, 1, 0) if closed else np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
        u = np.cross(T[0], A(.31, .52, .79)); u /= np.linalg.norm(u); le = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); vs, loc = [], []
        for i in range(n):
            u = u - T[i] * (u @ T[i]); u /= np.linalg.norm(u); w = np.cross(T[i], u)
            for k in range(seg): g = 2 * math.pi * k / seg; vs.append(P[i] + r[i] * (u * math.cos(g) + w * math.sin(g))); loc.append((math.cos(g) * .2, math.sin(g) * .2, le[i] - le[-1] / 2))
        fs = [(i * seg + k, i * seg + (k + 1) % seg, ((i + 1) % n) * seg + (k + 1) % seg, ((i + 1) % n) * seg + k) for i in range(n if closed else n - 1) for k in range(seg)]
        if cap and not closed: fs += [tuple(range(seg))[::-1], tuple(range((n - 1) * seg, n * seg))]
        s.put(vs, fs, kind, col, (9, 9, le[-1] / 2), loc)
    def bar(s, a, b, r, kind, col, bow=(0, 0, 0), at=.5, wide=.28, n=8, seg=6):
        """A rod from a to b, pushed out of line by `bow` around the place `at` along it."""
        t = np.linspace(0, 1, n) if any(bow) else np.linspace(0, 1, 2); s.tube(np.outer(1 - t, a) + np.outer(t, b) + np.outer(np.exp(-((t - at) / wide) ** 2) - math.exp(-(at / wide) ** 2) * (1 - t) - math.exp(-((1 - at) / wide) ** 2) * t, bow), r, kind, col, seg)
    def dome(s, c, n, r, kind, col, seg=6, h=.6):
        n = np.asarray(n, float); n /= np.linalg.norm(n); u = np.cross(n, A(.3, .5, .81)); u /= np.linalg.norm(u); w = np.cross(n, u); ring = lambda rr, hh: [np.asarray(c) + r * (rr * (u * math.cos(2 * math.pi * k / seg) + w * math.sin(2 * math.pi * k / seg)) + n * hh) for k in range(seg)]
        s.put(ring(1, 0) + ring(.72, h), [(k, (k + 1) % seg, seg + (k + 1) % seg, seg + k) for k in range(seg)] + [tuple(range(seg, 2 * seg))], kind, col)
    def wrap(s, a, b, w, d, r, turns, kind, col, side=(1, 0, 0), seg=4, tail=0):
        """Rope or wire wound round something w by d, from a to b."""
        a, b = Vector(a), Vector(b); z = (b - a).normalized(); x = Vector(side); x = (x - z * x.dot(z)).normalized(); y = z.cross(x); p = []; m = int(turns * 8)
        for i in range(m + 1):
            g = 2 * math.pi * i / 8 + .39; c, q = math.cos(g), math.sin(g); f = 1.08; p.append(np.array(a.lerp(b, i / m) + x * (w / 2 + r * .6) * max(-1, min(1, c * f)) + y * (d / 2 + r * .6) * max(-1, min(1, q * f)) + z * float(s.rng.normal(0, r * .22))))
        if tail: p += [p[-1] + np.array(x * .03 + y * .01) + A(0, 0, -.3) * tail, p[-1] + np.array(x * .035 + y * .02) + A(0, 0, -1) * tail]
        s.tube(p, r, kind, col, seg)
    def link(s, c, along, flat, r, l, w, col, kind='iron'):
        a, f = np.asarray(along, float), np.asarray(flat, float); a /= np.linalg.norm(a); f -= a * (f @ a); f /= np.linalg.norm(f)
        s.tube([np.asarray(c) + a * l * math.cos(g) + f * w * math.sin(g) for g in np.linspace(0, 2 * math.pi, 8, endpoint=False)], r, kind, col, 5, True)
    def chain(s, path, r, col, gap=.064):
        P = smooth_path(path, 60); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); n = max(2, round(d[-1] / gap)); ts = (np.arange(n) + .5) / n * d[-1]; at = lambda x: A(*[np.interp(x, d, P[:, i]) for i in range(3)])
        for i, t in enumerate(ts): t_ = at(t + .01) - at(t - .01); s.link(at(t), t_, A(0, 1, 0) if i % 2 else np.cross(t_, A(0, 1, 0)), r, gap * .74, gap * .42, col, 'bright')
    def slab(s, outline, thick, kind, col, M, bev=.008):
        o = np.asarray(outline, float); n = len(o); d = np.roll(o, -1, 0) - np.roll(o, 1, 0); nn = np.stack([d[:, 1], -d[:, 0]], 1); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        if ((o - o.mean(0)) * nn).sum() < 0: nn = -nn
        rows = [(o - nn * bev, thick / 2), (o, thick / 2 - bev * .8), (o, -thick / 2 + bev * .8), (o - nn * bev, -thick / 2)]; vs = [(p[0], p[1], z) for r, z in rows for p in r]
        fs = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(3) for k in range(n)] + [tuple(range(n)), tuple(range(3 * n, 4 * n))[::-1]]; lo, hi = o.min(0), o.max(0); c = (lo + hi) / 2
        s.put(vs, fs, kind, col, (*(hi - lo) / 2, 9), [(v[0] - c[0], v[1] - c[1], 0) for v in vs], M)
    def stroke(s, pts, w, col, M):
        """A flat brush stroke on a board (x right, y up, z out)."""
        p = np.asarray(pts, float); d = np.gradient(p, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); q = np.stack([-d[:, 1], d[:, 0]], 1); n = len(p); ww = w / 2 * (1 + s.rng.normal(0, .05, n)); p[0] -= d[0] * w * .3; p[-1] += d[-1] * w * .3
        s.put([(*(p[i] + q[i] * ww[i] * k), 0) for i in range(n) for k in (-1, 1)], [(2 * i + 1, 2 * i, 2 * i + 2, 2 * i + 3) for i in range(n - 1)], 'ink', col, M=M, smooth=False)
    def text(s, word, size, w, col, M, wob=.06, gap=.30):
        x = 0; total = sum(FONT[c][0] + gap for c in word) - gap
        for c in word:
            fw, st = FONT[c]; a = s.rng.normal(0, wob); dy = s.rng.normal(0, wob * .6); sc = 1 + s.rng.normal(0, wob)
            for q in st:
                q = (np.asarray(q, float) - (fw / 2, .5)) * sc; q = q @ np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]]) + (fw / 2, .5 + dy); s.stroke((q + (x - total / 2, -.5)) * size, w, col, M)
            x += fw + gap
_arc = lambda cx, cy, rx, ry, a, b, n=7: [(cx + rx * math.cos(math.radians(t)), cy + ry * math.sin(math.radians(t))) for t in np.linspace(a, b, n)]
FONT = {'A': (.72, [[(0, 0), (.36, 1)], [(.36, 1), (.72, 0)], [(.16, .34), (.58, .34)]]), 'D': (.62, [[(0, 0), (0, 1)], _arc(0, .5, .62, .5, 90, -90)]), 'G': (.70, [_arc(.38, .5, .38, .5, 50, 320, 9), [(.40, .44), (.70, .44), (.68, .12)]]),
        'I': (.05, [[(.02, 0), (.02, 1)]]), 'N': (.66, [[(0, 0), (0, 1)], [(0, 1), (.66, 0)], [(.66, 0), (.66, 1)]]), 'O': (.72, [_arc(.36, .5, .36, .5, 95, 455, 11)]), 'R': (.60, [[(0, 0), (0, 1)], _arc(0, .74, .55, .26, 90, -90, 6), [(.10, .48), (.60, 0)]]),
        'T': (.66, [[(0, 1), (.66, 1)], [(.33, 1), (.33, 0)]]), ' ': (.28, [])}
def board(o, right, up):
    r, u = Vector(right).normalized(), Vector(up); u = (u - r * u.dot(r)).normalized(); return Matrix.Translation(Vector(o)) @ Matrix((r, u, r.cross(u))).transposed().to_4x4()
def turn(piv, deg, axis): return Matrix.Translation(Vector(piv)) @ Matrix.Rotation(math.radians(deg), 4, axis) @ Matrix.Translation(-Vector(piv))
def straw(k, n=30, seed=5):
    r = np.random.default_rng(seed)
    for i in range(n):
        c = r.normal(0, 1, 2) * A(.05, .075) + (A(.30, .70) if i < n / 2 else A(-.30, -.60)); a = r.random() * 6.3; l = .06 + r.random() * .06; d = A(math.cos(a), math.sin(a)); q = A(-d[1], d[0]) * .0065; h = FL + .004; c = np.clip(c, (-.40, -.84), (.40, .84))
        p = lambda u, v, z: (*(c + d * l * u + q * v), z); k.put([p(-1, -1, h), p(-1, 1, h), p(0, 1.2, h + .012 + r.random() * .02), p(0, -1.2, h + .012 + r.random() * .02), p(1, 0, h + .004)], [(0, 3, 2, 1), (3, 4, 2)], 'straw', 'D9B45C')

# ---------- A: third-hand ----------
A_ = dict(green='8A988B', green2='A2A68F', iron='6B5550', dark='4A3B47', plank='A98260', plank2='8D735F', rope='D9C39A', brass='D9A441', sheet='B9AE98', broom='C79F68', steel='9D98A2')
def cage_a(k):
    c = A_; G, r = c['green'], .0165; x_, y_ = hx - .030, hy - .030; z1 = H - .030
    for x, col in ((-.36, c['plank2']), (.36, c['plank'])): k.box((x, 0, .0225), (.095, L - .04, .045), 'wood', col, .012)
    # floor: planks, one snapped with a hole left in it, one odd board laid over
    n = 6; w = (W - .10) / n
    for i in range(n):
        x = -hx + .05 + w * (i + .5); col = c[('plank', 'plank2', 'plank', 'plank', 'plank2', 'plank')[i]]; z = FL - .020 - (.004 if i % 2 else 0)
        if i == 4: k.beam((x, -.93, z), (x, -.46, z), w - .012, .038, 'wood', col, .008, jag=.13); k.beam((x, .93, z), (x + .012, -.16, z - .010), w - .012, .038, 'wood', col, .008, jag=.13)
        else: k.box((x, 0, z), (w - .010, L - .10, .038), 'wood', col, .008)
    zs = .095
    for s in (1, -1): k.box((s * x_, 0, zs), (.060, L, .090), 'paint', G, .014); k.box((0, s * y_, zs), (W - .11, .060, .090), 'paint', G, .014)
    # posts: one is a bare rusty replacement
    for x in (1, -1):
        for y in (1, -1): b = (x, y) == (1, 1); k.box((x * x_, y * y_, (.12 + H) / 2), (.058, .058, H - .14), 'iron' if b else 'paint', c['iron'] if b else G, .013, 2)
    for s in (1, -1): k.box((0, s * y_, z1), (W - .11, .056, .058), 'paint', G, .014, 2)
    k.box((-x_, 0, z1), (.058, L, .060), 'paint', G, .014, 2)
    # the right-hand top rail has come out of its corner, and is tied back on
    k.beam((x_ + .018, -hy - .035, z1 + .030), (x_, hy, z1), .058, .060, 'paint', G, .014, 2); k.wrap((x_ + .004, -y_, z1 - .105), (x_ + .010, -y_, z1 - .030), .062, .062, .0125, 3.5, 'rope', c['rope'])
    k.wrap((x_ + .016, -y_ - .032, z1 + .028), (x_ + .012, -y_ + .055, z1 + .024), .062, .066, .0125, 3, 'rope', c['rope'], tail=.10)
    # corner plates, the ones that are left
    for x, y, z in ((-1, -1, 1), (-1, 1, 1), (-1, -1, 0), (1, 1, 0)):
        zz = H - .055 if z else .100; k.box((x * (hx - .032), y * (hy - .032), zz), (.078, .078, .105), 'iron', c['dark'], .014); k.dome((x * (hx + .005), y * (hy - .034), zz), (x, 0, 0), .015, 'iron', c['steel']); k.dome((x * (hx - .034), y * (hy + .005), zz), (0, y, 0), .015, 'iron', c['steel'])
    lo, hi = FL + .02, H - .05; I = c['iron']
    # right side: bars shouldered outwards, a broom for one, a rope laced across the hole where one is gone
    X = x_; side = {-.80: (.0, 0), -.645: None, -.49: (.035, .01), -.335: 'broom', -.18: (.085, -.02), -.025: (.105, .015), .13: (.070, .03), .285: (.02, .0), .595: (0, .02), .75: (0, -.05)}
    for y, b in side.items():
        if b == 'broom':
            k.tube([(X + .040, y - .035, lo - .035), (X + .030, y + .035, H + .035)], .0195, 'wood', c['broom'], 8)
            k.beam((X + .030, y - .125, H + .060), (X + .030, y + .205, H + .074), .052, .062, 'wood', 'A8553F', .014, 2)
            k.slab([(-.150, 0), (.150, 0), (.205, .125), (.12, .105), (.06, .135), (-.02, .11), (-.09, .13), (-.185, .105)], .058, 'straw', 'D3A052', board((X + .030, y + .040, H + .088), (0, 1, .042), (0, 0, 1)), .014)
            for z, h in ((lo + .035, .045), (hi - .02, .045)): k.wrap((X + .018, y - .03 * (z < .5) + .03 * (z > .5), z - h / 2), (X + .018, y - .03 * (z < .5) + .03 * (z > .5), z + h / 2), .070, .050, .0095, 3, 'rope', c['rope'])
        elif b: k.bar((X, y, lo), (X, y, hi), r, 'iron', I, (b[0], b[1], 0), .52)
        elif b is None:
            k.part('Bar1', (X, y - .01, hi)); k.bar((X, y - .01, hi), (X + .030, y + .055, lo + .075), r, 'iron', I, (.02, .0, 0)); k.part('Cage')
    a, b = .285, .595; P = []
    for i in range(8): z = .30 + i * .108; P += [(X + .022, (a, b)[i % 2] + (-.02, .02)[i % 2], z), (X - .020, (a, b)[i % 2] + (-.014, .014)[i % 2], z + .035)]
    k.tube(P, .0120, 'rope', c['rope'], 4)
    # left side: one bar is a length of water pipe, one is loose
    side = [(-.80, 0, 0), (-.63, -.03, .02), (-.46, 0, 0), (-.29, -.06, -.03), (-.12, 9, 0), (.05, -.05, .02), (.22, 0, 0), (.39, 8, 0), (.56, -.02, .05), (.76, 0, 0)]
    for y, b, d in side:
        if b == 9: k.tube([(-X, y, lo - .02), (-X, y, hi + .01)], .026, 'iron', c['steel'], 9); [k.tube([(-X, y, z), (-X, y, z + .05)], .034, 'iron', c['steel'], 9) for z in (lo + .01, .70, hi - .055)]
        elif b == 8: k.part('Bar2', (-X, y, hi)); k.bar((-X, y, hi), (-X - .03, y - .05, lo + .05), r, 'iron', I, (0, .02, 0)); k.part('Cage')
        else: k.bar((-X, y, lo), (-X, y, hi), r, 'iron', I, (b, d, 0))
    for x, b in ((-.38, 0), (-.23, .03), (-.07, 0), (.10, .07), (.24, 0), (.38, 0)): k.bar((x, y_, lo), (x, y_, hi), r, 'iron', I, (b, b, 0))
    hatch_frame(k, z1, r, I, 'paint', c['green2'])
    # what it was before: a goat pen. And what it is now
    k.M = turn((hx, .70, .30), -4, 'X'); M = board((hx + .028, .665, .335), (0, 1, 0), (0, 0, 1)); k.slab([(-.285, -.125), (.275, -.13), (.285, .115), (.10, .125), (-.28, .12)], .020, 'sheet', c['sheet'], M, .006)
    for x, y in ((-.255, .09), (.255, .085), (.25, -.10), (-.25, -.095)): k.dome(M @ Vector((x, y, .009)), (1, 0, 0), .012, 'iron', c['dark'])
    U = M @ Matrix.Translation((0, 0, .0125)); k.text('GOAT', .080, .017, '8E8579', U @ Matrix.Translation((-.065, .052, 0)), 0, .22); k.stroke([(-.235, .035), (-.06, .058), (.115, .066)], .016, '7E3A34', U @ Matrix.Translation((0, 0, .003)))
    k.text('DOG', .098, .021, '7E3A34', U @ Matrix.Translation((.055, -.058, .001)), .09, .26); k.M = Matrix.Identity(4)
    straps(k, x_, c['dark']); straw(k, 22)
    # ---- door: outside the frame, hung from one good hinge, its free corner dropping ----
    dw, z0, zt = .990, .205, 1.115; y = -hy - .026; F = .050; hp = (dw / 2 - .01, y, 1.045); k.M = turn(hp, -4.8, 'Y'); k.part('Door', (dw / 2 + .005, y, 0)); D = c['green2']
    for s in (1, -1): k.box((s * (dw / 2 - F / 2), y, (z0 + zt) / 2), (F, .046, zt - z0), 'paint', D, .013)
    for z in (z0 + F / 2, zt - F / 2): k.box((0, y, z), (dw - 2 * F + .006, .044, F), 'paint', D, .013, 2)
    a, b = z0 + F - .01, zt - F + .01    # bars its face has pushed apart
    for x0, x1, bw, d in ((-.375, -.415, -.01, 0), (-.270, -.350, -.03, -.01), (-.140, -.255, -.075, -.05), (.020, .085, .085, -.05), (.185, .225, .050, -.02), (.345, .350, .01, 0)): k.bar((x0, y, a), (x1, y, b), r, 'iron', I, (bw, d, 0), .70, .32, 12)
    for q in (0, 1): k.tube([(-.232 + q * .010, y - .012, .508 - q * .026), (-.214, y - .040, .502 - q * .026), (-.13, y - .066, .488 - q * .020), (.0, y - .066, .490 - q * .026), (.088, y - .040, .504 - q * .024), (.106, y - .012, .508 - q * .024)], .0120, 'rope', c['rope'], 4)     # tied across, so it cannot do it again
    for x in (-.198, .070): k.wrap((x, y - .008, .462), (x, y - .008, .528), .040, .040, .0125, 1.75, 'rope', c['rope'])
    k.box((-dw / 2 + .130, y - .012, .640), (.250, .040, .085), 'iron', c['dark'], .012)
    k.box((dw / 2 - .070, y - .030, 1.045), (.200, .016, .056), 'iron', c['dark'], .007); [k.dome((dw / 2 - q, y - .037, 1.045), (0, -1, 0), .014, 'iron', c['steel']) for q in (.04, .125)]
    for x in (-dw / 2 + .055, -dw / 2 + .200): k.box((x, y - .042, .640), (.036, .040, .066), 'iron', c['iron'], .009)
    k.part('Bolt', (0, y - .044, .64), 'Door'); k.tube([(-dw / 2 - .062, y - .044, .640), (-dw / 2 + .10, y - .044, .640), (-dw / 2 + .27, y - .046, .632)], .0190, 'bright', 'ABA6AA', 8); q = -dw / 2 + .150
    k.tube([(q, y - .044, .64), (q, y - .100, .628), (q, y - .112, .600)], .0135, 'bright', 'ABA6AA', 6); k.tube([(q, y - .110, .612), (q, y - .114, .520)], [.0225, .0250], 'plastic', '98493F', 8); k.M = Matrix.Identity(4); k.part('Cage')
    k.tube([(dw / 2 + .018, y + .008, 1.000), (dw / 2 + .018, y + .008, 1.090)], .020, 'iron', c['dark'], 8)
    k.wrap((dw / 2 + .010, y + .020, .285), (dw / 2 + .010, y + .020, .350), .105, .105, .0080, 3.5, 'iron', c['steel'], tail=-.05)   # wire for the lower hinge
    k.box((-dw / 2 - .032, y + .000, .575), (.052, .070, .090), 'iron', c['dark'], .010)      # keeper on the post
    # ---- a heavy chain, a tiny padlock ----
    p = (-dw / 2 - .030, y - .050, .545); k.part('Lock', p); e = (-dw / 2 + .078, y - .052, .505); k.chain([p, (-dw / 2 - .012, y - .062, .430), (-dw / 2 + .045, y - .062, .418), e], .0105, '9A9499'); k.tube([e, (e[0] + .012, y - .02, .53), (e[0] + .012, y + .01, .53)], .0105, 'iron', c['steel'], 5)
    m = A(-dw / 2 + .022, y - .076, .362); k.tube([m + A(math.cos(t) * .021, 0, .010 + math.sin(t) * .044) for t in np.linspace(0, math.pi, 8)], .0075, 'bright', 'BDB8B8', 6); k.box(m - A(0, 0, .018), (.074, .032, .064), 'brass', c['brass'], .011, 2)
    k.dome(m + A(0, -.0165, -.012), (0, -1, 0), .0095, 'ink', c['dark'], 6, .1); k.box(m + A(0, -.0165, -.029), (.007, .003, .024), 'ink', c['dark'], .001); k.part('Cage')
    # ---- hatch: a dented tin lid with a wire handle ----
    k.part('Hatch', (0, -HF + HL / 2 + .012, H + .012)); o = [(-.245, -.215), (.0, -.225), (.245, -.21), (.25, .02), (.24, .215), (-.24, .215), (-.255, .0)]; k.slab(o, .020, 'sheet', 'C9B27C', board((0, -HF, H + .018), (1, .03, .015), (0, 1, 0)), .007)
    for q in (-.10, .10): k.box((q, -HF, H + .030), (.036, .34, .012), 'sheet', 'C9B27C', .005)
    k.tube([(-.075, -HF - .165, H + .024), (-.070, -HF - .185, H + .075), (.060, -HF - .190, H + .080), (.075, -HF - .165, H + .024)], .0105, 'iron', c['dark'], 6); k.tube([(-.20, -HF + .222, H + .012), (.20, -HF + .222, H + .016)], .013, 'iron', c['dark'], 7); k.part('Cage')

HF, HW, HL = .42, .46, .42
def hatch_frame(k, z, r, I, kind, col, xs=(-.40, -.27, -.13, .01, .14, .27, .40)):
    y0, y1 = -HF - HL / 2, -HF + HL / 2
    for i, x in enumerate(xs):
        j = (.02, -.01, .025, 0, -.02, .015, -.01)[i % 7]
        if abs(x) < HW / 2: k.bar((x, y1, z), (x + j, hy - .05, z), r, 'iron', I, (0, 0, -.03 if i == 3 else 0))
        else: k.bar((x, -hy + .05, z), (x + j, hy - .05, z), r, 'iron', I, (0, 0, -.02))
    for y in (y0, y1): k.box((0, y, z), (W - .10, .046, .046), kind, col, .010)
    for s in (1, -1): k.box((s * (HW / 2 + .010), -HF, z + .004), (.044, HL, .046), kind, col, .010)
def straps(k, x, col):
    """Eyes on both sides that the two straps hook into."""
    k.eyes = []
    for y in (-.62, .52):
        for s in (1, -1): k.tube([(s * (x + .020), y - .045, .10), (s * (x + .075), y - .035, .105), (s * (x + .088), y, .107), (s * (x + .075), y + .035, .105), (s * (x + .020), y + .045, .10)], .0135, 'iron', col, 6); k.eyes.append((s * (x + .075), y, .107))
def warp_a(P):
    P = P.copy(); x, y, z = P.T; t = np.clip(z / H, 0, None); lean = .088 - .034 * y; k = np.clip(t, 0, 1.2)
    return np.stack([x + lean * k, y - .030 * k + .012 * x * k, z - .030 * (1 - y * y).clip(0) * k ** 2 * (x > 0) * (np.abs(x) / hx) + .010 * x * k], 1)

# ---------- B: home-made ----------
B_ = dict(pine='D3BC99', pine2='BC9C76', grey='A39284', mint='86A99B', rebar='70503F', tape='B3AEB8', wire='C4BDBC', trolley='A5A1AC', handle='AC574A', lid='7E9DB0', cream='E8DCC4', cable='5E5A86', bungee='D8A93A', tie='E4DCCB', dark='4A3B47', paint='7E3A34')
def cage_b(k):
    c = B_; r = .0160; X = hx - .045; Y = hy - .050; R = c['rebar']
    def nail(p, n): k.dome(p, n, .0125, 'iron', c['dark'], 5, .5)
    # a pallet for a floor
    for x in (-.42, 0, .42): k.box((x, 0, .038), (.085, L - .06, .076), 'wood', c['grey'], .012)
    ws = [.20, .17, .21, .16, .20, .15, .21, .18]; y = -hy + .03; gap = (L - .06 - sum(ws)) / 7; cs = ('grey', 'pine2', 'grey', 'grey', 'pine', 'grey', 'mint', 'grey')
    for i, w in enumerate(ws): k.box((k.rng.normal(0, .006), y + w / 2, FL - .020), (W - .02 + k.rng.normal(0, .015), w, .040), 'wood', c[cs[i]], .010, 1, Matrix.Rotation(k.rng.normal(0, .012), 3, 'Z')); y += w + gap
    # four posts that never matched, each cut wherever the saw stopped
    for sx, sy, h, col, w, dx, dy in ((-1, -1, 1.335, 'pine', .080, -.012, .01), (1, -1, 1.235, 'grey', .092, .020, -.015), (-1, 1, 1.21, 'mint', .078, .0, .02), (1, 1, 1.30, 'pine2', .080, -.02, .0)): k.beam((sx * X, sy * Y, FL - .01), (sx * X + dx, sy * Y + dy, h), w, .078, 'wood', c[col], .013, 2)
    # rails nailed on the outside, running past the corners
    o = hx + .012
    rails = [((o, -1.055, .165), (o, 1.02, .175), .100, 'pine'), ((o + .008, -1.10, 1.135), (o, 1.045, 1.075), .105, 'pine2'), ((-o, -1.03, .175), (-o, 1.06, .165), .100, 'grey'), ((-o, -1.07, 1.09), (-o, .22, 1.12), .100, 'pine'), ((-o - .040, .02, 1.075), (-o - .036, 1.07, 1.09), .100, 'mint')]
    for a, b, w, col in rails: k.beam(a, b, w, .044, 'wood', c[col], .012, 2, side=(0, 0, 1))
    k.beam((-.60, hy + .010, 1.10), (.60, hy + .010, 1.125), .100, .042, 'wood', c['grey'], .012, 2, side=(0, 0, 1)); k.beam((-.62, -hy + .018, 1.170), (.63, -hy + .018, 1.110), .095, .042, 'wood', c['pine'], .012, 2, side=(0, 0, 1)); k.beam((-.55, -hy + .018, .165), (.55, -hy + .018, .16), .095, .042, 'wood', c['pine2'], .012, 1, side=(0, 0, 1))
    for s in (1, -1):
        for y, z in ((-.955, 1.10), (.945, 1.10), (-.955, .17), (.945, .17)): nail((s * (o + (.032 if not (s < 0 and y > 0 and z > 1) else .066)), y, z + .015), (s, 0, 0)); nail((s * (o + (.032 if not (s < 0 and y > 0 and z > 1) else .066)), y + .03, z - .02), (s, 0, 0))
    # rebar, pushed through and left long
    x = hx - .034
    for y, t, dy, b in ((-.80, .10, .03, 0), (-.66, .03, -.02, .02), (-.47, .13, .04, .05), (-.33, .05, -.03, .03), (-.13, .02, .02, .06), (.02, .15, -.04, .02), (.44, .04, .05, 0), (.60, .11, 0, 0), (.80, .06, -.03, 0)): k.bar((x, y, .11), (x + .004, y + dy, 1.16 + t), r, 'iron', R, (b, 0, 0))
    for y, t, dy, b in ((-.78, .06, -.03, 0), (-.60, .12, .02, -.02), (-.45, .02, .03, -.05), (-.08, .09, .03, -.02), (.08, .04, -.02, 0), (.27, .12, .03, 0), (.42, .02, .05, 0), (.62, .07, -.03, 0), (.79, .03, .02, 0)): k.bar((-x, y, .11), (-x, y + dy, 1.16 + t), r, 'iron', R, (b, 0, 0))
    # one snapped and taped back together, loose
    k.part('Bar1', (-x, -.27, 1.13)); k.tube([(-x, -.27, 1.19), (-x - .03, -.285, .66), (-x - .005, -.245, .15)], r, 'iron', R); k.tube([(-x - .029, -.284, .58), (-x - .032, -.284, .66), (-x - .029, -.284, .74)], (.026, .030, .026), 'tape', c['tape'], 8); k.part('Cage')
    k.part('Bar2', (x, .22, 1.13)); k.tube([(x, .22, 1.20), (x + .012, .30, .16)], r, 'iron', R); k.part('Cage')
    wire_patch(k, board((x + .024, .205, .665), (0, 1, .05), (0, 0, 1)), .40, .60, c['wire'])
    for a, b, col, w in (((-.53, hy + .008, .36), (.55, hy + .008, .33), 'grey', .12), ((-.55, hy + .008, .55), (.53, hy + .008, .585), 'pine2', .105), ((-.54, hy + .008, .80), (.56, hy + .008, .765), 'grey', .125), ((-.55, hy + .008, .96), (.54, hy + .008, .985), 'grey', .095)): k.beam(a, b, w, .032, 'wood', c[col], .009, 1, side=(0, 0, 1))
    k.beam((-hx - .036, -.22, .235), (-hx - .036, .86, .52), .105, .030, 'wood', c['grey'], .009, 1, side=(0, 0, 1))
    hatch_frame(k, 1.150, r, R, 'wood', c['pine'], (-.42, -.29, -.12, .03, .17, .30, .42))
    # what is written on it
    k.M = turn((o + .03, -.35, .33), -3.5, 'X'); M = board((o + .040, -.40, .315), (0, 1, 0), (0, 0, 1)); k.slab([(-.50, -.10), (.47, -.105), (.505, -.02), (.485, .10), (-.49, .105)], .030, 'wood', c['cream'], M, .009); U = M @ Matrix.Translation((0, 0, .0175)); k.text('NOT A TIGAR', .118, .024, c['paint'], U, .07, .24)
    for q in (-.47, .455): nail(M @ Vector((q, .055, .014)), (1, 0, 0)); nail(M @ Vector((q, -.06, .014)), (1, 0, 0))
    k.M = Matrix.Identity(4); straps(k, hx - .010, c['dark']); straw(k, 26)
    # tape where the nails ran out
    k.box((X + .030, -Y - .008, 1.115), (.125, .125, .055), 'tape', c['tape'], .012); k.box((X + .024, -Y - .010, 1.175), (.112, .112, .050), 'tape', c['tape'], .012, 1, Matrix.Rotation(.16, 3, 'X')); k.box((-o - .022, .115, 1.103), (.105, .070, .118), 'tape', c['tape'], .012)
    # ---- door: the side of a shopping trolley, on cable ties ----
    y = -hy - .045; k.M = turn((.47, y, .95), -2.0, 'Y'); k.part('Door', (.500, y, 0)); T = c['trolley']; tl, tr, br, bl = A(-.475, y, 1.055), A(.475, y, 1.055), A(.462, y, .225), A(-.375, y, .225)
    rim = smooth_path([tl + A(.03, 0, 0), tr - A(.03, 0, 0)], 2).tolist() + [tr - A(0, 0, .03), br + A(0, 0, .03), br - A(.03, 0, 0), bl + A(.03, 0, 0), bl + A(-.006, 0, .03), tl - A(0, 0, .03)]; k.tube(rim, .0175, 'iron', T, 7, True)
    n = 9
    for i in range(1, n):
        f = i / n; a, b = bl + (br - bl) * f, tl + (tr - tl) * f; q = b[0]; push = np.sign(q + .01) * .050 * math.exp(-(q / .17) ** 2); k.bar(a, b, .0105, 'iron', T, (push, -.055 * math.exp(-(q / .25) ** 2), 0), .74, .2, 8, 5)
    for z in (.40, .575): f = (z - .225) / .83; a, b = bl + (tl - bl) * f, br + (tr - br) * f; k.tube([a + A(0, .012, 0), b + A(0, .012, 0)], .0115, 'iron', T, 5)
    k.tube([tl + A(.05, -.030, .030), tr + A(-.05, -.030, .030)], .0270, 'plastic', c['handle'], 9)
    for q in (tl + A(.09, 0, 0), tr - A(.09, 0, 0)): k.box(q + A(0, -.015, .015), (.045, .070, .070), 'plastic', c['dark'], .012)
    w = bl + A(.045, -.010, -.030); k.box(w + A(0, 0, .010), (.050, .060, .050), 'iron', T, .010); k.box(w + A(0, .0, -.045), (.012, .050, .085), 'iron', T, .004); q = w + A(-.030, 0, -.078)
    ring = lambda x, R_: [(x, q[1] + R_ * math.cos(g), q[2] + R_ * math.sin(g)) for g in np.linspace(0, 2 * math.pi, 12, endpoint=False)]; vs = sum([ring(q[0] + dx, R_) for dx, R_ in ((-.018, .040), (-.012, .052), (.012, .052), (.018, .040))], []); k.put(vs, [(i * 12 + j, i * 12 + (j + 1) % 12, (i + 1) * 12 + (j + 1) % 12, (i + 1) * 12 + j) for i in range(3) for j in range(12)] + [tuple(range(12))[::-1], tuple(range(36, 48))], 'plastic', c['dark']); k.dome(A(q[0] - .017, q[1], q[2]), (-1, 0, 0), .018, 'iron', T); k.M = Matrix.Identity(4)
    k.part('Cage')
    for z, a in ((.30, .10), (.62, -.12), (.93, .08)): k.wrap((.500, y + .034, z), (.500, y + .034, z + .030), .105, .125, .0085, 1.75, 'plastic', c['tie']); k.tube([(.545, y - .028, z + .03), (.590, y - .040, z + .045 + a * .2), (.625, y - .030, z + .06 + a * .5)], (.0085, .0075, .005), 'plastic', c['tie'], 4)
    # ---- a bicycle lock and a bungee cord hold it shut ----
    k.part('Bolt', (-.50, y - .02, .66), 'Cage'); p = [(-.545, y + .10, .69), (-.575, y + .02, .70), (-.545, y - .045, .69), (-.44, y - .060, .625), (-.345, y - .045, .640), (-.310, y + .005, .665), (-.340, y + .045, .69), (-.44, y + .115, .70)]; q = [A(*a) for a in p]; m = len(q); cl = [np.array(.5 * (2 * q[i] + (q[(i + 1) % m] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[(i + 1) % m] - q[(i + 2) % m]) * t * t + (3 * q[i] - 3 * q[(i + 1) % m] + q[(i + 2) % m] - q[i - 1]) * t ** 3)) for i in range(m) for t in (0, .5)]; k.tube(cl, .0150, 'plastic', c['cable'], 7, True)
    a, b = A(-.515, y - .064, .672), A(-.400, y - .070, .606); k.tube([a, b], .0285, 'plastic', c['dark'], 9); [k.tube([a + (b - a) * f, a + (b - a) * (f + .11)], .0325, 'brass', 'D9A441', 9) for f in (.22, .45, .68)]
    k.part('Lock', (-.545, y - .035, .865)); a, b = A(-.540, y - .035, .870), A(-.200, y - .050, .800); m = (a + b) / 2 + A(0, -.012, -.014); k.tube(smooth_path([a, m, b], 7), .0135, 'rope', c['bungee'], 6)
    for e, s, d in ((a, -1, .125), (b, 1, .045)): k.tube([e, e + A(s * .020, -.004, 0), e + A(s * .034, .016, .004), e + A(s * .034, d - .015, .004), e + A(s * .022, d, 0), e + A(-s * .010, d, 0)], .0085, 'iron', c['dark'], 5)
    k.part('Cage')
    # ---- hatch: a cooler lid ----
    z = 1.205; k.part('Hatch', (0, -HF + HL / 2 + .012, z - .02)); rr = lambda a, b, r_: [(sx * (a - r_) + r_ * math.cos(math.radians(g)), sy * (b - r_) + r_ * math.sin(math.radians(g))) for sx, sy, g0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for g in (g0, g0 + 45, g0 + 90)]
    M = board((.004, -HF, z), (1, .05, 0), (0, 1, 0)); k.slab(rr(.275, .235, .06), .058, 'plastic', c['cream'], M, .016); k.slab(rr(.215, .175, .045), .026, 'plastic', c['lid'], M @ Matrix.Translation((0, 0, .034)), .009)
    k.tube([(-.075, -HF - .225, z + .010), (-.055, -HF - .275, z + .012), (.055, -HF - .278, z + .012), (.075, -HF - .225, z + .010)], .0110, 'rope', B_['bungee'], 6)
    for q in (-.15, .15): k.box((q, -HF + .235, z + .002), (.055, .110, .074), 'tape', c['tape'], .010)
    k.part('Cage')
def wire_patch(k, M, w, h, col):
    """Chicken wire: a few big six-sided holes, its edges left ragged."""
    s = .058; dx, dy = s * math.sqrt(3), s * 1.5; E = set(); key = lambda p: (round(p[0], 4), round(p[1], 4))
    for j in range(int(h / dy) + 1):
        for i in range(int(w / dx) + 1):
            cx, cy = -w / 2 + (i + .5 * (j % 2)) * dx, -h / 2 + j * dy; q = [key((cx + s * math.cos(math.radians(60 * t + 30)), cy + s * math.sin(math.radians(60 * t + 30)))) for t in range(6)]
            for t in range(6): E.add(tuple(sorted((q[t], q[(t + 1) % 6]))))
    f = lambda p: np.array(M @ Vector((p[0] * 1.0, p[1], .012 * math.sin(p[0] * 19 + p[1] * 7) + (.05 * max(0, p[0] + p[1] - .36)))))
    for a, b in sorted(E): k.tube([f(a), f(b)], .0076, 'plastic', col, 3, cap=False)
def warp_b(P):
    P = P.copy(); x, y, z = P.T; k = np.clip(z / H, 0, 1.2); return np.stack([x - (.062 + .030 * y) * k, y + .036 * k - .010 * x * k, z + .010 * y * k - .010 * x * k], 1)

# ---------- build ----------
MAKE = dict(A=(cage_a, warp_a), B=(cage_b, warp_b)); NOW = {}
def build(which, size=2048):
    make, warp = MAKE[which]; k = Kit(); make(k); NOW['which'] = which; bm = k.bm; bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f.verts[0][k.kl] not in (KIND['ink'], KIND['straw'])])
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -.9 and f.calc_center_median().z < FL - .03], context='FACES')   # never seen
    n = {}
    for f in bm.faces: n[k.parts[f[k.gl]][0]] = n.get(k.parts[f[k.gl]][0], 0) + len(f.verts) - 2
    print('COUNT', which, n, sum(n.values()))
    me = bpy.data.meshes.new('Cage'); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('Cage', me); bpy.context.scene.collection.objects.link(o); set_verts(o, warp(verts_of(o)))
    activate(o); m = o.modifiers.new('n', 'WEIGHTED_NORMAL'); m.keep_sharp = True; m.weight = 80; bpy.ops.object.modifier_apply(modifier='n')
    unwrap(o, .0022, 50); share(o); img, nimg = paint(o, size, which); o.data.materials.clear(); o.data.materials.append(material('Cage', img=img, nimg=nimg, rough=.78, spec=.25))
    g = np.empty(len(me.polygons), np.int32); me = o.data; me.attributes['grp'].data.foreach_get('value', g); out = {'Cage': o}; piv = {}
    for i, (name, p, _) in enumerate(k.parts):
        piv[name] = warp(A(*p)[None])[0] if i else np.zeros(3)
        if i: c = o.copy(); c.data = me.copy(); c.name = name; bpy.context.scene.collection.objects.link(c); keep(c, g == i); out[name] = c
    keep(o, g == 0)
    for i, (name, _, par) in enumerate(k.parts):
        c = out[name]; P = verts_of(c); set_verts(c, P - piv[name]); c.shape_key_add(name='Basis'); s = c.shape_key_add(name='Rack'); t = np.clip(P[:, 2] - .06, 0, None) / H; Q = P - piv[name]; Q[:, 0] += RACK[which] * t; Q[:, 2] -= .012 * t * (P[:, 0] / hx); s.data.foreach_set('co', Q.ravel()); s.value = 0
        if i: c.parent = out[par]; c.location = piv[name] - piv[par]
        c['at'] = list(c.location)
        for a in [a.name for a in c.data.attributes if a.name in ('loc', 'half', 'col', 'kind', 'seed', 'grp')]: c.data.attributes.remove(c.data.attributes[a])
    for i, p in enumerate(k.eyes): e = bpy.data.objects.new(f'Strap{i + 1}', None); bpy.context.scene.collection.objects.link(e); e.empty_display_size = .05; e.parent = o; e.location = warp(A(*p)[None])[0]
    return out
def share(o, more=dict(paint=1.6, sheet=1.5, wood=.95, iron=.72, rope=.60, straw=.5, ink=.5, brass=1.6, bright=1.0)):
    """Gives the pieces people look at closely more of the texture, then packs it again."""
    me = o.data; n = len(me.loops); kd = np.empty(len(me.vertices)); me.attributes['kind'].data.foreach_get('value', kd); vi = np.empty(n, np.int32); me.loops.foreach_get('vertex_index', vi); f = np.ones(20)
    for a, b in more.items(): f[KIND[a]] = b
    uv = np.empty(n * 2); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2) * f[np.round(kd[vi]).astype(int)][:, None]; me.uv_layers.active.data.foreach_set('uv', uv.ravel())
    activate(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=.0016); bpy.ops.object.mode_set(mode='OBJECT'); print('PACKED shared pixels', overlap(o), 'px a metre on the frame', round(density(o, 'paint') * 2048))
def density(o, kind):
    me = o.data; me.calc_loop_triangles(); u = me.uv_layers.active.data; k = me.attributes['kind'].data; a = b = 0
    for t in me.loop_triangles:
        if round(k[t.vertices[0]].value) == KIND[kind]: p, q, r = (u[i].uv for i in t.loops); a += abs((q - p).cross(r - p)) / 2; b += t.area
    return math.sqrt(a / b) if b else 0
def keep(o, mask):
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f in bm.faces if not mask[f.index]], context='FACES'); bm.to_mesh(o.data); bm.free()

def move(c, door=0, bolt=0, hatch=0, lock=0, rack=0, rattle=0):
    """door, hatch, rattle in degrees; bolt in metres; lock 0 done up, 1 undone and hanging; rack 0..1."""
    R = math.radians
    for n, o in c.items(): o.data.shape_keys.key_blocks['Rack'].value = rack
    c['Door'].rotation_euler = (0, 0, R(door)); c['Hatch'].rotation_euler = (R(-hatch), 0, 0)
    if NOW['which'] == 'A': c['Bolt'].location.x = c['Bolt']['at'][0] + bolt; c['Lock'].rotation_euler = (0, R(62 * lock), 0)
    else: c['Bolt'].rotation_euler = (0, R(35 * lock), R(-150 * lock)); c['Bolt'].location.z = c['Bolt']['at'][2] - .1 * lock; c['Lock'].rotation_euler = (0, R(74 * lock), 0); c['Lock'].scale = (1 - .35 * lock,) * 3
    for i, n in enumerate(x for x in c if x.startswith('Bar')): c[n].rotation_euler = (R(rattle * (-1) ** i), R(-rattle * .8), 0)

# ---------- paint: flat tones, dry-brushed edges, worn through to rust where hands, paws and weather get at it ----------
def paint(o, size, which):
    me = o.data; nl = len(me.loops); vi = np.empty(nl, np.int32); me.loops.foreach_get('vertex_index', vi)
    def get(n, d, key): a = np.empty(len(me.vertices) * d); me.attributes[n].data.foreach_get(key, a); return a.reshape(-1, d)[vi]
    size *= 2; r = raster(o, size, (get('loc', 3, 'vector'), get('half', 3, 'vector'), get('col', 3, 'vector'), get('kind', 1, 'value'), get('seed', 1, 'value'))); P, N = r['P'], r['N']; q, h, c, kd, sd = r['X']; kd = np.round(kd[:, 0]).astype(int); sd = sd[:, 0]; K = lambda *n: np.isin(kd, [KIND[x] for x in n])
    big, mid, fine = noise(P, 4), noise(P + 3, 13), noise(P + 9, 60); e = np.sort(h - np.abs(q), 1); edge = e[:, 0] + e[:, 1]; boxy = h.max(1) < 5; ht = np.zeros(len(P)); end = h[:, 2] - np.abs(q[:, 2]); tube_ = (h[:, 0] > 5) & (h[:, 2] < 5)
    lim = .010 + np.minimum(.016, np.sort(h, 1)[:, 1] * .30); wear = ss(lim, .008, edge) * boxy; flat = .5 + .5 * ss(-.2, .8, N[:, 2]); c0 = c.copy()
    RU, RD, RP = hexc('80503F'), hexc('5C3D3C'), hexc('A3705A')
    c = c * (1 + (big - .5) * .16 + (sd - .5) * .08)[:, None]
    # painted iron: bleached on top, peeled to rust in a few big patches
    p = K('paint'); c = mix(c, hexc('D3CFB4'), p * ss(.2, 1, N[:, 2]) * .42); lowd = ss(.30, .06, P[:, 2]); f = wear * .24 + mid * .44 + big * .50 + fine * .08 + lowd * .10 + ss(.10, .0, end) * boxy * .13; peel = ss(.795, .835, f) * p
    c = mix(c, hexc('C9CDB6'), ss(.765, .795, f) * p * .75); c = mix(c, RU, peel); c = mix(c, RD, peel * ss(.52, .60, noise(P + 20, 22)) * .8); ht -= peel * .0014
    # bare iron: brown and dull, paler where rubbed
    i = K('iron'); lum = c0.mean(1); c = mix(c, RU, i * ss(.50, .62, mid * .6 + big * .4) * np.where(lum > .5, .55, .75)); c = mix(c, RP, i * ss(.62, .74, mid * .5 + fine * .3 + big * .2) * .55); c = mix(c, RD, i * tube_ * ss(.10, .02, end) * .8); c = mix(c, hexc('B79C90'), i * wear * .45)
    c = mix(c, RD, i * tube_ * (which == 'B') * (np.abs(lum - hexc(B_['rebar']).mean()) < .01) * ss(.55, .85, np.cos(q[:, 2] * 2 * math.pi / .030 + q[:, 0] * 8)) * .55)
    br = K('bright'); c = mix(c, RP, br * ss(.52, .60, mid * .65 + big * .35) * .8); c = mix(c, hexc('CFC9C8'), br * ss(.3, 1, N[:, 2]) * .3)
    # sheet tin
    s_ = K('sheet'); c = mix(c, hexc('DDD2B4'), s_ * ss(.35, .65, big) * .35); ed = np.sort(h[:, :2] - np.abs(q[:, :2]), 1)[:, 0]; c = mix(c, RU, s_ * ss(.70, .73, ss(.035, .0, ed) * .42 + mid * .42 + big * .25) * .95)
    # wood: broad grain along each piece, silvered by the sun, pale on the edges
    w = K('wood'); slb = w & (h[:, 2] > 5) & (h[:, 0] < 5); lz = np.where(boxy, q[:, 2], np.where(slb, q[:, 0], q[:, 2])); gr = noise(np.stack([np.where(slb, q[:, 1], q[:, 0]) * 46 + (noise(P + sd[:, None] * 9, 4) - .5) * 3, lz * 2.6 + sd * 40, np.where(slb, 0, q[:, 1]) * 46 + sd * 9], 1), 1); c = mix(c, c0 * .70, w * ss(.56, .66, gr) * .62); c = mix(c, hexc('E3C79C'), w * (wear * .62 + ss(.34, .24, gr) * .22)); c = mix(c, hexc('BBAA98'), w * ss(.1, 1, N[:, 2]) * .28 * (P[:, 2] > .2))
    c = mix(c, c0 * .62, w * boxy * ss(.05, .0, end) * .35); ht -= w * ss(.56, .66, gr) * .0010
    fl = w & (N[:, 2] > .5) & (P[:, 2] < FL + .02) & (np.abs(P[:, 0]) < hx - .03); near = np.minimum(hx - .07 - np.abs(P[:, 0]), hy - .07 - np.abs(P[:, 1])); c = mix(c, hexc('6A4B40'), fl * np.maximum(ss(.56, .62, big * .75 + mid * .25) * .42, ss(.12, .0, near) * .45))
    rg = np.random.default_rng(3); sc = []
    for cx, cy, a in ((-.14, -.55, 1.35), (.16, -.28, 1.75), (-.20, .22, 1.5)):
        for j in range(4): d = A(math.cos(a), math.sin(a), 0); s1 = A(-d[1], d[0], 0) * (j - 1.5) * .030; l = .10 + rg.random() * .05; o_ = A(cx, cy, FL) + s1 + d * rg.random() * .03; sc.append((smooth_path([o_ - d * l, o_ + s1 * .25, o_ + d * l], 8), .0055 * np.sin(np.linspace(.15, 3.0, 8))))
    I = np.nonzero(fl)[0]; ds = np.full(len(P), .05); ds[I] = paint_strokes(P[I] * A(1, 1, 0) + A(0, 0, FL), sc); s1 = ss(.001, -.001, ds); c = mix(c, hexc('E3BE8C'), s1); ht -= s1 * .002
    # rope twist, tape creases, plastic, brass
    tw = np.cos(q[:, 2] * 2 * math.pi / .030 + np.arctan2(q[:, 1], q[:, 0])); rp = K('rope') & tube_; c = mix(c, c0 * .66, rp * ss(.35, .8, tw) * .75); t = K('tape'); c = mix(c, hexc('D6D0D2'), t * (wear * .8 + ss(.56, .66, noise(np.stack([P[:, 0] * 9, P[:, 1] * 9, P[:, 2] * 60], 1), 1)) * .4)); c = mix(c, c0 * .72, t * ss(.62, .70, mid) * .4)
    pl = K('plastic'); c = mix(c, hexc('EFE4CF'), pl * (wear * .3 + ss(.3, 1, N[:, 2]) * .16)); c = mix(c, hexc('F2CF86'), K('brass') * wear * .8)
    # fake shade: dark inside corners low down, then the road's dust on everything near the ground and lying on top
    st = K('straw'); c = np.where(st[:, None], c0 * (1 + (sd - .5) * .30 + (noise(P * A(1, 60, 6), 1) - .5) * .35)[:, None], c)
    ink = K('ink'); c = np.where(ink[:, None], c0, c); c = mix(c, hexc('BFAE94') if which == 'A' else hexc(B_['cream']), ink * ss(.66, .74, fine * .55 + mid * .45) * .75)
    c = c * np.where(N[:, 2] < -.5, .80, 1)[:, None]; c = mix(c, hexc('CDA27A'), ss(.20, .02, P[:, 2] + (mid - .5) * .12) * .55 * (np.abs(P[:, 0]) > hx - .04) + ss(.55, 1, N[:, 2]) * ss(.48, .62, mid * .5 + big * .5) * .22 * (P[:, 2] > .3))
    s = size; H_ = np.zeros(s * s); H_[r['idx']] = ht; hv = np.zeros(s * s, bool); hv[r['idx']] = True; H_ = H_.reshape(s, s); hv = hv.reshape(s, s); g = lambda ax: (np.roll(H_, -1, ax) - np.roll(H_, 1, ax)) * (np.roll(hv, -1, ax) & np.roll(hv, 1, ax)); n = np.stack([-g(1).ravel()[r['idx']] * 260, -g(0).ravel()[r['idx']] * 260, np.ones(len(P))], 1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    nm = 'cage_' + which; a, b = to_image(nm, r, c, pad=16), to_image(nm + '_n', r, n * .5 + .5, True, 16, (.5, .5, 1))
    for i in (a, b): i.scale(size // 2, size // 2); i.save()
    return a, b
