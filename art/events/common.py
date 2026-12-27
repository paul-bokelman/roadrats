"""Shared by every model here. The sculpting comes from art/tiger, the parts from tools/kit, the desert and the people from art/truck:
all imported, never copied. Sculpts are in Blender's axes with V(side, forward, up); kit parts in Godot's (x right, y up, z front)."""
import os, sys
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
for p in ('art/truck', 'tools/kit', 'art/tiger'): sys.path.insert(0, f'{ROOT}/{p}')
sys.path.insert(0, HERE)
import bpy, lib
lib.HERE = HERE                      # its textures land in our out/tex
from lib import *
OUT, REN = HERE + '/out', HERE + '/renders'
os.makedirs(OUT + '/tex', exist_ok=True); os.makedirs(REN, exist_ok=True)
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []

def export(path, objs, **k):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{path}', export_format='GLB', use_selection=True, export_yup=True, export_apply=False, **k)

def sculpt_focus(name, f, lo, hi, vox, target, centre, radius, k):
    """Like lib.sculpt_mesh, with more triangles near `centre`: that part is blown up k times while the mesh is reduced, then put back."""
    p, q = mesh_from(f, lo, hi, vox)
    def warp(P, back=False):
        d = P - centre; r = np.maximum(np.linalg.norm(d, axis=1), 1e-9); r2 = np.where(r < radius * k, r / k, r - (k - 1) * radius) if back else np.where(r < radius, r * k, r + (k - 1) * radius)
        return centre + d * (r2 / r)[:, None]
    o = make_obj(name, warp(p), q); activate(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = target / tris(o); m.use_symmetry = True; m.symmetry_axis = 'X'; bpy.ops.object.modifier_apply(modifier='d')
    P = snap(f, warp(verts_of(o), True), 4); E = np.empty(len(o.data.edges) * 2, np.int32); o.data.edges.foreach_get('vertices', E); E = E.reshape(-1, 2)
    for _ in range(5):
        S = np.zeros_like(P); C = np.zeros(len(P))
        for a, b in ((0, 1), (1, 0)): np.add.at(S, E[:, a], P[E[:, b]]); np.add.at(C, E[:, a], 1)
        P = snap(f, P * .65 + S / np.maximum(C, 1)[:, None] * .35, 2)
    set_verts(o, P); o.data.validate(); o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); return o
