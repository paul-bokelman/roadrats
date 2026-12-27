"""Kit parts (tools/kit/look.py) as named objects, so many can share one .glb. Godot's axes; a part's origin is its pivot."""
from common import *
from look import Model, MATERIALS
from palette import *
from mathutils import Matrix
FONT = ROOT + '/art/truck/sign.ttf'
def finish(m, scale=1.):
    """What Model.save does, but the object stays in the scene."""
    me = bpy.data.meshes.new(m.name); normals = [tuple(l[m.normal]) for f in m.bm.faces for l in f.loops]; m.bm.to_mesh(me); m.bm.free()
    used = sorted({p.material_index for p in me.polygons}); idx = [used.index(p.material_index) for p in me.polygons]
    for i in used: me.materials.append(bpy.data.materials.get(MATERIALS[i]) or bpy.data.materials.new(MATERIALS[i]))
    me.polygons.foreach_set('material_index', idx); me.normals_split_custom_set(normals)
    me.color_attributes.active_color = me.color_attributes['Color']; me.color_attributes.render_color_index = me.color_attributes.active_color_index
    for n in ('n',):
        if n in me.attributes: me.attributes.remove(me.attributes[n])
    o = bpy.data.objects.new(m.name, me); bpy.context.scene.collection.objects.link(o); return o

def rope(m, path, r, color, lay=.30, sides=6, step=.09):
    """A laid rope along the points: fat lobes that wind round it."""
    P = smooth_path(path, max(3, int(sum(np.linalg.norm(np.diff(np.asarray(path, float), axis=0), axis=1)) / step) + 1)); vs, fs = [], []; run = 0; side = None
    for i, p in enumerate(P):
        t = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]; t = t / np.linalg.norm(t); run += np.linalg.norm(P[i] - P[i - 1]) if i else 0
        if side is None: side = np.cross(t, A(0, 0, 1) if abs(t[2]) < .9 else A(1, 0, 0))
        side = side - t * (side @ t); side /= np.linalg.norm(side); up = np.cross(t, side)
        for k in range(sides):
            a = 2 * math.pi * (k / sides + run / lay); q = r * (1.12 if k % 2 else .84); vs.append(tuple(p + q * (side * math.cos(a) + up * math.sin(a))))
    n = len(P); fs = [(j * sides + k, j * sides + (k + 1) % sides, (j + 1) * sides + (k + 1) % sides, (j + 1) * sides + k) for j in range(n - 1) for k in range(sides)] + [tuple(reversed(range(sides))), tuple(range((n - 1) * sides, n * sides))]
    m._part(vs, fs, (0, 0, 0), color, 'cloth', (0, 0, 0), 0., sharp=math.radians(130))

def trunk(m, path, radii, color, sides=9, step=.35, mat='wood', sharp=60, bumps=.05):
    """A crooked round timber."""
    n = max(3, int(sum(np.linalg.norm(np.diff(np.asarray(path, float), axis=0), axis=1)) / step)); P = smooth_path(path, n); R = np.interp(np.linspace(0, len(radii) - 1, n), range(len(radii)), radii); vs = []; side = None
    for i, q in enumerate(P):
        t = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]; t = t / np.linalg.norm(t); side = np.cross(t, A(0, 0, 1) if abs(t[2]) < .9 else A(1, 0, 0)) if side is None else side - t * (side @ t); side /= np.linalg.norm(side); up = np.cross(t, side)
        vs += [tuple(q + R[i] * (1 + bumps * math.sin(3 * a)) * (side * math.cos(a) + up * math.sin(a))) for a in [2 * math.pi * k / sides for k in range(sides)]]
    m._part(vs, [(j * sides + k, j * sides + (k + 1) % sides, (j + 1) * sides + (k + 1) % sides, (j + 1) * sides + k) for j in range(n - 1) for k in range(sides)] + [tuple(reversed(range(sides))), tuple(range((n - 1) * sides, n * sides))], (0, 0, 0), color, mat, (0, 0, 0), .03 if sharp == 60 else 0., sharp=math.radians(sharp))

def wrap(m, at, r, turns, tall, color, thick=.028, around='y', squash=1.):
    """Rope wound round a post or a beam."""
    n = turns * 7; pts = []
    for i in range(n + 1):
        a = 2 * math.pi * i / 7; h = tall * (i / n - .5); c, s = math.cos(a) * r, math.sin(a) * r * squash
        pts.append({'y': (at[0] + c, at[1] + h, at[2] + s), 'x': (at[0] + h, at[1] + c, at[2] + s), 'z': (at[0] + c, at[1] + s, at[2] + h)}[around])
    m.tube(pts, thick, color, 'cloth', sides=4)

def words(m, text, size, at, color, rot=0, squash=1., mat='paint'):
    """Painted letters lying on +z."""
    f = bpy.data.fonts.load(FONT, check_existing=True); cu = bpy.data.curves.new('t', 'FONT'); cu.body = text; cu.font = f; cu.size = size; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.resolution_u = 1
    o = bpy.data.objects.new('t', cu); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    m._part([(v.co.x * squash, v.co.y, 0) for v in me.vertices], [tuple(p.vertices) for p in me.polygons], at, color, mat, (0, 0, rot), 0., flat=True)

def pieces(made):
    """Builds {name: function(model)} and says how big each came out."""
    out = {}
    for n, f in made.items():
        m = Model(n); m.rounds = 1; f(m); t = m.triangles(); o = finish(m); out[n] = o; v = verts_of(o); s = v.max(0) - v.min(0); print(f'OUT {n}: {t} triangles, {s[0]:.2f} x {s[2]:.2f} x {s[1]:.2f}')
    return out
