"""Pictures of the finished props, from out/*.glb, with the game's materials as near as Blender gets.
blender -b --factory-startup -P look.py -- <view,view|all> [width] [samples]. Nothing here is exported."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
import stage, lib
from stage import shoot, put, plain
MARKS = f'{ROOT}/godot/look/textures/marks.png'
# as godot/look/materials: rough, shine, mottle, mottle size, fade, wear, worn, grain
SOFT = {'toy': (.5, .55, 0, 1, 0, 0, None, 0), 'cloth': (.95, .15, 0, 1, 0, 0, None, 0), 'eye': (.22, 1, 0, 1, 0, 0, None, 0), 'rubber': (.8, .3, 0, 1, 0, 0, None, 0), 'plaster': (.95, .15, .3, .4, .2, 0, None, 0), 'chrome': (.3, 1, 0, 1, 0, 0, None, 0),
        'paint': (.42, .7, .35, .45, .55, .42, (.62, .36, .26), 0), 'steel': (.5, .6, .35, .5, .3, .35, (.55, .34, .28), 0), 'wood': (.9, .2, .4, .5, .25, .7, (.86, .70, .52), .8)}
def dressed(kind):
    """The game's material `kind`, over the colours in the corners."""
    n = 'look_'+kind; m = bpy.data.materials.get(n)
    if m: return m
    m = bpy.data.materials.new(n); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; N, L = nt.nodes.new, nt.links.new
    a = N('ShaderNodeVertexColor'); a.layer_name = 'Col'; g = N('ShaderNodeGamma'); g.inputs[1].default_value = 2.2; L(a.outputs[0], g.inputs[0]); col = g.outputs[0]
    if kind == 'glass':
        b.inputs['Base Color'].default_value = (*kit.srgb('#a5cdd0'), 1); lw = N('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .25; q = N('ShaderNodeMapRange'); L(lw.outputs[1], q.inputs[0]); q.inputs[3].default_value = .20; q.inputs[4].default_value = .62; L(q.outputs[0], b.inputs['Alpha']); b.inputs['Roughness'].default_value = .12; return m
    if kind == 'glow':
        L(col, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1.35; b.inputs['Base Color'].default_value = (0, 0, 0, 1); b.inputs['Specular IOR Level'].default_value = 0; return m
    rough, shine, mot, size, fade, wear, worn, grain = SOFT.get(kind, SOFT['toy'])
    def mix(f, x, y, how='MIX'):
        n = N('ShaderNodeMix'); n.data_type = 'RGBA'; n.blend_type = how
        for i, v in ((0, f), (6, x), (7, y)):
            if hasattr(v, 'is_output'): L(v, n.inputs[i])
            else: n.inputs[i].default_value = v
        return n.outputs[2]
    def calc(op, *xs):
        n = N('ShaderNodeMath'); n.operation = op
        for i, v in enumerate(xs):
            if hasattr(v, 'is_output'): L(v, n.inputs[i])
            else: n.inputs[i].default_value = v
        return n.outputs[0]
    def ramp(v, lo, hi): r = N('ShaderNodeMapRange'); r.interpolation_type = 'SMOOTHSTEP'; r.inputs[1].default_value = lo; r.inputs[2].default_value = hi; L(v, r.inputs[0]); return r.outputs[0]
    img = bpy.data.images.load(MARKS, check_existing=True); img.colorspace_settings.name = 'Non-Color'
    def field(s, ch=0):
        t = N('ShaderNodeTexCoord'); p = N('ShaderNodeMapping'); p.inputs['Scale'].default_value = (s,)*3; x = N('ShaderNodeTexImage'); x.image = img; x.projection = 'BOX'; x.projection_blend = .3; L(t.outputs['Object'], p.inputs[0]); L(p.outputs[0], x.inputs[0]); q = N('ShaderNodeSeparateColor'); L(x.outputs[0], q.inputs[0]); return q.outputs[ch]
    if grain:
        u = N('ShaderNodeUVMap'); u.uv_map = 'UVMap'; p = N('ShaderNodeMapping'); p.inputs['Scale'].default_value = (.3, 1.1, 1); x = N('ShaderNodeTexImage'); x.image = img; L(u.outputs[0], p.inputs[0]); L(p.outputs[0], x.inputs[0]); q = N('ShaderNodeSeparateColor'); L(x.outputs[0], q.inputs[0])
        col = mix(1., col, mix(calc('MULTIPLY', ramp(q.outputs[2], .12, .5), 1.), (.70, .64, .68, 1), (1.08, 1.06, 1.03, 1)), 'MULTIPLY')
    if mot: col = mix(1., col, mix(calc('ADD', calc('MULTIPLY', ramp(field(size), .25, .75), mot), 1-mot), (.84, .80, .88, 1), (1.05, 1.04, 1.02, 1)), 'MULTIPLY')
    if fade:
        ge = N('ShaderNodeNewGeometry'); s = N('ShaderNodeSeparateXYZ'); L(ge.outputs['Normal'], s.inputs[0]); col = mix(calc('MULTIPLY', ramp(s.outputs[2], .35, .95), fade), col, mix(.30, mix(1., col, (1.18, 1.18, 1.18, 1), 'MULTIPLY'), (.55, .52, .50, 1)))
    if wear:
        away = calc('SUBTRACT', 1., a.outputs[1]); col = mix(away, col, mix(1., mix(1., col, (1.16, 1.16, 1.16, 1), 'MULTIPLY'), (.03, .03, .03, 1), 'ADD')); f = calc('ADD', calc('ADD', calc('MULTIPLY', field(.9), .65), calc('MULTIPLY', field(3.7), .35)), calc('ADD', calc('MULTIPLY', a.outputs[1], -.5), (wear-.5)*.3)); col = mix(ramp(f, .62, .70), col, (*[lib.lin(c) for c in worn], 1))
    lw = N('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .35; col = mix(calc('MULTIPLY', calc('POWER', lw.outputs[1], 2.2), .35), col, mix(1., mix(1., col, (1.5, 1.5, 1.5, 1), 'MULTIPLY'), (.05, .05, .05, 1), 'ADD'))
    L(col, b.inputs['Base Color']); b.inputs['Roughness'].default_value = rough; b.inputs['Specular IOR Level'].default_value = shine*.6
    if kind == 'chrome': b.inputs['Metallic'].default_value = .6
    return m

def get(name, at=(0, 0, 0), rot=(0, 0, 0), hide=(), folder=f'{D}/out', scale=1, only=None, open=0):
    """A prop out of its .glb. rot in degrees; hide: parts to leave out."""
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{folder}/{name}.glb'); new = [o for o in bpy.data.objects if o not in old]
    e = put(bpy.data.objects.new('at_'+name, None))
    for o in new:
        n = o.name.split('.')[0]
        if o.type == 'MESH':
            o.data.color_attributes[0].name = 'Col'
            for s in o.material_slots: s.material = dressed(s.material.name.split('.')[0])
            if n in hide or n.startswith('Icosphere') or only and n not in only: o.hide_render = True
        if o.parent is None: o.parent = e
    e.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(R(rot[2]), 4, 'Z') @ Matrix.Rotation(R(rot[1]), 4, 'Y') @ Matrix.Rotation(R(rot[0]), 4, 'X') @ Matrix.Scale(scale, 4); bpy.context.view_layer.update()
    if open: l = kid(e, 'lid'); m = l.matrix_world.copy(); l.matrix_world = m @ Matrix.Rotation(R(-open), 4, 'X'); bpy.context.view_layer.update()
    return e
def kid(e, name): return next(o for o in e.children_recursive if o.name.split('.')[0] == name)

SKIN = '#3f9be6'
def skin(o, c=None): o.data.materials.clear(); o.data.materials.append(plain('skin'+(c or SKIN), c or SKIN, .5, .12)); return o
def fist(rho, z=0, tips=185, thumb=-62, arm=(.20, -.34, -.24), spread=.027, start=28):
    """A stand-in for the guy's right hand (three fat fingers and a thumb) round something upright `rho` thick, seen from the front."""
    f = []; rf = .0148; cy = lambda a, q, h: np.array([q*math.cos(R(a)), q*math.sin(R(a)), h])
    for i in range(3):
        h = z+(i-1)*spread; e = tips-(10 if i == 2 else 0)-(6 if i == 0 else 0); an = np.linspace(start, e, 7)
        for j in range(6): f.append((lib.cone(cy(an[j], rho+rf*.86, h), cy(an[j+1], rho+rf*.86, h), rf*(1.10-.03*j), rf*(1.10-.03*(j+1))), .006))
    palm = lib.ell(cy(4, rho+.022, z-.002), (.026, .040, .046)); at = np.linspace(-6, thumb, 5); th = [(lib.cone(cy(at[j], rho+.0170-.0006*j, z-.004+.006*j), cy(at[j+1], rho+.0164-.0006*j, z+.002+.006*j), .0185-.0007*j, .0178-.0007*j), .010) for j in range(4)]
    w = cy(8, rho+.030, z-.012); a = np.array(arm); arms = [(lib.cone(w, w+a*.25, .031, .030), .03), (lib.cone(w+a*.25, w+a, .030, .046), .02)]
    def d(P):
        finger = None
        for g, k in f: e = g(P); finger = e if finger is None else np.minimum(finger, e)
        out = palm(P)
        for g, k in th+arms: out = lib.smin(out, g(P), k)
        return lib.smin(out, finger, .010)
    p, q = lib.mesh_from(d, (-rho-.05, min(-.10, w[1]+a[1]-.05), w[2]+a[2]-.05), (w[0]+max(a[0], .02)+.05, rho+.06, z+.08), .0035); return skin(lib.make_obj('hand', lib.snap(d, p, 2), q))
def pinch(gap=.0115):
    """Finger and thumb with something `gap` thick each way between them, at the origin; the hand comes from the lower right."""
    c = lib.cone; A = np.array; f = [c(A([.075, .012, -.052]), A([.046, .012, .012]), .0190, .0165), c(A([.046, .012, .012]), A([.020+gap*.2, .004, .022]), .0162, .0150), c(A([.020+gap*.2, .004, .022]), A([gap*.35, 0, gap+.0120]), .0150, .0135)]
    t = [c(A([.080, -.020, -.078]), A([.034, -.016, -.044]), .0215, .0180), c(A([.034, -.016, -.044]), A([gap*.1, -.002, -gap-.0140]), .0180, .0145)]
    curl = [[c(A([.092, .026+.022*i, -.050]), A([.066, .040+.026*i, .004-.014*i]), .0185, .0170), c(A([.066, .040+.026*i, .004-.014*i]), A([.036, .046+.024*i, -.020-.010*i]), .0168, .0158), c(A([.036, .046+.024*i, -.020-.010*i]), A([.052, .034+.02*i, -.052]), .0156, .0150)] for i in range(2)]
    palm = lib.ell(A([.100, .012, -.086]), (.034, .040, .046)); arm = [c(A([.108, .008, -.100]), A([.20, -.09, -.20]), .032, .034), c(A([.20, -.09, -.20]), A([.32, -.24, -.34]), .034, .046)]
    def d(P):
        out = palm(P)
        for g in arm: out = lib.smin(out, g(P), .03)
        x = f[0](P)
        for g in f[1:]: x = np.minimum(x, g(P))
        y = t[0](P)
        for g in t[1:]: y = lib.smin(y, g(P), .004)
        out = lib.smin(lib.smin(out, x, .010), y, .016)
        for cu in curl:
            z = cu[0](P)
            for g in cu[1:]: z = np.minimum(z, g(P))
            out = lib.smin(out, z, .008)
        return out
    p, q = lib.mesh_from(d, (-.03, -.30, -.40), (.38, .13, .06), .0032); return skin(lib.make_obj('hand', lib.snap(d, p, 2), q))

def planks(n=9, l=1.2, w=.16):
    for i in range(n): o = box(((i-n//2)*w, 0, -.02), (w-.008, l*2, .04), 'wood', .006, seg=2, wob=.002, tint=.86+.05*((i*7) % 4)); part('floor', [o]); o.data.materials[0] = dressed('wood')
def reset(mood='noon', samples=48, ground=True):
    start(); stage.world(mood, samples, road=False, rock=False)
    if not ground: bpy.data.objects['ground'].hide_render = True
def card(c='#e9b98a'):
    """A plain soft backdrop."""
    m = plain('card'+c, c, .95); pr = [(-1.5, 0), (.5, 0)]+[(.5+.4*math.sin(a), .4-.4*math.cos(a)) for a in np.linspace(.1, math.pi/2, 10)]+[(.9, 2)]; stage.obj('card', [(x, y, z) for y, z in pr for x in (-4, 4)], [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(len(pr)-1)], m, True); bpy.data.objects['ground'].hide_render = True

def lift(o, at): o.matrix_world = Matrix.Translation(at) @ o.matrix_world; return o
def pill_low(i): return -min(v.co.z for o in [bpy.data.objects[f'pill_{i}']] for v in o.data.vertices)
VIEWS = {}
def view(f): VIEWS[f.__name__] = f; return f
OUT = lambda n: f'{D}/renders/{n}.jpg'
W, S = 1000, 48
def snap(name, eye, at, lens=50, asp=1.5, ex=0, focus=None):
    shoot(OUT(name), eye, at, lens, (W, int(W/asp)), ex); print('SHOT', OUT(name))
FULL = ('pills_half', 'pills_low'); HALF = ('pills_full', 'pills_low')
def truck(mood='golden', at=(0, 0, 0)):
    """The farm truck itself, parked in the desert."""
    start(); stage.world(mood, S); return get('truck', folder=f'{ROOT}/art/truck/out')
@view
def pills():
    reset('noon', S); card('#d8b090')
    for i in range(8): get(f'pill_{i+1}', ((i-3.5)*.0385+(.002 if i == 7 else -.001 if i == 6 else 0), 0, 0), (-90 if i in (2, 3) else 0, 0, 0) if 0 else (0, 0, -8 if i in (2, 3) else 0))
    snap('pills', (0, -.46, .13), (0, 0, .013), 52, 3.4)
@view
def hold():
    reset('golden', S); get('jar_fun_pills', (0, 0, 1.2), hide=FULL); lift(fist(.044, .036, thumb=-50), (0, 0, 1.2)); snap('hold', (-.03, -.32, 1.34), (.01, 0, 1.255), 32, 1.5, .1)
@view
def pinch_():
    reset('golden', S); get('pill_3', (0, 0, 1.2-.0128)); lift(pinch(.0125), (0, 0, 1.2)); snap('pinch', (-.03, -.17, 1.225), (.022, 0, 1.196), 30, 1.5, .1)
def sun(way, e=None):
    o = bpy.data.objects['sun']; o.rotation_euler = Vector(way).to_track_quat('Z', 'Y').to_euler()
    if e: o.data.energy = e
@view
def spill():
    reset('golden', S); planks(); r = random.Random(6); sun((.55, -.75, .75))
    get('jar_fun_pills', (.030, .035, .0445), (-90, 0, 78), hide=('pills_full', 'pills_half', 'lid')); e = get('jar_fun_pills', (-.02, .135, -.102), (0, 0, 60), only=('lid',))
    put_ = [(-.040, .012)]; k = 0; lay = {1: (.0092, 84), 2: (.0062, -90), 3: (.0052, -90), 4: (.0036, -90), 5: (.0112, 80), 6: (.0104, 84), 7: (.0070, 90), 8: (.0078, -90)}
    order = [5, 1, 3, 8, 7, 2, 6, 4, 1, 8, 5, 3, 2, 6, 7, 4]
    while k < len(order):
        a = r.uniform(-.85, .75); q = .02+.20*r.random(); x, y = -.085-q*math.cos(a), .015+q*math.sin(a)
        if any(math.hypot(x-u, y-v) < .031 for u, v in put_): continue
        i = order[k]; put_.append((x, y)); z, t = lay[i]; get(f'pill_{i}', (x, y, z), (0, 0, 0)); o = bpy.data.objects[-1]; k += 1
        e = [o for o in bpy.data.objects if o.name.startswith(f'at_pill_{i}')][-1]; m = kid(e, f'pill_{i}'); c = Vector([sum(p[i] for p in m.bound_box)/8 for i in range(3)]); w = Matrix.Rotation(r.uniform(-.8, .8), 4, 'Z') @ Matrix.Rotation(R(t), 4, 'X') @ Matrix.Translation(-c); e.matrix_world = w; bpy.context.view_layer.update(); low = min((m.matrix_world @ v.co).z for v in m.data.vertices); e.matrix_world = Matrix.Translation((x, y, -low)) @ w
    snap('spill', (-.19, -.33, .31), (-.105, .035, .012), 38, 1.5, .1)
@view
def dash():
    truck(); sun((-.70, .53, .36), 5.2); get('jar_fun_pills', (-.36, -2.128, 1.606), (-2, 0, 192), hide=FULL); get('pill_8', (-.445, -2.095, 1.612), (-86, 0, 200)); get('pill_1', (-.262, -2.09, 1.614), (84, 0, 60)); snap('dash', (-.30, -1.75, 1.745), (-.355, -2.13, 1.670), 36, 1.5, .25)
@view
def arm():
    """As he sees it in the game: 75 degrees, the fist where HoldGrip puts it."""
    truck(); sun((-.70, .53, .36), 5.2); eye = Vector((-.42, -1.50, 1.97)); M = Matrix.Translation(eye+Vector((-.21, -.52, -.225))) @ Matrix.Rotation(R(-14), 4, 'Z') @ Matrix.Rotation(R(180), 4, 'Z')
    e = get('jar_fun_pills', hide=FULL); T = M @ Matrix.Translation((0, 0, -.045)); e.matrix_world = T; h = fist(.044, .036, thumb=-50, arm=(.10, -.40, -.26)); h.matrix_world = T; snap('arm', eye, eye+Vector((0, -1, -.16)), 15, 1.6, .35)
def each(name, items, eye, at, lens, asp=1.8, mood='noon', back='#e3b48e'):
    reset(mood, S); card(back)
    for i in items: get(*i[:3], **(i[3] if len(i) > 3 else {}))
    snap(name, eye, at, lens, asp)
@view
def g_load(): each('g_load', [('hay_bale', (-1.12, .10, 0), (0, 0, 14)), ('crate', (-.24, -.02, 0), (0, 0, -8)), ('egg_crate', (.46, -.06, 0), (0, 0, -10)), ('egg', (.10, -.42, 0), (0, 0, 40)), ('egg_broken', (.30, -.56, 0), (0, 0, 20)), ('gas_can', (.98, -.10, 0), (0, 0, 62)), ('spare_wheel', (1.36, .55, .50), (0, -78, 66))], (.12, -3.5, 1.35), (.16, 0, .36), 38)
@view
def g_food(): each('g_food', [('melon', (-.62, -.05, 0), (0, 0, -6)), ('cooler', (.06, .10, 0), (0, 0, 0), dict(open=95)), ('water_jug', (.62, 0, 0), (0, 0, -14))], (0, -2.0, 1.2), (-.02, 0, .22), 40)
@view
def g_beer(): each('g_beer', [('beer_bottle', (-.17, 0, 0), (0, 0, 8)), ('beer_bottle_empty', (-.06, .02, 0), (0, 0, -14)), ('beer_broken_neck', (.075, .0, 0), (0, 0, 20)), ('beer_broken_base', (.18, .02, 0), (0, 0, 0)), ('beer_shard_1', (.125, -.06, 0), (0, 0, 30)), ('beer_shard_2', (.03, -.07, 0), (0, 0, 110)), ('beer_shard_3', (.19, -.075, 0), (0, 0, 200))], (0, -.66, .30), (.01, 0, .085), 48, 1.5)
@view
def g_cash(): each('g_cash', [('cash_roll', (-.05, .02, 0), (0, 0, -16)), ('cash_note', (.12, .03, 0), (0, 0, 22)), ('cash_note', (.05, -.085, 0), (0, 0, -30)), ('cash_note', (.14, .02, .13), (55, 25, 30))], (0, -.44, .27), (.03, 0, .045), 46, 1.5)
@view
def g_tools(): each('g_tools', [('plank', (0, .30, 0), (0, 0, 4)), ('shovel', (.05, .02, 0), (0, 0, -8)), ('rope_coil', (-.48, -.18, 0), (0, 0, 20)), ('lantern', (.42, -.22, 0), (0, 0, 18))], (0, -1.7, 1.05), (0, .02, .08), 40)
@view
def g_road(): each('g_road', [('traffic_cone', (-.62, .05, 0), (0, 0, -16)), ('cattle_skull', (.0, 0, 0), (0, 0, -16)), ('rock_big', (.64, .08, 0), (0, 0, 20)), ('rock_small', (.40, -.30, 0), (0, 0, 50))], (0, -1.95, .9), (.02, 0, .20), 40)
def mirrored(o):
    c = o.copy(); c.data = o.data.copy(); put(c); c.data.transform(Matrix.Scale(-1, 4, (1, 0, 0))); c.data.flip_normals(); return c
def eyes(items, hands, name, eye=(0, 0, 1.75), fall=-.42, ex=.05, sunny=(.55, .55, .8)):
    """What he sees holding something: the desert ahead, 75 degrees."""
    start(); stage.world('noon', S); sun(sunny); T = Matrix.Translation(Vector(eye)) @ Matrix.Rotation(R(180), 4, 'Z')
    for n, at, rot, *kw in items: e = get(n, **(kw[0] if kw else {})); e.matrix_world = T @ Matrix.Translation(at) @ (rot if isinstance(rot, Matrix) else e_rot(rot))
    for h, at, rot in hands: h = h(); h.matrix_world = T @ Matrix.Translation(at) @ (rot if isinstance(rot, Matrix) else e_rot(rot))
    snap(name, eye, Vector(eye)+Vector((0, -1, fall)), 15, 1.6, ex)
def e_rot(r_): return Matrix.Rotation(R(r_[2]), 4, 'Z') @ Matrix.Rotation(R(r_[1]), 4, 'Y') @ Matrix.Rotation(R(r_[0]), 4, 'X')
def two(rho, arm=(.02, -.42, -.10)): f = lambda: fist(rho, 0, 46-rho*40, -30, arm, .029, 8); return f, lambda: gone(f())
def gone(a): m = mirrored(a); bpy.data.objects.remove(a); return m
@view
def hold_melon(): a, b = two(.135); eyes([('melon', (.02, .50, -.52), (0, 0, -30))], [(a, (.075, .585, -.39), (0, 0, 14)), (b, (-.05, .50, -.40), (0, 0, 0))], 'hold_melon')
@view
def hold_bale(): a, b = two(.16); eyes([('hay_bale', (0, .62, -.74), (0, 0, 0))], [(a, (.33, .60, -.52), (0, 0, 0)), (b, (-.33, .60, -.52), (0, 0, 0))], 'hold_bale')
@view
def hold_beer(): eyes([('beer_bottle', (.20, .42, -.30), (0, 0, -10))], [(lambda: fist(.0350, .040, 200, -58, (.14, -.40, -.24)), (.20, .42, -.30), (0, 0, -8))], 'hold_beer', fall=-.25)
@view
def hold_cash(): eyes([('cash_roll', (.17, .38, -.245), (0, 0, 10))], [(lambda: pinch(.040), (.185, .38, -.20), (0, 0, 0))], 'hold_cash', fall=-.25)
@view
def hold_can(): eyes([('gas_can', (.27, .50, -.84), (0, 0, 12))], [(lambda: fist(.030, 0, 200, -70, (.16, .10, -.42)), (.275, .48, -.390), Matrix.Rotation(R(12), 4, 'Z') @ Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (1, 0, 0, 0), (0, 0, 0, 1))))], 'hold_can', fall=-.6)
@view
def bed():
    """Everything there is, in the back of the truck."""
    truck(); sun((.55, .62, .62), 5.0); Z = 1.105; put_ = lambda n, x, y, yaw=0, z=0, rot=None, **k: get(n, (x, y, Z+z), rot or (0, 0, 180+yaw), **k)
    put_('hay_bale', .62, -.58, 4); put_('hay_bale', .58, -.56, -5, .40); put_('cooler', -.30, .52, -8, open=95); put_('spare_wheel', -.93, .30, 0, .49, (0, 74, 12)); put_('egg_crate', .84, 1.50, 8); put_('crate', .78, .55, 14); put_('lantern', .66, .50, -20, .449); put_('jar_fun_pills', .92, .60, 10, .449, hide=FULL)
    put_('water_jug', .30, .62, -16); put_('gas_can', -.50, 1.12, -62); put_('melon', .16, 1.22, 14); put_('traffic_cone', -.84, 1.50, 20); put_('cattle_skull', -.22, 1.62, -10); put_('rope_coil', .30, 1.98, 30); put_('rock_big', .80, 2.22, 40); put_('rock_small', .40, 2.48, 10); put_('shovel', -.42, 2.42, 6); put_('plank', .15, 2.72, -3)
    put_('beer_bottle', .14, 1.60, 10); put_('beer_bottle_empty', .30, 1.66, 0, .0365, (90, 0, 60)); put_('beer_broken_neck', .02, 2.05, 30); put_('beer_shard_1', -.06, 2.10); put_('beer_shard_2', .09, 2.13); put_('cash_roll', -.38, 2.05, 10); put_('cash_note', -.52, 2.12, 30); put_('cash_note', -.24, 2.14, -30)
    stage.guy('blue', (-.10, -.42, Z), 176, 'stand', 'cap'); snap('bed', (.02, 4.35, 3.05), (0, 1.02, 1.42), 25, 1.5, .1)
@view
def lineup():
    """From ten metres: does each still say what it is?"""
    start(); stage.world('noon', S); sun((-.5, -.75, .8)); x = -2.55; stage.guy('yellow', (-3.15, 0, 0), 0)
    for n, w in (('hay_bale', 1.0), ('crate', .66), ('egg_crate', .64), ('cooler', .74), ('gas_can', .34), ('water_jug', .36), ('melon', .62), ('traffic_cone', .42), ('cattle_skull', .68), ('spare_wheel', 1.0), ('rock_big', .56), ('lantern', .24), ('beer_bottle', .14), ('jar_fun_pills', .14)):
        x += w/2+.05; get(n, (x, 0, .50 if n == 'spare_wheel' else 0), (78, 0, 0) if n == 'spare_wheel' else (0, 0, 62 if n == 'gas_can' else 0), hide=FULL); x += w/2
    snap('lineup', (.95, -10, 1.6), (.92, 0, .66), 38, 4.9)
if __name__ == '__main__':
    A = sys.argv[sys.argv.index('--')+1:]; W = int(A[1]) if len(A) > 1 else W; S = int(A[2]) if len(A) > 2 else S
    for v in (VIEWS if A[0] == 'all' else A[0].split(',')): VIEWS[v]()
