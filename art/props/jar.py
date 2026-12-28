"""The jar of fun pills, its eight pills and the heaps of them inside it."""
from base import *
import lib

# ---------- the pills: each stands in its own middle, about 2.5 cm, `fine` for the hand, not fine for the heap ----------
def _cap(r, h, n, sign):
    return [(r*math.cos(i*math.pi/2/n), sign*(h+r*math.sin(i*math.pi/2/n))) for i in range(n+1)]
def capsule(fine):
    """Two halves that don't match; one slides over the other."""
    s, n = (20, 5) if fine else (8, 2); r, h = .0088, .0068
    if not fine: q = r*.74; return [lathe([(0, -h-r), (q, -h-q*.86), (r, -h*.8), (r+.0005, 0), (r+.0005, h*.8), (q, h+q*.86), (0, h+r)], 8, (0, 0, 0), (0, 0, 1), ['toy_pink', 'toy_turq'], [0]*3+[1]*3)]
    a = [(0, -h-r)]+[(q, z) for q, z in _cap(r, h, n, -1)[::-1]][1:]+[(r, .0002)]; b = [(r, .0002), (r+.0009, .0002), (r+.0010, .0010)]+[(q+.0010*(1-i/n), z) for i, (q, z) in enumerate(_cap(r, h, n, 1))][:-1]+[(0, h+r+.0004)]
    o = lathe(a+b[1:], s, (0, 0, 0), (0, 0, 1), ['toy_pink', 'toy_turq'], [0]*(len(a)-1)+[1]*(len(b)-1)); P = [o]
    if fine: P.append(ribbon([(-.0012, .0065), (0, .0100), (.0016, .0128)], .0020, lambda a, b, l=0: Vector((a, -.0101-l+max(0, b-.0085)**2*70, b)), 'eye_shine', 3))
    return P
def star(fine):
    if not fine:                                                                         # by hand: thinning the sculpted one this far crumples it
        ring = lambda k, y: [Vector((math.sin(i*math.pi/5)*q*k, y, math.cos(i*math.pi/5)*q*k)) for i in range(10) for q in [(.0130, .0086)[i % 2]]]
        o = kit.grid([ring(.62, -.0060), ring(1, -.0014), ring(.94, .0030), ring(.60, .0060)], 'toy_star', wrap=True, cap=Vector((0, .0062, 0))); f = kit.grid([ring(.62, -.0060)[::-1], [v*.4+Vector((0, -.0038, 0)) for v in ring(.62, -.0060)[::-1]]], 'toy_star', wrap=True, cap=Vector((0, -.0064, 0)))
        for q in (o, f): tint(q, lambda p, n: (1, .86+.18*min(1, math.hypot(p.x, p.z)/.0135), .85+.4*min(1, math.hypot(p.x, p.z)/.012)))
        return [fix(o), f]
    def f(P):
        a = np.arctan2(P[:, 0], P[:, 2]); q = np.hypot(P[:, 0], P[:, 2]); k = np.cos(5*a)*.5+.5
        e = q-(.0078+.0070*k**1.6); return lib.smax(e*.72, np.abs(P[:, 1])-.0062*np.clip(1.12-q/.021, .3, 1), .0065)
    o = sdf(f, (-.019, -.010, -.019), (.019, .010, .019), .00065 if fine else .0009, 620 if fine else 84, 'toy_star'); tint(o, lambda p, n: (1, .86+.18*min(1, math.hypot(p.x, p.z)/.0135), .85+.4*min(1, math.hypot(p.x, p.z)/.012))); P = [o]
    if fine:                                                                            # sugar on it
        t = bvh([o]); r = random.Random(3)
        for i in range(15): a, q = r.uniform(0, 6.28), .0105*r.random()**.6; d = decal(t, (q*math.cos(a), -.03, q*math.sin(a)), (0, 1, 0), (1, 0, 0), blob(.0008, .0008, i, 5), 'eye_shine', 1, .0002); P.append(d)
    return P
def face(fine):
    """A round tablet that looks back at you."""
    r, h = .0128, .0046; s = 26 if fine else 14
    pr = [(0, -h), (r*.80, -h), (r*.95, -h*.7), (r, -h*.2), (r, h*.2), (r*.95, h*.7), (r*.86, h), (r*.80, h*.86), (0, h*.86)] if fine else [(r*.86, -h), (r, 0), (r*.86, h), (0, h)]
    P = [shade(lathe(pr, s, (0, 0, 0), (0, -1, 0), 'toy_lilac'), .86, 1.05)]; F = flat((0, -h*.86-.0002, 0), (1, 0, 0), (0, 0, 1))
    def dot(a, b, w, k, m='toy_plum', l=0): return face_out(mesh([F(a+x, b+y, l) for x, y in blob(w, k, 1, 10 if fine else 4, 0)], [tuple(range(10 if fine else 4))], m, fix=False), F)
    P += [dot(-.0044, .0022, .0023, .0031), dot(.0044, .0026, .0014, .0018)]
    if fine: P += [dot(-.0037, .0034, .0007, .0009, 'eye_shine', .0002), dot(-.0075, -.0022, .0014, .0009, 'toy_pink'), dot(.0078, -.0018, .0014, .0009, 'toy_pink')]
    P.append(ribbon([(-.0050, -.0030), (-.0028, -.0050), (-.0004, -.0036), (.0022, -.0054), (.0054, -.0026)], .0016, F, 'toy_plum', 3 if fine else 1, fine)); return P
def button(fine):
    """Off somebody's shirt."""
    r, h = .0132, .0030; s = 24 if fine else 11
    pr = [(0, -h), (r*.86, -h), (r, -h*.3), (r, h*.5), (r*.93, h*1.05), (r*.82, h*1.0), (r*.72, h*.35), (0, h*.25)] if fine else [(r, -h*.6), (r*.93, h), (r*.72, h*.3), (0, h*.3)]
    o = lathe(pr, s, (0, 0, 0), (0, -1, 0), 'toy_coral'); q = .0036; tint(o, lambda p, n: .82 if math.hypot(p.x, p.z) < r*.76 and p.y < 0 else 1.0); P = [o]
    if fine:
        for x in (-q, q):
            for z in (-q, q): cut(o, lathe([(0, -.02), (.0017, -.02), (.0017, .02), (0, .02)], 9, (x, 0, z), (0, 1, 0), 'toy_coral_d'))
        P += [tube(smooth_path([(-q, .001, -q), (-q*.6, -.0026, -q*.6), (q*.6, -.0026, q*.6), (q, .001, q)], 3), .0010, 'cloth_thread', 5), tube(smooth_path([(q, .001, -q), (q*.5, -.0030, -q*.4), (-q*.6, -.0032, q*.7), (-q, .001, q)], 3), .0010, 'cloth_thread', 5), tube(smooth_path([(q, .000, q), (q*1.5, -.0032, q*1.9), (q*3.1, -.0036, q*2.3), (q*3.9, -.0014, q*3.4)], 3), .0009, 'cloth_thread', 5)]
    else: G = flat((0, -h*.30-.0005, 0), (1, 0, 0), (0, 0, 1)); P += [face_out(mesh([G(x+a, z+b) for a, b in ((-.0016, -.0016), (.0016, -.0016), (.0016, .0016), (-.0016, .0016))], [(0, 1, 2, 3)], 'toy_plum', fix=False), G) for x in (-q, q) for z in (-q, q)]
    return P
def glow(fine):
    """It lights up your palm. There is something in it."""
    s, n = (24, 12) if fine else (10, 5); pr = [(.0118*math.sin(math.pi*i/n)**.8 if 0 < i < n else 0, -.0112*math.cos(math.pi*i/n)) for i in range(n+1)]
    o = lathe(pr, s, (0, 0, 0), (0, 0, 1), 'glow_lime'); tint(o, lambda p, n: (lambda k: (.22+1.0*k, .55+.45*k, .5+1.2*k))(max(0, min(1, .52+.55*n.z-.1*n.y)))); P = [o]; t = bvh([o])
    a0 = -math.pi/2                                                                      # it is curled up, asleep
    for a in ((a0, a0+math.pi) if fine else (a0,)):
        def on(u, v, l=0): d = Vector((math.cos(a+u/.0118), math.sin(a+u/.0118), 0)); h, n, _, _ = t.ray_cast(d*.03+Vector((0, 0, v)), -d); return (h if h else d*.0118+Vector((0, 0, v)))+d*((.00015 if fine else .0007)+l)
        C = [(.0026, .0010), (.0008, .0030), (-.0022, .0024), (-.0036, -.0006), (-.0018, -.0038), (.0018, -.0044), (.0050, -.0026), (.0062, .0008)]
        for k, w in enumerate((.0040, .0036, .0032, .0028, .0022, .0016, .0011) if fine else (.0046, .0038, .0026)): st = 1 if fine else 2; P.append(ribbon(C[k*st:(k+1)*st+1] if (k+1)*st < 8 else C[-2:], w, on, 'toy_green_d', 2 if fine else 1, fine))
    if fine:
        for u, v, w in ((-.0052, .0052, .0008), (.0046, .0058, .0006), (-.0068, .0026, .0005)): d = Vector((math.cos(a0+u/.0118), math.sin(a0+u/.0118), 0)); P.append(decal(t, d*.03+Vector((0, 0, v)), -d, (-d.y, d.x, 0), blob(w, w, 1, 9, 0), 'eye_shine', 1, .0002))
    return P
def egg(fine):
    """Laid by who knows what."""
    s = 20 if fine else 9; n = 11 if fine else 5; pr = []
    for i in range(n+1): t = math.pi*i/n; pr.append((.0098*math.sin(t)*(1+.16*math.cos(t)) if 0 < i < n else 0, -.0138*math.cos(t)))
    o = shade(lathe(pr, s, (0, 0, 0), (0, 0, 1), 'toy_sky'), .84, 1.05); P = [o]; t = bvh([o]); r = random.Random(5)
    for i in range(26 if fine else 6):
        z, a = r.uniform(-.0095, .0115), r.uniform(0, 6.28); d = Vector((math.cos(a), math.sin(a), 0)); w = r.choice((.0006, .0009, .0016))*(1 if fine else 1.5)
        P.append(decal(t, d*.03+Vector((0, 0, z)), -d, (-math.sin(a), math.cos(a), 0), blob(w, w*r.uniform(.8, 1.3), i, 10 if fine else 4, .16), 'toy_plum' if i % 3 else 'toy_lilac_d', 1, .00022))
    return P
def wasp(fine):
    """Long, bent and striped, like something that stings."""
    s = 14 if fine else 6; n = 21 if fine else 8; L = .040; bend = 26; vs = []; fs = []; ix = []
    for i in range(n+1):
        u = i/n; x = (u-.5)*L; e = min(u, 1-u)*L; q = .0070*(math.sqrt(max(0, 1-(1-min(1, e/.0070))**2)) if e < .0070 else 1); c = Vector((x, 0, -bend*x*x)); t = Vector((1, 0, -2*bend*x)).normalized(); up = Vector((0, 1, 0)); b = t.cross(up); q = max(q, .0012)
        vs += [c+up*math.cos(a)*q+b*math.sin(a)*q for a in (2*math.pi*k/s for k in range(s))]
    for i in range(n):
        for k in range(s): fs.append((i*s+k, i*s+(k+1) % s, (i+1)*s+(k+1) % s, (i+1)*s+k)); ix.append(((i+1)//3) % 2 if fine else (i//2) % 2)
    fs += [tuple(range(s))[::-1], tuple(range(n*s, n*s+s))]; ix += [0, ix[-1]]; o = mesh(vs, fs, ['toy_sun', 'toy_plum'], ix); return [move([o], Matrix.Translation((0, 0, .003)))[0]]
def heart(fine):
    """Somebody has already tried this one."""
    def f(P):
        x = np.abs(P[:, 0]); y, z = P[:, 1], P[:, 2]; k = .0068
        lobe = np.sqrt((x-.0059)**2+(y*1.05)**2+(z-.0040)**2)-k-.0004; a = np.array([.0052, 0, .0030]); b = np.array([0, 0, -.0112]); Q = np.stack([x, y*1.05, z], 1); d = b-a; t = np.clip((Q-a) @ d/(d @ d), 0, 1); c = np.sqrt(((Q-a-t[:, None]*d)**2).sum(1))-(.0072+(.0022-.0072)*t)
        return lib.smin(lobe, c, .004)
    o = sdf(f, (-.016, -.010, -.016), (.016, .010, .016), .00065 if fine else .0009, 640 if fine else 110, 'toy_heart'); shade(o, .82, 1.1); g = 12 if fine else 4
    for x, z, r in ((.0132, .0118, .0052), (.0142, .0040, .0050), (.0072, .0158, .0046)): cut(o, lathe([(0, -.03), (r, -.03), (r, .03), (0, .03)], g*2, (x, 0, z), (0, 1, .25), 'toy_heart_in'))   # teeth went through
    P = [o]
    if fine:
        t = bvh([o]); d = decal(t, (-.0076, -.03, .0066), (0, 1, 0), (1, 0, .5), blob(.0023, .0012, 4, 8, .1), 'eye_shine', 2, .0002); P.append(d)
    return P
PILLS = [capsule, star, face, button, glow, egg, wasp, heart]
NAMES = ['two-tone capsule', 'star', 'face', 'button', 'glowing green', 'speckled egg', 'striped', 'bitten heart']

# ---------- the heap ----------
RI, FLOOR, WALL = .0412, .0125, .0940      # the jar inside
def settle(n, seed=4, r=.0112):
    """Drops balls into the jar one by one and lets them come to rest. Lowest first."""
    rnd = np.random.default_rng(seed); X = np.empty((0, 3))
    for i in range(n):
        a, q = rnd.uniform(0, 6.28), rnd.uniform(0, RI-r); X = np.vstack([X, [q*math.cos(a), q*math.sin(a), .15]])
        for _ in range(260):
            X[:, 2] -= .0007
            for _ in range(3):
                d = X[:, None]-X[None]; l = np.linalg.norm(d, axis=2)+np.eye(len(X)); o = np.clip(2*r*.93-l, 0, None)*(1-np.eye(len(X))); X = X+(d/l[..., None]*o[..., None]*.5).sum(1)
                X[:, 2] = np.maximum(X[:, 2], FLOOR+r*.8); e = np.hypot(X[:, 0], X[:, 1]); k = np.minimum(1, (RI-r*.86)/np.maximum(e, 1e-9)); X[:, :2] *= k[:, None]
    return X[np.argsort(X[:, 2])]
def heap(X, name, parent):
    r = random.Random(11); P = []; order = []
    while len(order) < len(X): b = list(range(8)); r.shuffle(b); order += b
    for x, k in zip(X, order):
        o = PILLS[k](False); out = Vector((x[0], x[1], 0)); near = out.length > RI*.45
        # by the glass each lies flat against it, so it is seen from its good side
        M = Matrix.Rotation(math.atan2(out.y, out.x)+math.pi/2, 4, 'Z') @ Matrix.Rotation(R(r.uniform(-22, 22)), 4, 'X') @ Matrix.Rotation(R(r.uniform(0, 360)), 4, 'Y') if near else Matrix.Rotation(r.uniform(0, 6.28), 4, 'Z') @ Matrix.Rotation(R(r.uniform(-115, -60)), 4, 'X')
        move(o, Matrix.Translation(Vector(x)) @ M); P += o
    for o in P:                                                                         # nothing through the glass
        for v in o.data.vertices:
            q = math.hypot(v.co.x, v.co.y)
            if q > RI: v.co.x *= RI/q; v.co.y *= RI/q
            v.co.z = max(v.co.z, FLOOR)
    if len(X) > 20:                                                                     # a dark middle: a gap between pills is shadow, and nothing behind it is needed
        top = X[:, 2].max(); P.append(lathe([(.0275, FLOOR+.001), (.0275, top-.016), (.018, top-.010), (0, top-.009)], 9, (0, 0, 0), (0, 0, 1), 'toy_deep'))
    o = part(name, P, (0, 0, 0), parent); seen_only(o, [parent]); return o
def seen_only(o, solid):
    """Takes out every face nobody can see from any side: buried in the heap, against the tape, behind the glass's thick parts."""
    from mathutils.bvhtree import BVHTree
    vs, fs = [], []
    for m in [o]+solid: b = len(vs); vs += [v.co.copy() for v in m.data.vertices]; fs += [tuple(b+i for i in p.vertices) for p in m.data.polygons]
    t = BVHTree.FromPolygons(vs, fs); D = [Vector((math.cos(a)*math.cos(e), math.sin(a)*math.cos(e), math.sin(e))) for e in (R(-25), R(0), R(25), R(50), R(75)) for a in (2*math.pi*k/16+e for k in range(16))]
    bm = bmesh.new(); bm.from_mesh(o.data); gone = []
    for f in bm.faces:
        if f.calc_area() > 1e-4: continue                                                # the dark middle stays whole
        c = f.calc_center_median(); n = f.normal; pts = [c]+[c.lerp(v.co, .85) for v in f.verts]
        if sum(d.dot(n) > .05 and t.ray_cast(q+n*.00012, d)[0] is None for q in pts for d in D) < 21: gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context='FACES'); bm.to_mesh(o.data); bm.free(); return o
def halve(o, n, rings, first=0):
    """Every second corner out of the given rings of a lathe: fewer triangles where nobody looks. first: 1 if the lathe starts in a point."""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); m = {bm.verts[first+q*n+i]: bm.verts[first+q*n+i-1] for q in rings for i in range(1, n, 2)}; bmesh.ops.weld_verts(bm, targetmap=m); bm.to_mesh(o.data); bm.free(); return o

def quarter(o):
    """The groove in the middle of the lid: 16 sides are plenty."""
    bm = bmesh.new(); bm.from_mesh(o.data); V = [v for v in bm.verts if .020 < math.hypot(v.co.x, v.co.y) < .0252]; m = {}; k = lambda v: round(math.atan2(v.co.y, v.co.x)/(2*math.pi/32)) % 32
    for v in V:
        if k(v) % 2: m[v] = min((w for w in V if k(w) == (k(v)-1) % 32), key=lambda w: abs(math.hypot(w.co.x, w.co.y)-math.hypot(v.co.x, v.co.y)))
    bmesh.ops.weld_verts(bm, targetmap=m); bm.to_mesh(o.data); bm.free()

# ---------- the jar ----------
RO = .0440
def shell(mat='glass'):
    return lathe([(RO, .0110), (RO, .0935)], 32, (0, 0, 0), (0, 0, 1), mat)
def label():
    """A torn scrap of masking tape, put on in a hurry, and the marker nobody will own up to."""
    r = random.Random(8); F = round_(RO, .0490, -5, .001, 0, .0006); H = .0190; P = []
    rows = [(-H+2*H*i/7, -.0325-r.uniform(0, .0032)*(1 if i % 2 else -.3), .0325+r.uniform(0, .0034)*(-.4 if i % 2 else 1)) for i in range(8)]
    P.append(sheet(rows, F, 'cloth_tape', 7)); P.append(sheet([(b*1.0+(.0011 if b > 0 else -.0011 if i == 0 else 0), a0-.0011, a1+.0012) for i, (b, a0, a1) in enumerate(rows)], round_(RO, .0490, -5, .001, 0, .0002), 'cloth_tape_edge', 7))
    G = round_(RO, .0490, -5, .001, 0, .0008); K = round_(RO, .0490, -5, .001, 0, .0010)
    for q in ([(-.028, .0125), (-.025, .0175)], [(.0270, -.0180), (.0295, -.0100)], [(-.0315, -.0050), (-.0285, -.0062)]): P.append(ribbon(q, .0009, G, 'cloth_tape_edge'))   # creases
    P += scrawl('FUN', K, (-.0285, .0018), .0146, .0103, .0034, .0031, seed=5, n=3); P += scrawl('PILLS', K, (-.0280, -.0158), .0142, .0091, .0034, .0031, seed=9, n=3)
    c = (.0215, .0098)                                                                   # its face says it all
    P.append(ribbon([(c[0]+.0070*math.cos(t), c[1]+.0068*math.sin(t)) for t in [R(80+i*37) for i in range(11)]], .0017, K, 'toy_ink', 3)); P += [ribbon([(c[0]-.0046, c[1]+.0034), (c[0]-.0014, c[1]+.0004)], .0014, K, 'toy_ink'), ribbon([(c[0]-.0016, c[1]+.0036), (c[0]-.0044, c[1]+.0002)], .0014, K, 'toy_ink'), ribbon([(c[0]+.0026, c[1]+.0030), (c[0]+.0028, c[1]+.0008)], .0019, K, 'toy_ink')]
    P.append(ribbon([(c[0]-.0040, c[1]-.0024), (c[0]-.0008, c[1]-.0044), (c[0]+.0024, c[1]-.0040), (c[0]+.0042, c[1]-.0016)], .0014, K, 'toy_ink')); return P
def shines(r=RO):
    """Light on old glass, painted on."""
    F = round_(r, .0500, 0, 0, 0, .0009); P = []
    for a, b0, b1, w in ((-.98, -.022, .034, .0040), (-1.12, -.004, .030, .0018), (1.16, .008, .034, .0030), (2.5, -.020, .030, .0040)): P.append(ribbon([(a*r, b0), (a*r, (b0+b1)/2), (a*r, b1)], w, F, 'eye_shine', 2))
    return P
def solid_glass():
    """The thick parts, which read as glass from far off: foot, shoulder ring, lip."""
    P = [shade(lathe([(0, .0012), (.034, 0), (.0390, 0), (.0428, .003), (.0442, .0075), (.0438, .0118), (.0405, .0122), (0, .0112)], 32, (0, 0, 0), (0, 0, 1), 'eye_aqua'), .72, 1.08)]; halve(P[0], 32, (0,), 1)
    P.append(shade(lathe([(.0405, .0915), (.0436, .0915), (.0444, .0935), (.0436, .0965), (.0410, .0995), (.0372, .1015), (.0348, .1030), (.0348, .1150), (.0360, .1167), (.0342, .1184), (.0322, .1160), (.0322, .1020), (.0380, .0970), (.0405, .0915)], 32, (0, 0, 0), (0, 0, 1), 'eye_aqua'), .84, 1.08, .091, .104)); halve(P[-1], 32, (0, 10, 11, 12, 13))
    P.append(tube([(.0354*math.cos(t), .0354*math.sin(t), .1062+.0060*i/23) for i in range(24) for t in [i*.5478]], .0014, 'eye_aqua', 3)); return P
def lid():
    """Screwed on and off a thousand times, and dropped. Built round z = 0, its foot."""
    n = 64; prof = ((.0385, 0), (.0416, .0004), (.0418, .0034), (.0406, .0046), (.0406, .0160), (.0400, .0186), (.0376, .0202), (.0340, .0202), (.0322, .0186), (.0250, .0186), (.0243, .0192), (.0232, .0192), (.0225, .0186), (0, .0190))
    o = lathe(prof, n, (0, 0, 0), (0, 0, 1), ['paint_lid_side', 'paint_lid'], [0]*4+[1]*9)
    for i, v in enumerate(o.data.vertices):                                              # ridged for the grip
        q = math.hypot(v.co.x, v.co.y)
        if .0040 < v.co.z < .0165 and q > .0400: k = 1.018 if (i % n) % 4 < 2 else .985; v.co.x *= k; v.co.y *= k
    halve(o, n, (0, 1, 2, 5, 6, 7, 8, 9, 10, 11, 12)); quarter(o); wear = o.data.attributes['Wear']
    for p in o.data.polygons:
        q = math.hypot(p.center.x, p.center.y)
        if q > .0385 and p.center.z > .0165 or p.center.z < .0036:
            for l in p.loop_indices: wear.data[l].value = .5
    tint(o, lambda p, n: 1.14 if .0185 < p.z and .0330 < math.hypot(p.x, p.y) else .88 if p.z < .0050 else 1.0); P = [o]; t = bvh(P); r = random.Random(2)
    for a, w, h in ((-2.05, .0046, .0014), (-1.0, .0062, .0017), (.5, .0070, .0017), (1.9, .0052, .0016), (3.0, .0040, .0013)):       # bare metal along the rim
        d = Vector((math.cos(a), math.sin(a), 0)); P.append(decal(t, d*.06+Vector((0, 0, .040)), -d-Vector((0, 0, 1)), (-d.y, d.x, 0), blob(w, h, int(a*7), 14, .30)[::1], 'steel_bare', 1, .00022))
    for a, z, w, h in ((-1.62, .0024, .0055, .0012), (.8, .0024, .0060, .0012), (2.5, .0022, .0080, .0013), (-2.7, .0024, .0040, .0012)):               # rust at its foot
        d = Vector((math.cos(a), math.sin(a), 0)); P.append(decal(t, d*.06+Vector((0, 0, z)), -d, (-d.y, d.x, 0), blob(w, h, int(a*5), 12, .3), 'steel_rust', 1, .0003))
    for x, y, w, h, q in ((.012, .010, .0050, .0007, .5), (-.010, .004, .0032, .0006, -.3), (.004, -.012, .0040, .0006, .9)): P.append(decal(t, (x, y, .05), (0, 0, -1), (math.cos(q), math.sin(q), 0), blob(w, h, 3, 10, .2), 'steel_bare', 1, .0002))   # scratches
    P.append(lathe([(.0385, .0001), (.0372, .0002), (.0368, .0120), (0, .0120)], 14, (0, 0, 0), (0, 0, 1), 'steel_bare', None, .72))
    for o in P: kit.move_near(o, (.018, -.0370, .0195), .016, (-.0016, .0034, -.0046))   # the dent
    return move(P, Matrix.Translation((0, 0, LID)))
LID = .1020

def build_jar():
    X = settle(46); root = part('jar', solid_glass()+label()+shines(), sharp=40); part('glass', [shell()], parent=root)
    heap(X, 'pills_full', root); heap(X[:24], 'pills_half', root); heap(X[:8], 'pills_low', root)
    part('lid', lid(), (0, 0, LID), root, 40); grip('grip_r', (0, 0, .040), parent=root); grip('grip_l', (0, 0, .040), parent=root); return root

def build_broken():
    """What the jar leaves where it breaks: its foot with teeth of glass, three shards, the lid beside it. Only to look at."""
    n = 18; r = random.Random(7); rad = .0440; lo, hi = .018, .060; T = 2*math.pi; G = ['eye_aqua', 'eye_shine']
    ring = lambda q, z: [Vector((q*math.cos(T*i/n), q*math.sin(T*i/n), z)) for i in range(n)]
    rows = [ring(q, z) for q, z in ((.0005, .005), (.033, .005), (.040, 0), (.0432, .004), (rad, .012))]
    out = [Vector((rad*math.cos(T*i/n), rad*math.sin(T*i/n), r.uniform(lo, hi) if i % 2 else lo+.004)) for i in range(n)]; inn = [Vector((v.x*.88, v.y*.88, v.z+.001)) for v in out]
    foot = kit.grid(rows+[out, inn]+[[Vector((v.x*.86, v.y*.86, v.z)) for v in row] for row in rows[::-1]], G, lambda a, b: 1 if a == len(rows) else 0, wrap=True)
    def shard(seed, w, h, at, turn):
        q = random.Random(seed); pts = [(-w/2, -h*.3), (w*.1, -h/2), (w/2, -h*.1), (w*.22, h/2), (-w*.3, h*.25)]; m = len(pts)
        vs = [Vector((a+q.uniform(-.003, .003), b, .006-8*a*a+k)) for k in (0, .0042) for a, b in pts]
        o = mesh(vs, [tuple(range(m))[::-1], tuple(range(m, 2*m))]+[(i, (i+1) % m, m+(i+1) % m, m+i) for i in range(m)], G, [0, 0]+[1]*m)
        o.data.transform(Matrix.Translation((0, 0, -min(v.co.z for v in o.data.vertices)))); o.data.transform(Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z')); return o
    top = lid(); top = top if isinstance(top, (list, tuple)) else [top]
    kit.move(top, Matrix.Translation((.125, .035, .0165)) @ Matrix.Rotation(R(22), 4, 'X') @ Matrix.Translation((0, 0, -LID)))
    return part('jar_broken', [foot, shard(1, .050, .064, (-.10, .06, 0), .7), shard(2, .038, .046, (.03, -.12, 0), 2.1), shard(3, .032, .030, (-.08, -.09, 0), 4.0), shard(4, .028, .034, (.09, -.06, 0), 5.2), *top], sharp=35)
