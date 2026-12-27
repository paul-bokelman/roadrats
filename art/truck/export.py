"""Writes out/truck.glb and out/trailer.glb for the game. blender -b --factory-startup -P export.py -- [palette] [folder] (the owner chose turquoise)
Every colour goes into the vertices (sRGB, alpha 0 = worn), so a part needs only the game's own materials: paint, steel, chrome, wood, cloth, rubber, toy, eye, glass."""
import sys, os; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import bpy, re, kit, truck, trailer
A = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []; pal = A[0] if A else 'turquoise'; out = A[1] if len(A) > 1 else f'{D}/out'; os.makedirs(out, exist_ok=True)
enc = lambda c: 0 if c <= 0 else min(1, 12.92*c if c <= .0031308 else 1.055*c**(1/2.4)-.055)
# What never moves on its own becomes one mesh. Small bits take the material of what they are painted or screwed on: the library's numbers are close, the colour stays.
FIXED = {'truck': ('body', ('bed', 'fender_L', 'fender_R')), 'trailer': ('deck', ('drawbar', 'toolbox', 'side_L', 'side_R', 'strap_rings', 'hay_left'))}
BIG = ('body', 'bed', 'fender_L', 'fender_R', *FIXED['trailer'][1], 'deck')
def kind(part, name):
    k = name.split('_')[0]
    if k == 'toy': return 'wood' if part.startswith('wall') else 'paint'
    if name in ('cloth_rust', 'cloth_primer', 'cloth_tape') or k == 'cloth' and part not in BIG: return 'paint'
    if k == 'steel' and part.startswith(('door', 'mirror', 'bumper', 'handbrake', 'wheel', 'nose_wheel', 'dash', 'toolbox_lid', 'needle')): return 'paint'
    if part.startswith(('visor', 'dash', 'needle')) and k in ('eye', 'chrome'): return 'paint'
    return k
def bake(o, part):
    me = o.data; col = me.color_attributes['Col']; names = [m.name.split('.')[0] for m in me.materials]; base = [tuple(m.diffuse_color)[:3] for m in me.materials]; to = [kind(part, n) for n in names]; kinds = sorted(set(to)); at = [kinds.index(k) for k in to]; moved = [k != n.split('_')[0] for k, n in zip(to, names)]; uv = me.uv_layers[0] if len(me.uv_layers) else None; new = []
    for p in me.polygons:
        b = base[p.material_index]
        for li in p.loop_indices: c = col.data[li].color; col.data[li].color = (*[enc(b[i]*c[i]) for i in range(3)], 1 if moved[p.material_index] else c[3])
        if part.startswith('wall') and moved[p.material_index]:                          # lettering on a board: the board's grain goes on through it
            for li in p.loop_indices: v = me.vertices[me.loops[li].vertex_index].co; uv.data[li].uv = (v.y, v.z)
        new.append(at[p.material_index])
    me.materials.clear()
    for k in kinds:
        k = 'plain:'+k; m = bpy.data.materials.get(k)
        if not m: m = bpy.data.materials.new(k); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (1, 1, 1, 1)
        me.materials.append(m)
    me.polygons.foreach_set('material_index', new); return len(kinds)
for name in ('truck', 'trailer'):
    bpy.ops.wm.read_factory_settings(use_empty=True); truck.materials(truck.PALETTES[pal])
    if name == 'truck': root, P = truck.build(pal); objs = [root, *root.children_recursive]
    else: root, P = trailer.build(); objs = [root, *root.children_recursive]
    t = truck.tris(P); [bake(o, k) for k, o in P.items()]; main, rest = FIXED[name]; bpy.ops.object.select_all(action='DESELECT'); gone = [P.pop(k) for k in rest]
    for o in (P[main], *gone): o.select_set(True)
    objs = [o for o in objs if o not in gone]; bpy.context.view_layer.objects.active = P[main]; bpy.ops.object.join(); n = sum(len(o.data.materials) for o in P.values())
    for m in list(bpy.data.materials):
        if not m.name.startswith('plain:'): bpy.data.materials.remove(m)
    for m in list(bpy.data.materials): m.name = m.name[6:]
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_vertex_color='ACTIVE', export_animations=False, export_skins=False)
    print('OUT', name, sum(t.values()), 'triangles', n, 'surfaces')
