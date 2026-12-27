"""Blender side: meshes, materials, light, backdrop, cameras."""
import bpy, numpy as np, math
from mathutils import Vector
def lin(h):
    h = h.lstrip('#'); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c] + [1]
_m = {}
def mat(hexc, rough=.42, coat=.18, sss=.12, metal=0):
    k = (hexc, rough, coat, sss, metal)
    if k in _m: return _m[k]
    m = bpy.data.materials.new(str(k)); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; c = lin(hexc)
    b.inputs['Base Color'].default_value = c; b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = .28
    b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Scale'].default_value = .05
    b.inputs['Subsurface Radius'].default_value = [.4 + .6 * x for x in c[:3]]; _m[k] = m; return m
def obj(name, X, Q, N, material, parent=None):
    me = bpy.data.meshes.new(name); me.from_pydata(X.tolist(), [], Q.tolist()); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.normals_split_custom_set_from_vertices(N.tolist()); me.materials.append(material)
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.parent = parent; return o
def empty(loc=(0, 0, 0), turn=0, scale=1):
    e = bpy.data.objects.new('guy', None); bpy.context.scene.collection.objects.link(e); e.location = loc; e.rotation_euler[2] = math.radians(turn); e.scale = [scale] * 3; return e
def reset(w, h, samples, backdrop='#EBC58F'):
    bpy.ops.wm.read_factory_settings(use_empty=True); _m.clear(); s = bpy.context.scene
    bpy.ops.preferences.addon_enable(module='cycles'); s.render.engine = 'CYCLES'
    p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'METAL'; p.get_devices()
    for d in p.devices: d.use = d.type == 'METAL'
    s.cycles.device = 'GPU'; s.cycles.samples = samples; s.cycles.use_denoising = True; s.cycles.max_bounces = 6
    s.render.resolution_x, s.render.resolution_y = w, h; s.render.image_settings.file_format = 'PNG'
    s.view_settings.view_transform = 'Khronos PBR Neutral'
    W = bpy.data.worlds.new('w'); s.world = W; W.use_nodes = True; bg = W.node_tree.nodes['Background']; bg.inputs[0].default_value = lin('#DCE6F2'); bg.inputs[1].default_value = .62
    def light(kind, loc, tgt, energy, col, size):
        L = bpy.data.lights.new(kind, kind); L.energy = energy; L.color = lin(col)[:3]
        if kind == 'SUN': L.angle = math.radians(size)
        else: L.shape = 'DISK'; L.size = size
        o = bpy.data.objects.new(kind, L); s.collection.objects.link(o); o.location = loc
        o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    light('SUN', (-3.2, -4.2, 5.4), (0, 0, .6), 3.1, '#FFEFD2', 14)
    light('AREA', (3.5, 2.6, 3.2), (0, 0, .9), 95, '#FFD9B0', 2.2)
    n = 40; prof = [(-30, 0), (4, 0)] + [(4 + 5 * math.sin(a), 5 - 5 * math.cos(a)) for a in np.linspace(0, math.pi / 2, n)] + [(9, 40)]
    vs = [(x, y, z) for y, z in prof for x in (-60, 60)]; fs = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(prof) - 1)]
    me = bpy.data.meshes.new('bg'); me.from_pydata(vs, [], fs); me.polygons.foreach_set('use_smooth', [True] * len(fs)); me.materials.append(mat(backdrop, .9, 0, 0))
    s.collection.objects.link(bpy.data.objects.new('bg', me)); return s
def shoot(path, target, dist, az, el, lens=85):
    s = bpy.context.scene; c = bpy.data.cameras.new('c'); c.lens = lens; o = bpy.data.objects.new('c', c); s.collection.objects.link(o)
    a, e = math.radians(az), math.radians(el); t = Vector(target)
    o.location = t + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
    o.rotation_euler = (t - o.location).to_track_quat('-Z', 'Y').to_euler(); s.camera = o; s.render.filepath = path; bpy.ops.render.render(write_still=True)
