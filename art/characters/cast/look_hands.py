"""blender -b -P look_hands.py -- out.png   the hand alone, large, in every pose: from his own eyes (above), from the thumb's side, and from the front"""
import bpy, sys, os, math
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.join(H, '..', 'concepts')]
import numpy as np, sdf, hand
from mathutils import Matrix, Vector
out = sys.argv[sys.argv.index('--') + 1]; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
def mat(n, c, rough=.55):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = rough; return m
SKIN, THING = mat('skin', (.02, .22, .62)), mat('thing', (.80, .42, .10))
def mesh(f, res=.0028):
    X, Q, _ = sdf.mesh(f, res, (-.3, -.3, -.35), (.3, .3, .25)); me = bpy.data.meshes.new('m'); me.from_pydata(X.tolist(), [], Q.tolist()); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); return me
palm = mesh(sdf.inter(hand.palm(), lambda P: P[:, 2] - .15, k=.002))
# turned so that (right, up, back) shows as: from his eyes, a little above and behind; from the side, the thumb towards us
R = lambda a, d: Matrix.Rotation(math.radians(d), 4, a)
EYES = R('Z', 14) @ R('X', 56) @ R('Y', 8); SIDE = R('X', 14) @ R('Y', 78); FRONT = R('X', 10) @ R('Y', 152)
def rail(at, r, half, along=(1, 0, 0)): a = np.array(along, float) * half; return hand.cone(np.array(at) - a, np.array(at) + a, r, r)
SHOW = [('relaxed', None, None), ('open', None, None), ('point', None, None), ('pinch', None, None), ('bottle', rail((0, -.066, -.072), .035, .11), None), ('rail', rail((0, -.052, -.064), .021, .16), None),
        ('flat', None, (66, -10)), ('fist', None, None), ('fist', None, (-24, 26))]
a, m, e = hand.digit('index', 'pinch'); a2, m2, e2 = hand.digit('thumb', 'pinch'); SHOW[3] = ('pinch', sdf.ellipsoid((e + e2) / 2, (.017, .013, .010)), None); print('PINCH gap', np.linalg.norm(e - e2) - .0282 - .0292)
for i, (pose, thing, turn) in enumerate(SHOW):
    ms = [(palm, SKIN)] + [(mesh(f), SKIN) for n in hand.FINGERS for f in hand.links(n, pose)] + ([(mesh(thing), THING)] if thing else [])
    for row, view in enumerate((EYES, SIDE, FRONT)):
        # (concept: x right, y up, z towards us; the picture is Blender's x, z)
        T = Matrix.Rotation(math.radians(turn[0]), 4, 'X') @ Matrix.Rotation(math.radians(turn[1]), 4, 'Y') if turn else Matrix()
        M = Matrix.Translation((i * .33, 0, -row * .36)) @ Matrix.Rotation(math.radians(90), 4, 'X') @ view @ T @ Matrix.Translation((0, 0, .06))
        for me, ma in ms:
            o = bpy.data.objects.new('o', me); sc.collection.objects.link(o); o.matrix_world = M
            if not me.materials: me.materials.append(ma)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.65, .78, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .55
sun = bpy.data.lights.new('s', 'SUN'); sun.energy = 2.4; sun.angle = .15; so = bpy.data.objects.new('s', sun); sc.collection.objects.link(so); so.rotation_euler = (math.radians(38), math.radians(-28), 0)
c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 9 * .33; co = bpy.data.objects.new('c', c); sc.collection.objects.link(co); co.location = (4 * .33, -3, -.36); co.rotation_euler = (math.pi / 2, 0, 0); sc.camera = co
sc.render.engine = 'CYCLES'; sc.cycles.samples = 40; sc.cycles.use_denoising = True; sc.render.resolution_x = 2970; sc.render.resolution_y = 1110; sc.view_settings.view_transform = 'Standard'; sc.render.filepath = out; bpy.ops.render.render(write_still=True)
