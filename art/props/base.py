"""What every prop here is built with. The modelling tools are the truck's (art/truck/kit.py) and the sculpting ones in lib.py;
this adds the colours, small details for things in the hand, and the export.
Axes while building: x = the prop's left, y = backwards, z = up, so the .glb faces +Z."""
import sys, os, math, random
D = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(D))
sys.path[:0] = [f'{ROOT}/art/truck', D]; sys.dont_write_bytecode = True
import bpy, bmesh, numpy as np
from mathutils import Vector, Matrix
import kit
from kit import box, lathe, tube, mesh, link, apply, active, decal, bvh, blob, smooth_path, sub, move, words, rrect, MATS
R = math.radians

# name: colour. The name starts with one of the game's materials (docs/ART.md)
COLOURS = {
    # glass and the jar
    'glass': '#b9e2dc', 'eye_aqua': '#86c4bd', 'eye_aqua_deep': '#4f9a98', 'eye_shine': '#fbf6e4', 'eye_white': '#fff6e2', 'eye_yolk': '#ffb52e', 'paint_lid': '#cf4636', 'paint_lid_side': '#b83a30', 'steel_rust': '#8f5344', 'steel_bare': '#a9a3ab',
    'cloth_tape': '#f0dfb2', 'cloth_tape_edge': '#d9c08a', 'toy_ink': '#38283f', 'toy_dark': '#4a3350',
    # pills: candy
    'toy_pink': '#f4569c', 'toy_turq': '#22c3bd', 'toy_sun': '#ffc527', 'toy_star': '#ffe04a', 'toy_lilac': '#a97be8', 'toy_lilac_d': '#6b3fae', 'toy_coral': '#ff6a45', 'toy_coral_d': '#d94328', 'toy_sky': '#8fd6ef', 'toy_deep': '#4a2f4c', 'toy_plum': '#33233f', 'toy_heart': '#ee3150', 'toy_heart_in': '#ffd9c9', 'glow_lime': '#a4ff3c', 'glow_green': '#27c447', 'toy_green_d': '#1d7a48', 'toy_white': '#fdf3e0', 'cloth_thread': '#fbeecb',
    # the everyday set
    'cloth_hay': '#edc67a', 'cloth_hay_dark': '#cf9f5a', 'cloth_hay_pale': '#f8dd9c', 'cloth_hay_deep': '#a87a45', 'cloth_twine': '#a4543f', 'cloth_rust': '#8e5647', 'toy_mustard': '#d9a63c', 'steel_rusty': '#7d5650', 'steel_frame': '#4d4452', 'paint_main': '#3f978f', 'paint_second': '#e8d8b2', 'rubber_lug': '#3b3543', 'cloth_rope': '#e2c78e', 'cloth_rope_dark': '#b98d58',
    'wood': '#c49f76', 'wood_old': '#a8917c', 'wood_dark': '#7d5746', 'wood_new': '#e0bd88', 'wood_red': '#b5503f', 'wood_split': '#ecd0a0',
    'toy_red': '#c8483b', 'toy_red_d': '#a5372f', 'toy_cream': '#f2e4c6', 'toy_cream_d': '#d8c39c', 'toy_ice': '#cfeaf0', 'toy_ice_d': '#a3d3e2', 'chrome': '#d9d3c8',
    'paint_red': '#c23c33', 'paint_red_d': '#9c2f2c', 'paint_mustard': '#d9a63c', 'steel': '#94929b', 'steel_dark': '#5a4f60', 'rubber': '#4b4450', 'rubber_dark': '#352c3c', 'rubber_band': '#d8452f',
    'eye_water': '#6db9d8', 'eye_water_deep': '#4595bd', 'toy_blue': '#3a6ea8',
    'eye_amber': '#74371b', 'eye_amber_l': '#c97a2c', 'eye_amber_d': '#6d3222', 'toy_foam': '#fdf0d2',
    'toy_meat': '#c93b3b', 'toy_meat_d': '#9e2934', 'toy_meat_l': '#e4685a', 'toy_fat': '#fae3c4', 'toy_bone': '#f6e8c9', 'toy_bone_d': '#d9c096', 'toy_marrow': '#d98a6a', 'toy_skin': '#d98a5c', 'cloth_paper': '#e3b98a', 'cloth_paper_d': '#c99a6c', 'cloth_paper_in': '#f1d3a8',
    'plaster_red': '#b5614d', 'plaster_pale': '#dda07a', 'plaster_rock': '#cc7d5c', 'plaster_rock_l': '#e5a87e', 'plaster_rock_d': '#a9604c', 'rubber_cone': '#f0702a', 'rubber_white': '#f7ecd6', 'rubber_scuff': '#8d4738',
    'cloth_note': '#9db983', 'cloth_note_d': '#4c7556', 'cloth_note_l': '#dbe2b6', 'cloth_label': '#f5e4bd', 'glow_flame': '#ffd27a', 'paint_blue': '#3f7f96', 'paint_blue_d': '#2f6076',
}
COLOURS.update({'cloth_hemp': '#e39a2e', 'cloth_hemp_dark': '#b06a22', 'cloth_hemp_pale': '#f4c35c', 'toy_cap': '#f0642f', 'rubber_patch': '#d8552f', 'rubber_patch_2': '#e8c06a', 'wood_blue': '#4f8f96', 'wood_grey': '#9a8f8a', 'wood_cream': '#f0e2bf', 'cloth_twine_teal': '#3f978f', 'cloth_twine_teal_d': '#2f7670'})
ROUGH = {'glass': .1, 'eye': .22, 'toy': .45, 'cloth': .92, 'paint': .45, 'steel': .5, 'wood': .85, 'rubber': .75, 'plaster': .92, 'chrome': .34, 'glow': .5}

def start():
    bpy.ops.wm.read_factory_settings(use_empty=True); MATS.clear(); kit.SIDE.clear()
    for n, c in COLOURS.items():
        m = bpy.data.materials.new(n); m.diffuse_color = (*kit.srgb(c), 1); MATS[n] = m

def tint(o, f):
    """f(vertex position, normal) -> a brightness or an (r, g, b) to multiply by."""
    a = o.data.color_attributes['Col']
    for v, d in zip(o.data.vertices, a.data):
        t = f(v.co, v.normal); t = (t,)*3 if isinstance(t, (int, float)) else t; d.color = (*[d.color[i]*t[i] for i in range(3)], 1)
    return o

def shade(o, lo=.8, hi=1.06, z0=None, z1=None):
    """Darker below, paler on top: a painted fall of light, so a small thing never reads flat."""
    zs = [v.co.z for v in o.data.vertices]; z0 = min(zs) if z0 is None else z0; z1 = max(zs) if z1 is None else z1
    return tint(o, lambda p, n: lo+(hi-lo)*max(0, min(1, (p.z-z0)/max(1e-6, z1-z0))))

def cut(o, tool, mat=None):
    """Take `tool` out of `o`. The faces it leaves have the tool's colour."""
    m = o.modifiers.new('b', 'BOOLEAN'); m.operation = 'DIFFERENCE'; m.object = tool; m.solver = 'EXACT'; m.material_mode = 'TRANSFER'
    apply(o); bpy.data.objects.remove(tool); fix(o); return o

def fix(o):
    for n, kind, dom, val in (('Wear', 'FLOAT', 'CORNER', 1.),):
        if n not in o.data.attributes: w = o.data.attributes.new(n, kind, dom); w.data.foreach_set('value', [val]*len(w.data))
    a = o.data.color_attributes.get('Col')
    if a is None: kit.paint(o)
    else:
        for d in a.data:
            if sum(d.color[:3]) < .01: d.color = (1, 1, 1, 1)
    o.data.polygons.foreach_set('use_smooth', [True]*len(o.data.polygons)); return o

def sdf(f, lo, hi, vox, tris, mat, k=1):
    """A smooth sculpted shape (lib.py) thinned to `tris` triangles."""
    import lib
    o = lib.sculpt_mesh('s', lambda P: f(P), lo, hi, vox, tris); o.data.materials.append(MATS[mat]); kit.paint(o); return o

def ribbon(pts, w, place, mat, n=6, ends=True):
    """A flat brush stroke of width w along (a, b) points, laid down by place(a, b)."""
    P = [Vector(p) for p in smooth_path([(a, b, 0) for a, b in pts], n)] if len(pts) > 2 else [Vector((*pts[0], 0)).lerp(Vector((*pts[1], 0)), i/3) for i in range(4)]
    vs, fs = [], []; h = w/2
    for i, p in enumerate(P):
        t = (P[min(i+1, len(P)-1)]-P[max(i-1, 0)]).normalized(); s = Vector((-t.y, t.x, 0)); vs += [p+s*h, p-s*h]
        if i: fs.append((2*i-2, 2*i-1, 2*i+1, 2*i))
    if ends:
        for i, sg in ((0, -1), (len(P)-1, 1)):
            t = (P[min(i+1, len(P)-1)]-P[max(i-1, 0)]).normalized()*sg; s = Vector((-t.y, t.x, 0)); b = len(vs)
            vs += [P[i]+t*h*math.sin(q)+s*h*math.cos(q) for q in (R(45), R(90), R(135))]; e = (2*i, b, b+1, b+2, 2*i+1); fs.append(e if sg > 0 else e[::-1])
    o = mesh([place(p.x, p.y) for p in vs], fs, mat, fix=False); return face_out(o, place)

def face_out(o, place):
    """Turn a laid-down patch so that it faces the way `place` lifts it."""
    a = (place(0, 0, 1)-place(0, 0, 0)).normalized()
    if sum(p.normal.dot(a)*p.area for p in o.data.polygons) < 0: o.data.flip_normals()
    return o

def sheet(outline, place, mat, nx=10, ny=4):
    """A patch with an outline [(a_left(b), a_right(b))...] given as rows [(b, a0, a1)], laid down by place."""
    vs = [place(a0+(a1-a0)*i/nx, b) for b, a0, a1 in outline for i in range(nx+1)]; W = nx+1
    fs = [(r*W+i, r*W+i+1, (r+1)*W+i+1, (r+1)*W+i) for r in range(len(outline)-1) for i in range(nx)]
    return face_out(mesh(vs, fs, mat, fix=False), place)

# Capitals as brush strokes in a box 1 wide and 1 high: written by hand, no font
STROKES = {
    'A': [[(.05, 0), (.45, 1.02)], [(.45, 1.0), (.95, .02)], [(.2, .36), (.8, .40)]], 'B': [[(.12, 0), (.10, 1)], [(.10, 1), (.75, .92), (.72, .6), (.15, .52)], [(.15, .52), (.92, .46), (.85, .04), (.1, .0)]], 'C': [[(.9, .85), (.5, 1.02), (.1, .55), (.45, 0), (.95, .15)]],
    'D': [[(.12, 0), (.1, 1)], [(.05, 1), (.85, .85), (.9, .25), (.05, 0)]], 'E': [[(.85, .98), (.12, 1), (.15, 0), (.9, .04)], [(.15, .52), (.72, .55)]], 'F': [[(.15, -.02), (.12, 1.0)], [(.08, 1.0), (.95, .96)], [(.14, .52), (.74, .56)]],
    'G': [[(.9, .82), (.5, 1.02), (.1, .55), (.45, 0), (.88, .15), (.9, .45)], [(.55, .47), (1., .45)]], 'H': [[(.12, 0), (.1, 1)], [(.88, 0), (.9, 1)], [(.1, .5), (.9, .54)]], 'I': [[(.5, 0), (.48, 1)]], 'K': [[(.12, 0), (.1, 1)], [(.9, 1), (.14, .45)], [(.3, .56), (.92, 0)]],
    'L': [[(.15, 1.0), (.18, .03)], [(.18, .02), (.88, .06)]], 'M': [[(.05, 0), (.12, 1)], [(.12, 1), (.5, .4)], [(.5, .4), (.88, 1)], [(.88, 1), (.96, 0)]], 'N': [[(.1, 0), (.12, 1.0)], [(.12, 1.0), (.86, .02)], [(.86, .02), (.9, 1.04)]],
    'O': [[(.5, 1.), (.08, .55), (.45, 0), (.92, .45), (.55, 1.0), (.42, .98)]], 'P': [[(.14, -.02), (.12, 1.0)], [(.06, .98), (.72, .98), (.88, .72), (.62, .47), (.14, .46)]], 'R': [[(.14, 0), (.12, 1)], [(.06, .98), (.82, .92), (.7, .5), (.14, .48)], [(.4, .48), (.92, 0)]],
    'S': [[(.86, .84), (.55, 1.02), (.16, .82), (.42, .55), (.82, .32), (.6, -.01), (.1, .13)]], 'T': [[(.5, 0), (.5, 1)], [(.05, 1), (.96, .97)]], 'U': [[(.1, 1.0), (.14, .28), (.48, -.02), (.82, .24), (.9, 1.02)]], 'V': [[(.05, 1), (.45, 0)], [(.45, 0), (.95, 1)]], 'W': [[(.02, 1), (.25, 0)], [(.25, 0), (.5, .7)], [(.5, .7), (.75, 0)], [(.75, 0), (.98, 1)]], 'Y': [[(.05, 1), (.48, .5)], [(.95, 1), (.48, .5), (.42, 0)]], 'Z': [[(.1, 1), (.9, .96)], [(.9, .96), (.08, .04)], [(.08, .04), (.95, .02)]],
    '!': [[(.5, 1), (.46, .34)], [(.44, .02), (.46, .04)]], '$': [[(.86, .80), (.5, .95), (.16, .76), (.45, .52), (.82, .3), (.55, .05), (.1, .17)], [(.5, 1.15), (.48, -.15)]], '1': [[(.3, .8), (.55, 1), (.55, 0)]], '0': [[(.5, 1.), (.1, .5), (.5, 0), (.9, .5), (.52, 1.0)]], '5': [[(.85, 1), (.2, .98), (.18, .58)], [(.18, .58), (.8, .6), (.75, .05), (.12, .05)]],
}
def scrawl(text, place, at, h, w, gap, pen, mat='toy_ink', seed=3, wob=.06, n=4):
    """Handwritten words; at: (a, b) of the first letter's foot. h, w: a letter's size; pen: the marker's width."""
    r = random.Random(seed); a, b = at; out = []
    for ch in text:
        if ch == ' ': a += w*.7; continue
        cw = w*(.35 if ch in 'I!1' else 1); dy, s, sl = r.uniform(-wob, wob)*h, 1+r.uniform(-wob, wob), r.uniform(-wob, wob)*1.4
        for st in STROKES[ch]:
            q = [(a+cw*(x-(.5 if cw < w else 0))+(cw*.5 if cw < w else 0)+sl*h*y, b+dy+h*s*y) for x, y in st]; out.append(ribbon(q, pen*r.uniform(.92, 1.1), place, mat, n))
        a += cw+gap
    return out

def flat(origin, right, up):
    O, X, Y = Vector(origin), Vector(right).normalized(), Vector(up).normalized(); N = X.cross(Y)
    return lambda a, b, l=0: O+X*a+Y*b+N*l
def round_(r, z, tilt=0, ax=0, ay=0, lift=0, s=1):
    """Laid round a standing cylinder, its middle in front (-y)."""
    c, q = math.cos(R(tilt)), math.sin(R(tilt))
    def f(a, b, l=0):
        a, b = a*c-b*q+ax, a*q+b*c+ay; t = a/r; k = r+lift+l; return Vector((k*math.sin(t), -k*math.cos(t), z+b))
    return f

# ---------- finishing ----------
def part(name, objs, pivot=(0, 0, 0), parent=None, sharp=50):
    """Joins pieces into one named, moving part with crisp soft edges."""
    objs = [fix(o) for o in objs if o]; active(objs[0]); [o.select_set(True) for o in objs]
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = o.data.name = name; me = o.data
    o.data.transform(Matrix.Translation(-Vector(pivot))); o.matrix_world = Matrix.Translation(pivot)
    me.set_sharp_from_angle(angle=R(sharp)); w = o.modifiers.new('w', 'WEIGHTED_NORMAL'); w.keep_sharp = True; w.weight = 60; apply(o); o.data.name = name; bake(o)
    if parent: bpy.context.view_layer.update(); o.parent = parent; o.matrix_parent_inverse = parent.matrix_world.inverted()
    return o

enc = lambda c: 0 if c <= 0 else min(1, 12.92*c if c <= .0031308 else 1.055*c**(1/2.4)-.055)
def bake(o):
    """Colour times tint into the corners (sRGB, alpha 0 = worn), so only the game's own materials are left."""
    me = o.data; src = [tuple(d.color)[:3] for d in me.color_attributes['Col'].data]; wear = [x.value for x in me.attributes['Wear'].data]
    names = [m.name.split('.')[0] for m in me.materials]; base = [tuple(m.diffuse_color)[:3] for m in me.materials]; kinds = sorted({n.split('_')[0] for n in names}); at = [kinds.index(n.split('_')[0]) for n in names]
    me.color_attributes.remove(me.color_attributes['Col']); me.attributes.remove(me.attributes['Wear']); a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); new = []
    for p in me.polygons:
        b = base[p.material_index]; new.append(at[p.material_index])
        for li in p.loop_indices: t = src[me.loops[li].vertex_index]; a.data[li].color = (*[enc(b[i]*t[i]) for i in range(3)], wear[li])
    me.color_attributes.active_color = a; me.materials.clear()
    for k in kinds:
        m = bpy.data.materials.get('plain:'+k)
        if not m: m = bpy.data.materials.new('plain:'+k); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (1, 1, 1, 1)
        me.materials.append(m)
    me.polygons.foreach_set('material_index', new)

def grip(name, at, up=(0, 0, 1), parent=None):
    """Where a fist's middle goes; its +Y in the game is the way that is up in the fist."""
    e = link(bpy.data.objects.new(name, None)); e.empty_display_size = .04
    e.matrix_world = Matrix.Translation(at) @ Vector((0, 0, 1)).rotation_difference(Vector(up).normalized()).to_matrix().to_4x4()
    if parent: bpy.context.view_layer.update(); e.parent = parent; e.matrix_parent_inverse = parent.matrix_world.inverted()
    return e

def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
# How far each finished prop is pushed out of true (wonk): nothing stands straight, most have a fat foot.
WONK = {'hubcap': dict(fat=(1, 1, 1.7)), 'bean_can': dict(fat=(1.33, 1.33, 1.33)), 'jar_fun_pills': dict(fat=(1.3, 1.3, 1.3)), 'jar_broken': dict(fat=(1.3, 1.3, 1.3)), **{f'pill_{i}': dict(fat=(1.3, 1.3, 1.3)) for i in range(1, 9)}, **{f'beer_shard_{i}': dict(fat=(1.3, 1.3, 1.3)) for i in range(1, 4)}, 'crate': dict(lean=(.07, .035), taper=.20, twist=6), 'water_jug': dict(lean=(.05, -.03), taper=.20, fat=(1.05, 1.05, 1)), 'cash_note': dict(fat=(1.3, 1.3, 1.3)),
        'cooler': dict(lean=(.07, .05), taper=.22, twist=4), 'lantern': dict(lean=(.09, .05), taper=-.18, fat=(1.14, 1.14, 1)), 'traffic_cone': dict(lean=(.16, .06), fat=(1.16, 1.16, .88), twist=8), 'hay_bale': dict(taper=.10, twist=6, sag=.045, lean=(.05, .02)),
        'egg_crate': dict(lean=(-.09, .05), taper=-.16, twist=-7), 'spare_wheel': dict(fat=(1.0, .985, 1.06), lean=(.02, 0)), 'cattle_skull': dict(fat=(1.12, 1.12, 1.12), lean=(.06, .02), twist=5),
        'beer_bottle': dict(fat=(1.45, 1.45, 1.3), lean=(.07, .03), taper=.24, twist=10), 'beer_bottle_empty': dict(fat=(1.45, 1.45, 1.3), lean=(.07, .03), taper=.24, twist=10), 'beer_broken_neck': dict(fat=(1.42, 1.42, 1.3), lean=(.07, .03)), 'beer_broken_base': dict(fat=(1.5, 1.5, 1.3)),
        'rock_small': dict(fat=(1.27, 1.2, 1.22)), 'rock_big': dict(taper=.12, lean=(.05, .02))}
def export(name, root):
    if name in WONK: wonk(root, **WONK[name])
    objs = [root, *root.children_recursive]; bpy.context.view_layer.update()
    for m in list(bpy.data.materials):
        if not m.name.startswith('plain:'): bpy.data.materials.remove(m)
    for m in list(bpy.data.materials): m.name = m.name[6:]
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]
    bpy.ops.export_scene.gltf(filepath=f'{D}/out/{name}.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_vertex_color='ACTIVE', export_animations=False, export_skins=False)
    v = [o.matrix_world @ v.co for o in objs if o.type == 'MESH' for v in o.data.vertices]; s = [max(p[i] for p in v)-min(p[i] for p in v) for i in range(3)]
    print('PROP', name, f'{s[0]:.3f} x {s[2]:.3f} x {s[1]:.3f}', sum(tris(o) for o in objs if o.type == 'MESH'), ' '.join(f'{o.name}:{tris(o)}' for o in objs if o.type == 'MESH'), '|', ' '.join(o.name for o in objs if o.type == 'EMPTY'))

# ---------- the wonk: nothing is quite square, straight, level or the same twice (docs/briefs/PLAN.md) ----------
def jit(seed, amount=.06, warm=.02):
    """A tint of its own for one plank or panel: a little lighter or darker, a little warmer or cooler."""
    r = random.Random(seed); k = 1+r.uniform(-amount, amount); w = r.uniform(-warm, warm); return (k*(1+w), k, k*(1-w))

def crooked(c, size, mat='wood', seed=1, lean=2.5, longer=.03, tint_=.07, bevel=.012, seg=2, rot=(0, 0, 0), wob=.006):
    """A board that was sawn by eye: its own length, its own tint, nailed on a little askew."""
    r = random.Random(repr((seed, c))); u = max(range(3), key=lambda i: size[i]); s = list(size); s[u] += r.uniform(-longer, longer)
    cc = list(c); cc[u] += r.uniform(-longer, longer)*.5; a = [rot[i]+R(r.uniform(-lean, lean)) if i != u else rot[i] for i in range(3)]
    return box(tuple(cc), tuple(s), mat, bevel, tuple(a), jit(r.random(), tint_), seg, wob=wob)

def dent(objs, at, r, push):
    """Knocked in (or out) at `at`: everything within r goes along, most in the middle. Before part()."""
    for o in objs if isinstance(objs, (list, tuple)) else [objs]:
        if o: kit.move_near(o, at, r, push)
    return objs

def daub(o, at, r, tint_):
    """A soft painted spot (sun-bleached, sooty, a second coat): vertices near `at` take the tint. Before part()."""
    at = Vector(at); t3 = (tint_,)*3 if isinstance(tint_, (int, float)) else tint_; a = o.data.color_attributes['Col']
    for v, d in zip(o.data.vertices, a.data):
        k = (v.co-at).length/r
        if k < 1: f = (1-k*k)**2; d.color = (*[d.color[i]*(1+(t3[i]-1)*f) for i in range(3)], 1)
    return o

def patch(tree, p, d, w, h, seed, mat, right=None, stitch='cloth_thread', lift=.0015, n=6):
    """A mended place: a lopsided patch laid on what is at p (seen along d), sewn or riveted round its edge."""
    d = Vector(d).normalized(); right = Vector(right).normalized() if right else d.orthogonal(); up = right.cross(d).normalized(); r = random.Random(seed)
    sh = [(a*(1+r.uniform(-.12, .12)), b*(1+r.uniform(-.12, .12))) for a, b in rrect(w, h, min(w, h)*.35, 3)]
    out = [decal(tree, Vector(p)-d*.25, d, right, sh, mat, 2, lift)]
    if stitch:
        for i in range(n):
            q = 2*math.pi*(i+r.uniform(-.2, .2))/n; a, b = w*.78*math.cos(q), h*.78*math.sin(q); hit, nn, _, _ = tree.ray_cast(Vector(p)-d*.25+right*a+up*b, d)
            if hit is None: continue
            t = (right*-math.sin(q)+up*math.cos(q)).normalized()*min(w, h)*.2; out.append(tube([hit-d*(lift+.002)-t, hit-d*(lift+.005), hit-d*(lift+.002)+t], min(w, h)*.045, stitch, 4))
    return [o for o in out if o]

def wonk(root, lean=(0, 0), fat=(1, 1, 1), taper=0., twist=0., sag=0., skew=0.):
    """The finished prop pushed out of true, all its parts and grips together: lean (x, y metres per metre of height), fat (times, about
    the middle of its foot), taper (+: a wider foot, -: a bigger head), twist (degrees over its height), sag (its middle drops, metres,
    for long things along x), skew (its top slides round: y per metre of x). The foot stays on the ground."""
    bpy.context.view_layer.update(); objs = [root, *root.children_recursive]
    zs = [(o.matrix_world @ v.co).z for o in objs if o.type == 'MESH' for v in o.data.vertices]; xs = [(o.matrix_world @ v.co).x for o in objs if o.type == 'MESH' for v in o.data.vertices]
    H = max(max(zs), 1e-3); L = max(max(abs(x) for x in xs), 1e-3)
    def f(p):
        k = max(0, min(1.2, p.z/H)); s = 1+taper*(.5-k); a = R(twist)*k; x, y = p.x*fat[0]*s, p.y*fat[1]*s
        x, y = x*math.cos(a)-y*math.sin(a), x*math.sin(a)+y*math.cos(a)
        return Vector((x+lean[0]*p.z, y+lean[1]*p.z+skew*p.x*k, p.z*fat[2]-sag*(1-(p.x/L)**2)*k))
    to = {}
    for o in objs:
        M = o.matrix_world.copy(); N = M.copy(); N.translation = f(M.translation); to[o] = N
        if o.type == 'MESH':
            Ni = N.inverted()
            for v in o.data.vertices: v.co = Ni @ f(M @ v.co)
    for o in objs: o.matrix_world = to[o]; bpy.context.view_layer.update()      # (parents come before their children in objs)
    return root

def stack(prof, mats, n=4, midx=None):
    """A chunky body built of rounded-rectangle rings, bottom to top: prof = [(z, half x, half y, corner radius, dx, dy, turn in degrees)]
    (the last three may be left out). Each ring can be fatter, shifted or turned: a belly, a lean, a twist. Closed at both ends."""
    vs, C = [], 4*n
    for row in prof:
        z, hx, hy, cr, dx, dy, tw = (*row, 0, 0, 0)[:7]; a = R(tw); c, s = math.cos(a), math.sin(a)
        vs += [Vector((x*c-y*s+dx, x*s+y*c+dy, z)) for x, y in rrect(hx, hy, min(cr, hx*.98, hy*.98), n)]
    fs = [(r*C+k, r*C+(k+1) % C, (r+1)*C+(k+1) % C, (r+1)*C+k) for r in range(len(prof)-1) for k in range(C)]; ix = [midx[r] if midx else 0 for r in range(len(prof)-1) for k in range(C)]
    for r in (0, len(prof)-1):
        m = len(vs); vs.append(sum((vs[r*C+k] for k in range(C)), Vector())/C); fs += [(r*C+k, r*C+(k+1) % C, m) for k in range(C)]; ix += [midx[min(r, len(prof)-2)] if midx else 0]*C
    return mesh(vs, fs, mats, ix)

def on_skin(tree, pts, d, r, mat, seg=6, sink=.35, flat=1.):
    """A fat bead laid on a surface (a pressed rib, a weld, a painted band that stands up): pts are in the air before it, d the way in."""
    d = Vector(d).normalized(); out = []
    for p in pts:
        h, nn, _, _ = tree.ray_cast(Vector(p)-d*.3, d)
        if h is not None: out.append(h-d*r*(1-sink))
    return tube(out, r, mat, seg, flat=flat) if len(out) > 1 else None
