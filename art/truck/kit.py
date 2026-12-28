"""Small modelling kit: every helper returns a mesh object with materials, a 'Col' tint and smooth shading.
Axes while building: x = the truck's left, y = backwards, z = up (so the glb faces +Z)."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

MATS, SIDE, COUNT = {}, {}, {}
DUST, DUSTY = .50, (.63, .41, .22)                       # how much road dust lies on what is near the ground, and its colour (linear)

def srgb(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple(x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c)

def material(name, color, rough=.5, metal=0., alpha=1., emit=0., coat=0.):
    """The name starts with one of the game's materials (docs/ART.md): paint, steel, chrome, wood, cloth, rubber, eye, toy, glass."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']; c = (*srgb(color), 1); kind = name.split('_')[0]; N, L = nt.nodes.new, nt.links.new
    b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    b.inputs['Base Color'].default_value = c
    if coat: b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = .25
    if emit: b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = emit
    if alpha < 1:
        b.inputs['Alpha'].default_value = alpha; m.surface_render_method = 'BLENDED'; m.diffuse_color = c; MATS[name] = m; return m
    def mix(f, x, y, how='MIX'):
        n = N('ShaderNodeMix'); n.data_type = 'RGBA'; n.blend_type = how
        for i, v in ((0, f), (6, x), (7, y)):
            if hasattr(v, 'links') or hasattr(v, 'is_output'): L(v, n.inputs[i])
            else: n.inputs[i].default_value = v
        return n.outputs[2]
    def noise_(scale, lo, hi, vec=None, detail=2):
        n = N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = detail; r = N('ShaderNodeMapRange'); r.inputs[1].default_value = lo; r.inputs[2].default_value = hi
        L(vec or geo.outputs['Object'], n.inputs['Vector']); L(n.outputs[0], r.inputs[0]); return r.outputs[0]
    def calc(op, x, y, z=None):
        n = N('ShaderNodeMath'); n.operation = op
        for i, v in enumerate((x, y, z)):
            if v is None: continue
            if hasattr(v, 'is_output'): L(v, n.inputs[i])
            else: n.inputs[i].default_value = v
        return n.outputs[0]
    geo = N('ShaderNodeTexCoord'); a = N('ShaderNodeVertexColor'); a.layer_name = 'Col'; col = mix(1., c, a.outputs[0], 'MULTIPLY')
    if kind == 'wood':
        uv = N('ShaderNodeUVMap'); uv.uv_map = 'UVMap'; mp = N('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1.1, 17, 1); L(uv.outputs[0], mp.inputs[0])
        col = mix(1., col, mix(noise_(1.6, .36, .62, mp.outputs[0]), (.66, .60, .64, 1), (1.08, 1.06, 1.03, 1)), 'MULTIPLY')
    if kind in ('paint', 'steel', 'wood'):
        col = mix(.4, col, mix(1., col, mix(noise_(1.5, .3, .7), (.80, .77, .86, 1), (1.13, 1.1, 1.05, 1)), 'MULTIPLY'))
        wear = {'paint': (.42, '#c98a72'), 'steel': (.35, '#b98a7a'), 'wood': (.7, '#dcc09a')}[kind]; wear = (wear[0], (*srgb({'paint': '#9e5c42', 'steel': '#8c5747', 'wood': '#dbb385'}[kind]), 1))
        away = calc('SUBTRACT', 1., a.outputs[1]); col = mix(calc('MULTIPLY', away, .8), col, mix(1., col, (1.2, 1.2, 1.2, 1), 'MULTIPLY'))
        f = calc('ADD', noise_(5, .28, .72), calc('ADD', calc('MULTIPLY', a.outputs[1], -.5), (wear[0]-.5)*.3)); r = N('ShaderNodeMapRange'); r.inputs[1].default_value = .60; r.inputs[2].default_value = .68; L(f, r.inputs[0]); col = mix(r.outputs[0], col, wear[1])
    L(col, b.inputs['Base Color']); m.diffuse_color = c; MATS[name] = m; return m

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
    if 'Wear' not in o.data.attributes:
        w = o.data.attributes.new('Wear', 'FLOAT', 'CORNER'); w.data.foreach_set('value', [1.]*len(w.data))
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

def box(c, size, mat, bevel=.012, rot=(0, 0, 0), tint=1., seg=1, taper=None, open=False, wob=0.):
    """seg: strips in the rounded edge. The rounded strips are marked as worn; wood gets its grain along the longest side."""
    x, y, z = [s/2 for s in size]; r = random.Random(repr((c, size)))
    v = [Vector((sx*x, sy*y, sz*z)) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    if taper:
        for p in v[4:]: p.x *= taper[0]; p.y *= taper[1]
    if wob:
        for p in v: p += Vector((r.uniform(-wob, wob), r.uniform(-wob, wob), r.uniform(-wob, wob)))
    o = mesh(v, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)][open:], mat)
    flat = [p.normal.copy() for p in o.data.polygons]
    if bevel:
        b = o.modifiers.new('b', 'BEVEL'); b.width = min(bevel, min(size)*.45); b.segments = seg; apply(o)
    me = o.data; w = me.attributes['Wear']
    for p in me.polygons:
        if max(p.normal.dot(f) for f in flat) < .985:
            for li in p.loop_indices: w.data[li].value = 0
    if mat.startswith('wood'):
        uv = me.uv_layers.new(name='UVMap'); u = max(range(3), key=lambda i: size[i]); du, dv = r.random()*9, r.random()*9; rest = [i for i in range(3) if i != u]
        for p in me.polygons:
            n = p.normal; a = min(rest, key=lambda i: abs(n[i])) if abs(n[u]) < .7 else rest[0]
            for li in p.loop_indices:
                q = me.vertices[me.loops[li].vertex_index].co; uv.data[li].uv = (q[u]+du, q[a]+dv)
    M = Matrix.Translation(c) @ Matrix.Rotation(rot[2], 4, 'Z') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X')
    o.data.transform(M); return paint(o, tint)

def worn(o, lo=.07, hi=.22):
    """Marks what sticks out of a smooth shell (its ridges and corners) as worn."""
    me = o.data; s = [0.]*len(me.vertices); n = [0]*len(me.vertices)
    for e in me.edges:
        a, b = (me.vertices[i] for i in e.vertices); d = (a.co-b.co).normalized()
        for p, q in ((a, d), (b, -d)): s[p.index] = max(s[p.index], p.normal.dot(q)); n[p.index] += 1
    w = me.attributes.get('Wear') or me.attributes.new('Wear', 'FLOAT', 'CORNER')
    for l in me.loops:
        k = max(0, min(1, (s[l.vertex_index]-lo)/(hi-lo))); w.data[l.index].value = 1-k*.62
    for p in me.polygons:                                                              # never on the inside
        m = me.materials[p.material_index]
        if m and m.name.split('.')[0] in ('paint_inside', 'paint_card', 'paint_bare', 'steel_frame'):
            for li in p.loop_indices: w.data[li].value = 1
    return o

def words(text, size, mat, origin, right, up, tree=None, lift=.006, tint=1., wob=0., squash=1., arc=0., seed=1, ink=None):
    """Hand-painted letters, laid on a flat place or on what lies below it. origin: the middle of the line."""
    font = bpy.data.fonts.get('LilitaOne') or bpy.data.fonts.load(__import__('os').path.join(__import__('os').path.dirname(__file__), 'sign.ttf'), check_existing=True); r = random.Random(seed)
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = text; cu.font = font; cu.size = size; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.resolution_u = 2 if size > .1 else 1; t = link(bpy.data.objects.new('t', cu)); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(t)
    X, Y = Vector(right).normalized(), Vector(up).normalized(); d = X.cross(Y); O = Vector(origin); w = max(abs(v.co.x) for v in me.vertices); vs = []
    for v in me.vertices:
        a, b = v.co.x, v.co.y*squash; b += arc*(1-(a/w)**2)+wob*math.sin(a*23/size*.1+seed); q = O+X*a+Y*b
        if tree:
            h, n, _, _ = tree.ray_cast(q+d*.6, -d); q = (h if h else q)+d*lift
        else: q = q+d*lift
        vs.append(q)
    o = mesh(vs, [tuple(p.vertices) for p in me.polygons], mat, None, tint, fix=False)
    if sum(p.normal.dot(d) for p in o.data.polygons) < 0: o.data.flip_normals()
    return o

def chain(points, link_=.10, r=.017, wide=.042, mat='steel_rust', sides=3):
    """Fat links along a path."""
    P = smooth_path(points, 8) if len(points) > 2 else [Vector(points[0]).lerp(Vector(points[1]), i/40) for i in range(41)]; L = [0]
    for a, b in zip(P, P[1:]): L.append(L[-1]+(b-a).length)
    n = max(1, round(L[-1]/link_)); out = []
    def at(s):
        for i in range(len(P)-1):
            if s <= L[i+1]+1e-9: return P[i].lerp(P[i+1], (s-L[i])/max(1e-9, L[i+1]-L[i]))
        return P[-1]
    for i in range(n):
        a, b = at(L[-1]*i/n), at(L[-1]*(i+1)/n); d = (b-a).normalized(); m = (a+b)/2; sd = d.orthogonal().normalized()
        if i % 2: sd = d.cross(sd)
        h = (b-a).length*.5+r*1.1; out.append(tube([m+d*h*x+sd*wide*y for x, y in ((1, 0), (.55, 1), (-.55, 1), (-1, 0), (-.55, -1), (.55, -1))], r, mat, sides, True))
    return out

def move(objs, M):
    for o in objs:
        if o: o.data.transform(M)
    return objs

def empty(name, at, parent=None, rot=(0, 0, 0)):
    e = link(bpy.data.objects.new(name, None)); e.empty_display_size = .1; e.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(rot[2], 4, 'Z')
    if parent: e.parent = parent; e.matrix_parent_inverse = parent.matrix_world.inverted()
    return e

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
    me.color_attributes.remove(me.color_attributes['Col']); wear = [x.value for x in me.attributes['Wear'].data]; me.attributes.remove(me.attributes['Wear'])
    a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); me.color_attributes.active_color = a
    side = {i: SIDE[m.name.split('.')[0]] for i, m in enumerate(me.materials) if m and m.name.split('.')[0] in SIDE}; base = [tuple(m.diffuse_color)[:3] if m else (1, 1, 1) for m in me.materials]
    clean = [bool(m) and m.name.split('.')[0].startswith(('eye', 'glow', 'chrome', 'toy', 'paint_hold')) for m in me.materials]      # what is wiped, held or lit keeps its colour
    for p in me.polygons:
        sd = side.get(p.material_index)
        for li in p.loop_indices:
            v = me.vertices[me.loops[li].vertex_index]; c = src[v.index]
            if sd:
                k = max(0., min(1., v.normal.z*1.05)); k = k*k*(3-2*k); c = [c[i]*(sd[i]*(1-k)+k) for i in range(3)]
            d = max(0, min(1, (1.05-v.co.z)/.85))**1.6*(DUST*.3 if clean[p.material_index] else DUST); c = [c[k]*(1-d)+min(4., DUSTY[k]/max(base[p.material_index][k], .02))*d for k in range(3)]      # a skirt of road dust, thicker lower down
            a.data[li].color = (*c, wear[li])
