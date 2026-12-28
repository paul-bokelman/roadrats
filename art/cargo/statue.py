"""The marble statue, its three loose pieces and the rope that ties it down: out/*.glb.
blender -b --factory-startup -P statue.py -- [look] [rough]      look: also renders/*.jpg; rough: coarse and quick
Axes while building: x = his left, y = backwards, z = up, so the .glb faces +Z. Metres. Nothing here needs another folder."""
import bpy, bmesh, numpy as np, openvdb as vdb, math, os, sys, random
from mathutils import Vector, Matrix, noise
D = os.path.dirname(os.path.abspath(__file__)); ARGS = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
ROUGH = 'rough' in ARGS; VOX = .02 if ROUGH else .011
A = lambda *v: np.array(v, float)
unit = lambda v: np.asarray(v, float)/np.linalg.norm(v)

# ---------- shapes: distance for points P (N, 3), negative inside ----------
def ell(c, r, rot=None):
    c, r = np.asarray(c, float), np.asarray(r, float)
    def f(P):
        q = P-c
        if rot is not None: q = q @ rot
        k0 = np.sqrt(((q/r)**2).sum(1)); k1 = np.sqrt(((q/(r*r))**2).sum(1))
        return np.where(k1 < 1e-9, -r.min(), k0*(k0-1)/np.maximum(k1, 1e-9))
    return f
def cone(a, b, ra, rb):
    a, b = np.asarray(a, float), np.asarray(b, float); d = b-a; L2 = d @ d
    def f(P):
        q = P-a; t = np.clip(q @ d/L2, 0, 1); return np.sqrt(((q-t[:, None]*d)**2).sum(1))-(ra+(rb-ra)*t)
    return f
def block(c, h, r=.02, rot=None):
    c, h = np.asarray(c, float), np.asarray(h, float)
    def f(P):
        q = P-c
        if rot is not None: q = q @ rot
        q = np.abs(q)-(h-r); return np.sqrt((np.maximum(q, 0)**2).sum(1))+np.minimum(q.max(1), 0)-r
    return f
def side(p, n):
    "positive on the side n points to"
    p, n = np.asarray(p, float), unit(n); return lambda P: (P-p) @ n
def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k-np.abs(a-b), 0)/k; return np.minimum(a, b)-h*h*k*.25
def smax(a, b, k=0): return -smin(-a, -b, k)
def rot(z=0, x=0, y=0):
    m = Matrix.Rotation(math.radians(z), 3, 'Z') @ Matrix.Rotation(math.radians(x), 3, 'X') @ Matrix.Rotation(math.radians(y), 3, 'Y'); return np.array(m)

# ---------- him ----------
LEAN, FROM = .20, 1.10                  # chin up: his top is so far back, from this height on
HEAD_CUT = (A(0, 0, 1.275), unit((.07, .04, 1)))     # in the space before he leans
GAP = .003
def lean(z): t = np.clip((z-FROM)/.9, 0, 1); return LEAN*t*t
def broke(cut):
    "Where it snapped: the plane, stepping in and out by a centimetre or two as stone does. Positive on the piece's side."
    p, n = np.asarray(cut[0], float), unit(cut[1]); u = unit(np.cross(n, (.31, .52, .8))); v = np.cross(n, u)
    def f(P):
        q = P-p; return q @ n+.012*np.tanh(4*np.sin(q @ u*47+1.3))+.009*np.tanh(4*np.sin(q @ v*36+q @ u*11+.4))
    return f
def shaved(p, n, r):
    "A flat flake off: what lies beyond the plane, near the point."
    p, n = np.asarray(p, float), unit(n); return lambda P: np.maximum(-((P-p) @ n), np.sqrt(((P-p)**2).sum(1))-r)
CHIPS = dict(peak=shaved((.125, -.43, 1.77), (1, -1.25, .25), .2), belly=shaved((-.225, -.337, .800), (-.30, -.84, -.45), .085), plinth=ell((-.21, -.322, .358), (.10, .05, .045), rot(0, 0, 12)), back=ell((.30, .30, .37), (.05, .06, .04)))
def straight(P): Q = P.copy(); Q[:, 1] -= lean(P[:, 2]); return Q
def wide(P): Q = P.copy(); Q[:, 1] /= .92; return Q
R_AT = lambda z: .40-(z-.90)*(.145/.82)                    # the trunk's radius
trunk = lambda Q: cone((0, 0, .90), (0, 0, 1.72), .40, .255)(wide(Q))
belly = lambda Q: ell((0, .01, .93), (.44, .40, .39))(Q)
skin = lambda Q: smin(trunk(Q), belly(Q), .12)
def shirt(Q):
    neck = np.minimum(ell((0, -.42, 1.27), (.21, .42, .22))(Q), ell((0, .42, 1.27), (.2, .42, .2))(Q))
    holes = np.minimum(ell((-.36, 0, 1.22), (.12, .16, .17))(Q), ell((.36, 0, 1.22), (.12, .16, .17))(Q))
    return smax(smax(smax(skin(Q)-.016, np.abs(Q[:, 2]-.98)-.25, .012), -neck, .012), -holes, .012)
def grin(Q):
    "a wide, shut-eyed sort of grin: flat on top, the corners up"
    top = Q[:, 2]-(1.485+1.25*Q[:, 0]**2); return smax(ell((0, -.30, 1.50), (.285, .2, .185))(Q), top, .02)
TONGUE = ell((0.012, -.215, 1.345), (.125, .1, .04))
EYES = [(sg*.165+.008, 1.635+sg*.006) for sg in (1, -1)]
def head(Q, chips=True):
    d = skin(Q)
    lip = smax(np.abs(grin(Q))-.02, np.abs(d)-.016, .012); d = smin(d, lip, .03)
    d = smax(d, -grin(Q), .015)
    d = smin(d, smax(TONGUE(Q), grin(Q)+.004, .01), .01)
    for sg in (1, -1):                                              # eyes: hollows, flat on top
        x, z = EYES[0 if sg > 0 else 1]; y = -.92*math.sqrt(max(R_AT(z)**2-x*x, 0))
        d = smin(d, ell((x*1.02, y-.012, z+.066+(.012 if sg > 0 else 0)), (.075, .03, .018), rot(sg*8, 0, sg*-16))(Q), .02)   # a brow, one raised
    cap = smax(skin(Q)-.032, side((0, 0, 1.755), (.03, -.10, -1))(Q), .012)
    cap = smin(cap, ell((0, .01, 2.012), (.04, .04, .022))(Q), .01)
    peak = smax(ell((0.01, -.305, 1.775), (.225, .185, .024), rot(0, -17, 4))(Q), -(skin(Q)-.01), .0)
    if chips: peak = smax(peak, -CHIPS['peak'](Q))
    d = smin(d, smin(cap, peak, .02), .012)
    for sg in (1, -1):                                              # the laurel: leaves from the back round to his temples
        for i in range(7):
            a = math.radians(172-i*21.5)*sg; z = 1.815+.012*i+(.026 if i % 2 else -.014); r = .296-.02*max(0, z-1.82)/.1
            c = A(r*math.sin(a), r*math.cos(a)*.92, z); out = A(math.sin(a), math.cos(a), 0); along = A(-math.cos(a)*sg, math.sin(a)*sg, 0)
            long = unit(along*.8+A(0, 0, .62 if i % 2 else .25)); third = np.cross(out, long); M = np.stack([long, unit(out-long*(out @ long)), third], 1)
            d = smin(d, ell(c+out*.014, (.108, .024, .05), M)(Q), .006)
    return d
ARM = (A(-.325, -.02, 1.235), A(-.544, -.343, 1.548), A(-.731, -.662, 1.820))      # ahead and up: seen from the front it must not be one finger held up
def arm_point(P):
    s, e, w = ARM; to = unit(w-e); up = unit(A(0, 0, 1)-to*to[2]); out = np.cross(to, up); M = np.stack([out, to, up], 1)      # the hand's own axes: outwards, along the arm, the back of the hand
    d = smin(cone(s, e, .105, .088)(P), cone(e, w, .088, .074)(P), .04)
    d = smin(d, block(w+to*.06, (.082, .078, .062), .034, M)(P), .03)                                         # the fist, flat on its back
    for k, (x, r) in enumerate(((.048, .031), (.004, .033), (-.040, .030))):                                   # three fingers curled under, a knuckle each
        d = smin(d, ell(w+to*.118+out*x-up*.022, (r, .036, .040), M)(P), .009)
        d = smin(d, ell(w+to*.128+out*x+up*.034, (r*.72, .022, .020), M)(P), .008)
    a, b, c = w+to*.10-out*.050+up*.030, w+to*.215-out*.054+up*.046, w+to*.325-out*.056+up*.050                # the finger: two joints, a knuckle
    d = smin(d, smin(cone(a, b, .034, .029)(P), cone(b, c, .029, .023)(P), .008), .014)
    d = smin(d, ell(a+up*.012, (.030, .026, .022), M)(P), .010)
    return smin(d, smin(cone(w+to*.035-out*.078-up*.004, w+to*.105-out*.094-up*.020, .033, .029)(P), cone(w+to*.105-out*.094-up*.020, w+to*.150-out*.060-up*.040, .029, .025)(P), .01), .014)      # the thumb, laid over them
ARM_POINT_CUT = (ARM[0]+unit(ARM[1]-ARM[0])*.135, unit(ARM[1]-ARM[0]))
def arm_hip(P):
    s, e, w = A(.325, .0, 1.235), A(.70, .09, 1.02), A(.475, -.10, .85)
    d = smin(cone(s, e, .105, .09)(P), cone(e, w, .09, .078)(P), .035)
    return smin(d, block(w+A(-.02, -.015, -.012), (.085, .1, .092), .036, rot(-14, 6, 20))(P), .03)
ARM_HIP_CUT = (A(.425, .024, 1.178), unit(A(.70, .09, 1.02)-A(.325, .0, 1.235)))
def plinth(P, chips=True):
    low = block((0, 0, .075), (.42, .37, .075), .022, rot(2.5, 0, 1.2))(P); up = block((.01, 0, .245), (.375, .33, .118), .03, rot(-2, 1.3, -1.5))(P)
    d = smin(low, up, .02)
    d = smax(d, side((.33, -.27, .25), (1, -1.1, .9))(P), .01)             # the chipped corner
    d = smax(d, side((-.37, .30, .09), (-1, 1.2, .7))(P), .008)
    return smax(smax(d, -CHIPS['plinth'](P)), -CHIPS['back'](P)) if chips else d
def legs(P):
    d = None
    for sg, f in ((1, -.02), (-1, .02)):
        l = smin(cone((sg*.17, f, .74), (sg*.185, f, .46), .1, .085)(P), ell((sg*.195, f-.07, .40), (.105, .17, .07))(P), .04); d = l if d is None else np.minimum(d, l)
    return d
def body(P):
    Q = straight(P)
    d = smin(smax(smax(smin(skin(Q), shirt(Q), .006), -CHIPS['belly'](Q)), broke(HEAD_CUT)(Q)+GAP), smin(legs(P), plinth(P), .03), .05)
    d = np.minimum(d, smax(arm_point(P), broke(ARM_POINT_CUT)(P)+GAP))
    return np.minimum(d, smax(arm_hip(P), broke(ARM_HIP_CUT)(P)+GAP))
def body_whole(P):
    "Before anything broke or chipped: what lies well inside this is raw stone."
    Q = straight(P); d = smin(smin(skin(Q), shirt(Q), .006), smin(legs(P), plinth(P, False), .03), .05)
    return np.minimum(d, np.minimum(arm_point(P), arm_hip(P)))
PARTS = {   # name: (shape, box, triangles, where it broke: a point and the way out of the body, the same before it broke)
    'Body': (body, ((-.6, -.55, -.02), (.6, .55, 1.5)), 2600, None, body_whole),
    'Head': (lambda P: smax(head(straight(P)), -broke(HEAD_CUT)(straight(P))+GAP), ((-.45, -.75, 1.2), (.45, .55, 2.12)), 2000, HEAD_CUT, lambda P: head(straight(P), False)),
    'ArmPoint': (lambda P: smax(arm_point(P), -broke(ARM_POINT_CUT)(P)+GAP), ((-1.05, -1.2, 1.15), (-.2, .15, 2.4)), 1000, ARM_POINT_CUT, arm_point),
    'ArmHip': (lambda P: smax(arm_hip(P), -broke(ARM_HIP_CUT)(P)+GAP), ((.25, -.3, .7), (.85, .25, 1.4)), 760, ARM_HIP_CUT, arm_hip),
}

# ---------- meshing ----------
def mesh_from(f, lo, hi, vox):
    lo, hi = np.asarray(lo, float), np.asarray(hi, float); n = np.ceil((hi-lo)/vox).astype(int)+1
    xs = [lo[i]+np.arange(n[i])*vox for i in range(3)]; arr = np.empty(n, np.float32); Y, Z = np.meshgrid(xs[1], xs[2], indexing='ij')
    for s in range(0, n[0], 24):
        x = xs[0][s:s+24]; m = len(x); P = np.stack([np.repeat(x, Y.size), np.tile(Y.ravel(), m), np.tile(Z.ravel(), m)], 1); arr[s:s+m] = f(P).reshape(m, n[1], n[2])
    g = vdb.FloatGrid(); g.copyFromArray(arr); g.transform = vdb.createLinearTransform(voxelSize=vox)
    p, t, q = g.convertToPolygons(isovalue=0.0, adaptivity=0.0); return np.asarray(p, float)+lo, np.asarray(q)
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
def active(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
def carve(name, f, lo, hi, target, flats=9., vox=None):
    "Meshed, cut down to a few triangles, and what is nearly flat made one flat: the marks of a chisel."
    p, q = mesh_from(f, lo, hi, vox or VOX); me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in p], [], [tuple(map(int, x)) for x in q]); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); active(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, target*1.25/max(1, tris(o))); bpy.ops.object.modifier_apply(modifier='d')
    m = o.modifiers.new('p', 'DECIMATE'); m.decimate_type = 'DISSOLVE'; m.angle_limit = math.radians(flats); bpy.ops.object.modifier_apply(modifier='p')
    m = o.modifiers.new('t', 'TRIANGULATE'); bpy.ops.object.modifier_apply(modifier='t')
    o.data.polygons.foreach_set('use_smooth', [False]*len(o.data.polygons)); o.data.validate(); return o

# ---------- marble ----------
CREAM, VIOLET, RAW, GILT, BRASS, DARK = (.94, .92, .87), (.66, .62, .84), (.42, .40, .47), (.80, .62, .30), (.78, .60, .28), (.33, .26, .25)      # (the look's MARBLE; its MARBLE_SHADE a little deeper, or a vein is lost in the brush)
CHIPPED = (.87, .85, .89)
def mixc(a, b, t): return tuple(a[i]*(1-t)+b[i]*t for i in range(3))
def vein(p):
    v = Vector(p); g = (v.x*.9+v.z*1.5+v.y*.6)*2.1+1.5*noise.noise(v*1.6); s = abs(g-math.floor(g)-.5)*2; a = max(0, 1-s/.42)**2
    g = (v.x*-1.4+v.z*.5+v.y*1.1)*1.6+1.3*noise.noise(v*2.3+Vector((7, 3, 1))); s = abs(g-math.floor(g)-.5)*2; b = max(0, 1-s/.3)**2
    return min(1, (a*.75+b*.4)*(.55+.45*noise.noise(v*.9+Vector((2, 9, 4)))))
SHADE = (.40, .34, .47)
PALE = (1., .99, .95)
LILAC, LILAC_DEEP = (.76, .75, .84), (.60, .58, .74)                # the look's MARBLE_SHADE, and what lies deepest
DBG = []
TREE = None                                                          # all of him as carved: what stands in the light of what
def _ways(n):
    out = []
    for i in range(n): z = 1-2*(i+.5)/n; r = math.sqrt(1-z*z); a = i*2.399963; out.append(Vector((r*math.cos(a), r*math.sin(a), z)))
    return out
WAYS = _ways(56); SKY = [Vector((0, 0, 1))]+[Vector((.42*math.cos(a), .42*math.sin(a), .907)) for a in (0, 1.57, 3.14, 4.71)]
def shade_of(V, N):
    """0 in the open and facing up, 1 underneath and in folds: under the arm, the belly, the chin and the peak, between the legs.
    The sun in the game makes no form on white, so it is painted: rays from each place, to what is near and to the midday sky."""
    out = np.zeros(len(V))
    for i in range(len(V)):
        n = Vector(N[i]); o = Vector(V[i])+n*.006; got = 0.; of = 0.
        for w in WAYS:
            c = w.dot(n)
            if c < .15: continue
            of += c; hit = TREE.ray_cast(o, w, .45)
            if hit[0] is not None: got += c*(1-hit[3]/.45)
        ao = got/max(of, 1e-6); under = sum(1-h[3]/.5 for h in (TREE.ray_cast(o, w, .5) for w in SKY) if h[0] is not None)/len(SKY)
        down = min(1, max(0, (-n.z-.1)/.7)); side = .04*min(1, max(0, 1-n.z/.5))
        out[i] = min(1, side+.7*down+1.25*max(0, ao-.1)+.35*under*(1 if n.z > -.2 else 0))
        if 'stats' in ARGS: DBG.append((ao, under, down, n.z))
    if 'stats' in ARGS: d = np.array(DBG); print('SHADE', np.round(np.percentile(out, (10, 30, 50, 70, 90)), 2), 'ao', np.round(np.percentile(d[:, 0], (10, 50, 90)), 2), 'under', np.round(np.percentile(d[:, 1], (10, 50, 90)), 2), 'down', np.round(np.percentile(d[:, 2], (10, 50, 90)), 2), 'nz', np.round(np.percentile(d[:, 3], (10, 50, 90)), 2)); DBG.clear()
    return out
def marble(o, whole=None, gilt=None, deep=None, soft=None):
    """Cream with soft lilac veins, each flat a shade of its own; dark raw stone where it broke, paler where it is chipped.
    In the corners, as the game reads it; alpha 0 on the sharp ridges, where the game dry-brushes an edge."""
    me = o.data; a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); r = random.Random(o.name)
    C = np.array([tuple(p.center) for p in me.polygons]); inside = whole(C) if whole is not None else np.zeros(len(C))
    Q = straight(C); chip = np.minimum(np.minimum(CHIPS['belly'](Q), CHIPS['peak'](Q)), np.minimum(CHIPS['plinth'](C), CHIPS['back'](C)))
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); ridge = [0.]*len(bm.verts)
    for e in bm.edges:
        if len(e.link_faces) == 2:
            t = e.calc_face_angle(0)
            for v in e.verts: ridge[v.index] = max(ridge[v.index], t)
    bm.free()
    VN = np.array([tuple(v.normal) for v in me.vertices]); FN = np.array([tuple(p.normal) for p in me.polygons])
    dark_v = shade_of(np.array([tuple(v.co) for v in me.vertices]), VN); dark_f = shade_of(C, FN)
    for p in me.polygons:
        c = p.center; n = p.normal; k = r.uniform(.985, 1.012)
        chipped = chip[p.index] < .012 and inside[p.index] < -.004; raw = not chipped and inside[p.index] < -.013
        gold = gilt is not None and gilt(c); kr = r.uniform(.8, 1.12)
        for li in p.loop_indices:
            vi = me.loops[li].vertex_index; v = me.vertices[vi].co; t = vein(v)
            if raw: col = mixc(RAW, (.30, .28, .36), min(1, 1.6*noise.noise(Vector(v)*11)**2))
            elif chipped: col = mixc(CHIPPED, RAW, .12*r.random())
            else:
                sh = (.6*dark_v[vi]+.4*dark_f[p.index])*(1-.4*min(1, max(0, -n.y)))      # (his front, which the bed sees at dusk and night, keeps less of the shade)
                lit = mixc(mixc(CREAM, LILAC, min(1, sh/.7)), LILAC_DEEP, max(0, sh-.7)/.3)
                lit = mixc(lit, PALE, .6*min(1, max(0, (n.z-.5)/.4))*(1-min(1, sh/.5)))      # (what faces up and is open: a pale rim round him by moonlight)
                col = mixc(mixc(mixc(lit, GILT, .62 if gold else 0), VIOLET, t*(.3 if gold else .8)*(1-.5*sh)), SHADE, .75 if deep is not None and deep(v) else 0)
            worn = 0 if raw or gold else min(1, max(0, (math.degrees(ridge[vi])-38)/22))*(1 if p.area < .006 else .35)
            a.data[li].color = (*[min(1, x*(kr if raw else k)) for x in col], 1-worn)
    me.color_attributes.active_color = a; me.materials.append(mat('marble'))
    if soft:                                                         # an arm is round: only what is a real edge stays one
        me.polygons.foreach_set('use_smooth', [True]*len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(soft))
    return o
def flat_colour(o, col, kind, wob=.04):
    me = o.data; a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); r = random.Random(o.name)
    for p in me.polygons:
        k = 1+r.uniform(-wob, wob) if not callable(col) else 1
        for li in p.loop_indices: a.data[li].color = (*[min(1, x*k) for x in (col(p, me.vertices[me.loops[li].vertex_index].co) if callable(col) else col)], 1)
    me.color_attributes.active_color = a; me.materials.append(mat(kind)); o.data.polygons.foreach_set('use_smooth', [False]*len(me.polygons)); return o
def mat(n):
    m = bpy.data.materials.get(n)
    if not m: m = bpy.data.materials.new(n); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (1, 1, 1, 1)
    return m
def join(objs, name):
    active(objs[0]); [x.select_set(True) for x in objs]
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = o.data.name = name; return o
def pivot(o, at):
    o.data.transform(Matrix.Translation(-Vector(at))); o.matrix_world = Matrix.Translation(Vector(at)); return o
def pydata(name, vs, fs):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in vs], [], fs); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); return o

def plaque():
    "Brass on the front of the plinth, hung a little askew, with something engraved that nobody reads."
    r = random.Random(4); w, h, t = .2, .075, .012; M = Matrix.Translation((.005, -.335, .245)) @ Matrix.Rotation(math.radians(-3.5), 4, 'Y') @ Matrix.Rotation(math.radians(1.3), 4, 'X')
    vs = [M @ Vector((sx*w*(1+r.uniform(-.03, .03)), sy*t, sz*h*(1+r.uniform(-.05, .05)))) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    o = pydata('plaque', vs, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]); flat_colour(o, BRASS, 'chrome'); out = [o]
    for row, z in enumerate((.03, -.005, -.04)):                     # lines of writing: dashes
        x = -.15+r.uniform(0, .02)
        while x < (.13 if row < 2 else .02):
            l = r.uniform(.025, .06); q = [M @ Vector((x+a, -t-.0015, z+b)) for a, b in ((0, -.008), (l, -.008), (l, .008), (0, .008))]; d = pydata('ink', q, [(0, 1, 2, 3)])
            if d.data.polygons[0].normal.y > 0: d.data.flip_normals()
            out.append(flat_colour(d, DARK, 'chrome', 0)); x += l+.018
    for sx in (-1, 1):                                               # two screws
        q = [M @ Vector((sx*(w-.022)+.012*math.cos(a), -t-.004, (h-.02)*sx+.012*math.sin(a))) for a in (0, 2.1, 4.2)]; d = pydata('screw', q, [(0, 1, 2)])
        if d.data.polygons[0].normal.y > 0: d.data.flip_normals()
        out.append(flat_colour(d, (.55, .42, .22), 'chrome', 0))
    return out

def leaned(cut): p = cut[0].copy(); p[1] += lean(p[2]); return (p, cut[1])
CUTS = [leaned(HEAD_CUT), ARM_POINT_CUT, ARM_HIP_CUT]
def in_mouth(c):
    Q = straight(np.array([tuple(c)])); return grin(Q)[0] < .01 and skin(Q)[0] < -.02 and TONGUE(Q)[0] > .008 and Q[0, 1] < 0
def eyes(o):
    "Laid on what was carved: dark, flat on top. Nothing impresses him."
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons]); out = []
    for i, (x, z) in enumerate(EYES):
        y = -.92*math.sqrt(max(R_AT(z)**2-x*x, 0))+lean(z); n = Vector((x, y/.85, .12)).normalized(); c = Vector((x, y, z)); t1 = Vector((0, 0, 1)).cross(n).normalized(); t2 = n.cross(t1)
        shape = [(0, -.004)]+[(.05*math.cos(a), .043*math.sin(a)) for a in [math.radians(180+180*k/8) for k in range(9)]]; shape[1] = (-.05, .013); shape[-1] = (.05, .013); vs = []
        for a, b in shape:
            hit, hn, _, _ = tree.ray_cast(c+n*.3+t1*a+t2*b, -n); vs.append((hit+hn*.005) if hit else c+t1*a+t2*b+n*.01)
        d = pydata('eye', vs, [(0, k, k+1) for k in range(1, len(shape)-1)])
        if sum((p.normal.dot(n) for p in d.data.polygons)) < 0: d.data.flip_normals()
        out.append(flat_colour(d, (.34, .29, .40), 'plaster', 0))
    return out
def stain(o):
    """A pigeon was here: a white splat on the front of his cap, a dark middle, two runs down towards the peak. Thin shells laid on
    what was carved, in matt plaster, so that they sit on the marble's sheen."""
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons]); r = random.Random(11); out = []
    c = Vector((.115, -.01, 1.945)); n = Vector((.22, -.72, .66)).normalized(); t1 = Vector((0, 0, 1)).cross(n).normalized(); t2 = n.cross(t1)      # t2: up along the cap
    def laid(pts, lift):
        vs = []
        for a, b in pts:
            hit, hn, _, _ = tree.ray_cast(c+n*.4+t1*a+t2*b, -n); vs.append((hit+hn*lift) if hit else c+t1*a+t2*b+n*lift)
        return vs
    def blob(name, at, rx, ry, col, lift, k=11, wob=.22):
        pts = [at]+[(at[0]+rx*math.cos(2*math.pi*i/k)*(1+r.uniform(-wob, wob)), at[1]+ry*math.sin(2*math.pi*i/k)*(1+r.uniform(-wob, wob))) for i in range(k)]
        d = pydata(name, laid(pts, lift), [(0, 1+i, 1+(i+1) % k) for i in range(k)]); fix(d); out.append(flat_colour(d, col, 'plaster', 0))
    def run(name, x, top, long, w, col, lift, lean=.0):
        pts = []; m = 5
        for i in range(m+1):
            f = i/m; ww = w*(1-.35*f)*(1.5 if i == m else 1); xx = x+lean*f; pts += [(xx-ww, top-long*f), (xx+ww, top-long*f)]
        pts.append((x+lean, top-long-w*1.6)); fs = [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(m)]+[(2*m, 2*m+1, 2*m+2)]
        d = pydata(name, laid(pts, lift), fs); fix(d); out.append(flat_colour(d, col, 'plaster', 0))
    def fix(d):
        if sum(p.normal.dot(n) for p in d.data.polygons) < 0: d.data.flip_normals()
    WHITE, RIM, GREY, MIDDLE = (.99, .99, .96), (.78, .80, .74), (.66, .68, .60), (.34, .36, .28)      # (white on marble is lost: a dull rim round it)
    blob('splat_rim', (0, 0), .098, .074, RIM, .004, 12, .25); run('run_a_rim', -.035, -.03, .15, .024, RIM, .004, -.012); run('run_b_rim', .045, -.03, .085, .019, RIM, .004, .008)
    blob('spot_a', (.13, .035), .017, .014, RIM, .004, 6, .3); blob('spot_b', (-.115, -.075), .012, .011, RIM, .004, 6, .3)
    blob('splat', (0, 0), .078, .058, WHITE, .0065); run('run_a', -.035, -.03, .135, .015, WHITE, .0065, -.011); run('run_b', .045, -.03, .07, .011, WHITE, .0065, .007)
    blob('splat_grey', (.006, .006), .048, .034, GREY, .009, 9); blob('splat_middle', (.012, .01), .024, .017, MIDDLE, .012, 7, .3); run('run_grey', -.035, -.02, .105, .007, GREY, .009, -.008)
    return out
def statue():
    made = {}
    global TREE; from mathutils.bvhtree import BVHTree; carved = {}; vs, fs = [], []
    for name, (f, (lo, hi), n, cut, whole) in PARTS.items():
        arm = name.startswith('Arm'); o = carved[name] = carve(name, f, lo, hi, n if not ROUGH else n//2, 6. if arm else 9., .008 if arm and not ROUGH else None)
        k = len(vs); vs += [v.co.copy() for v in o.data.vertices]; fs += [tuple(k+x for x in p.vertices) for p in o.data.polygons]
    TREE = BVHTree.FromPolygons(vs, fs)
    for name, (f, (lo, hi), n, cut, whole) in PARTS.items():
        arm = name.startswith('Arm'); o = carved[name]
        gilt = (lambda c: c.z > 1.775+lean(c.z)*0 and (c.x**2+((c.y-lean(c.z))/.92)**2)**.5 > .268 and c.z < 1.98 and c.y-lean(c.z) > -.2) if name == 'Head' else None
        marble(o, whole, gilt, in_mouth if name == 'Head' else None, 34 if arm else None); made[name] = (o, leaned(cut) if name == 'Head' else cut)
    body = join([made['Body'][0]]+plaque(), 'Body'); out = [body]
    made['Head'] = (join([made['Head'][0]]+eyes(made['Head'][0])+stain(made['Head'][0]), 'Head'), made['Head'][1])
    for name in ('ArmPoint', 'ArmHip', 'Head'): o, cut = made[name]; out.append(pivot(o, cut[0]))
    return out

def lying(o, name, face_up=None, along=None):
    "A copy of a piece as it lies on the ground: its length along x, its flattest side down, the ground under its middle."
    c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); c.name = c.data.name = name
    P = np.array([o.matrix_world @ v.co for v in c.data.vertices]); P -= P.mean(0); w, V = np.linalg.eigh(np.cov(P.T)); X, Z = V[:, 2], V[:, 0]
    if along is not None: X = unit(along)
    if face_up is not None: Z = unit(np.asarray(face_up, float)-X*(np.asarray(face_up, float) @ X))
    Y = np.cross(Z, X); M = np.stack([X, Y, Z])                      # rows: the new axes
    if np.linalg.det(M) < 0: M[1] *= -1
    Q = P @ M.T; Q -= A((Q[:, 0].max()+Q[:, 0].min())/2, (Q[:, 1].max()+Q[:, 1].min())/2, Q[:, 2].min())
    c.data.vertices.foreach_set('co', Q.ravel()); c.data.update(); c.matrix_world = Matrix(); return c

def rope_span():
    "One metre of rope from the origin towards the front (+Z in the game): three strands, twisted, in two shades of hemp."
    n, seg, r = 6, 10, .021; vs, fs = [], []
    for i in range(seg+1):
        for k in range(n):
            a = 2*math.pi*k/n+i*.5; rr = r*(1.12 if k % 2 == 0 else .86); vs.append((rr*math.cos(a), -i/seg, rr*math.sin(a)))
    for i in range(seg):
        for k in range(n): j = (k+1) % n; fs.append((i*n+k, i*n+j, (i+1)*n+j, (i+1)*n+k))
    fs += [tuple(range(n)), tuple(range(seg*n, seg*n+n))]; o = pydata('rope_span', vs, fs); me = o.data
    def col(p, v): k = int(round(math.atan2(v.z, v.x)/(2*math.pi/n)-(-v.y*seg)*.5/(2*math.pi/n)*1)) ; return (.86, .75, .53) if (p.index // 1) % 2 == 0 else (.70, .56, .36)
    flat_colour(o, col, 'cloth'); o.data.polygons.foreach_set('use_smooth', [True]*len(me.polygons)); return o
def rope_knot():
    P = lambda t, R=.03: A(R*math.cos(t)*(1.2+.5*math.cos(1.5*t)), R*math.sin(t)*(1.2+.5*math.cos(1.5*t)), R*.9*math.sin(1.5*t))
    pts = [P(4*math.pi*i/26) for i in range(27)]
    def f(Q):
        d = None
        for a, b in zip(pts, pts[1:]): e = cone(a, b, .0185, .0185)(Q); d = e if d is None else np.minimum(d, e)
        return d
    global VOX; keep = VOX; VOX = .005; o = carve('rope_knot', f, (-.08,)*3, (.08,)*3, 150, 4.); VOX = keep
    r = random.Random(2); flat_colour(o, lambda p, v: (.86, .75, .53) if (p.index*7 % 5) < 3 else (.72, .58, .38), 'cloth'); return o

def export(name, objs):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; os.makedirs(f'{D}/out', exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=f'{D}/out/{name}.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_vertex_color='ACTIVE', export_animations=False, export_skins=False)
    v = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]; lo = [min(p[i] for p in v) for i in range(3)]; hi = [max(p[i] for p in v) for i in range(3)]
    for o in objs:
        q = [o.matrix_world @ v.co for v in o.data.vertices]; print('PART', o.name, 'from (%.2f %.2f %.2f) to (%.2f %.2f %.2f)' % (min(p.x for p in q), min(p.z for p in q), -max(p.y for p in q), max(p.x for p in q), max(p.z for p in q), -min(p.y for p in q)))
    print('CARGO', name, 'size x y z (game): %.2f %.2f %.2f' % (hi[0]-lo[0], hi[2]-lo[2], hi[1]-lo[1]), 'from (%.2f %.2f %.2f) to (%.2f %.2f %.2f)' % (lo[0], lo[2], -hi[1], hi[0], hi[2], -lo[1]), sum(tris(o) for o in objs), 'triangles;', ' '.join('%s:%d at (%.3f %.3f %.3f)' % (o.name, tris(o), o.location.x, o.location.z, -o.location.y) for o in objs))

# ---------- pictures ----------
def look(sets):
    for m in bpy.data.materials:
        nt = m.node_tree; b = nt.nodes['Principled BSDF']; a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Col'; g = nt.nodes.new('ShaderNodeGamma'); g.inputs[1].default_value = 2.2
        nt.links.new(a.outputs[0], g.inputs[0]); nt.links.new(g.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .35 if m.name == 'chrome' else .85; b.inputs['Metallic'].default_value = .8 if m.name == 'chrome' else 0
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x = 700; sc.render.resolution_y = 900; sc.view_settings.view_transform = 'Standard'; sc.render.image_settings.file_format = 'JPEG'; sc.render.image_settings.quality = 88
    w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.62, .74, .9, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .55; sc.world = w
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sun.data.energy = 2.6; sun.data.color = (1, .95, .86); sun.rotation_euler = (math.radians(52), 0, math.radians(-38)); sc.collection.objects.link(sun)
    g = pydata('ground', [(-30, -30, 0), (30, -30, 0), (30, 30, 0), (-30, 30, 0)], [(0, 1, 2, 3)]); gm = bpy.data.materials.new('g'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.55, .36, .22, 1); gm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1; g.data.materials.append(gm)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 90; os.makedirs(f'{D}/renders', exist_ok=True)
    everything = [o for objs, _ in sets.values() for o in objs]
    for name, (objs, views) in sets.items():
        for o in everything: o.hide_render = o not in objs
        for view, frm, at in views:
            cam.location = frm; cam.rotation_euler = (Vector(at)-Vector(frm)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = f'{D}/renders/{name}_{view}.jpg'; bpy.ops.render.render(write_still=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
parts = statue(); export('statue', parts)
loose = {'statue_arm_point': lying(parts[1], 'statue_arm_point'), 'statue_arm_hip': lying(parts[2], 'statue_arm_hip'), 'statue_head': lying(parts[3], 'statue_head', face_up=(0, -1, 0), along=(0, 0, 1))}
for n, o in loose.items(): export(n, [o])
span, knot = rope_span(), rope_knot(); export('rope_span', [span]); export('rope_knot', [knot])
if 'look' in ARGS:
    for i, o in enumerate(loose.values()): o.location = ((i-1)*1.25, 0, 0)
    span.location = (-.6, -.6, .03); knot.location = (.3, -.9, .04)
    look({'statue': (parts, [('front', (0, -6.2, 1.5), (0, 0, 1.12)), ('three_quarter', (-3.6, -5.0, 1.9), (0, 0, 1.12)), ('side', (-6.2, 0, 1.5), (0, 0, 1.12)), ('back', (2.2, 5.8, 1.7), (0, 0, 1.12)), ('face', (-.9, -2.6, 1.9), (0, -.05, 1.62)), ('stain', (.9, -2.4, 2.3), (.05, 0, 1.8)), ('far', (-14, -24, 2.4), (0, 0, 1.3))]),
          'broken': ([parts[0]], [('three_quarter', (-3.6, -5.0, 1.9), (0, 0, 1.0)), ('front', (0, -6.2, 1.5), (0, 0, 1.0)), ('far', (-9, -17, 2.4), (0, 0, 1.0))]),
          'pieces': (list(loose.values())+[span, knot], [('lying', (.6, -11, 7), (0, -.3, .2)), ('behind', (-.6, 11, 6), (0, -.3, .2))])})
