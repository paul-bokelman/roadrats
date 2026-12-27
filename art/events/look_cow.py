"""Quick look while sculpting: blender -b -P look_cow.py -- [views] [poses]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *; import studio, cow
W = ARGS[0] if ARGS else 'views'; coat = ARGS[1] if len(ARGS) > 1 else 'rust'
S = lambda n, e, a, f, sz=(800, 560): studio.shot(f'{REN}/q_{n}.jpg', e, a, f, sz)
def wear(o, im):
    """The same mesh in another coat."""
    for i, s in enumerate(o.material_slots):
        m = s.material.copy(); s.link = 'OBJECT'; s.material = m; next(n for n in m.node_tree.nodes if n.type == 'TEX_IMAGE').image = im
if W == 'coats':
    for i, c in enumerate(cow.COATS):
        for far in (False, True):
            reset(); rig, o, _ = cow.build(far, (c,)); studio.studio(samples=16); studio.HERE = HERE; cow.pose(rig, 'stand'); S(f'{i}{int(far)}', (3.2, -4.0, 1.9), (0, -.15, .85), 36)
    sys.exit()
reset(); rig, o, _ = cow.build(coats=(coat,)); studio.studio(samples=16); studio.HERE = HERE
if W == 'views':
    cow.pose(rig, 'stand'); S('1', (3.4, -4.0, 1.9), (0, -.15, .85), 34); S('2', (0, -4.6, 1.6), (0, -.6, 1.05), 30); S('3', (5.2, -.1, 1.3), (0, -.1, .85), 32); S('4', (2.6, 3.8, 2.3), (0, .1, .9), 34); S('5', (1.25, -2.9, 1.75), (0, -1.2, 1.25), 34); S('6', (-.2, -2.6, 2.4), (0, -.9, 1.2), 45)
elif W == 'poses':
    for i, p in enumerate(cow.POSES): cow.pose(rig, p); S(str(i + 1), (4.6, -2.6, 1.7), (0, -.15, .85), 40)
elif W == 'gallop':
    for i in range(12): cow.pose(rig, 'gallop', i / 12); S(f'{i:02d}', (5.6, -.6, 1.3), (0, -.1, .85), 38, (480, 320))
elif W == 'calf':
    cow.calf(rig)
    for i, p in enumerate(('stand', 'alarm', 'gallop_stretch', 'graze')): cow.pose(rig, p); S(str(i), (2.6, -2.2, 1.1), (0, -.1, .45), 38)
