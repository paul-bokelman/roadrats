"""The review pictures, in renders/final. blender -b --factory-startup -P final.py -- cow|herd|dust|bridge|gallop|twister [width] [samples]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from herd import *; import dust, loose, bridge
what = ARGS[0]; W = int(ARGS[1]) if len(ARGS) > 1 else 1600; S = int(ARGS[2]) if len(ARGS) > 2 else 64; F = REN + '/final/'; os.makedirs(F + 'film', exist_ok=True); reset(); SZ = (W, int(W * .6))
def shot(n, e, a, l, sz=SZ, **k): shoot(F + n + '.jpg', e, a, l, sz, **k)
def wear(P): [dress(s.material) for o in P.values() for s in o.material_slots]
def gone(*rs):
    for r in rs:
        for o in list(r.children): bpy.data.objects.remove(o)
        bpy.data.objects.remove(r)
if what == 'cow':
    world('golden', S, road=False); H = Herd(); c = H.add((0, 0, 0), 0, 'rust', 'stand'); shot('cow_hero', (3.0, -4.2, 1.6), (.02, -.42, .90), 40); shot('cow_face', (.95, -4.0, 1.7), (.04, -1.1, 1.28), 50); gone(c)
    for p in cow.POSES: c = H.add((0, 0, 0), 0, 'rust', p); shot('pose_' + p, (4.6, -2.9, 1.6), (0, -.15, .92), 48, (W // 2, int(W * .32))); gone(c)
    for i, k in enumerate(cow.COATS): H.add((-5.2 + i * 2.6, .5 - (i % 2) * .5, 0), 14 - i * 7, k, ('stand', 'alarm', 'stand', 'stand', 'alarm')[i])
    H.add((-1.35, -1.6, 0), -20, 'cream', 'stand', calf=True); shot('cow_coats', (.4, -13.5, 2.3), (0, 0, .95), 38, (W, int(W * .42)))
if what == 'herd':
    world('golden', S); H = Herd(); stampede(H, near=(0, 14)); rig(16.5); guy('blue', (-.80, 15.2, 1.56), 40, 'sit', 'cowboy'); guy('green', (.1, 15.0, 2.55), 6, 'arms', 'bucket')
    shot('herd', (9.5, 28, 5.4), (.7, 3, .8), 34); shot('herd_driver', (.42, 14.98, 1.96), (.15, 0, 1.25), 17); shot('herd_bed', (-1.6, 10.4, 1.9), (1.6, 0, .9), 26)
    for o in [o for o in bpy.data.objects if o.name.startswith('Cow')]: bpy.data.objects.remove(o)
    H = Herd(); r = random.Random(3)
    for i in range(16): H.add((-13 + i * 1.75 + r.gauss(0, .5), r.gauss(0, 2.5), 0), 90 + r.gauss(0, 7), COAT[i % 8], 'gallop', r.random(), True)
    for o in [o for o in bpy.data.objects if o.name == 'rig']: [setattr(x, 'hide_render', True) for x in o.children_recursive]
    for o in [o for o in bpy.data.objects if o.name.startswith('guy')]: [setattr(x, 'hide_render', True) for x in o.children_recursive]
    shot('herd_far', (3, 60, 2.6), (0, 0, 1.0), 62)
if what == 'gallop':
    world('golden', S); H = Herd(); c = H.add((0, 0, 0), 90, 'rust', 'gallop')
    for i in range(20): cow.pose(c, 'gallop', i / 20); shot(f'film/g{i:03d}', (1.2, 5.6, 1.35), (.1, 0, .92), 44)
if what in ('dust', 'twister'):
    def air(mood):
        for o in [o for o in bpy.data.objects if o.name.split('.')[0] in ('ground', 'road', 'l', 'mesa', 'sun')]: bpy.data.objects.remove(o)
        for m in ('ground', 'far_rock', 'far_rock2'):
            if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
        world(mood, S, bounces=4)
    air('noon'); D = dust.build(); L = loose.build(('tumbleweed', 'hat', 'newspaper')); L.update(bridge.pieces({'plank': bridge.KIT['plank_half_l']})); wear(L)
    fly = [loose.put(L, n, (0, 0, 0), scale=1.2 if n in ('hat', 'newspaper') else 1.) for n in ('tumbleweed', 'plank', 'newspaper', 'hat', 'tumbleweed', 'plank', 'tumbleweed', 'plank', 'newspaper')]; loose.hide(L); air_guy = guy('yellow', (0, 0, 0), 0, 'arms', 'cap')
    def at(t):
        dust.pose(D, t)
        for i, o in enumerate(fly): o.location, o.rotation_euler = dust.orbit(i, t)
        p, _ = dust.orbit(3, t * .8 + 1.2); air_guy.matrix_world = Matrix.Translation(p) @ Matrix.Rotation(t * 2.4, 4, 'Z') @ Matrix.Rotation(1.1 + .4 * math.sin(t * 2), 4, 'X'); bpy.context.view_layer.update()
    r = rig(0); r.location = (5.6, -6, 0); r.rotation_euler = (0, 0, math.radians(-24)); v = ((7.5, 25, 3.0), (2.0, 0, 5.3), 31)
    if what == 'twister':
        for i in range(75): at(i / 15); shot(f'film/t{i:03d}', *v)
    else: at(1.7); shot('dust_noon', *v); shot('dust_sand', (3, 34, 15), (0, 0, 3.4), 42); air('golden'); at(3.1); shot('dust_golden', *v); shot('dust_near', (-3.5, 11, 1.9), (.4, 0, 3.6), 24)
if what == 'bridge':
    mood = 'noon'; world(mood, S); SP = 32.6; sag = .055 * SP; ravine(mood, SP / 2 + .6); P = bridge.pieces(bridge.KIT); wear(P); L = loose.build(('wreck',)); wear(L); B = bridge.assemble(P, SP); loose.put(L, 'wreck', (4.6, 2.5, -52), 24); loose.hide(L)
    r = rig(SP / 2 + 15.5, tigers=False); shot('bridge_driver', (.42, SP / 2 + 13.98, 1.96), (.12, 0, 1.2), 17); [setattr(o, 'hide_render', True) for o in r.children_recursive if not o.name.startswith('Icosphere')]
    shot('bridge_front', (-1.3, SP / 2 + 14.5, 1.75), (-1.0, 0, 1.2), 30)
    for o in list(r.children_recursive): bpy.data.objects.remove(o)
    r = rig(-1.6, tigers=False, z=-sag * .93); g = [guy('green', (.1, 7.1 - 5.0, 1.1 - sag * .93), 180, 'stand', 'bucket'), guy('yellow', (.72, 6.9, 1.0 - sag * .93), 70, 'balance', 'cap')]
    shot('bridge_side', (-29, 13, 3.4), (0, 0, -2.6), 28); shot('bridge_above', (7.5, SP / 2 + 5, 4.4), (-.5, 0, -1.0), 29); [setattr(o, 'hide_render', True) for o in g[1].children_recursive]
    shot('bridge_down', (.98, 6.6, 2.40 - sag * .9), (2.7, 3.4, -9), 15); [setattr(o, 'hide_render', True) for o in r.children_recursive + g[0].children_recursive]; shot('bridge_wreck', (2.5, 1.2, .9 - sag), (4.4, 2.5, -52), 34); shot('bridge_walk', (.5, 11.2, 1.75 - sag * .55), (.1, 3.0, -1.9), 22)
