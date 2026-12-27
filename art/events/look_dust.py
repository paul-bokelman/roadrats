"""blender -b --factory-startup -P look_dust.py -- width samples | film frames"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scene import *; import dust, loose, bridge
W = int(ARGS[0]); S = int(ARGS[1]); film = int(ARGS[2]) if len(ARGS) > 2 else 0; sz = (W, int(W * .6)); T = lambda n: f'{REN}/{"film/" if film else "q_"}{n}.jpg'
reset(); D = L = None
def stage_it(mood):
    for o in [o for o in bpy.data.objects if o.name.split('.')[0] in ('ground', 'road', 'l', 'mesa', 'sun')]: bpy.data.objects.remove(o)
    for m in ('ground', 'far_rock', 'far_rock2'):
        if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
    world(mood, S, bounces=4)
stage_it('noon'); D = dust.build(); L = loose.build(('tumbleweed', 'hat', 'newspaper')); L.update(bridge.pieces({'plank': bridge.KIT['plank_half_l']})); [dress(s.material) for o in L.values() for s in o.material_slots]
order = ('tumbleweed', 'plank', 'newspaper', 'hat', 'tumbleweed', 'plank', 'tumbleweed', 'plank', 'newspaper'); fly = [loose.put(L, n, (0, 0, 0), scale=1.25 if n in ('hat', 'newspaper') else 1.) for n in order]; loose.hide(L)
def at(t):
    dust.pose(D, t)
    for i, o in enumerate(fly): o.location, o.rotation_euler = dust.orbit(i, t)
    bpy.context.view_layer.update()
r = rig(0); r.location = (5.6, -6, 0); r.rotation_euler = (0, 0, math.radians(-24))
if film:
    os.makedirs(REN + '/film', exist_ok=True)
    for i in range(film): at(i / 15); shoot(T(f'{i:03d}'), (6.5, 25, 3.2), (1.4, 0, 5.4), 30, sz)
    sys.exit()
at(1.7); shoot(T('a'), (6.5, 25, 3.2), (1.4, 0, 5.4), 30, sz); shoot(T('b'), (3, 34, 15), (0, 0, 4.0), 40, sz); stage_it('golden'); at(3.1); shoot(T('c'), (6.5, 25, 3.2), (1.4, 0, 5.4), 30, sz); shoot(T('d'), (-3.5, 9, 1.9), (-.2, 0, 3.2), 22, sz)
