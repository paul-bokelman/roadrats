"""A quick look at finished props, from out/*.glb: their shapes and the colours in their corners, in a row, no game materials.
blender -b --factory-startup -P peek.py -- <out.png> <name,name,...> [width] [gap]   (--gold: evening light)"""
import sys, os, math, bpy
from mathutils import Vector
D = os.path.dirname(os.path.abspath(__file__)); A = sys.argv[sys.argv.index('--')+1:]; gold = '--gold' in A; turn = [float(a[7:]) for a in A if a.startswith('--turn=')]; turn = math.radians(turn[0]) if turn else 0; A = [a for a in A if not a.startswith('--')]
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; x = 0.; gap = float(A[3]) if len(A) > 3 else .12; lo, hi = Vector((1e9,)*3), Vector((-1e9,)*3)
for n in A[1].split(','):
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{D}/out/{n}.glb'); new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.parent is None: o.rotation_mode = 'XYZ'; o.rotation_euler.z += turn
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ v.co for o in new if o.type == 'MESH' for v in o.data.vertices]; a, b = min(p.x for p in pts), max(p.x for p in pts)
    for o in new:
        if o.parent is None: o.location.x += x-a
    x += b-a+gap; bpy.context.view_layer.update()
    for o in new:
        if o.type == 'MESH':
            for v in o.data.vertices:
                p = o.matrix_world @ v.co
                for i in range(3): lo[i] = min(lo[i], p[i]); hi[i] = max(hi[i], p[i])
m = bpy.data.materials.new('v'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; v = nt.nodes.new('ShaderNodeVertexColor'); gm_ = nt.nodes.new('ShaderNodeGamma'); gm_.inputs[1].default_value = 2.2; nt.links.new(v.outputs[0], gm_.inputs[0]); nt.links.new(gm_.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .75
for o in bpy.data.objects:
    if o.type == 'MESH':
        for s in o.material_slots: s.material = m
c = (lo+hi)/2; size = max(hi.x-lo.x, (hi.z-lo.z)*1.9, .2)
bpy.ops.mesh.primitive_plane_add(size=60, location=(c.x, 0, lo.z)); g = bpy.context.object; gm = bpy.data.materials.new('g'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.50, .30, .17, 1); gm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1; g.data.materials.append(gm)
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 60
d = Vector((.35, -1, .5)).normalized(); cam.location = c+d*size*2.35; cam.rotation_euler = (c-cam.location).to_track_quat('-Z', 'Y').to_euler()
sun = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sc.collection.objects.link(sun); sun.data.energy = 3.0 if gold else 3.2; sun.data.color = (1, .62, .32) if gold else (1, .96, .88); sun.rotation_euler = (math.radians(74 if gold else 48), 0, math.radians(-60 if gold else -35)); sun.data.angle = .05
w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.55, .5, .8, 1) if gold else (.62, .74, .95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .9; sc.world = w
sc.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
try: sc.eevee.taa_render_samples = 16; sc.eevee.use_shadows = True
except Exception: pass
sc.view_settings.view_transform = 'Standard'; W = int(A[2]) if len(A) > 2 else 1280; sc.render.resolution_x = W; sc.render.resolution_y = int(W*9/16); sc.render.filepath = A[0]; sc.render.image_settings.file_format = 'PNG'
bpy.ops.render.render(write_still=True)
