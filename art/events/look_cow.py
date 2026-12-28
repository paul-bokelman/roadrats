"""Quick look while sculpting: blender -b --factory-startup -P look_cow.py -- [views|coats|poses|gallop|calf] [coat]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from herd import *
W = ARGS[0] if ARGS else 'views'; coat = ARGS[1] if len(ARGS) > 1 else 'rust'; coats = tuple(cow.COATS) if W in ('coats', 'horns') else (coat,)
reset(); world('golden', 12, road=False); H = Herd(coats)
S = lambda n, e, a, f, sz=(800, 560): shoot(f'{REN}/q_{n}.jpg', e, a, f, sz)
def gone(r):
    for o in list(r.children): bpy.data.objects.remove(o)
    bpy.data.objects.remove(r)
if W == 'views':
    H.add((0, 0, 0), 0, coat, 'stand'); guy('blue', (1.5, .3, 0), 20, 'stand', 'cap')
    S('1', (3.4, -4.0, 1.9), (0, -.15, .85), 34); S('2', (0, -5.2, 1.6), (0, -.6, 1.05), 30); S('3', (5.6, -.1, 1.3), (0, -.1, .85), 32); S('4', (-2.6, 3.8, 2.3), (0, .1, .9), 34); S('5', (1.25, -3.3, 1.75), (0, -1.3, 1.25), 34); S('6', (-1.6, -3.2, 1.5), (0, -1.2, 1.2), 40)
elif W == 'coats':
    for i, c in enumerate(coats): H.add((-5.2 + i * 2.6, .4 * (i % 2), 0), 14 - i * 7, c, ('stand', 'alarm', 'stand', 'graze', 'stand')[i])
    H.add((-1.3, -1.7, 0), -20, 'cream', 'stand', calf=True); H.add((2.2, -1.9, 0), 30, 'sand', 'alarm', calf=True); guy('blue', (6.6, .3, 0), 20, 'stand', 'cap')
    S('1', (.6, -12.5, 2.3), (.6, 0, .95), 40, (1400, 600)); S('2', (-12, -3.5, 1.7), (0, 0, .9), 40, (1400, 600)); S('3', (.6, 12.5, 2.3), (.6, 0, .95), 40, (1400, 600))
    far = [H.add((-5.2 + i * 2.6, 0, 0), 90, c, 'gallop', i * .23, True) for i, c in enumerate(coats)]; S('4', (0, -42, 2.0), (0, 0, 1.0), 85, (1400, 600))
elif W == 'poses':
    for i, p in enumerate(cow.POSES): c = H.add((0, 0, 0), 0, coat, p); S(str(i + 1), (4.6, -2.6, 1.7), (0, -.15, .85), 40); gone(c)
elif W == 'gallop':
    c = H.add((0, 0, 0), 0, coat, 'gallop')
    for i in range(12): cow.pose(c, 'gallop', i / 12); S(f'{i:02d}', (5.6, -.6, 1.3), (0, -.1, .85), 38, (480, 320))
elif W == 'calf':
    for i, p in enumerate(('stand', 'alarm', 'gallop_stretch', 'graze')): c = H.add((0, 0, 0), 0, coat, p, calf=True); S(str(i), (2.6, -2.2, 1.1), (0, -.1, .45), 38); gone(c)
elif W == 'horns':                                                                                       # what the game does with them, skeleton by skeleton (StampedeLook.HORNS)
    from mathutils import Matrix
    for i, how in enumerate(((0, 1, 0, 1), (-62, .85, 78, 1.3), (-28, 1.15, 12, .42), (24, .7, 62, 1.0), (-80, .5, 40, 1.2))):
        r = H.add((-5.2 + i * 2.6, 0, 0), 0, COAT[i], 'stand')
        for n, up, size in (('horn.L', how[0], how[1]), ('horn.R', -how[2], how[3])):
            b = r.pose.bones[n]; M = b.bone.matrix_local.to_3x3(); R = Matrix.Rotation(math.radians(-up), 3, 'Y'); b.rotation_quaternion = (M.inverted() @ R @ M).to_quaternion(); b.scale = (size,) * 3
    S('1', (.3, -13, 2.2), (0, 0, 1.1), 42, (1400, 520)); S('2', (-9, -9, 2.6), (0, 0, 1.0), 42, (1400, 520))
