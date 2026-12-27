"""Small modelling kit: every helper returns a mesh object with materials, a 'Col' tint and smooth shading.
Axes while building: x = the truck's left, y = backwards, z = up (so the glb faces +Z)."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

MATS, SIDE, COUNT = {}, {}, {}

def srgb(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple(x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c)

def material(name, color, rough=.5, metal=0., alpha=1., emit=0., coat=0.):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']; c = (*srgb(color), 1)
    b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    b.inputs['Base Color'].default_value = c
    if coat: b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = .25
    if emit: b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = emit
    if alpha < 1:
        b.inputs['Alpha'].default_value = alpha; m.surface_render_method = 'BLENDED'
    else:
        a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Col'
        x = nt.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1
        x.inputs[6].default_value = c; nt.links.new(a.outputs[0], x.inputs[7]); nt.links.new(x.outputs[2], b.inputs['Base Color'])
    m.diffuse_color = c; MATS[name] = m; return m

def link(o): bpy.context.scene.collection.objects.link(o); return o

def active(o):
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True); bpy.context.view_layer.objects.active = o

def apply(o):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear(); o.data = me; return o

def paint(o, tint=(1, 1, 1)):
    if isinstance(tint, (int, float)): tint = (tint,)*3
    a = o.data.color_attributes.get('Col') or o.data.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    for d in a.data: d.color = (*tint, 1)
    o.data.color_attributes.active_color = a
    return o

def mesh(verts, faces, mats, idx=None, tint=1., fix=True):
    me = bpy.data.meshes.new('m'); me.from_pydata([tuple(v) for v in verts], [], faces)
    mats = [mats] if isinstance(mats, str) else mats
    for m in mats: me.materials.append(MATS[m])
    if idx: me.polygons.foreach_set('material_index', idx)
    if fix:
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    me.polygons.foreach_set('use_smooth', [True]*len(me.polygons))
    return paint(link(bpy.data.objects.new('m', me)), tint)

def sub(o, level=1, solid=0, offset=-1, inner=0, rim=False):
    if solid:
        s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = solid; s.offset = offset; s.use_even_offset = True; s.material_offset = inner; s.use_rim_only = rim
    if level: s = o.modifiers.new('d', 'SUBSURF'); s.levels = s.render_levels = level
    return apply(o)

def thin_inside(o, first, ratio):
    """Spend fewer triangles on the hidden side of a shell (faces whose material is `first` or later)."""
    me = o.data; outer = {v for p in me.polygons if p.material_index < first for v in p.vertices}
    g = o.vertex_groups.new(name='in'); g.add([v.index for v in me.vertices if v.index not in outer], 1, 'REPLACE')
    for v in me.vertices:
        if v.index not in outer: v.co += v.normal*.014      # clear of the outside skin
    d = o.modifiers.new('d', 'DECIMATE'); d.ratio = ratio; d.vertex_group = 'in'; d.use_symmetry = False
    apply(o); o.vertex_groups.clear(); return o

def box(c, size, mat, bevel=.012, rot=(0, 0, 0), tint=1., seg=1, taper=None, open=False):
    x, y, z = [s/2 for s in size]
    v = [Vector((sx*x, sy*y, sz*z)) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    if taper:
        for p in v[4:]: p.x *= taper[0]; p.y *= taper[1]
    o = mesh(v, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)][open:], mat)
    if bevel:
        b = o.modifiers.new('b', 'BEVEL'); b.width = min(bevel, min(size)*.45); b.segments = seg; apply(o)
    M = Matrix.Translation(c) @ Matrix.Rotation(rot[2], 4, 'Z') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X')
    o.data.transform(M); return paint(o, tint)

def frame_to(axis):
    return Vector((0, 0, 1)).rotation_difference(Vector(axis).normalized()).to_matrix().to_4x4()

def lathe(prof, seg, c, axis, mats, midx=None, tint=1., sx=1.):
    """prof = [(radius, height)]; height runs along axis; closes to a point where radius is 0."""
    vs, rings, fs, ix = [], [], [], []
    for r, h in prof:
        if r < 1e-6: rings.append([len(vs)]); vs.append(Vector((0, 0, h)))
        else:
            rings.append(list(range(len(vs), len(vs)+seg)))
            vs += [Vector((r*sx*math.cos(2*math.pi*i/seg), r*math.sin(2*math.pi*i/seg), h)) for i in range(seg)]
    for k in range(len(rings)-1):
        a, b = rings[k], rings[k+1]
        for i in range(seg):
            j = (i+1) % seg
            if len(a) == 1 and len(b) == 1: continue
            f = (a[0], b[j], b[i]) if len(a) == 1 else (a[i], a[j], b[0]) if len(b) == 1 else (a[i], a[j], b[j], b[i])
            fs.append(f); ix.append(midx[k] if midx else 0)
    o = mesh(vs, fs, mats, ix, tint)
    o.data.transform(Matrix.Translation(c) @ frame_to(axis)); return o

def smooth_path(pts, n=4, closed=False):
    P = [Vector(p) for p in pts]; out = []; L = len(P)
    for i in range(L if closed else L-1):
        g = (lambda k: P[k % L]) if closed else (lambda k: P[max(0, min(L-1, k))])
        a, b, c, d = g(i-1), g(i), g(i+1), g(i+2)
        for s in range(n):
            t = s/n
            out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    if not closed: out.append(P[-1])
    return out

def tube(pts, r, mat, seg=8, closed=False, tint=1., flat=1., up=None, twist=0):
    P = [Vector(p) for p in pts]; n = len(P); vs, fs = [], []
    ref = Vector(up) if up else None; N = None
    for i in range(n):
        t = ((P[(i+1) % n]-P[i-1]) if closed else (P[min(i+1, n-1)]-P[max(i-1, 0)])).normalized()
        if ref is not None: N = (ref-t*ref.dot(t)).normalized()
        elif N is None: N = t.orthogonal().normalized()
        else: N = (N-t*N.dot(t)).normalized()
        B = t.cross(N); rr = r[i] if isinstance(r, (list, tuple)) else r
        for k in range(seg):
            a = 2*math.pi*(k+.5)/seg + twist*i
            vs.append(P[i]+N*math.cos(a)*rr*flat+B*math.sin(a)*rr)
    for i in range(n if closed else n-1):
        for k in range(seg):
            a, b = i*seg, ((i+1) % n)*seg; j = (k+1) % seg
            fs.append((a+k, a+j, b+j, b+k))
    if not closed: fs += [tuple(range(seg))[::-1], tuple(range((n-1)*seg, n*seg))]
    return mesh(vs, fs, mat, None, tint)

def grid(rows, mats, mat=lambda r, c: 0, hole=lambda r, c: False, wrap=False, cap=None):
    R, C = len(rows), len(rows[0]); vs = [v for r in rows for v in r]; fs, ix = [], []
    for r in range(R-1):
        for c in range(C if wrap else C-1):
            if hole(r, c): continue
            d = (c+1) % C
            fs.append((r*C+c, r*C+d, (r+1)*C+d, (r+1)*C+c)); ix.append(mat(r, c))
    if cap is not None:
        i = len(vs); vs = vs+[cap]
        for c in range(C): fs.append(((R-1)*C+c, (R-1)*C+(c+1) % C, i)); ix.append(mat(R-1, c))
    o = mesh(vs, fs, mats, ix)
    return o

def move_near(o, c, radius, delta):
    c, d = Vector(c), Vector(delta)
    for v in o.data.vertices:
        t = (v.co-c).length/radius
        if t < 1: v.co += d*(1-t*t)**2
    return o

def bvh(objs):
    vs, fs = [], []
    for o in objs:
        b = len(vs); vs += [v.co.copy() for v in o.data.vertices]; fs += [tuple(b+i for i in p.vertices) for p in o.data.polygons]
    return BVHTree.FromPolygons(vs, fs)

def decal(tree, origin, direction, right, shape, mat, rings=3, lift=.0025, tint=1.):
    """Lay a flat clean-edged shape [(a, b)] onto the surface below it."""
    d, x = Vector(direction).normalized(), Vector(right).normalized(); y = x.cross(d).normalized(); o = Vector(origin)
    n = len(shape); ca = sum(p[0] for p in shape)/n; cb = sum(p[1] for p in shape)/n
    pts = [(ca, cb)]+[(ca+(a-ca)*k/rings, cb+(b-cb)*k/rings) for k in range(1, rings+1) for a, b in shape]; vs = []
    for a, b in pts:
        h, nn, _, _ = tree.ray_cast(o+x*a+y*b, d)
        if h is None: return None
        if nn.dot(d) > 0: nn = -nn
        vs.append(h+nn*lift)
    fs = [(0, 1+i, 1+(i+1) % n) for i in range(n)]
    for k in range(rings-1):
        a, b = 1+k*n, 1+(k+1)*n
        fs += [(a+i, b+i, b+(i+1) % n, a+(i+1) % n) for i in range(n)]
    ob = mesh(vs, fs, mat, None, tint, fix=False)
    if sum((p.normal.dot(d) for p in ob.data.polygons)) > 0: ob.data.flip_normals()
    return ob

def blob(w, h, seed, n=16, rough=.25):
    r = random.Random(seed); k = [1+r.uniform(-rough, rough) for _ in range(n)]
    k = [(k[i-1]+2*k[i]+k[(i+1) % n])/4 for i in range(n)]
    return [(w*k[i]*math.cos(2*math.pi*i/n), h*k[i]*math.sin(2*math.pi*i/n)) for i in range(n)]

def rrect(w, h, r, n=4):
    out = []
    for cx, cy, a0 in ((w-r, h-r, 0), (r-w, h-r, 90), (r-w, r-h, 180), (w-r, r-h, 270)):
        for i in range(n):
            a = math.radians(a0+90*i/(n-1)); out.append((cx+r*math.cos(a), cy+r*math.sin(a)))
    return out

def join(name, objs, pivot=(0, 0, 0), parent=None, basis=None):
    COUNT[name] = sorted(((sum(len(p.vertices)-2 for p in o.data.polygons), i) for i, o in enumerate(x for x in objs if x)), reverse=True)[:14]
    objs = [o for o in objs if o]
    active(objs[0])
    for o in objs: o.select_set(True)
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name; o.data.name = name
    fade(o)
    M = Matrix.Translation(pivot) @ (basis.to_4x4() if basis else Matrix())
    o.data.transform(M.inverted()); o.matrix_world = M
    o.data.set_sharp_from_angle(angle=math.radians(62))
    w = o.modifiers.new('w', 'WEIGHTED_NORMAL'); w.keep_sharp = True; w.weight = 60; apply(o); o.data.name = name
    if parent: o.parent = parent; o.matrix_parent_inverse = parent.matrix_world.inverted()
    return o

def fade(o):
    """Sun-bleached on top, richer on the sides, dusty near the ground. Stored per corner so paints never bleed."""
    me = o.data; src = [tuple(d.color)[:3] for d in me.color_attributes['Col'].data]
    me.color_attributes.remove(me.color_attributes['Col'])
    a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); me.color_attributes.active_color = a
    side = {i: SIDE[m.name.split('.')[0]] for i, m in enumerate(me.materials) if m and m.name.split('.')[0] in SIDE}
    for p in me.polygons:
        sd = side.get(p.material_index)
        for li in p.loop_indices:
            v = me.vertices[me.loops[li].vertex_index]; c = src[v.index]
            if sd:
                k = max(0., min(1., v.normal.z*1.05)); k = k*k*(3-2*k); c = [c[i]*(sd[i]*(1-k)+k) for i in range(3)]
            d = max(0, min(1, (.80-v.co.z)/.55)); c = [c[i]*(1-d*(1-q)) for i, q in enumerate((.97, .88, .76))]
            a.data[li].color = (*c, 1)
