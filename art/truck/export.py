"""Writes out/truck.glb, trailer.glb and things.glb for the game. blender -b --factory-startup -P export.py -- [palette] [folder]
Every colour goes into the vertices (sRGB, alpha 0 = worn), so a part needs only the game's own materials: paint, steel, chrome, wood, cloth, rubber, toy, eye, glass."""
import sys, os; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import bpy, kit, truck, trailer, things
A = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []; pal = A[0] if A else 'turquoise'; out = A[1] if len(A) > 1 else f'{D}/out'; os.makedirs(out, exist_ok=True)
enc = lambda c: 0 if c <= 0 else min(1, 12.92*c if c <= .0031308 else 1.055*c**(1/2.4)-.055)
def bake(o):
    me = o.data; col = me.color_attributes['Col']; names = [m.name.split('.')[0] for m in me.materials]; base = [tuple(m.diffuse_color)[:3] for m in me.materials]; kinds = sorted({n.split('_')[0] for n in names}); at = [kinds.index(n.split('_')[0]) for n in names]; new = []
    for p in me.polygons:
        b = base[p.material_index]
        for li in p.loop_indices: c = col.data[li].color; col.data[li].color = (*[enc(b[i]*c[i]) for i in range(3)], c[3])
        new.append(at[p.material_index])
    me.materials.clear()
    for k in kinds:
        k = 'plain:'+k; m = bpy.data.materials.get(k)
        if not m: m = bpy.data.materials.new(k); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (1, 1, 1, 1)
        me.materials.append(m)
    me.polygons.foreach_set('material_index', new); return len(kinds)
for name in ('truck', 'trailer', 'things'):
    bpy.ops.wm.read_factory_settings(use_empty=True); truck.materials(truck.PALETTES[pal])
    if name == 'truck': root, P = truck.build(pal); objs = [root, *root.children_recursive]
    elif name == 'trailer': root, P = trailer.build(); objs = [root, *root.children_recursive]
    else: P = things.build(); objs = list(P.values())
    t = truck.tris(P); n = sum(bake(o) for o in P.values())
    for m in list(bpy.data.materials):
        if not m.name.startswith('plain:'): bpy.data.materials.remove(m)
    for m in list(bpy.data.materials): m.name = m.name[6:]
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_vertex_color='ACTIVE', export_animations=False, export_skins=False)
    print('OUT', name, sum(t.values()), 'triangles', n, 'surfaces')
