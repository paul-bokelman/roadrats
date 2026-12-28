"""blender -b -P look_guy.py -- out.png [wear=Hat_cap,Top_undershirt] [tint=#3F8FE0] [file=guy|keepers] [own]
The built model as it stands at rest, from four sides, without the game: for a quick look at a shape or at what is painted on it
while Godot is busy. The game's light and brush strokes are not in it: judge those in the viewer (res://cast/viewer.tscn).
own: what his own eyes get (the finer arms, his lap), from above and behind."""
import bpy, sys, os, math
H = os.path.dirname(os.path.abspath(__file__)); a = sys.argv[sys.argv.index('--') + 1:]; out = a[0]; opt = dict(q.split('=', 1) for q in a[1:] if '=' in q); own = 'own' in a
wear = opt.get('wear', 'Hat_cap,Top_undershirt').split(','); tint = opt.get('tint', '#3F8FE0'); tint = [(int(tint[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5)]
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
for f in ['guy'] + ([opt['file']] if opt.get('file', 'guy') != 'guy' else []): bpy.ops.import_scene.gltf(filepath=os.path.join(H, '..', '..', '..', 'godot', 'cast', f + '.glb'))
SKIN = ('Head', 'Body', 'Bare', 'Lap', 'Body_near', 'Bare_near')
def mat(name, skin, glossy):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; b = n['Principled BSDF']; b.inputs['Roughness'].default_value = .2 if glossy else .75
    c = n.new('ShaderNodeVertexColor'); g = n.new('ShaderNodeGamma'); g.inputs[1].default_value = 2.2; m.node_tree.links.new(c.outputs['Color'], g.inputs[0])      # (the file's colours are sRGB, as the game reads them)
    x = n.new('ShaderNodeMixRGB'); x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; x.inputs[2].default_value = (*(tint if skin else (1, 1, 1)), 1)
    m.node_tree.links.new(g.outputs[0], x.inputs[1]); m.node_tree.links.new(x.outputs[0], b.inputs['Base Color']); return m
M = {(s, g): mat(f'{s}{g}', s, g) for s in (0, 1) for g in (0, 1)}
show = (['Body_near', 'Lap', 'Face'] + [w + '_near' if w.startswith('Top') else w for w in wear if not w.startswith('Hat')] + (['Bare_near'] if 'Top_undershirt' in wear else [])) if own else ['Head', 'Body', 'Face'] + wear + (['Bare'] if 'Top_undershirt' in wear else [])
obs = []
for o in list(sc.objects):
    if o.type != 'MESH': continue
    if o.name not in show: bpy.data.objects.remove(o); continue
    for i, s in enumerate(o.material_slots): s.material = M[(o.name in SKIN, s.material.name.startswith('eye'))]
    for p in o.data.polygons: p.use_smooth = True
    o.modifiers.clear(); o.parent = None; o.matrix_world.identity(); obs.append(o)
# the file is the game's: y up, he looks along -z. Blender's import has turned it: z up, he looks along +y
TURNS = (-25, 35, 90, 180) if not own else (180,)
for i, t in enumerate(TURNS):
    e = bpy.data.objects.new('e', None); sc.collection.objects.link(e); e.location = (i * 1.05, 0, 0); e.rotation_euler = (0, 0, math.radians(t + 180))
    for o in obs:
        d = bpy.data.objects.new(o.name, o.data); sc.collection.objects.link(d); d.parent = e
for o in obs: bpy.data.objects.remove(o)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.75, .82, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .7
sun = bpy.data.lights.new('s', 'SUN'); sun.energy = 3.2; sun.angle = .2; so = bpy.data.objects.new('s', sun); sc.collection.objects.link(so); so.rotation_euler = (math.radians(48), math.radians(-12), math.radians(-28))
g = bpy.data.meshes.new('g'); g.from_pydata([(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], [], [(0, 1, 2, 3)]); go = bpy.data.objects.new('g', g); sc.collection.objects.link(go)
gm = bpy.data.materials.new('sand'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.82, .62, .40, 1); g.materials.append(gm)
c = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', c); sc.collection.objects.link(co); sc.camera = co
if own: c.lens = 14; co.location = (0, -.02, 1.135); co.rotation_euler = (math.radians(38), 0, math.radians(180)); sc.render.resolution_x, sc.render.resolution_y = 1280, 720
else: c.type = 'ORTHO'; c.ortho_scale = 4.4; co.location = (1.575, -6, .95); co.rotation_euler = (math.radians(88), 0, 0); sc.render.resolution_x, sc.render.resolution_y = 2200, 950
sc.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
sc.view_settings.view_transform = 'Standard'; sc.render.filepath = out; bpy.ops.render.render(write_still=True)
