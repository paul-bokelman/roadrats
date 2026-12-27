"""One strap that holds the cage on the deck, over its roof from side to side: done up (Tight) and undone (Slack).
blender -b -P art/tiger/straps.py   ->   out/strap.glb. Origin: on the planks, under the middle of the cage."""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__))
TEAL, STEEL, YELLOW = (.12, .55, .60), (.62, .61, .66), (.97, .74, .20)
W, T, R = .075, .016, .012              # the webbing: width, thickness, how round its edges are
HOOK, EDGE, TOP = .74, .655, 1.20        # on its left: where it is hooked to the deck, and the corner of the cage's rim, which leans that way
RIGHT = .60, .485                       # the same two on its right
lin = lambda c: tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c)

def smooth(pts, n):
    pts = [Vector(p) for p in pts]; p = [2 * pts[0] - pts[1]] + pts + [2 * pts[-1] - pts[-2]]; out = []
    for k in range(n):
        u = k / (n - 1) * (len(pts) - 1 - 1e-6); i = int(u); t = u - i; a, b, c, d = p[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - 3 * c + d - a) * t ** 3))
    return out

def band(bm, path, across, mat):
    """A flat band along a path. across: which way its width goes, for each point."""
    rings = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized(); w = Vector(across[i]); w = (w - t * w.dot(t)).normalized(); n = t.cross(w)
        rings.append([bm.verts.new(p + w * x + n * y) for x, y in ((-W / 2 + R, -T / 2), (W / 2 - R, -T / 2), (W / 2, 0), (W / 2 - R, T / 2), (-W / 2 + R, T / 2), (-W / 2, 0))])
    for a, b in zip(rings, rings[1:]):
        for k in range(6): bm.faces.new((a[k], a[(k + 1) % 6], b[(k + 1) % 6], b[k])).material_index = mat
    for r in (rings[0][::-1], rings[-1]): bm.faces.new(r).material_index = mat

def box(bm, size, M, mat, bev=.012):
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1)
    for v in b.verts: v.co = Vector([v.co[i] * size[i] for i in range(3)])
    bmesh.ops.bevel(b, geom=list(b.edges), offset=min(bev, min(size) * .4), segments=3, affect='EDGES', profile=.5); b.verts.index_update()
    vs = [bm.verts.new(M @ v.co) for v in b.verts]
    for f in b.faces: bm.faces.new([vs[v.index] for v in f.verts]).material_index = mat
    b.free()

def ratchet(bm, at, up, out):
    """The handle a hand takes: a steel body, a yellow lever."""
    up, out = Vector(up).normalized(), Vector(out).normalized(); M = Matrix.Translation(Vector(at)) @ Matrix((Vector((0, 1, 0)), up.cross(Vector((0, 1, 0))) * -1, up)).transposed().to_4x4()
    M = Matrix.Translation(Vector(at)) @ Matrix((Vector((0, 1, 0)), up, Vector((0, 1, 0)).cross(up))).transposed().to_4x4(); s = 1 if (Vector((0, 1, 0)).cross(up)).dot(out) > 0 else -1
    box(bm, (.115, .15, .045), M @ Matrix.Translation((0, 0, s * .022)), 1); box(bm, (.085, .19, .026), M @ Matrix.Translation((0, .055, s * .058)) @ Matrix.Rotation(s * .16, 4, 'X'), 2, .010)

def hook(bm, x): box(bm, (.05, .10, .07), Matrix.Translation((x, 0, .035)), 1)

def finish(bm, name):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    for m in mats: me.materials.append(m)
    m = o.modifiers.new('n', 'WEIGHTED_NORMAL'); print('BUILT', name, sum(len(p.vertices) - 2 for p in me.polygons)); return o

bpy.ops.wm.read_factory_settings(use_empty=True); mats = []
for n, c in (('strap', TEAL), ('steel', STEEL), ('paint_lever', YELLOW)):
    m = bpy.data.materials.new(n); m.use_nodes = True; next(k for k in m.node_tree.nodes if k.type == 'BSDF_PRINCIPLED').inputs['Base Color'].default_value = (*lin(c), 1); mats.append(m)
Y = (0, 1, 0)
bm = bmesh.new(); half = lambda h, e: [(h, .05), (e + .012, TOP - .05), (e - .004, TOP - .012), (e - .05, TOP + .004), (.25, TOP + .006)]
line = [Vector((x, 0, z)) for x, z in half(HOOK, EDGE)] + [Vector((-x, 0, z)) for x, z in half(*RIGHT)[::-1]]; band(bm, line, [Y] * len(line), 0)
d = (Vector((EDGE + .012, 0, TOP - .05)) - Vector((HOOK, 0, .05))).normalized(); out = Vector((d.z, 0, -d.x))
hook(bm, HOOK); hook(bm, -RIGHT[0])
ratchet(bm, Vector((HOOK, 0, .05)) + d * .62 + out * .004, d, out); tight = finish(bm, 'Tight')
bm = bmesh.new(); hook(bm, HOOK); hook(bm, -RIGHT[0])      # undone it lies along the left rail in loose bends
way = smooth([(HOOK, 0, .06), (.80, .04, .035), (.84, .13, .014), (.95, .06, .012), (.96, -.08, .030), (.85, -.16, .034), (.77, -.25, .012), (.80, -.37, .012), (.92, -.32, .014)], 40)
acr = [Vector((0, 1, 0)).lerp(Vector((way[min(i + 1, 39)] - way[max(i - 1, 0)]).cross(Vector((0, 0, 1)))).normalized(), min(i / 6, 1)) for i in range(40)]
band(bm, way, acr, 0); ratchet(bm, (.89, .11, .012), (1, -.3, 0), (0, 0, 1)); slack = finish(bm, 'Slack')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=HERE + '/out/strap.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_animations=False)
