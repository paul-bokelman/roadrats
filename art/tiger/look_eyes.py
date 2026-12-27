"""Close looks at the eyes. blender -b -P look_eyes.py -- A [texture size]. Writes renders/e_<variant>_*.jpg"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, tiger, time
a = sys.argv[sys.argv.index('--') + 1:]; v = a[0]; t = time.time(); reset(); rig, ms = tiger.build(v, int(a[1]) if len(a) > 1 else 1024); print('TRIS', sum(map(tris, ms)), time.time() - t)
studio.studio(samples=32); sz = (900, 700)
def S(n, p, e, at, f): tiger.pose(rig, p); studio.shot(f'e_{v}_{n}.jpg', e, at, f, sz)
S('1', 'stand', (0, -2.6, .86), (0, -.6, .80), 15); S('2', 'stand', (.9, -2.2, 1.0), (0.02, -.62, .80), 16); S('3', 'stand', (2.0, -.75, .90), (0, -.62, .80), 17)
S('4', 'angry', (0, -2.6, .80), (0, -.68, .66), 17); S('5', 'angry', (.9, -2.2, .85), (0, -.66, .66), 18); S('6', 'stand', (-.62, -2.25, 1.65), (0, -.62, .80), 18)
W = lambda n, p, e, at, f: (tiger.pose(rig, p), studio.shot(f'w_{n}.jpg', e, at, f, sz))
W('1', 'stand', (.75, -2.55, .95), (0, -.60, .73), 24); W('2', 'angry', (.75, -2.55, .95), (0, -.60, .64), 24); W('3', 'lie', (.8, -2.3, .9), (0, -.6, .42), 24); W('4', 'blink', (.75, -2.55, .95), (0, -.60, .78), 18)
from mathutils import Quaternion
tiger.pose(rig, 'stand')
for s in ('.L', '.R'): rig.pose.bones['eye' + s].rotation_quaternion = Quaternion((0, 0, 1), math.radians(20))
bpy.context.view_layer.update(); studio.shot('w_5.jpg', (0, -2.6, .86), (0, -.6, .80), 15, sz)
W('6', 'angry', (2.0, -1.6, .75), (0, -.60, .66), 20)
