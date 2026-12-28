"""Pictures of the finished rig. blender -b --factory-startup -P render.py -- <palette> <views|all> [width] [samples] [golden|noon]"""
import sys, os, math, json; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import bpy; from mathutils import Vector, Matrix
A = sys.argv[sys.argv.index('--')+1:]; pal = A[0]; W = int(A[2]) if len(A) > 2 else 900; S = int(A[3]) if len(A) > 3 else 40; MOODS = A[4] if len(A) > 4 else ''
bpy.ops.wm.read_factory_settings(use_empty=True); import kit, truck, trailer, things, stage; from stage import guy, shoot
root, P = truck.build(pal)
for n, a in (('needle_speed', 0), ('needle_gas', 78), ('needle_heat', 45)): P[n].matrix_world = P[n].matrix_world @ Matrix.Rotation(math.radians(a), 4, 'Y')
troot, T = trailer.build(); TH = things.build(); bpy.context.view_layer.update()
for n, d in (('truck', P), ('trailer', T), ('things', TH)): c = truck.tris(d); print('TRIS', n, sum(c.values()), json.dumps(c))
for n, d in (('truck', P), ('trailer', T)):
    v = [o.matrix_world @ v.co for o in d.values() for v in o.data.vertices]; print('SIZE', n, [(round(min(p[i] for p in v), 2), round(max(p[i] for p in v), 2)) for i in range(3)])
# ---- set the scene
OFF = truck.HITCH.y-trailer.EYE.y; troot.matrix_world = Matrix.Translation((0, OFF, 0)); bpy.context.view_layer.update()
sp = {o.name: o.matrix_world.translation.copy() for o in root.children if o.type == 'EMPTY'}
PLACE = {'spot_hay_1': ('hay_bale', 91), 'spot_hay_2': ('hay_bale', 86), 'spot_hay_3': ('hay_bale', 88), 'spot_hay_4': ('hay_bale', 92), 'spot_hay_5': ('hay_bale', 87), 'spot_crate': ('crate', 98), 'spot_cooler': ('cooler', 90), 'spot_spare': ('spare_wheel', 0), 'spot_rope': ('rope_coil', 0)}
sp['can_1'], sp['can_2'] = (sp['spot_gas_cans']+Vector((0, d, 0)) for d in (-.14, .14)); PLACE.update(can_1=('gas_can', 4), can_2=('gas_can', -8))
print('PILLS', [round(x, 3) for x in sp['spot_pills']]); loose = []
for k, (n, yaw) in PLACE.items():
    o = TH[n].copy(); kit.link(o); M = Matrix.Translation(sp[k]) @ Matrix.Rotation(math.radians(yaw), 4, 'Z')
    if n == 'spare_wheel': M = Matrix.Translation(sp[k]+Vector((.10, 0, .46))) @ Matrix.Rotation(math.radians(-80), 4, 'Y') @ Matrix.Translation((0, 0, -.135))
    o.matrix_world = M; loose.append(o)
for o in TH.values(): o.hide_render = True
VIEWS = {  # mood, eye, at, lens, w/h, people, pose, exposure
    'hero': ('golden', (9.4, -9.0, 2.7), (.55, 1.05, 1.45), 44, 1.6, 'all', {'steer': 14}, .12),
    'heroback': ('golden', (7.6, 13.2, 4.0), (.1, 3.3, 1.2), 40, 1.6, 'allback', {}, 0),
    'front': ('noon', (0, -15, 1.7), (0, 0, 1.4), 90, 1.2, '', {}, 0), 'side': ('noon', (26, 2.55, 1.9), (0, 2.55, 1.35), 66, 2.2, '', {}, 0), 'off': ('noon', (-26, 2.55, 1.9), (0, 2.55, 1.35), 66, 2.2, '', {}, 0),
    'back': ('noon', (0, 22, 2.6), (0, 3, 1.4), 90, 1.2, '', {}, 0), 'top': ('noon', (0, 2.55, 30), (0, 2.55, 0), 60, 2.2, '', {}, 0), 'q1': ('noon', (6.0, -8.2, 2.6), (.1, -.8, 1.2), 46, 1.5, '', {'steer': 14}, 0), 'q2': ('noon', (-6.4, -8.0, 3.0), (-.1, -.6, 1.2), 46, 1.5, '', {'steer': -12}, 0),
    'q3': ('noon', (-5.6, 9.6, 3.6), (0, 2.2, 1.2), 42, 1.5, '', {}, 0), 'nose': ('noon', (2.5, -6.6, 1.75), (.05, -2.9, 1.2), 50, 1.5, '', {}, 0), 'door': ('noon', (4.6, -2.7, 1.9), (.9, -1.4, 1.35), 48, 1.5, '', {}, 0),
    'inside': ('golden', (-.20, -.35, 2.62), (0, 6.4, 1.35), 19, 1.6, 'back', {}, .35), 'bed': ('noon', (-2.6, 5.4, 4.3), (0, 1.0, 1.3), 34, 1.6, '', {}, 0), 'bedfwd': ('noon', (.1, 3.4, 2.5), (-.05, -1.4, 1.75), 20, 1.6, '', {}, .1),
    'driver': ('golden', (.42, -1.52, 1.98), (0, 7.0, 1.45), 20, 1.6, 'back', {}, .4), 'cab': ('noon', (.30, -1.08, 2.08), (.12, -2.6, 1.45), 16, 1.6, '', {}, .7),
    'seat': ('noon', (.42, -1.30, 1.90), (.20, -2.6, 1.72), 15, 1.6, '', {}, .7), 'dials': ('noon', (.30, -1.35, 1.84), (.08, -2.2, 1.50), 30, 1.6, '', {}, .7), 'bench': ('noon', (-.55, -2.00, 2.02), (.10, -1.05, 1.18), 15, 1.6, '', {}, .7), 'visor': ('noon', (.30, -1.02, 1.80), (.22, -2.0, 2.18), 24, 1.6, '', {}, .9),
    'hitch': ('noon', (2.5, 5.3, 1.95), (0, 4.35, .8), 42, 1.6, '', {}, 0), 'cross': ('golden', (4.6, 7.2, 2.5), (0, 4.45, 1.35), 40, 1.6, 'cross', {}, 0), 'gateup': ('noon', (-3.6, 7.0, 2.9), (0, 3.2, 1.1), 38, 1.6, 'nocargo', {'gate': 90}, 0),
    'four': ('noon', (6.2, 9.4, 6.6), (.1, 2.2, 1.0), 38, 1.6, 'four', {}, 0), 'above': ('noon', (0, 2.55, 30), (0, 2.55, 0), 60, 2.2, 'four', {}, 0), 'hood': ('noon', (3.6, -6.2, 3.0), (.2, -2.5, 1.4), 44, 1.6, '', {'hood': 50, 'door_L': 62}, 0),
    'nosedown': ('noon', (3.1, 2.6, 1.25), (.25, 5.0, .52), 44, 1.6, 'nocrew', {'stand': 1}, 0), 'noseup': ('noon', (2.5, 3.75, .95), (.42, 4.87, .52), 50, 1.6, 'nocrew', {}, 0),
    'gas': ('noon', (-4.3, -.9, 1.75), (-.9, .15, .95), 42, 1.6, '', {}, 0), 'pills': ('noon', (.36, -1.20, 1.98), (-.12, -2.2, 1.62), 26, 1.6, '', {}, .7),
    'things': ('noon', (0, -5.6, 2.0), (0, 0, .25), 52, 2.2, 'things', {}, 0),
    'bare': ('noon', (4.6, -7.4, 2.4), (.2, -1.6, 1.0), 40, 1.6, 'nocargo', {'off': ('wheel_FL', 'door_L', 'hood', 'bumper_front', 'headlight_L')}, 0), 'bareback': ('noon', (5.2, 8.6, 2.6), (.2, 2.6, .9), 40, 1.6, 'nocargo', {'off': ('wheel_RL', 'tailgate')}, 0),
    'off1': ('noon', (3.3, -5.4, 1.3), (.9, -2.8, .65), 40, 1.6, 'nocargo', {'off': ('wheel_FL',)}, 0), 'off2': ('noon', (3.8, 4.6, 1.5), (.9, 2.0, .65), 40, 1.6, 'nocargo', {'off': ('wheel_RL',)}, 0),
    'off3': ('noon', (3.9, -3.4, 1.9), (.9, -1.6, 1.3), 40, 1.6, 'nocargo', {'off': ('door_L',)}, 0), 'off4': ('noon', (2.6, -6.6, 2.7), (0, -2.9, 1.25), 40, 1.6, 'nocargo', {'off': ('hood',)}, 0),
    'off5': ('noon', (2.2, -6.6, 1.3), (0, -3.3, .75), 40, 1.6, 'nocargo', {'off': ('bumper_front',)}, 0), 'off6': ('noon', (-2.8, 8.2, 2.4), (0, 3.5, 1.0), 40, 1.6, 'nocargo', {'off': ('tailgate',), 'trailer_off': 1}, 0),
    'off7': ('noon', (4.6, 10.0, 1.6), (1.0, 7.3, .6), 40, 1.6, 'nocargo', {'toff': ('wheel_FL', 'wheel_RL')}, 0), 'off8': ('noon', (6.0, -8.2, 2.6), (.1, -.8, 1.2), 46, 1.6, 'nocargo', {'off': ('wheel_FL', 'wheel_RL', 'door_L', 'hood', 'bumper_front', 'tailgate')}, 0),
    'off9': ('noon', (2.9, -1.0, 1.55), (1.0, -2.15, 1.15), 40, 1.6, 'nocargo', {'off': ('door_L',)}, 0),
    'catch': ('noon', (.30, -1.30, 1.95), (-.25, -2.1, 2.12), 30, 1.6, '', {}, .7),
    'card': ('noon', (-.30, -1.38, 1.78), (1.0, -1.50, 1.20), 13, 1.6, '', {}, .7), 'liner': ('noon', (.30, -1.22, 1.55), (.0, -1.80, 2.50), 12, 1.6, '', {}, .7),
    'trail': ('noon', (4.6, 11.4, 3.4), (0, 7.3, .8), 32, 1.6, 'nocargo', {}, 0), 'trail2': ('golden', (-3.6, 3.6, 2.3), (0, 7.6, .9), 32, 1.6, 'nocargo', {}, 0),
    'roof': ('noon', (-2.6, 2.6, 3.9), (-.5, -1.3, 2.2), 40, 1.6, 'cargo', {}, 0),
    'eye': ('noon', (.42, -1.36, 1.80), (.36, -6.0, 1.52), 13.5, 1.778, '', {}, .5), 'gate': ('noon', (-2.6, 9.0, 2.3), (0, 3.6, 1.2), 50, 1.6, 'nocargo', {'gate': 90, 'trailer_off': 1}, 0), 'eyedusk': ('golden', (.42, -1.38, 1.92), (.20, -6.0, 1.30), 13.5, 1.778, '', {}, .5),           # what the driver sees in the game
}
Z = truck.DECK; TZ = trailer.DECK; TY = OFF; seat = lambda k, dy=.10: tuple(sp[k]+Vector((0, -.0, .06))); HAY = Z+.46
CREW = {'all': [('red', seat('seat_driver'), 0, 'drive', 'cap'), ('blue', (.78, 1.25, HAY), -118, 'sit', 'cowboy'), ('green', (-.30, -1.62, 2.55), 6, 'stand', 'bucket'), ('yellow', (.62, TY+1.42, TZ), 40, 'hold', 'cap')],
        'allback': [('red', seat('seat_driver'), 0, 'drive', 'cap'), ('blue', (.78, 1.25, HAY), -118, 'sit', 'cowboy'), ('green', (-.30, -1.62, 2.55), 6, 'stand', 'bucket'), ('yellow', (.72, TY-1.35, TZ), 160, 'stand', 'cap')],
        'back': [('blue', (.80, 1.25, HAY), -125, 'sit', 'cowboy'), ('yellow', (-.80, TY-1.0, TZ), 20, 'stand', 'cap')], 'cross': [('green', (.05, trailer.EYE.y+OFF+.83, .92), 165, 'balance', 'bucket'), ('blue', (-.45, 3.2, Z), 170, 'stand', 'cowboy')],
        'four': [('red', (-.80, .66, HAY), 115, 'sit', 'cap'), ('blue', (.80, 1.25, HAY), -110, 'sit', 'cowboy'), ('green', (-.05, 2.0, Z), 150, 'stand', 'bucket'), ('yellow', (.25, 3.0, Z), 170, 'arms', 'cap')]}
want = list(VIEWS) if A[1] == 'all' else A[1].split(','); rest = {n: o.matrix_world.copy() for n, o in P.items()}
crew = {k: None for k in CREW}; air = None; people = {}; CARGO = f'{stage.ROOT}/art/cargo/out/statue.glb'; cargo = None
if os.path.exists(CARGO):                                                              # the statue, when there is one
    cargo = kit.link(bpy.data.objects.new('cargo', None)); old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=CARGO)
    for o in [o for o in bpy.data.objects if o not in old]:
        if o.parent is None: o.parent = cargo
    cargo.matrix_world = Matrix.Translation((0, TY, TZ)); bpy.context.view_layer.update()
def show(e, on):
    for o in ([e]+e.children_recursive if not isinstance(e, list) else e): o.hide_render = not on or o.name.startswith('Icosphere')
for v in want:
    mood, eye, at, lens, asp, who, pose, ex = VIEWS[v]; mood = MOODS if MOODS in ('golden', 'noon') else mood
    if mood != air:
        for o in [o for o in bpy.data.objects if o.name.split('.')[0] in ('ground', 'road', 'l', 'mesa', 'sun')]: bpy.data.objects.remove(o)
        for m in ('ground', 'rock', 'rock2'):
            if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
        stage.world(mood, S); air = mood
    if who in CREW and who not in people: people[who] = [guy(*g) for g in CREW[who]]
    for k, g in people.items(): [show(e, k == who) for e in g]
    rig = who != 'things'
    for o in [*P.values(), *T.values(), *loose]: o.hide_render = not rig
    if cargo: show(cargo, rig and who != 'nocargo')
    for i, o in enumerate(TH.values()): o.hide_render = rig; o.matrix_world = Matrix.Translation(((-1.75, -.72, .12, .80, 1.32, 2.0)[i], 0, .5 if o.name == 'rope_coil' else 0)) @ Matrix.Rotation(.35, 4, 'Z')
    for n, m in rest.items(): P[n].matrix_world = m
    alone = 'stand' in pose                                                            # the trailer without its truck, on its nose wheel
    for n in ('nose_wheel', 'nose_leg'): T[n].matrix_world = Matrix.Translation((0, OFF, 0)) @ Matrix.Translation(trailer.NOSE-Vector((0, 0, trailer.NOSE_DROP*alone)))
    for o in [*P.values(), *loose]: o.hide_render = not rig or alone
    T['safety_chain'].hide_render = not rig or alone
    bpy.context.view_layer.update()
    for n, a in pose.items():
        if n == 'stand': continue
        if n == 'trailer_off':
            for o in T.values(): o.hide_render = True
            continue
        if n in ('off', 'toff'):
            for k in a: (P if n == 'off' else T)[k].hide_render = True
            continue
        a = math.radians(a)
        if n == 'steer':
            for w in ('wheel_FL', 'wheel_FR'): P[w].matrix_world = Matrix.Translation(rest[w].translation) @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Translation(-rest[w].translation) @ rest[w]
            continue
        k = 'tailgate' if n == 'gate' else n; ax = 'X' if n in ('gate', 'hood') else 'Z'; a = a if n == 'gate' else -a; P[k].matrix_world = rest[k] @ Matrix.Rotation(a, 4, ax)
        if n == 'gate':
            for c, s in (('chain_L', 1), ('chain_R', -1)):
                p = rest[c].translation; g = Vector((0, .47, -.99)); q = g.rotation_difference(Vector((0, .02, -1))).to_matrix().to_4x4(); P[c].matrix_world = Matrix.Translation(p) @ q
    bpy.context.view_layer.update(); shoot(f'{D}/renders/{v}_{pal}.jpg', eye, at, lens, (W, int(W/asp)), ex, 90 if v in ('top', 'above') else 0, 14.4 if v in ('top', 'above') else 0)
