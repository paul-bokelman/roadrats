"""What the rig is looked at in: desert, light, people, the caged tiger, cameras. Only for pictures; nothing here is exported.
Axes: x = left of the truck, y = backwards, z = up."""
import bpy, math, os, random
from mathutils import Vector, Matrix
D = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(D))
R = math.radians
def lin(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return (*[x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c], 1)
def put(o): bpy.context.scene.collection.objects.link(o); return o
def plain(name, c, rough=.6, coat=0):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = lin(c); b.inputs['Roughness'].default_value = rough; b.inputs['Coat Weight'].default_value = coat; m.diffuse_color = lin(c); return m
def obj(name, vs, fs, mat, smooth=False):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in vs], [], fs); me.materials.append(mat); me.polygons.foreach_set('use_smooth', [smooth]*len(fs)); me.update(); return put(bpy.data.objects.new(name, me))

MOOD = {  # sun colour, energy, direction to it, sky low / mid / high, fill, strength of the fill, sand near, sand far
    'golden': ('#ffc888', 5.4, (.80, -.62, .46), '#ffd9a0', '#e3ddd6', '#5f9fd8', '#b4bcf0', 1.05, '#e2a873', '#f6cd98'),
    'noon': ('#fff0d2', 3.9, (.62, -.52, .95), '#ffeedd', '#c4e4f2', '#7fc4ec', '#cdd6f0', .95, '#e6b07c', '#f8d6ae')}
def world(mood='golden', samples=48, road=True, rock=True):
    s = bpy.context.scene; sc, se, sd, lo, mi, hi, fi, fs, sn, sf = MOOD[mood]
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; nt = w.node_tree; bg = nt.nodes['Background']; N = nt.nodes.new; L = nt.links.new
    tc, sp, rp, lp, mx = N('ShaderNodeTexCoord'), N('ShaderNodeSeparateXYZ'), N('ShaderNodeValToRGB'), N('ShaderNodeLightPath'), N('ShaderNodeMix'); mx.data_type = 'RGBA'
    L(tc.outputs['Generated'], sp.inputs[0]); L(sp.outputs[2], rp.inputs[0]); mx.inputs[6].default_value = lin(fi); L(rp.outputs[0], mx.inputs[7]); L(lp.outputs['Is Camera Ray'], mx.inputs[0]); L(mx.outputs[2], bg.inputs[0]); bg.inputs[1].default_value = fs if mood == 'noon' else fs
    e = rp.color_ramp.elements; e[0].position = 0; e[0].color = lin(lo); e[1].position = .42; e[1].color = lin(hi); m = e.new(.12); m.color = lin(mi)
    g = plain('ground', sn, .95); nt = g.node_tree; N = nt.nodes.new; L = nt.links.new
    geo, ln, mp, gr = N('ShaderNodeNewGeometry'), N('ShaderNodeVectorMath'), N('ShaderNodeMapRange'), N('ShaderNodeValToRGB'); ln.operation = 'LENGTH'; mp.inputs[2].default_value = 90
    L(geo.outputs['Position'], ln.inputs[0]); L(ln.outputs['Value'], mp.inputs[0]); L(mp.outputs[0], gr.inputs[0]); L(gr.outputs[0], nt.nodes['Principled BSDF'].inputs['Base Color'])
    e = gr.color_ramp.elements; e[0].position = .08; e[0].color = lin(sn); e[1].position = .9; e[1].color = lin(sf)
    obj('ground', [(-400, -400, -.012), (400, -400, -.012), (400, 400, -.012), (-400, 400, -.012)], [(0, 1, 2, 3)], g)
    if road:
        obj('road', [(-3.6, -400, -.004), (3.6, -400, -.004), (3.6, 400, -.004), (-3.6, 400, -.004)], [(0, 1, 2, 3)], plain('road', '#8d7a80', .9))
        ln = plain('line', '#f2e4c4', .8)
        for x in (-3.25, 3.25): obj('l', [(x-.06, -400, 0), (x+.06, -400, 0), (x+.06, 400, 0), (x-.06, 400, 0)], [(0, 1, 2, 3)], ln)
    if rock:
        rd = random.Random(4); rk = plain('rock', '#dfa382' if mood == 'noon' else '#dc9f86', .9); rk2 = plain('rock2', '#eab891', .9)
        for cx, cy, r, h in ((-190, -330, 46, 44), (-330, -120, 60, 34), (210, -420, 60, 48), (-260, 330, 58, 46), (190, 430, 70, 38), (360, 150, 60, 40), (330, -170, 46, 34), (-20, 560, 60, 40)):
            n = 40; q = [1+.10*math.sin(3*a*2*math.pi/n+cx)+.06*math.sin(7*a*2*math.pi/n+cy)+rd.uniform(-.02, .02) for a in range(n)]
            prof = ((1.75, 0), (1.35, .16), (1.08, .30), (1.0, .34), (.97, .58), (1.0, .60), (.99, .66), (.93, .68), (.90, .92), (.94, .94), (.92, .99), (.86, 1.0)); vs = [(cx+r*k*q[a]*math.cos(a*2*math.pi/n), cy+r*k*q[a]*math.sin(a*2*math.pi/n)*.75, h*z) for k, z in prof for a in range(n)]
            fs = [(j*n+a, j*n+(a+1) % n, (j+1)*n+(a+1) % n, (j+1)*n+a) for j in range(len(prof)-1) for a in range(n)]+[tuple(range((len(prof)-1)*n, len(prof)*n))]; o = obj('mesa', vs, fs, rk, True); o.data.materials.append(rk2)
            for i, p in enumerate(o.data.polygons): p.material_index = 1 if i//n in (0, 1, 4, 5, 9) else 0
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = se; l.angle = R(3); l.color = lin(sc)[:3]; o = put(bpy.data.objects.new('sun', l)); o.rotation_euler = Vector(sd).to_track_quat('Z', 'Y').to_euler()
    s.render.engine = 'CYCLES'; c = s.cycles; c.samples = samples; c.use_denoising = True; c.max_bounces = 6
    try:
        pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'METAL'; pr.get_devices(); [setattr(d, 'use', True) for d in pr.devices]; c.device = 'GPU'
    except Exception as x: print('cpu', x)
    s.view_settings.view_transform = 'Khronos PBR Neutral'; return o

# ---------- the cast ----------
SKIN = {'red': '#e2402f', 'blue': '#3f74e0', 'green': '#5cb83f', 'yellow': '#f0b323'}
def turn(rig, bone, axis, deg):
    pb = rig.pose.bones[bone]; M = pb.matrix.copy(); h = Matrix.Translation(M.translation); pb.matrix = h @ Matrix.Rotation(R(-deg), 4, axis) @ h.inverted() @ M; bpy.context.view_layer.update()
def guy(colour, at, yaw=0, pose='stand', hat='cap'):
    """yaw 0: he looks to the front of the truck; 180: backwards. `at` is the floor under his feet, or the seat's cushion for 'sit' and 'drive'."""
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/godot/cast/guy.glb'); new = [o for o in bpy.data.objects if o not in old]
    rig = next(o for o in new if o.type == 'ARMATURE')
    for o in new:
        n = o.name.split('.')[0]
        if o.type != 'MESH' or n.startswith('Icosphere'): o.hide_render = o.type == 'MESH'; continue
        if n == 'Lap' or n.endswith('_near'): bpy.data.objects.remove(o); continue             # only what he sees of himself
        if n.startswith(('Hat_', 'Top_', 'Extra')) and n not in ('Hat_'+hat, 'Top_undershirt'): bpy.data.objects.remove(o); continue
        for sl in o.material_slots:
            k = sl.material.name.split('.')[0]; tint = k == 'toy' and n in ('Head', 'Body'); nm = f'guy_{k}_{colour if tint else ""}'; m = bpy.data.materials.get(nm)
            if not m:
                m = plain(nm, '#ffffff', {'eye': .15, 'cloth': .9}.get(k, .45), .15 if k == 'toy' else 0); nt = m.node_tree; a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = o.data.color_attributes[0].name; x = nt.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1
                x.inputs[6].default_value = lin(SKIN[colour]) if tint else (1, 1, 1, 1); nt.links.new(a.outputs[0], x.inputs[7]); nt.links.new(x.outputs[2], nt.nodes['Principled BSDF'].inputs['Base Color'])
            sl.material = m
    e = put(bpy.data.objects.new('guy', None)); rig.parent = e; sit = pose in ('sit', 'drive')
    e.matrix_world = Matrix.Translation(Vector(at)-Vector((0, 0, .30 if sit else 0))) @ Matrix.Rotation(R(yaw+180), 4, 'Z'); bpy.context.view_layer.update()      # (the model looks the other way)
    if sit:
        for s in 'LR': turn(rig, 'thigh_'+s, 'X', -82); turn(rig, 'shin_'+s, 'X', 60)
    if pose == 'drive':
        for s in 'LR': turn(rig, 'upper_'+s, 'Y', 22 if s == 'L' else -22); turn(rig, 'upper_'+s, 'X', -50); turn(rig, 'fore_'+s, 'X', -25)
    if pose == 'sit':
        for s in 'LR': turn(rig, 'upper_'+s, 'X', -14); turn(rig, 'fore_'+s, 'X', -20)
    if pose == 'hold':
        turn(rig, 'upper_L', 'X', -60); turn(rig, 'fore_L', 'X', -30)
    if pose == 'arms':
        for s in 'LR': turn(rig, 'upper_'+s, 'Y', -55 if s == 'L' else 55)
    if pose == 'balance':
        turn(rig, 'thigh_L', 'X', -38); turn(rig, 'shin_L', 'X', 20); turn(rig, 'thigh_R', 'X', 25)
        for s in 'LR': turn(rig, 'upper_'+s, 'Y', -48 if s == 'L' else 48)
    return e
CAGE = os.environ.get('CAGE_DIR', f'{ROOT}/art/tiger/out')
def tiger(at, yaw=0, action='cage'):
    """The cage and the tiger, their floor's middle at `at`; yaw 0 looks to the truck."""
    e = put(bpy.data.objects.new('cargo', None))
    for f in ('cage.glb', 'tiger.glb'):
        old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{CAGE}/{f}'); new = [o for o in bpy.data.objects if o not in old]
        for o in new:
            if o.name.startswith('Icosphere'): o.hide_render = True
            if o.type == 'ARMATURE':
                a = bpy.data.actions.get(action)
                if a:
                    o.animation_data_create()
                    for t in list(o.animation_data.nla_tracks): o.animation_data.nla_tracks.remove(t)
                    o.animation_data.action = a
                    if hasattr(o.animation_data, 'action_slot') and a.slots: o.animation_data.action_slot = a.slots[0]
            if o.parent is None: o.parent = e; 
            if f == 'tiger.glb' and o.parent is e: o.location.z += .10
    e.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(R(yaw), 4, 'Z'); bpy.context.view_layer.update(); return e

def shoot(path, eye, at, lens=45, size=(1200, 750), exposure=0, roll=0, ortho=0):
    s = bpy.context.scene; c = bpy.data.cameras.new('c'); c.lens = lens; c.clip_start = .03; c.clip_end = 2000; o = put(bpy.data.objects.new('c', c)); o.location = eye
    if ortho: c.type = 'ORTHO'; c.ortho_scale = ortho
    d = Vector(at)-Vector(eye); o.rotation_euler = (0, 0, R(roll)) if abs(d.x)+abs(d.y) < 1e-4 else d.to_track_quat('-Z', 'Y').to_euler()
    s.camera = o; s.render.resolution_x, s.render.resolution_y = size; s.view_settings.exposure = exposure; s.render.filepath = path
    s.render.image_settings.file_format = 'JPEG' if path.endswith('jpg') else 'PNG'
    if path.endswith('jpg'): s.render.image_settings.quality = 90
    bpy.ops.render.render(write_still=True)
