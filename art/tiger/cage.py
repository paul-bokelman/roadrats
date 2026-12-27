"""The tiger's cage: painted steel frame, thin bars, plank floor on runners, end door with a sliding bolt, feeding hatch, name boards."""
from lib import *
import bmesh
from mathutils import Matrix, Vector

L, W, H = 2.0, 1.1, 1.2                 # length (forward), width, height to the top of the rim
RED, REDD, YEL, GLD = hexc('CB2A28'), hexc('9E1F24'), hexc('F6B62C'), hexc('F2AE2B')
STEEL, WOOD, WOODD, DARK, CREAM, STRAW = hexc('BDBEBA'), hexc('B9824C'), hexc('8A5A34'), hexc('3B2A30'), hexc('FFECCB'), hexc('F0CC62')
KINDS = dict(red=0, steel=1, gold=2, wood=3, cream=4, dark=5, straw=6, yellow=7, runner=8)
MATS = dict(red=0, wood=0, cream=0, runner=0, straw=0, yellow=0, steel=1, gold=1, dark=0)

CAGE = 'A'      # 'A' (third-hand, the owner's choice 2026-12-26), 'B' (home-made) or 'old' (the red wagon). A and B are in cage_ab.py

class Kit:
    def __init__(s): s.bm = bmesh.new(); s.lay = [s.bm.verts.layers.float_vector.new(n) for n in ('loc', 'half')]; s.kind = s.bm.verts.layers.float.new('kind'); s.seed = s.bm.verts.layers.float.new('seed'); s.grp = s.bm.faces.layers.int.new('grp'); s.n = 0; s.group = 0
    def put(s, vs, fs, kind, half, M=None, loc=None):
        s.n += 1; M = Matrix.Identity(4) if M is None else M; new = []
        for i, v in enumerate(vs):
            q = s.bm.verts.new(M @ Vector(v)); q[s.lay[0]] = Vector(loc[i] if loc is not None else v); q[s.lay[1]] = Vector(half); q[s.kind] = KINDS[kind]; q[s.seed] = s.n * .618 % 1; new.append(q)
        for f in fs:
            try: g = s.bm.faces.new([new[i] for i in f]); g[s.grp] = s.group; g.material_index = MATS[kind]; g.smooth = kind != 'cream'
            except ValueError: pass
    def box(s, c, size, kind, bev=.008, M=None, taper=1.0):
        """Box with cut edges, drawn as if rounded."""
        h = np.asarray(size) / 2; b = min(bev, h.min() * .8); t = bmesh.new(); bmesh.ops.create_cube(t, size=2)
        for v in t.verts: v.co = Vector(np.array(v.co) * h)
        bmesh.ops.bevel(t, geom=list(t.edges), offset=b, segments=1, affect='EDGES', profile=.5); t.verts.index_update()
        T = Matrix.Translation(Vector(c)) @ (M or Matrix.Identity(4)); s.put([tuple(v.co) for v in t.verts], [[v.index for v in f.verts] for f in t.faces], kind, h, T); t.free()
    def rod(s, a, b, r, kind, seg=7, cap=False):
        a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; n = np.linalg.norm(d); d /= n; u = np.cross(d, A(.3, .5, .81)); u /= np.linalg.norm(u); w = np.cross(d, u); vs, loc = [], []
        for p, z in ((a, -n / 2), (b, n / 2)):
            for k in range(seg): g = 2 * math.pi * k / seg; vs.append(p + r * (u * math.cos(g) + w * math.sin(g))); loc.append((math.cos(g) * .2, math.sin(g) * .2, z))
        fs = [(k, (k + 1) % seg, seg + (k + 1) % seg, seg + k) for k in range(seg)]
        if cap: fs += [tuple(range(seg))[::-1], tuple(range(seg, 2 * seg))]
        s.put(vs, fs, kind, (9, 9, n / 2), loc=loc)
    def dome(s, c, n, r, kind, seg=5, h=.55):
        n = np.asarray(n, float); u = np.cross(n, A(.3, .5, .81)); u /= np.linalg.norm(u); w = np.cross(n, u); vs = []
        for rr, hh in ((1, 0), (.74, h * .72)):
            for k in range(seg): g = 2 * math.pi * k / seg; vs.append(np.asarray(c) + r * (rr * (u * math.cos(g) + w * math.sin(g)) + n * hh))
        vs.append(np.asarray(c) + n * r * h); fs = [(k, (k + 1) % seg, seg + (k + 1) % seg, seg + k) for k in range(seg)] + [(seg + k, seg + (k + 1) % seg, 2 * seg) for k in range(seg)]
        s.put(vs, fs, kind, (9, 9, 9))
    def tube(s, path, radii, kind, seg=6, up=A(1., 0, 0)):
        path = np.asarray(path, float); n = len(path); vs = []
        for i, p in enumerate(path):
            t = path[min(i + 1, n - 1)] - path[max(i - 1, 0)]; t /= np.linalg.norm(t); a = np.cross(t, up); a /= np.linalg.norm(a); b = np.cross(a, t)
            for k in range(seg): g = 2 * math.pi * k / seg; vs.append(p + radii[i] * (a * math.cos(g) + b * math.sin(g)))
        fs = [(i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k) for i in range(n - 1) for k in range(seg)] + [tuple(range(seg))[::-1], tuple(range((n - 1) * seg, n * seg))]
        s.put(vs, fs, kind, (9, 9, 9))
    def slab(s, outline, thick, kind, M, bev=.006):
        """Flat shape (outline in x,y) with softened edges."""
        o = np.asarray(outline, float); n = len(o); c = o.mean(0); d = np.roll(o, -1, 0) - np.roll(o, 1, 0); nn = np.stack([d[:, 1], -d[:, 0]], 1); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        if ((o - c) * nn).sum() < 0: nn = -nn
        rows = [(o - nn * bev, thick / 2), (o, thick / 2 - bev), (o, -thick / 2 + bev), (o - nn * bev, -thick / 2)]; vs = [(p[0], p[1], z) for r, z in rows for p in r]
        fs = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(3) for k in range(n)] + [tuple(range(n)), tuple(range(3 * n, 4 * n))[::-1]]
        s.put(vs, fs, kind, (9, 9, 9), M)
    def words(s, text, size, depth, kind, M):
        cu = bpy.data.curves.new('t', 'FONT'); cu.body = text; cu.font = bpy.data.fonts.load(HERE + '/out/LilitaOne-Regular.ttf', check_existing=True); cu.size = size; cu.extrude = depth; cu.resolution_u = 2; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.space_character = 1.08
        o = bpy.data.objects.new('t', cu); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        t = bmesh.new(); t.from_mesh(me); bmesh.ops.remove_doubles(t, verts=t.verts, dist=1e-5); bmesh.ops.delete(t, geom=[f for f in t.faces if f.normal.z < -.5], context='FACES')
        t.to_mesh(me); t.free(); q = bpy.data.objects.new('t2', me); bpy.context.scene.collection.objects.link(q); activate(q); m = q.modifiers.new('d', 'DECIMATE'); m.ratio = .70; bpy.ops.object.modifier_apply(modifier='d'); me = q.data
        s.put([tuple(v.co) for v in me.vertices], [list(p.vertices) for p in me.polygons], kind, (9, 9, 9), M); bpy.data.objects.remove(o); bpy.data.objects.remove(q)

def frame_m(origin, right, up):
    """Matrix putting a flat drawing (x right, y up, z out) into the scene."""
    r, u = Vector(right), Vector(up); return Matrix.Translation(Vector(origin)) @ Matrix((r, u, r.cross(u))).transposed().to_4x4()

P_, R_ = .056, .060      # post and rim thickness
FL = .115                # floor top
HATCH = dict(f=.42, w=.46, l=.42)
def rng_(n, a, b): return np.linspace(a, b, n + 2)[1:-1]

def crest(k, side):
    x = side * (W / 2 - .030); M = frame_m((x, 0, H - .012), (0, side, 0), (0, 0, 1)); t = np.linspace(0, 1, 13)
    half = .46; prof = lambda u: .066 + .108 * np.exp(-(np.abs(u) / .315) ** 3.2) + .018 * np.cos(np.clip(u / half, -1, 1) * math.pi * 3) * np.exp(-(u / .5) ** 2)
    us = np.linspace(half, -half, 15); top = [(u, prof(u)) for u in us]; k.slab([(-half - .012, .0), (half + .012, .0)] + top, .032, 'red', M)
    k.tube([np.array(M @ Vector((u, prof(u) + .002, 0))) for u in np.linspace(half + .006, -half - .006, 15)], [.0125] * 15, 'gold', 5)
    k.words('BISCUIT', .152, .006, 'cream', M @ Matrix.Translation((0, .083, .019)))
    for s_ in (1, -1):   # curled ends, standing on the rim
        th = np.linspace(0, 1, 10); c = []
        for u in th:
            a = u * 2.05 * math.pi; r = .046 * (1 - u * .78); c.append(np.array(M @ Vector((s_ * (half + .058 + r * math.sin(a) * -1), .056 - r * math.cos(a) * 1.0, .0)))) 
        c = [np.array(M @ Vector((s_ * (half + .005), .012, 0)))] + c; k.tube(c, [.012] + [.0135 * (1 - u * .35) for u in th], 'gold', 5)

def build(size=4096, which=None):
    if (which or CAGE) != 'old': import cage_ab; return cage_ab.build(which or CAGE, min(size, 2048))
    k = Kit(); hx, hy = W / 2, L / 2; B = .0095
    # runners it slides on, with iron ends
    for x in (-.36, .36):
        k.box((x, 0, .0225), (.09, L - .06, .045), 'runner', .010)
        for s_ in (1, -1): k.box((x, s_ * (hy - .075), .0225), (.098, .07, .049), 'dark', .008)
    # tray: sills round the floor, planks between
    zs = .045 + .050
    for s_ in (1, -1): k.box((s_ * (hx - P_ / 2), 0, zs), (P_, L, .100), 'red', .010); k.box((0, s_ * (hy - P_ / 2), zs), (W - 2 * P_ + .004, P_, .100), 'red', .010)
    n = 7; w = (W - 2 * P_) / n
    for i in range(n): k.box((-hx + P_ + w * (i + .5), 0, FL - .02), (w - .006, L - 2 * P_ + .004, .04), 'wood', .006)
    # posts and rim
    for x in (1, -1):
        for y in (1, -1): k.box((x * (hx - P_ / 2), y * (hy - P_ / 2), (FL + H) / 2), (P_, P_, H - FL - .02), 'red', .010)
    z = H - R_ / 2
    for s_ in (1, -1): k.box((s_ * (hx - R_ / 2), 0, z), (R_, L, R_), 'red', .012); k.box((0, s_ * (hy - R_ / 2), z), (W - 2 * R_ + .004, R_, R_), 'red', .012)
    lo, hi = FL + .02, H - R_ + .005
    for s_ in (1, -1):
        for y in rng_(13, -hy + P_, hy - P_): k.rod((s_ * (hx - P_ / 2), y, lo), (s_ * (hx - P_ / 2), y, hi), B, 'steel')
    for x in rng_(7, -hx + P_, hx - P_): k.rod((x, hy - P_ / 2, lo), (x, hy - P_ / 2, hi), B, 'steel')
    # top bars run the length, stopping at the hatch frame
    hf, hw, hl = -HATCH['f'], HATCH['w'], HATCH['l']; y0, y1 = hf - hl / 2, hf + hl / 2
    for x in rng_(7, -hx + R_, hx - R_):
        if abs(x) < hw / 2: k.rod((x, -hy + R_ - .01, z), (x, y0, z), B, 'steel'); k.rod((x, y1, z), (x, hy - R_ + .01, z), B, 'steel')
        else: k.rod((x, -hy + R_ - .01, z), (x, hy - R_ + .01, z), B, 'steel')
    for y in (y0, y1): k.box((0, y, z), (W - 2 * R_ + .01, .034, .034), 'red', .007)
    for s_ in (1, -1): k.box((s_ * hw / 2, hf, z + .002), (.036, hl, .040), 'yellow', .008)
    for y in (y0, y1): k.box((0, y, z + .004), (hw + .036, .038, .040), 'yellow', .008)
    # gold corner shoes with rivets
    for x in (1, -1):
        for y in (1, -1):
            for zz, hh in ((H - .047, .100), (.095, .106)):
                k.box((x * (hx - .036), y * (hy - .036), zz), (.080, .080, hh), 'gold', .012)
                k.dome((x * (hx + .004), y * (hy - .036), zz), (x, 0, 0), .0125, 'steel'); k.dome((x * (hx - .036), y * (hy + .004), zz), (0, y, 0), .0125, 'steel')
    for s_ in (1, -1):
        for y in (-.62, -.31, 0, .31, .62): k.dome((s_ * hx, y, zs), (s_, 0, 0), .0135, 'gold')
        crest(k, s_)
    # keeper for the bolt, on the right-hand post (seen from the door)
    fy = -hy
    k.box((-hx + P_ / 2, fy - .008, .64), (.050, .034, .085), 'gold', .007)
    # straw
    r = np.random.default_rng(5)
    for i in range(52):
        c = r.normal(0, 1, 2) * A(.055, .085) + (A(.30, .72) if i < 22 else A(-.32, -.66) if i < 38 else A(-.33, .30)); a = r.random() * 6.3; l = .05 + r.random() * .07; d = A(math.cos(a), math.sin(a)); q = A(-d[1], d[0]) * .0045; h0, h1, h2 = FL + .003, FL + .010 + r.random() * .022, FL + .003 + r.random() * .012
        c = np.clip(c, A(-hx + .13, -hy + .13), A(hx - .13, hy - .13)); p = lambda u, v, zz: (*(c + d * l * u + q * v), zz); k.put([p(-1, -1, h0), p(-1, 1, h0), p(0, 1.2, h1), p(0, -1.2, h1), p(1, 0, h2)], [(0, 3, 2, 1), (3, 4, 2)], 'straw', (9, 9, 9))
    # ---- door (own object, hinge at its left edge seen from outside = +x) ----
    k.group = 1; dw, dz0, dz1 = W - 2 * P_ - .012, .150, H - R_ - .006; y = fy + P_ / 2; F = .044
    for x in (1, -1): k.box((x * (dw / 2 - F / 2), y, (dz0 + dz1) / 2), (F, .040, dz1 - dz0), 'red', .009)
    for zz in (dz0 + F / 2, dz1 - F / 2): k.box((0, y, zz), (dw - 2 * F + .004, .040, F), 'red', .009)
    k.box((-dw / 2 + .150, y - .004, .64), (.290, .034, .060), 'red', .007)
    for x in rng_(6, -dw / 2 + F, dw / 2 - F): k.rod((x, y, dz0 + F - .01), (x, y, dz1 - F + .01), B, 'steel')
    for zz in (.32, .96):
        k.box((dw / 2 - .068, y - .024, zz), (.170, .012, .046), 'gold', .005); k.rod((hx - P_ - .002, y - .026, zz - .040), (hx - P_ - .002, y - .026, zz + .040), .0150, 'gold', 8, True)
        for x in (.035, .105): k.dome((dw / 2 - x, y - .030, zz), (0, -1, 0), .0105, 'steel')
    for x in (-dw / 2 + .070, -dw / 2 + .220): k.box((x, y - .030, .64), (.034, .034, .072), 'gold', .007)
    # ---- bolt (slides sideways) ----
    k.group = 2; by = y - .034; k.rod((-hx + .012, by, .64), (-dw / 2 + .275, by, .64), .0150, 'steel', 8, True); hx_ = -dw / 2 + .145
    k.rod((hx_, by, .64), (hx_, by - .060, .615), .0100, 'steel', 6); k.dome((hx_, by - .052, .618), (0, -.92, -.38), .026, 'yellow', 8, .9); k.dome((hx_, by - .053, .618), (0, .92, .38), .026, 'yellow', 8, .5)
    # ---- hatch lid (own object, hinge at its rear edge) ----
    k.group = 3; zz = H + .010; a, b = hw + .010, hl + .010
    for x in (1, -1): k.box((x * (a / 2 - .015), hf, zz), (.030, b, .020), 'yellow', .005)
    for yy in (hf - b / 2 + .015, hf + b / 2 - .015): k.box((0, yy, zz), (a - .058, .030, .020), 'yellow', .005)
    for x in rng_(3, -a / 2 + .03, a / 2 - .03): k.rod((x, hf - b / 2 + .02, zz), (x, hf + b / 2 - .02, zz), .0085, 'steel')
    k.tube([(math.cos(t) * .055, hf - b / 2 + .012 - math.sin(t) * .042, zz + .008) for t in np.linspace(-.1, math.pi + .1, 9)], [.0085] * 9, 'steel', 6, A(0, 0, 1.))
    for x in (-.14, .14): k.rod((x - .032, hf + b / 2 + .004, zz + .002), (x + .032, hf + b / 2 + .004, zz + .002), .0135, 'gold', 8, True)

    cnt = {}
    for f in k.bm.faces: cnt[f.verts[0][k.kind]] = cnt.get(f.verts[0][k.kind], 0) + len(f.verts) - 2
    print('COUNT', {n: cnt.get(v, 0) for n, v in KINDS.items()})
    k.bm.normal_update(); bmesh.ops.delete(k.bm, geom=[f for f in k.bm.faces if f.normal.z < -.3 and f.verts[0][k.kind] in (3, 8) or (f.normal.z < -.9 and f.calc_center_median().z < .06)], context='FACES')
    me = bpy.data.meshes.new('Cage'); bmesh.ops.recalc_face_normals(k.bm, faces=list(k.bm.faces)); k.bm.to_mesh(me); k.bm.free(); o = bpy.data.objects.new('Cage', me); bpy.context.scene.collection.objects.link(o)
    activate(o); m = o.modifiers.new('n', 'WEIGHTED_NORMAL'); m.keep_sharp = True; m.weight = 100; bpy.ops.object.modifier_apply(modifier='n')
    unwrap(o, .0025, 50); img, nimg = paint(o, size)
    o.data.materials.clear(); o.data.materials.append(material('Cage paint', img=img, nimg=nimg, rough=.48)); o.data.materials.append(material('Cage metal', img=img, nimg=nimg, rough=.30, coat=.2))
    return split(o)

HINGES = {1: ('Door', (W / 2 - P_ - .002, -L / 2 + P_ / 2, 0)), 2: ('Bolt', (0, -L / 2 + P_ / 2, .64)), 3: ('Hatch', (0, -HATCH['f'] + HATCH['l'] / 2 + .009, H + .010))}
def split(o):
    me = o.data; g = np.empty(len(me.polygons), np.int32); me.attributes['grp'].data.foreach_get('value', g); out = {'Cage': o}
    for i, (name, piv) in HINGES.items():
        c = o.copy(); c.data = me.copy(); c.name = name; bpy.context.scene.collection.objects.link(c); keep(c, g == i); set_verts(c, verts_of(c) - np.array(piv)); c.location = piv; out[name] = c
    keep(o, g == 0)
    for c in out.values():
        for a in [a.name for a in c.data.attributes if a.name in ('loc', 'half', 'kind', 'seed', 'grp')]: c.data.attributes.remove(c.data.attributes[a])
    out['Bolt'].parent = out['Door']; out['Bolt'].matrix_parent_inverse = Matrix.Translation(-Vector(HINGES[1][1])); out['Door'].parent = o; out['Hatch'].parent = o
    return out
def keep(o, mask):
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f in bm.faces if not mask[f.index]], context='FACES'); bm.to_mesh(o.data); bm.free()

def paint(o, size):
    me = o.data; nl = len(me.loops); vi = np.empty(nl, np.int32); me.loops.foreach_get('vertex_index', vi)
    def get(n, d, key):
        a = np.empty(len(me.vertices) * d); me.attributes[n].data.foreach_get(key, a); return a.reshape(-1, d)[vi]
    r = raster(o, size, (get('loc', 3, 'vector'), get('half', 3, 'vector'), get('kind', 1, 'value'), get('seed', 1, 'value'))); P, N = r['P'], r['N']; q, h, kd, sd = r['X']; kd = np.round(kd[:, 0]).astype(int); sd = sd[:, 0]
    pal = np.stack([RED, STEEL, GLD, WOOD, CREAM, DARK, STRAW, YEL, WOODD]); c = pal[kd].copy(); K = lambda *n: np.isin(kd, [KINDS[x] for x in n])
    big, mid, fine = noise(P, 5), noise(P + 3, 22), noise(P + 9, 85)
    e = np.sort(h - np.abs(q), 1); edge = e[:, 0] + e[:, 1]     # small along the box edges
    ht = np.zeros(len(P))
    # paint: brushed tone, sun-faded top, worn and chipped edges
    pt = K('red', 'yellow'); br = noise(P * A(3, 3, 3) + 5, 9)
    c = np.where(pt[:, None], c * (1 + (br - .5) * .16 + (big - .5) * .14)[:, None], c)
    c = mix(c, hexc('F0604A'), (pt & (kd == 0)) * ss(.3, 1, N[:, 2]) * .28)
    lim = .0075 + np.minimum(.015, h.min(1) * .38); wear = ss(lim, .0085, edge) * (h.max(1) < 5); chip = ss(.885, .925, wear * .52 + mid * .34 + fine * .24) * pt
    halo = ss(.83, .91, wear * .52 + mid * .34 + fine * .24) * pt; c = mix(c, np.where((kd == 0)[:, None], hexc('F4775C'), hexc('FFE08A')), halo * .55); c = mix(c, hexc('B9A99B'), chip); c = mix(c, hexc('8F5B45'), chip * ss(.5, .7, noise(P + 20, 40)) * .7); ht -= chip * .0012
    # a thin cream line painted along the sills and the rim, partly rubbed away
    long_ = h.max(1) > .45; zed = np.abs(q[:, 2]); sill = pt & long_ & (np.abs(h[:, 2] - .050) < .001); run = np.where(h[:, 0] > h[:, 1], h[:, 0] - np.abs(q[:, 0]), h[:, 1] - np.abs(q[:, 1]))
    ln = sill * (np.abs(N[:, 2]) < .5) * np.maximum(ss(.0034, .0024, np.abs(zed - .029)) * (run > .11), ss(.0034, .0024, np.abs(run - .11)) * (zed < .031)); c = mix(c, hexc('F6D9A0'), ln * ss(.72, .60, mid * .5 + fine * .5) * .95)
    # steel and gold
    mt = K('steel'); c = np.where(mt[:, None], c * (1 + (mid - .5) * .16)[:, None], c); c = mix(c, hexc('A5704C'), mt * ss(.74, .86, mid * .6 + fine * .4) * .40)
    ends = ss(.09, .0, h[:, 2] - np.abs(q[:, 2])) * mt * (h[:, 0] > 5) * (h[:, 2] < 5); c = mix(c, hexc('8E6A55'), ends * .55)
    gd = K('gold'); c = np.where(gd[:, None], c * (1 + (mid - .5) * .14)[:, None], c); c = mix(c, hexc('FFD979'), gd * ss(.012, .003, edge) * (h.max(1) < 5) * .7); c = mix(c, hexc('B86F1E'), gd * ss(.62, .8, mid * .5 + fine * .5) * .5)
    # planks: grain along the length, each a little different, scratched and stained
    wd = K('wood', 'runner'); gr = noise(np.stack([P[:, 0] * 95 + (noise(P + sd[:, None] * 9, 5) - .5) * 5, P[:, 1] * 3.2 + sd * 40, P[:, 2] * 60], 1), 1); g2 = noise(np.stack([P[:, 0] * 230, P[:, 1] * 6 + sd * 17, P[:, 2] * 90], 1), 1)
    wc = mix(np.where((kd == 3)[:, None], WOOD, WOODD) * (1 + (sd - .5) * .30)[:, None], hexc('6E4228'), ss(.52, .80, gr) * .55); wc = wc * (1 + (g2 - .5) * .16)[:, None]; wc = mix(wc, hexc('DDB07A'), wear * .6 + ss(.6, .3, gr) * .18)
    fl = (kd == 3) & (N[:, 2] > .5); mud = ss(.50, .68, big * .75 + mid * .25); wc = mix(wc, hexc('6B4430'), fl * mud * .5)
    near = np.minimum(W / 2 - P_ - np.abs(P[:, 0]), L / 2 - P_ - np.abs(P[:, 1])); wc = mix(wc, hexc('5A3626'), fl * ss(.10, .0, near) * .55)
    rg = np.random.default_rng(3); sc = []
    for cx, cy, a in ((-.12, -.52, 1.3), (.18, -.30, 1.75), (-.22, .18, 1.45), (.10, .60, 1.2)):   # claw marks, four at a time
        for i in range(4):
            d = A(math.cos(a), math.sin(a), 0); s_ = A(-d[1], d[0], 0) * (i - 1.5) * .024; l = .10 + rg.random() * .05; o_ = A(cx, cy, FL) + s_ + d * rg.random() * .03; sc.append((smooth_path([o_ - d * l, o_ + s_ * .25, o_ + d * l], 8), .0042 * np.sin(np.linspace(.15, 3.0, 8))))
    I = np.nonzero(fl)[0]; ds = np.full(len(P), .05); ds[I] = paint_strokes(P[I], sc); s_ = ss(.0008, -.0008, ds); wc = mix(wc, hexc('E9C08C'), s_); wc = mix(wc, hexc('5A3626'), ss(.0035, .0010, ds) * (1 - s_) * .6); ht -= s_ * .002
    c = np.where(wd[:, None], wc, c); ht += wd * (gr * .0007)
    c = np.where(K('straw')[:, None], STRAW * (1 + (sd - .5) * .4)[:, None], c); c = np.where(K('cream')[:, None], CREAM * (1 + (mid - .5) * .08)[:, None], c)
    # dust and grime low down and in corners
    out_ = (np.abs(P[:, 0]) > W / 2 - .02) | (np.abs(P[:, 1]) > L / 2 - .02); c = mix(c, hexc('C99A66'), ss(.17, .02, P[:, 2] + (mid - .5) * .10) * .45 * (out_ | K('runner', 'dark')))
    under = K('red', 'yellow') & (N[:, 2] < -.4); c = c * np.where(under, .82, 1)[:, None]
    # bump only from chips, scratches and grain, taken in texture space
    s = size; H_ = np.zeros(s * s); H_[r['idx']] = ht; have = np.zeros(s * s, bool); have[r['idx']] = True; H_ = H_.reshape(s, s); hv = have.reshape(s, s); gx = (np.roll(H_, -1, 1) - np.roll(H_, 1, 1)) * (np.roll(hv, -1, 1) & np.roll(hv, 1, 1)); gy = (np.roll(H_, -1, 0) - np.roll(H_, 1, 0)) * (np.roll(hv, -1, 0) & np.roll(hv, 1, 0))
    n = np.stack([-gx.ravel()[r['idx']] * 220, -gy.ravel()[r['idx']] * 220, np.ones(len(P))], 1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    return to_image('cage', r, c), to_image('cage_n', r, n * .5 + .5, True, base=(.5, .5, 1))

def open_door(c, deg=0, bolt=0.0, hatch=0):
    if 'Lock' in c: import cage_ab; return cage_ab.move(c, deg, bolt, hatch, lock=1 if deg else 0)
    c['Door'].rotation_euler = (0, 0, math.radians(deg)); c['Bolt'].location.x = HINGES[2][1][0] + bolt; c['Hatch'].rotation_euler = (math.radians(-hatch), 0, 0)
