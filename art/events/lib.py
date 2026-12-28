"""Shared sculpting tools: smooth distance-field shapes, meshing, painting textures from 3D position."""
import bpy, numpy as np, openvdb as vdb, math, os
HERE = os.path.dirname(os.path.abspath(__file__))
A = lambda *v: np.array(v, dtype=np.float64)

def V(x, f, z):
    """Point from side, forward, up. The animal faces Blender -Y (glTF +Z)."""
    return A(x, -f, z)

# ---------- shapes: each returns distance for points P (N,3) ----------
def ell(c, r, rot=None):
    c, r = np.asarray(c, float), np.asarray(r, float)
    def f(P):
        q = P - c
        if rot is not None: q = q @ rot
        k0 = np.sqrt(((q / r) ** 2).sum(1)); k1 = np.sqrt(((q / (r * r)) ** 2).sum(1))
        return np.where(k1 < 1e-9, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))
    return f

def cone(a, b, ra, rb):
    """Round cone-ish capsule from a to b."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L2 = d @ d
    def f(P):
        q = P - a; t = np.clip(q @ d / L2, 0, 1)
        return np.sqrt(((q - t[:, None] * d) ** 2).sum(1)) - (ra + (rb - ra) * t)
    return f

def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25
def smax(a, b, k): return -smin(-a, -b, k)

def rotx(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def roty(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rotz(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])

class Sculpt:
    """Smoothly joined shapes, mirrored left/right. Each knows the bone it follows."""
    def __init__(s): s.parts = []; s.cuts = []
    def add(s, bone, f, k=0.04): s.parts.append((bone, f, k)); return s
    def cut(s, f, k=0.01): s.cuts.append((f, k)); return s
    def __call__(s, P):
        Q = P.copy(); Q[:, 0] = np.abs(Q[:, 0]); d = None
        for _, f, k in s.parts:
            e = f(Q); d = e if d is None else smin(d, e, k)
        for f, k in s.cuts: d = smax(d, -f(Q), k)
        return d
    def weights(s, P, tau=0.03):
        """Bone weights from how near each shape is. Bones ending '.*' become .L / .R by side."""
        Q = P.copy(); Q[:, 0] = np.abs(Q[:, 0]); left = P[:, 0] >= 0
        D = np.stack([f(Q) for _, f, _ in s.parts], 1)
        W = np.exp(-(D - D.min(1, keepdims=True)) / tau); W /= W.sum(1, keepdims=True); out = {}
        for i, (b, _, _) in enumerate(s.parts):
            if b.endswith('.*'):
                # blend sides near the middle so nothing tears
                m = np.clip(P[:, 0] / 0.03 * 0.5 + 0.5, 0, 1)
                for side, mm in (('.L', m), ('.R', 1 - m)):
                    n = b[:-2] + side; out[n] = out.get(n, 0) + W[:, i] * mm
            else: out[b] = out.get(b, 0) + W[:, i]
        return out

def grad(f, P, e=1e-3):
    g = np.empty_like(P)
    for i in range(3):
        o = np.zeros(3); o[i] = e; g[:, i] = f(P + o) - f(P - o)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

def snap(f, P, n=4):
    P = P.copy()
    for _ in range(n): P -= np.clip(f(P), -.02, .02)[:, None] * grad(f, P)
    return P

def mesh_from(f, lo, hi, vox):
    lo, hi = np.asarray(lo, float), np.asarray(hi, float); n = np.ceil((hi - lo) / vox).astype(int) + 1
    xs = [lo[i] + np.arange(n[i]) * vox for i in range(3)]; arr = np.empty(n, np.float32)
    Y, Z = np.meshgrid(xs[1], xs[2], indexing='ij')
    for s in range(0, n[0], 24):
        x = xs[0][s:s + 24]; m = len(x)
        P = np.stack([np.repeat(x, Y.size), np.tile(Y.ravel(), m), np.tile(Z.ravel(), m)], 1)
        arr[s:s + m] = f(P).reshape(m, n[1], n[2])
    g = vdb.FloatGrid(); g.copyFromArray(arr); g.transform = vdb.createLinearTransform(voxelSize=vox)
    p, t, q = g.convertToPolygons(isovalue=0.0, adaptivity=0.0)
    return np.asarray(p, float) + lo, np.asarray(q)

def make_obj(name, verts, faces, smooth=True):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], [tuple(map(int, f)) for f in faces]); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if smooth: me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    return o

def activate(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o

def verts_of(o):
    a = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get('co', a); return a.reshape(-1, 3)
def set_verts(o, P): o.data.vertices.foreach_set('co', P.ravel()); o.data.update()

def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)

def sculpt_mesh(name, f, lo, hi, vox, target, density=None, factor=1.0):
    """Mesh a sculpt, reduce it to `target` triangles (denser where density(P) is high), snap back on."""
    p, q = mesh_from(f, lo, hi, vox); o = make_obj(name, p, q)
    activate(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = target / tris(o); m.use_symmetry = True; m.symmetry_axis = 'X'
    if density is not None:
        vg = o.vertex_groups.new(name='dens'); w = np.clip(density(p), 0, 1)
        for lv in np.unique(np.round(w, 1)):
            vg.add(np.nonzero(np.round(w, 1) == lv)[0].tolist(), float(lv), 'REPLACE')
        m.vertex_group = 'dens'; m.vertex_group_factor = factor; m.invert_vertex_group = True
    bpy.ops.object.modifier_apply(modifier='d')
    if tris(o) > target * 1.03:  # density settings can leave too many: finish evenly
        m = o.modifiers.new('e', 'DECIMATE'); m.ratio = target / tris(o); m.use_symmetry = True; m.symmetry_axis = 'X'; bpy.ops.object.modifier_apply(modifier='e')
    if density is not None: o.vertex_groups.clear()
    # even out slivers and folds left by the reduction, staying on the surface
    P = snap(f, verts_of(o), 3); E = np.empty(len(o.data.edges) * 2, np.int32); o.data.edges.foreach_get('vertices', E); E = E.reshape(-1, 2)
    for _ in range(6):
        S = np.zeros_like(P); C = np.zeros(len(P))
        for a, b in ((0, 1), (1, 0)): np.add.at(S, E[:, a], P[E[:, b]]); np.add.at(C, E[:, a], 1)
        P = snap(f, P * .6 + S / np.maximum(C, 1)[:, None] * .4, 2)
    set_verts(o, P)
    o.data.validate()
    o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons))
    return o

def unwrap(o, margin=0.004, angle=66):
    """Unwrap, trying tighter angles until no two places on the model share a texture pixel."""
    for a in (angle, 58, 50, 42, 35, 28, 22):
        _unwrap(o, margin, a); n = overlap(o)
        if n == 0: break
    print('UNWRAP', o.name, a, 'shared pixels', n)

def overlap(o, size=1024):
    r = raster(o, size, raw=True); idx, P, sp = r; I = ~sp; idx, P = idx[I], P[I]; k = np.argsort(idx, kind='stable'); idx, P = idx[k], P[k]
    return int(((idx[1:] == idx[:-1]) & (np.linalg.norm(P[1:] - P[:-1], axis=1) > .012)).sum())

def _unwrap(o, margin, angle):
    activate(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin, area_weight=0.0)
    bpy.ops.object.mode_set(mode='OBJECT')

# ---------- painting ----------
def raster(o, size, attrs=(), raw=False):
    """Every texture pixel's 3D position, normal, tangents (and extra per-corner attributes)."""
    me = o.data; me.calc_loop_triangles(); lt = me.loop_triangles; n = len(lt)
    L = np.empty(n * 3, np.int32); lt.foreach_get('loops', L); L = L.reshape(-1, 3)
    vi = np.empty(n * 3, np.int32); lt.foreach_get('vertices', vi); vi = vi.reshape(-1, 3)
    uv = np.empty(len(me.loops) * 2); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)[L] * size
    co = verts_of(o)[vi]; nr = np.empty(len(me.loops) * 3); me.corner_normals.foreach_get('vector', nr); nr = nr.reshape(-1, 3)[L]
    ex = [a[L] for a in attrs]
    idx, P, N, T, B, X, SP = [], [], [], [], [], [[] for _ in attrs], []
    for i in range(n):
        a, b, c = uv[i]; mn = np.floor(np.minimum(np.minimum(a, b), c) - 1).astype(int); mx = np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int)
        mn = np.maximum(mn, 0); mx = np.minimum(mx, size); d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9 or (mx <= mn).any(): continue
        gx, gy = np.meshgrid(np.arange(mn[0], mx[0]) + .5, np.arange(mn[1], mx[1]) + .5)
        w1 = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / d; w2 = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / d
        w0 = 1 - w1 - w2; e0, e1_, e2_ = (.75 * np.hypot(*(q - p)) / abs(d) for p, q in ((b, c), (c, a), (a, b))); ok = (w0 > -e0) & (w1 > -e1_) & (w2 > -e2_)
        if not ok.any(): continue
        W = np.stack([w0[ok], w1[ok], w2[ok]], 1); SP.append(W.min(1) < 0); idx.append(((gy[ok] - .5).astype(int)) * size + (gx[ok] - .5).astype(int))
        P.append(W @ co[i]); N.append(W @ nr[i]); e1, e2 = co[i][1] - co[i][0], co[i][2] - co[i][0]; u1, u2 = b - a, c - a
        t = (e1 * u2[1] - e2 * u1[1]) / d; bb = (e2 * u1[0] - e1 * u2[0]) / d
        T.append(np.repeat((t / max(np.linalg.norm(t), 1e-9))[None], ok.sum(), 0)); B.append(np.repeat((bb / max(np.linalg.norm(bb), 1e-9))[None], ok.sum(), 0))
        for j, e in enumerate(ex): X[j].append(W @ e[i])
    if raw: return np.concatenate(idx), np.concatenate(P), np.concatenate(SP)
    idx = np.concatenate(idx); o_ = np.argsort(np.concatenate(SP), kind='stable'); _, first = np.unique(idx[o_], return_index=True); first = o_[first]; g = lambda a: np.concatenate(a)[first]
    N = g(N); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    return dict(idx=idx[first], P=g(P), N=N, T=g(T), B=g(B), X=[g(x) for x in X], size=size)

def to_image(name, r, rgb, noncolor=False, pad=10, base=(.5, .5, .5)):
    s = r['size']; img = np.zeros((s * s, 3)); img[:] = base; have = np.zeros(s * s, bool); img[r['idx']] = np.clip(rgb, 0, 1); have[r['idx']] = True
    img = img.reshape(s, s, 3); have = have.reshape(s, s)
    for _ in range(pad):
        acc = np.zeros_like(img); cnt = np.zeros((s, s))
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            h = np.roll(have, (dy, dx), (0, 1)); acc += np.roll(img, (dy, dx), (0, 1)) * h[..., None]; cnt += h
        new = ~have & (cnt > 0); img[new] = acc[new] / cnt[new][:, None]; have |= new
    im = bpy.data.images.new(name, s, s, alpha=False); px = np.ones((s, s, 4), np.float32); px[..., :3] = img
    if noncolor: im.colorspace_settings.name = 'Non-Color'
    im.pixels.foreach_set(px.ravel()); os.makedirs(HERE + '/out/tex', exist_ok=True)
    im.filepath_raw = f'{HERE}/out/tex/{name}.png'; im.file_format = 'PNG'; im.save(); return im

def hexc(h): return A(*[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): t = np.asarray(t)[:, None]; return a * (1 - t) + b * t

_rng = np.random.default_rng(7); _perm = _rng.random((32, 32, 32))
def noise(P, scale):
    """Smooth value noise, 0..1."""
    q = P * scale; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out = out + w * _perm[(i[:, 0] + dx) % 32, (i[:, 1] + dy) % 32, (i[:, 2] + dz) % 32]
    return out

def smooth_path(pts, n=18):
    pts = np.asarray(pts, float)
    if len(pts) == 2: t = np.linspace(0, 1, n)[:, None]; return pts[0] * (1 - t) + pts[1] * t
    p = np.vstack([2 * pts[0] - pts[1], pts, 2 * pts[-1] - pts[-2]]); out = []; seg = len(pts) - 1
    for u in np.linspace(0, seg - 1e-6, n):
        i = int(u); t = u - i; a, b, c, d = p[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - 3 * c + d - a) * t ** 3))
    return np.array(out)

def paint_strokes(P, strokes):
    """strokes: list of (path (n,3), widths (n,)). Returns signed distance to the nearest painted edge."""
    best = np.full(len(P), .05)
    for path, w in strokes:
        path = np.asarray(path); w = np.asarray(w); m = w.max() + .015
        lo, hi = path.min(0) - m, path.max(0) + m; I = np.nonzero(((P > lo) & (P < hi)).all(1))[0]
        if not len(I): continue
        p = P[I]; b = best[I]
        for i in range(len(path) - 1):
            a, d = path[i], path[i + 1] - path[i]; t = np.clip((p - a) @ d / max(d @ d, 1e-12), 0, 1)
            b = np.minimum(b, np.sqrt(((p - a - t[:, None] * d) ** 2).sum(1)) - (w[i] + (w[i + 1] - w[i]) * t))
        best[I] = b
    return best

def ao(f, P, N, dists=(.02, .05, .1, .18)):
    o = 0; wt = 0
    for i, d in enumerate(dists):
        w = .75 ** i; o = o + w * np.clip((d - f(P + N * d)) / d, 0, 1); wt += w
    return 1 - o / wt

def material(name, color=None, img=None, nimg=None, rough=.5, coat=0.0, spec=.5, nstr=1.0, rimg=None, metal=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = .15; b.inputs['Specular IOR Level'].default_value = spec
    if color is not None: b.inputs['Base Color'].default_value = (*lin(color), 1); m.diffuse_color = (*lin(color), 1)
    if img:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; nt.links.new(t.outputs[0], b.inputs['Base Color'])
    if nimg:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = nimg; n = nt.nodes.new('ShaderNodeNormalMap'); n.inputs['Strength'].default_value = nstr
        nt.links.new(t.outputs[0], n.inputs['Color']); nt.links.new(n.outputs[0], b.inputs['Normal'])
    return m
def lin(c):
    c = np.asarray(c, float); return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
