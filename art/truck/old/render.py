"""blender -b -P render.py -- [palette] [views,comma] [width] [samples] [export]"""
import sys, os, math, json
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import bpy
from mathutils import Vector, Matrix
A = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
pal = A[0] if A else 'teal'; views = (A[1] if len(A) > 1 else 'hero').split(','); W = int(A[2]) if len(A) > 2 else 900; S = int(A[3]) if len(A) > 3 else 48
bpy.ops.wm.read_factory_settings(use_empty=True)
import kit, truck
root, parts = truck.build(pal); bpy.context.view_layer.update()
T = truck.tris(parts); print('TRIS', sum(T.values()), json.dumps(T))
lo = [min((o.matrix_world @ v.co)[i] for o in parts.values() for v in o.data.vertices) for i in range(3)]
hi = [max((o.matrix_world @ v.co)[i] for o in parts.values() for v in o.data.vertices) for i in range(3)]
print('BODY', kit.COUNT['body'], len(kit.COUNT['body']))
print('SIZE', [round(b-a, 2) for a, b in zip(lo, hi)], 'min', [round(x, 2) for x in lo], 'max', [round(x, 2) for x in hi])
if 'export' in A:
    for o in bpy.context.scene.objects: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{D}/truck.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_vertex_color='MATERIAL')
stand = truck.standins()
sc = bpy.context.scene
kit.material('ground', '#e9b077', .95); g = kit.mesh([(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)], [(0, 1, 2, 3)], 'ground')
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; nt = w.node_tree; bg = nt.nodes['Background']
tc = nt.nodes.new('ShaderNodeTexCoord'); sp = nt.nodes.new('ShaderNodeSeparateXYZ'); rp = nt.nodes.new('ShaderNodeValToRGB')
nt.links.new(tc.outputs['Generated'], sp.inputs[0]); nt.links.new(sp.outputs[2], rp.inputs[0]); lp = nt.nodes.new('ShaderNodeLightPath'); mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'
mx.inputs[6].default_value = (*kit.srgb('#d3d7ee'), 1); nt.links.new(rp.outputs[0], mx.inputs[7]); nt.links.new(lp.outputs['Is Camera Ray'], mx.inputs[0]); nt.links.new(mx.outputs[2], bg.inputs[0]); bg.inputs[1].default_value = 1.0
e = rp.color_ramp.elements; e[0].position = 0; e[0].color = (*kit.srgb('#ffeedd'), 1); e[1].position = .30; e[1].color = (*kit.srgb('#7fc4ec'), 1)
m = rp.color_ramp.elements.new(.045); m.color = (*kit.srgb('#c4e4f2'), 1)
gn = kit.MATS['ground'].node_tree; geo = gn.nodes.new('ShaderNodeNewGeometry'); ln = gn.nodes.new('ShaderNodeVectorMath'); ln.operation = 'LENGTH'
gr = gn.nodes.new('ShaderNodeValToRGB'); mp = gn.nodes.new('ShaderNodeMapRange'); mp.inputs[2].default_value = 60
gn.links.new(geo.outputs['Position'], ln.inputs[0]); gn.links.new(ln.outputs['Value'], mp.inputs[0]); gn.links.new(mp.outputs[0], gr.inputs[0]); gn.links.new(gr.outputs[0], gn.nodes['Principled BSDF'].inputs['Base Color'])
e = gr.color_ramp.elements; e[0].position = .08; e[0].color = (*kit.srgb('#e6b07c'), 1); e[1].position = .8; e[1].color = (*kit.srgb('#f8d6ae'), 1)
sun = bpy.data.lights.new('sun', 'SUN'); sun.energy = 3.6; sun.angle = math.radians(4); sun.color = (1, .93, .80)
so = kit.link(bpy.data.objects.new('sun', sun)); so.rotation_euler = Vector((.62, -.52, .85)).to_track_quat('Z', 'Y').to_euler()
sc.render.engine = 'CYCLES'; c = sc.cycles; c.samples = S; c.use_denoising = True
pr = bpy.context.preferences.addons['cycles'].preferences
try:
    pr.compute_device_type = 'METAL'; pr.get_devices(); [setattr(d, 'use', True) for d in pr.devices]; c.device = 'GPU'
except Exception as e: print('cpu', e)
sc.view_settings.view_transform = 'Khronos PBR Neutral'; sc.view_settings.exposure = 0
VIEWS = {  # from, at, lens, w/h, stand-ins, pose
    'hero': ((5.6, -7.9, 2.35), (.12, -.35, 1.02), 53, 1.6, 0, {}),
    'front': ((0.0, -10, 1.5), (0, 0, 1.15), 75, 1.3, 0, {}),
    'nose': ((2.4, -5.9, 1.75), (.05, -2.2, 1.1), 55, 1.5, 0, {}),
    'rear': ((-5.3, 8.3, 4.1), (0, .55, 1.12), 52, 1.6, 1, {}),
    'side': ((14, 0, 1.6), (0, 0, 1.18), 68, 1.9, 0, {}),
    'off': ((-7.6, -5.6, 2.3), (0, -.1, 1.0), 55, 1.6, 0, {}),
    'top': ((0.0, .0, 17), (0, 0, 0), 75, 1.9, 0, {}),
    'cab': ((.36, -.80, 1.92), (.16, -2.0, 1.36), 16.5, 1.6, 0, {}),
    'cabside': ((3.6, -2.0, 2.0), (0, -1.2, 1.3), 45, 1.5, 0, {'door_L': 72}),
    'hood': ((3.7, -5.7, 2.75), (.18, -2.0, 1.28), 45, 1.6, 0, {'hood': 52, 'door_L': 60}),
}
cam = bpy.data.cameras.new('c'); co = kit.link(bpy.data.objects.new('c', cam)); sc.camera = co; cam.clip_start = .02
for v in views:
    p, t, lens, asp, st, pose = VIEWS[v]
    co.location = p; d = Vector(t)-Vector(p)
    co.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler() if v != 'top' else (0, 0, math.pi/2)
    cam.lens = lens
    for o in stand: o.hide_render = not st
    keep = {n: o.matrix_world.copy() for n, o in parts.items()}
    for n, a in pose.items():
        ax = 'X' if n == 'hood' else 'Z'; parts[n].matrix_world = parts[n].matrix_world @ Matrix.Rotation(math.radians(-a), 4, ax)
    if v in ('hero', 'off'):
        for n in ('wheel_FL', 'wheel_FR'): parts[n].matrix_world = Matrix.Translation(parts[n].matrix_world.translation) @ Matrix.Rotation(math.radians(16 if v == 'hero' else -16), 4, 'Z')
    sc.view_settings.exposure = .75 if v == 'cab' else 0; sc.render.resolution_x = W; sc.render.resolution_y = int(W/asp); sc.render.filepath = f'{D}/renders/{v}_{pal}.png'
    bpy.ops.render.render(write_still=True)
    for n, m in keep.items(): parts[n].matrix_world = m
