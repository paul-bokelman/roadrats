"""What the events are looked at in: the truck's desert (art/truck/stage.py), a ravine, and the rig itself. Only for pictures.
Blender's axes: x = the truck's left, y = backwards, z = up; the road runs along y and the truck drives towards -y."""
from common import *; import stage, random
from stage import guy, shoot, plain, obj
from mathutils import Vector, Matrix

def world(mood='noon', samples=24, road=True, rock=True, bounces=6):
    sun = stage.world(mood, samples, road, rock); s = bpy.context.scene
    for m in bpy.data.materials:
        if m.name in ('rock', 'rock2'): m.name = 'far_' + m.name          # (the kit has a rock of its own)
    s.cycles.max_bounces = bounces; s.cycles.transparent_max_bounces = 24; return sun

LAYERS = [(0, 0, 0), (.25, -.35, 0), (.35, -3.2, 1), (1.3, -3.7, 1), (1.4, -7.5, 0), (.6, -8.1, 0), (.8, -14.5, 2), (2.3, -15.2, 2), (2.5, -22, 0), (1.7, -22.7, 0), (2.1, -31, 1), (4.2, -32, 1), (4.8, -40, 0), (8.5, -47, 3), (13.5, -52, 3)]     # (in from the rim, down, colour)
def ravine(mood='noon', half=14., mid=0., reach=150.):
    """Cuts the ground: a stepped rock gash across the road, its middle at y = mid."""
    for o in [o for o in bpy.data.objects if o.name.split('.')[0] in ('ground', 'road', 'l')]: bpy.data.objects.remove(o)
    g = bpy.data.materials['ground']; rocks = [plain('r0', '#d98a63', .9), plain('r1', '#c9724f', .9), plain('r2', '#e9b48a', .9), plain('r3', '#dca074', .95)]; rd = random.Random(3)
    xs = np.arange(-reach, reach + .1, 2.0); bend = lambda x: 10 * math.sin(x / 38) * min(1, abs(x) / 40)
    for sd in (-1, 1):
        n = len(xs); vs, fs, mi = [], [], []
        for i, (inn, z, c) in enumerate(LAYERS):
            for x in xs:
                w = min(1, max(0, abs(x) - 3) / 6); wob = (math.sin(x * .31 + i * 1.7 + sd) * .55 + math.sin(x * .83 + i * 2.9) * .32 + rd.uniform(-.12, .12)) * (w * (.5 + i * .09) if i > 0 else w * .5)
                vs.append((x, mid + bend(x) + sd * (half - inn - wob), z - (0 if i else .012) + (0 if i == 0 else rd.uniform(-.1, .1) * w)))
        for i in range(len(LAYERS) - 1):
            for k in range(n - 1): fs.append((i * n + k, i * n + k + 1, (i + 1) * n + k + 1, (i + 1) * n + k)); mi.append(LAYERS[i + 1][2])
        o = obj('cliff', vs, fs, rocks[0], True); [o.data.materials.append(r) for r in rocks[1:]]; o.data.polygons.foreach_set('material_index', mi)
        m = o.modifiers.new('b', 'BEVEL'); m.width = .22; m.segments = 2; m.limit_method = 'ANGLE'; m.angle_limit = .6
        top = [(x, mid + bend(x) + sd * (half - (math.sin(x * .31 + sd) * .55 + math.sin(x * .83) * .32) * min(1, max(0, abs(x) - 3) / 6) * .5), -.012) for x in xs]; m2 = len(xs)
        far = [(x, sd * 400, -.012) for x in xs]; obj('ground', [vs[k] for k in range(n)] + far, [(k, k + 1, n + k + 1, n + k) for k in range(n - 1)], g)
        rx = 3.6; obj('road', [(-rx, mid + sd * half, -.004), (rx, mid + sd * half, -.004), (rx, sd * 400, -.004), (-rx, sd * 400, -.004)], [(0, 1, 2, 3)], plain('dirtroad', '#b98a6c', .95))
    for sx in (-1, 1): obj('ground', [(sx * reach, -400, -.012), (sx * 400, -400, -.012), (sx * 400, 400, -.012), (sx * reach, 400, -.012)], [(0, 1, 2, 3)], g)
    k = LAYERS[-1]; obj('bed', [(-reach, mid - 40, -52), (reach, mid - 40, -52), (reach, mid + 40, -52), (-reach, mid + 40, -52)], [(0, 1, 2, 3)], plain('r3', '#dca074', .95))

def glb(path):
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); return [o for o in bpy.data.objects if o not in old]
RIG = []
def rig(y=0., tigers=True, z=0., pitch=0.):
    """The real truck and trailer, with its origin at y: from art/truck/out."""
    e = stage.put(bpy.data.objects.new('rig', None)); P = f'{ROOT}/art/truck/out/'
    for f, dy in (('truck.glb', 0), ('trailer.glb', 7.0)):
        for o in glb(P + f):
            if o.parent is None: o.location.y += dy; o.parent = e
            if o.name.startswith('Icosphere'): o.hide_render = True
            for sl in o.material_slots:
                if sl.material and sl.material.name.startswith('glass'): next(n for n in sl.material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Alpha'].default_value = .04
                elif sl.material: dress(sl.material, linear=True, attr=o.data.color_attributes[0].name if o.type == 'MESH' and o.data.color_attributes else 'Color')
    if tigers: t = stage.tiger((0, 7.0, 1.0)); t.parent = e
    e.location = (0, y, z); e.rotation_euler = (math.radians(pitch), 0, 0); bpy.context.view_layer.update(); return e

ROUGH = dict(paint=.45, steel=.5, chrome=.25, wood=.9, cloth=.9, rubber=.8, toy=.5, eye=.12, rock=.9, plaster=.9, sand=.95)
def dress(m, linear=False, attr='Color'):
    """A look-alike of the game's materials for pictures: colour from the vertices, grain in the wood, worn edges."""
    kind = m.name.split('.')[0].split('_')[0]
    if m.get('dressed') or kind not in ROUGH: return m
    m['dressed'] = 1; m.use_nodes = True; nt = m.node_tree; N, L = nt.nodes.new, nt.links.new; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value = ROUGH[kind]; b.inputs['Metallic'].default_value = .0
    a = N('ShaderNodeVertexColor'); a.layer_name = attr; g = N('ShaderNodeGamma'); g.inputs[1].default_value = 2.2; L(a.outputs[0], g.inputs[0]); col = g.outputs[0]
    def mul(f, x, y, how='MULTIPLY'):
        n = N('ShaderNodeMix'); n.data_type = 'RGBA'; n.blend_type = how
        for i, v in ((0, f), (6, x), (7, y)): L(v, n.inputs[i]) if hasattr(v, 'links') else setattr(n.inputs[i], 'default_value', v)
        return n.outputs[2]
    def noi(sc, lo, hi, vec):
        n = N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = sc; r = N('ShaderNodeMapRange'); r.inputs[1].default_value = lo; r.inputs[2].default_value = hi; L(vec, n.inputs['Vector']); L(n.outputs[0], r.inputs[0]); return r.outputs[0]
    tc = N('ShaderNodeTexCoord')
    if kind == 'wood':
        mp = N('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1.1, 15, 1); L(tc.outputs['UV'], mp.inputs[0]); col = mul(1., col, mul(noi(1.6, .36, .62, mp.outputs[0]), (.60, .52, .58, 1), (1.12, 1.09, 1.04, 1), 'MIX'))
    if kind in ('wood', 'paint', 'steel'):
        inv = N('ShaderNodeMath'); inv.operation = 'SUBTRACT'; inv.inputs[0].default_value = 1; L(a.outputs[1], inv.inputs[1]); col = mul(inv.outputs[0], col, {'wood': (.72, .47, .26, 1), 'paint': (.42, .17, .09, 1), 'steel': (.40, .24, .20, 1)}[kind], 'MIX') if kind == 'wood' else mul(inv.outputs[0], col, (1.25, 1.2, 1.15, 1))
    L(col, b.inputs['Base Color']); return m
