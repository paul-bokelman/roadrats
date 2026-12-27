"""Plain warm studio with soft sun, for looking at things."""
import bpy, math, numpy as np
from lib import lin, hexc, HERE
def studio(bg='E9B877', sun=3.6, sky=.75, samples=64):
    s = bpy.context.scene; s.render.engine = 'BLENDER_EEVEE'; s.eevee.taa_render_samples = samples
    for a, v in (('use_shadows', True), ('use_raytracing', True)):
        if hasattr(s.eevee, a): setattr(s.eevee, a, v)
    for vt in ('Khronos PBR Neutral', 'Standard'):
        try: s.view_settings.view_transform = vt; break
        except Exception: pass
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; nt = w.node_tree
    b = next(n for n in nt.nodes if n.type == 'BACKGROUND'); tc = nt.nodes.new('ShaderNodeTexCoord'); sp = nt.nodes.new('ShaderNodeSeparateXYZ'); r = nt.nodes.new('ShaderNodeValToRGB')
    nt.links.new(tc.outputs['Generated'], sp.inputs[0]); nt.links.new(sp.outputs['Z'], r.inputs[0]); nt.links.new(r.outputs[0], b.inputs[0])
    r.color_ramp.elements[0].color = (*lin(hexc('E8B98A')), 1); r.color_ramp.elements[1].color = (*lin(hexc('BFE0FF')), 1); r.color_ramp.elements[1].position = .7
    b.inputs[1].default_value = sky
    def light(name, rot, e, col, ang):
        l = bpy.data.lights.new(name, 'SUN'); l.energy = e; l.angle = math.radians(ang); l.color = lin(hexc(col)); o = bpy.data.objects.new(name, l); o.rotation_euler = [math.radians(a) for a in rot]; s.collection.objects.link(o); return o
    light('sun', (48, 0, 38), sun, 'FFF0D6', 6); light('rim', (-62, 0, 20), 1.1, 'FFDDB0', 20); light('fill', (62, 0, -48), .7, 'CFE4FF', 40)
    # backdrop: floor that curves up behind the subject, follows the camera
    m = bpy.data.materials.new('backdrop'); m.use_nodes = True; bs = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); bs.inputs['Base Color'].default_value = (*lin(hexc(bg)), 1); bs.inputs['Roughness'].default_value = 1; bs.inputs['Specular IOR Level'].default_value = 0
    prof = [(-14, 0), (5, 0)] + [(5 + 3 * math.sin(a), 3 - 3 * math.cos(a)) for a in np.linspace(.1, math.pi / 2, 14)] + [(8, 14)]
    vs = [(x, y, z) for y, z in prof for x in (-30, 30)]; fs = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(prof) - 1)]
    me = bpy.data.meshes.new('bd'); me.from_pydata(vs, [], fs); me.polygons.foreach_set('use_smooth', [True] * len(fs)); me.materials.append(m)
    global BD; BD = bpy.data.objects.new('bd', me); s.collection.objects.link(BD)
    c = bpy.data.cameras.new('cam'); cam = bpy.data.objects.new('cam', c); s.collection.objects.link(cam); s.camera = cam
BD = None
def shot(path, eye, at, fov=35, size=(1600, 1000), pct=100, bdrot=True):
    from mathutils import Vector
    s = bpy.context.scene; cam = s.camera; eye, at = Vector(eye), Vector(at); d = at - eye
    cam.location = eye; cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler(); cam.data.angle = math.radians(fov); cam.data.clip_start = .02
    if bdrot: BD.rotation_euler = (0, 0, math.atan2(d.y, d.x) - math.pi / 2)
    s.render.resolution_x, s.render.resolution_y = size; s.render.resolution_percentage = pct
    s.render.image_settings.file_format = 'JPEG' if path.endswith('.jpg') else 'PNG'
    if path.endswith('.jpg'): s.render.image_settings.quality = 93
    s.render.filepath = path if path.startswith('/') else f'{HERE}/renders/{path}'; bpy.ops.render.render(write_still=True)
