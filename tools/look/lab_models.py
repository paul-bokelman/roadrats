"""The look lab's stand-ins, into godot/look/lab_models/: blender -b --factory-startup -P tools/look/lab_models.py
They only have to take the light like the real things will. Axes here are Blender's: z up, -y is the front."""
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot/look/lab_models"
sys.path.insert(0, str(ROOT / "tools/kit"))
sys.dont_write_bytecode = True
import palette as P  # noqa: E402

rnd = random.Random(5)
parts = []


def mat(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


def add(bm, material, colour, bevel=0.0, seg=3, sub=0, rot=(0, 0, 0), at=(0, 0, 0), wear=False, smooth=True, angle=32):
    me = bpy.data.meshes.new("part")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("part", me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(mat(material))
    if bevel:
        me.materials.append(mat("rim"))
        m = ob.modifiers.new("b", "BEVEL"); m.width = bevel; m.segments = seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(angle); m.material = 1
    if sub:
        m = ob.modifiers.new("s", "SUBSURF"); m.levels = m.render_levels = sub
    if bevel:
        ob.modifiers.new("n", "WEIGHTED_NORMAL").keep_sharp = False
    for p in me.polygons: p.use_smooth = smooth
    bpy.context.view_layer.update()
    done = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    colours = done.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    if not done.uv_layers: done.uv_layers.new(name="UVMap")
    uv = done.uv_layers.active.data
    spans = [max(v.co[i] for v in done.vertices) - min(v.co[i] for v in done.vertices) for i in range(3)]
    shift = (rnd.random() * 3, rnd.random() * 3)
    for p in done.polygons:
        rim = p.material_index == 1
        axes = [i for i in range(3) if i != max(range(3), key=lambda i: abs(p.normal[i]))]
        axes.sort(key=lambda i: -spans[i])
        for l in p.loop_indices:
            co = done.vertices[done.loops[l].vertex_index].co
            colours.data[l].color = (*colour, 0.0 if rim and wear else 1.0)
            uv[l].uv = (co[axes[0]] + shift[0], co[axes[1]] + shift[1])
        p.material_index = 0
    while len(done.materials) > 1: done.materials.pop()
    done.transform(Matrix.Translation(at) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X"))
    ob = bpy.data.objects.new("part", done)
    bpy.context.scene.collection.objects.link(ob)
    parts.append(ob)
    return ob


def box(size, at, colour, material="toy", bevel=0.03, rot=(0, 0, 0), wear=True, taper=1.0, seg=3):
    """at: the middle of its foot."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        t = taper if v.co.z > 0 else 1
        v.co = Vector((v.co.x * size[0] * t, v.co.y * size[1] * t, (v.co.z + 0.5) * size[2]))
    return add(bm, material, colour, min(bevel, min(size) * 0.45), seg, rot=rot, at=at, wear=wear)


def cyl(r, h, at, colour, material="toy", bevel=0.02, rot=(0, 0, 0), top=None, sides=28, wear=True):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r, radius2=r if top is None else top, depth=h)
    for v in bm.verts: v.co.z += h / 2
    return add(bm, material, colour, min(bevel, h * 0.4, r * 0.4), 3, rot=rot, at=at, wear=wear, angle=50)


def ball(r, at, colour, material="toy", scale=(1, 1, 1), rot=(0, 0, 0)):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=r)
    for v in bm.verts: v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
    return add(bm, material, colour, rot=rot, at=at)


def tube(path, r, colour, material="toy", sides=14, ends=True):
    """A round limb through points; r may be a list."""
    pts = [Vector(p) for p in path]; rs = r if isinstance(r, list) else [r] * len(pts)
    fine, fr = [], []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for s in range(6):
            t = s / 6
            fine.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)); fr.append(rs[i] + (rs[i + 1] - rs[i]) * t)
    fine.append(pts[-1]); fr.append(rs[-1])
    if ends:   # round caps
        for first in (True, False):
            p, q, rr = (fine[0], fine[1], fr[0]) if first else (fine[-1], fine[-2], fr[-1])
            out = (p - q).normalized(); cap = [(p + out * rr * math.sin(a), rr * math.cos(a)) for a in (0.5, 0.95, 1.3, 1.5)]
            if first: fine = [c[0] for c in reversed(cap)] + fine; fr = [c[1] for c in reversed(cap)] + fr
            else: fine += [c[0] for c in cap]; fr += [c[1] for c in cap]
    bm = bmesh.new(); rings = []; side = None
    for i, p in enumerate(fine):
        way = (fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]).normalized()
        side = way.orthogonal().normalized() if side is None else (side - way * side.dot(way)).normalized()
        up = way.cross(side)
        rings.append([bm.verts.new(p + (side * math.cos(k * math.tau / sides) + up * math.sin(k * math.tau / sides)) * fr[i]) for k in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides): bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    return add(bm, material, colour)


def words(text, size, at, colour, rot=(math.pi / 2, 0, 0), deep=0.03, material="toy"):
    curve = bpy.data.curves.new("t", "FONT"); curve.body = text; curve.size = size; curve.extrude = deep; curve.align_x = "CENTER"; curve.align_y = "CENTER"
    curve.font = bpy.data.fonts.load(str(ROOT / "godot/sets/kit/LilitaOne-Regular.ttf")); curve.bevel_depth = deep * 0.3; curve.resolution_u = 4
    ob = bpy.data.objects.new("t", curve); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob)
    bm = bmesh.new(); bm.from_mesh(me)
    return add(bm, material, colour, rot=rot, at=at, smooth=False)


def save(name, at_origin=True):
    for ob in bpy.context.selected_objects: ob.select_set(False)
    for ob in parts: ob.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join(); ob = bpy.context.view_layer.objects.active; ob.name = name; ob.data.name = name
    ob.data.color_attributes.active_color = ob.data.color_attributes["Color"]; ob.data.color_attributes.render_color_index = ob.data.color_attributes.active_color_index
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB", use_selection=True, export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("LAB", name, sum(len(p.vertices) - 2 for p in ob.data.polygons)); bpy.data.objects.remove(ob); parts.clear()


# --- The land -----------------------------------------------------------------------------------

def bend(y):   # where the road's middle is, y metres ahead
    return 14 * math.sin(y / 95.0) * min(1.0, abs(y) / 60.0)


def height(x, y):
    d = abs(x - bend(y)); away = min(1.0, max(0.0, (d - 8) / 60)); away *= away
    return (noise.noise(Vector((x / 70, y / 70, 3))) * 7 + noise.noise(Vector((x / 23, y / 23, 9))) * 1.6) * away + 0.25 * noise.noise(Vector((x / 9, y / 9, 1))) * min(1, max(0, (d - 5) / 6))


def mix(a, b, t):
    t = min(1, max(0, t)); return tuple(p + (q - p) * t for p, q in zip(a, b))


def earth(x, y):
    """(colour, plain) of the ground."""
    t = noise.noise(Vector((x / 48, y / 48, 20))) * 0.9 + 0.35
    c = mix(P.SAND, P.SAND_RED, t); c = mix(c, P.SAND_PALE, noise.noise(Vector((x / 30, y / 30, 40))) * 1.2)
    return c, 1 - min(1, max(0, noise.noise(Vector((x / 15, y / 15, 60))) * 1.8 - 0.1))


def grid(xs, ys, at, colour, uv, material):
    bm = bmesh.new(); vs = [[bm.verts.new(at(x, y)) for x in xs] for y in ys]; info = {}
    layer = bm.loops.layers.float_color.new("Color"); uvs = bm.loops.layers.uv.new("UVMap")
    for j, y in enumerate(ys):
        for i, x in enumerate(xs): info[vs[j][i]] = (x, y)
    for j in range(len(ys) - 1):
        for i in range(len(xs) - 1):
            f = bm.faces.new((vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i])); f.smooth = True
            for l in f.loops:
                x, y = info[l.vert]; l[layer] = colour(x, y); l[uvs].uv = uv(x, y)
    me = bpy.data.meshes.new("g"); bm.to_mesh(me); bm.free(); me.materials.append(mat(material))
    ob = bpy.data.objects.new("g", me); bpy.context.scene.collection.objects.link(ob); parts.append(ob)


def land():
    def ground(x, y):
        d = abs(x - bend(y)); return (x, y, height(x, y) - 0.35 * max(0, min(1, (6.2 - d) / 1.5)))
    steps = [-900, -600, -400, -280] + [-200 + 2.5 * i for i in range(161)] + [280, 400, 600, 900]
    grid(steps, steps, ground, lambda x, y: (*earth(x, y)[0], earth(x, y)[1]), lambda x, y: (x, y), "sand")
    def road(x, y):
        slope = (bend(y + 0.5) - bend(y - 0.5)); s = 1 / math.sqrt(1 + slope * slope)
        px, py = bend(y) + x * s, y - x * slope * s
        edge = min(1, max(0, (abs(x) - 3.5) / 2.5))
        return (px, py, 0.05 * (1 - (min(abs(x), 3.5) / 3.5) ** 2) + 0.02 + (height(px, py) - 0.05) * edge)
    def side(x, y):
        slope = (bend(y + 0.5) - bend(y - 0.5)); s = 1 / math.sqrt(1 + slope * slope); c, p = earth(bend(y) + x * s, y - x * slope * s); return (*c, p)
    grid([-6, -5, -4, -3.5, -1.8, 0, 1.8, 3.5, 4, 5, 6], [-400 + 2.0 * i for i in range(401)], road, side, lambda x, y: (x, y), "asphalt")
    save("land")


def slab(r, h, z, colour, lump, material="rock", shift=(0, 0)):
    """One layer of rock: an uneven outline, thick, with a soft edge."""
    n = rnd.randint(8, 11); turn = rnd.random() * 6; bm = bmesh.new(); low, top = [], []
    for k in range(n):
        a = turn + k * math.tau / n + rnd.uniform(-0.18, 0.18); f = rnd.uniform(1 - lump, 1 + lump * 0.6); t = rnd.uniform(0.90, 0.98)
        low.append(bm.verts.new((math.cos(a) * r[0] * f + shift[0], math.sin(a) * r[1] * f + shift[1], z)))
        top.append(bm.verts.new((math.cos(a) * r[0] * f * t + shift[0], math.sin(a) * r[1] * f * t + shift[1], z + h * rnd.uniform(0.92, 1.05))))
    for k in range(n): bm.faces.new((low[k], low[(k + 1) % n], top[(k + 1) % n], top[k]))
    bm.faces.new(top); bm.faces.new(low[::-1])
    add(bm, material, colour, bevel=min(h * 0.26, r[0] * 0.16), seg=3, wear=True)


def mesa(name, r, h, layers, slope):
    z = -h * 0.06; colours = [P.ROCK, P.ROCK_RED, P.ROCK_PALE]
    for k in range(layers):
        t = k / layers; thick = h / layers * rnd.uniform(0.7, 1.35); f = 1 - slope * t + rnd.uniform(-0.05, 0.05) + (0.55 * (1 - t * 5) if t < 0.2 else 0)
        slab((r * f, r * f * rnd.uniform(0.75, 0.95)), thick * 1.12, z, mix(colours[0], colours[1 if k % 2 else 2], rnd.uniform(0.0, 0.55)), 0.13, shift=(rnd.uniform(-1, 1) * r * 0.05, rnd.uniform(-1, 1) * r * 0.05)); z += thick
    save(name)


def boulders(name, count, size):
    for k in range(count):
        a, d = k * 2.4, size * 1.05 * math.sqrt(k); s = size * rnd.uniform(0.45, 1.0) * (1 if k == 0 else 0.75)
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1)
        planes = [(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.4, 1))).normalized(), rnd.uniform(0.62, 0.85)) for _ in range(9)]
        for v in bm.verts:   # a ball with flats cut in it
            for n, w in planes:
                over = v.co.dot(n) - w
                if over > 0: v.co -= n * over * 0.92
            v.co = Vector((v.co.x * s * 1.15, v.co.y * s, v.co.z * s * 0.8))
        add(bm, "rock", mix(P.ROCK, P.ROCK_PALE, rnd.random() * 0.6), sub=1, at=(math.cos(a) * d, math.sin(a) * d, s * 0.35), rot=(0, 0, rnd.random() * 6))
    save(name)


# --- Things -------------------------------------------------------------------------------------

def person():
    W = (1, 1, 1)
    bm = bmesh.new(); rings = []; prof = [(0.0, 0.42), (0.13, 0.43), (0.225, 0.52), (0.245, 0.70), (0.225, 0.92), (0.205, 1.12), (0.21, 1.32), (0.19, 1.46), (0.12, 1.56), (0.0, 1.60)]
    for r, z in prof: rings.append([bm.verts.new((math.cos(k * math.tau / 20) * max(r, 0.001), math.sin(k * math.tau / 20) * max(r, 0.001) * 0.86, z)) for k in range(20)])
    for a, b in zip(rings, rings[1:]):
        for k in range(20): bm.faces.new((a[k], a[(k + 1) % 20], b[(k + 1) % 20], b[k]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.004); add(bm, "toy", W, sub=1)
    for s in (-1, 1):
        tube([(s * 0.10, 0, 0.52), (s * 0.115, 0.01, 0.30), (s * 0.12, 0, 0.09)], [0.10, 0.075, 0.075], W); ball(0.095, (s * 0.12, -0.045, 0.075), W, scale=(0.95, 1.45, 0.72))
        tube([(s * 0.18, 0, 1.06), (s * 0.31, -0.01, 0.90), (s * 0.35, -0.08, 0.70)], [0.07, 0.055, 0.055], W); ball(0.075, (s * 0.355, -0.11, 0.64), W, scale=(0.8, 1, 1.15))
        ball(0.082, (s * 0.085, -0.155, 1.375), (0.97, 0.96, 0.93), "eye"); ball(0.034, (s * 0.075, -0.228, 1.365), P.PLUM, "eye", scale=(1, 0.5, 1.15))
    tube([(-0.055, -0.178, 1.225), (0, -0.186, 1.222), (0.055, -0.178, 1.225)], 0.0085, P.PLUM, "eye")
    save("person")


def tiger():
    O, S, C = (0.96, 0.52, 0.12), P.PLUM, (0.98, 0.93, 0.82)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=96, v_segments=48, radius=1)
    for v in bm.verts:
        x, y, z = v.co; pinch = 1 - 0.13 * math.exp(-(((z - 0.1) / 0.35) ** 2)); v.co = Vector((x * 0.27 * pinch, z * 0.72, y * 0.30 * pinch + 0.02 * math.sin(z * 4)))
    ob = add(bm, "toy", O, at=(0, 0, 0.72)); paint_stripes(ob, O, S, C, 8.5)
    for s in (-1, 1):
        for y in (-0.45, 0.48):
            ob = tube([(s * 0.15, y, 0.66), (s * 0.18, y + 0.02, 0.36), (s * 0.17, y - 0.02, 0.10)], [0.15, 0.10, 0.095], O); ball(0.12, (s * 0.17, y - 0.07, 0.09), C, scale=(1, 1.3, 0.7))
        ball(0.075, (s * 0.17, -0.80, 1.22), O, scale=(1, 0.5, 1.1)); ball(0.045, (s * 0.17, -0.83, 1.22), P.PLUM, scale=(1, 0.5, 1.1))
        ball(0.048, (s * 0.10, -1.075, 1.06), (0.99, 0.84, 0.22), "eye"); ball(0.022, (s * 0.10, -1.115, 1.06), P.PLUM, "eye", scale=(0.7, 0.6, 1.3)); ball(0.10, (s * 0.065, -1.10, 0.90), C, scale=(1, 0.95, 0.8))
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=64, v_segments=40, radius=0.27)
    ob = add(bm, "toy", O, at=(0, -0.86, 1.0)); paint_stripes(ob, O, S, C, 15); ball(0.045, (0, -1.19, 0.955), (0.85, 0.42, 0.42), scale=(1.3, 0.7, 0.8))
    ob = tube([(0, 0.66, 0.80), (0, 0.80, 0.95), (0.18, 0.84, 1.08), (0.36, 0.80, 0.98)], [0.055, 0.05, 0.05, 0.06], O); paint_stripes(ob, O, S, O, 14, axis=0)
    save("tiger")


def paint_stripes(ob, orange, dark, cream, often, axis=1):
    me = ob.data; col = me.color_attributes["Color"].data
    mid = sum((v.co for v in me.vertices), Vector()) / len(me.vertices); half = max(v.co.z for v in me.vertices) - mid.z
    for i, l in enumerate(me.loops):
        co = me.vertices[l.vertex_index].co; up = (co.z - mid.z) / max(half, 0.01)
        wave = math.sin(co[axis] * often * 2 + math.sin(co.z * 9 + co.x * 5) * 0.8 + noise.noise(co * 3.0) * 1.6)
        c = mix(orange, cream, (-up - 0.35) * 5); c = mix(c, dark, (wave - (0.60 + 0.35 * max(0, -up - 0.1) * 2)) * 9); col[i].color = (*c, 1)


def cage():
    F, B = P.CAGE, P.CAGE
    for z in (0.0, 1.14):
        for s in (-1, 1): box((1.1, 0.06, 0.06), (0, s * 0.97, z), F, "steel", 0.014); box((0.06, 2.0, 0.06), (s * 0.52, 0, z), F, "steel", 0.014)
    for s in (-1, 1):
        for t in (-1, 1): box((0.07, 0.07, 1.2), (s * 0.52, t * 0.97, 0), F, "steel", 0.016)
        for k in range(12): cyl(0.0145, 1.1, (s * 0.52, -0.82 + k * 0.149, 0.05), B, "steel", 0.0, sides=10)
        for k in range(6): cyl(0.0145, 1.1, (-0.37 + k * 0.148, s * 0.97, 0.05), B, "steel", 0.0, sides=10)
    for k in range(6): cyl(0.0145, 1.94, (-0.37 + k * 0.148, 0.97, 1.17), B, "steel", 0.0, rot=(math.pi / 2, 0, 0), sides=10)
    for k in range(5): box((0.19, 1.9, 0.03), (-0.41 + k * 0.205, 0, 0.03), P.WOOD, "wood", 0.006)
    save("cage")


def truck():
    A, R, D = P.MINT, P.CREAM, P.PLUM
    def shell(pts, wide, colour, bevel, x=0, material="paint"):   # a side outline (y, z) given width
        bm = bmesh.new(); a = [bm.verts.new((x - wide / 2, y, z)) for y, z in pts]; b = [bm.verts.new((x + wide / 2, y, z)) for y, z in pts]
        bm.faces.new(a); bm.faces.new(b[::-1])
        for k in range(len(pts)): bm.faces.new((a[k], b[k], b[(k + 1) % len(pts)], a[(k + 1) % len(pts)]))
        return add(bm, material, colour, bevel=bevel, seg=5, wear=False, angle=20)
    shell([(-3.05, 0.62), (-3.1, 1.10), (-3.0, 1.36), (-2.0, 1.46), (-1.95, 0.62)], 1.16, A, 0.15)       # bonnet
    shell([(-2.05, 0.55), (-2.05, 1.45), (-1.72, 2.08), (-1.55, 2.18), (-0.75, 2.18), (-0.62, 2.05), (-0.58, 0.55)], 1.72, A, 0.17)   # cab
    shell([(-2.07, 1.50), (-1.80, 2.0), (-1.76, 2.0), (-2.0, 1.50)], 1.34, (0.30, 0.42, 0.50), 0.02, material="toy")
    for s in (-1, 1):
        shell([(-1.80, 1.46), (-1.58, 1.98), (-0.86, 1.98), (-0.80, 1.46)], 0.03, (0.30, 0.42, 0.50), 0.012, x=s * 0.865, material="toy")
        shell([(-3.02, 0.55), (-2.98, 0.86), (-2.78, 1.05), (-2.40, 1.06), (-2.12, 0.92), (-1.90, 0.60), (-1.25, 0.52), (-1.25, 0.44), (-3.0, 0.44)], 0.50, A, 0.13, x=s * 0.86)
        ball(0.15, (s * 0.60, -3.02, 1.14), R, "paint", scale=(1, 1.1, 1)); ball(0.115, (s * 0.60, -3.13, 1.14), (1.0, 0.95, 0.80), "eye", scale=(1, 0.5, 1))
        for y, dual in ((-2.45, 1), (1.45, 2)):
            for k in range(dual):
                x = s * (0.90 - k * 0.26)
                cyl(0.46, 0.24, (x - s * 0.12, y, 0.46), D, "rubber", 0.075, rot=(0, s * math.pi / 2, 0), sides=40)
            cyl(0.27, 0.05, (s * 0.90 + s * 0.11, y, 0.46), R, "paint", 0.02, rot=(0, s * math.pi / 2, 0)); ball(0.12, (s * 1.05, y, 0.46), (0.82, 0.80, 0.80), "steel", scale=(0.45, 1, 1))
        box((0.12, 4.1, 0.14), (s * 0.42, 1.2, 0.80), D, "steel", 0.02)
        for k in range(5): box((0.07, 0.09, 0.62), (s * 1.13, -0.40 + k * 0.90, 1.02), P.WOOD_DARK, "wood", 0.014)
        for z in (1.26, 1.48): box((0.045, 3.76, 0.15), (s * 1.08, 1.4, z), P.WOOD, "wood", 0.012)
    for k in range(5): box((0.78, 0.05, 0.05), (0, -3.10, 0.72 + k * 0.10), R, "steel", 0.018)
    box((1.9, 0.12, 0.17), (0, -3.24, 0.50), (0.82, 0.80, 0.78), "steel", 0.05)
    for k in range(11): box((0.196, 3.86, 0.07), (-1.04 + k * 0.208, 1.4, 1.03), mix(P.WOOD, P.WOOD_PALE, rnd.random() * 0.7), "wood", 0.012)
    for k in range(5): box((2.2, 0.10, 0.10), (0, -0.3 + k * 0.85, 0.93), P.WOOD_DARK, "wood", 0.012)
    save("truck")


def station():
    W, T = P.PLASTER, P.RED
    box((7.5, 4.6, 3.1), (0, 2.6, 0), W, "plaster", 0.07); box((7.8, 0.34, 0.5), (0, 0.32, 2.95), W, "plaster", 0.06); box((7.56, 4.66, 0.55), (0, 2.6, 0), T, "plaster", 0.05)
    box((1.05, 0.10, 2.1), (0.4, 0.28, 0.05), T, "paint", 0.03); box((0.62, 0.06, 0.8), (0.4, 0.22, 1.15), (0.30, 0.42, 0.50), "toy", 0.03); ball(0.045, (0.76, 0.17, 1.02), P.YELLOW, "steel")
    for x in (-2.1, 2.5):
        box((1.75, 0.14, 1.25), (x, 0.27, 1.05), P.CREAM, "wood", 0.03); box((1.50, 0.10, 1.0), (x, 0.22, 1.17), (0.30, 0.42, 0.50), "toy", 0.02); box((0.06, 0.12, 1.0), (x, 0.21, 1.17), P.CREAM, "wood", 0.015); box((1.95, 0.26, 0.09), (x, 0.18, 0.96), P.CREAM, "wood", 0.02)
    box((8.4, 4.0, 0.34), (0, -2.0, 3.15), W, "plaster", 0.09); box((8.5, 4.1, 0.14), (0, -2.0, 3.24), T, "paint", 0.05)
    for s in (-1, 1): cyl(0.11, 3.2, (s * 3.4, -3.5, 0), P.YELLOW, "paint", 0.02); cyl(0.19, 0.25, (s * 3.4, -3.5, 0), P.CONCRETE, "plaster", 0.05)
    box((3.4, 1.1, 0.18), (0, -3.1, 0), P.CONCRETE, "plaster", 0.06)
    for x in (-0.7, 0.7):
        box((0.62, 0.46, 1.28), (x, -3.1, 0.18), T if x < 0 else P.CREAM, "paint", 0.09); box((0.50, 0.40, 0.36), (x, -3.1, 1.44), P.CREAM, "paint", 0.08); box((0.42, 0.04, 0.30), (x, -3.34, 1.02), P.CREAM if x < 0 else T, "toy", 0.03)
        cyl(0.05, 0.12, (x, -3.1, 1.78), P.CONCRETE, "steel", 0.01); ball(0.20, (x, -3.1, 2.02), (1.0, 0.96, 0.86), "eye", scale=(1, 0.6, 1)); tube([(x + 0.33, -3.1, 1.25), (x + 0.52, -3.2, 0.8), (x + 0.50, -3.25, 0.42), (x + 0.36, -3.3, 0.75), (x + 0.33, -3.28, 1.1)], 0.026, P.PLUM, "rubber")
    for s in (-1, 1): cyl(0.10, 6.4, (6.6 + s * 0.9, -3.4, 0), P.CREAM, "paint", 0.02)
    box((3.4, 0.36, 1.7), (6.6, -3.4, 4.7), T, "paint", 0.12); box((3.1, 0.40, 1.42), (6.6, -3.4, 4.84), P.CREAM, "paint", 0.10); words("GAS", 1.25, (6.6, -3.62, 5.55), T)
    box((2.6, 0.30, 0.62), (6.6, -3.4, 3.85), P.TEAL, "paint", 0.10); words("COLD POP", 0.42, (6.6, -3.57, 4.16), P.CREAM)
    save("station")


def bits():
    cyl(0.30, 0.88, (0, 0, 0), P.RED, "paint", 0.03)
    for z in (0.28, 0.58): cyl(0.315, 0.05, (0, 0, z), P.RED, "paint", 0.02)
    cyl(0.30, 0.88, (0.75, 0.2, 0), P.TEAL, "paint", 0.03)
    for z in (0.28, 0.58): cyl(0.315, 0.05, (0.75, 0.2, z), P.TEAL, "paint", 0.02)
    box((0.7, 0.7, 0.62), (1.75, 0, 0.03), P.WOOD_DARK, "wood", 0.02)
    for k in range(4):
        box((0.74, 0.05, 0.145), (1.75, -0.36, 0.02 + k * 0.165), P.WOOD, "wood", 0.012); box((0.05, 0.74, 0.145), (1.39, 0, 0.02 + k * 0.165), P.WOOD, "wood", 0.012); box((0.05, 0.74, 0.145), (2.11, 0, 0.02 + k * 0.165), P.WOOD, "wood", 0.012); box((0.17, 0.76, 0.05), (1.48 + k * 0.18, 0, 0.66), P.WOOD_PALE, "wood", 0.012)
    for z in (0.0, 0.26): 
        bm = bmesh.new(); mesh_ring(bm, 0.33, 0.13); add(bm, "rubber", P.PLUM, at=(-1.0, 0.1, 0.13 + z), sub=1)
    save("bits")


def mesh_ring(bm, big, small):
    rings = [[bm.verts.new(((big + small * math.cos(b * math.tau / 10)) * math.cos(a * math.tau / 24), (big + small * math.cos(b * math.tau / 10)) * math.sin(a * math.tau / 24), small * 1.0 * math.sin(b * math.tau / 10))) for b in range(10)] for a in range(24)]
    for a in range(24):
        for b in range(10): bm.faces.new((rings[a][b], rings[(a + 1) % 24][b], rings[(a + 1) % 24][(b + 1) % 10], rings[a][(b + 1) % 10]))


def cactus():
    def limb(path, r):
        ob = tube(path, r, P.CACTUS, sides=24); me = ob.data   # ribs, lighter on the ridge
        for i, l in enumerate(me.loops):
            pass
        return ob
    limb([(0, 0, -0.2), (0, 0, 1.4), (0.02, 0, 2.9)], [0.24, 0.27, 0.22]); limb([(0.1, 0, 1.2), (0.62, 0, 1.28), (0.72, 0, 1.75), (0.70, 0, 2.25)], [0.14, 0.16, 0.16, 0.14]); limb([(-0.1, 0, 1.55), (-0.5, 0.05, 1.62), (-0.58, 0.05, 1.95), (-0.57, 0.05, 2.4)], [0.12, 0.14, 0.14, 0.12])
    for k in range(5): ball(0.07, (0.02 + math.cos(k * 1.26) * 0.10, math.sin(k * 1.26) * 0.10, 3.08), (0.95, 0.45, 0.55), scale=(1, 1, 0.8))
    save("cactus")


def pole():
    cyl(0.13, 7.5, (0, 0, -0.3), P.WOOD_DARK, "wood", 0.02, top=0.10, sides=16); box((1.9, 0.11, 0.13), (0, -0.12, 6.5), P.WOOD_DARK, "wood", 0.015)
    for x in (-0.8, -0.4, 0.4, 0.8): cyl(0.04, 0.12, (x, -0.12, 6.62), P.TEAL, "toy", 0.015)
    save("pole")


bpy.ops.wm.read_factory_settings(use_empty=True)
OUT.mkdir(parents=True, exist_ok=True)
land(); mesa("mesa_a", 42, 58, 8, 0.42); mesa("mesa_b", 30, 74, 10, 0.55); mesa("outcrop", 7.0, 8.5, 5, 0.35); boulders("boulders", 6, 1.25)
person(); tiger(); cage(); truck(); station(); bits(); cactus(); pole()
