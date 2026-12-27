"""The look lab's ground and road, into godot/look/lab_models/: blender -b --factory-startup -P tools/look/lab_models.py
Everything that stands on it is the game's own. Axes here are Blender's: z up, -y is the front."""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector, noise

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot/look/lab_models"
sys.path.insert(0, str(ROOT / "tools/kit"))
sys.dont_write_bytecode = True
import palette as P  # noqa: E402

parts = []


def mat(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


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
        d = abs(x - bend(y)); return (x, y, height(x, y) - 0.3 * max(0, min(1, (3.6 - d) / 1.5)))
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


bpy.ops.wm.read_factory_settings(use_empty=True)
OUT.mkdir(parents=True, exist_ok=True)
land()
