import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, tiger, time
reset(); v = sys.argv[sys.argv.index('--') + 1:][0]; rig, ms = tiger.build(v, 2048); print('TRIS', sum(map(tris, ms)))
studio.studio(samples=48); i = 0
for p, e, at, fov in (('stand', (.9, -2.2, 1.0), (0, -.55, .72), 26), ('angry', (.55, -2.3, .75), (0, -.62, .62), 26), ('angry', (3.3, -.7, .7), (0, .1, .45), 36), ('lie', (.8, -2.3, .9), (0, -.5, .35), 28), ('stand', (2.0, .1, .6), (0, .05, .55), 26), ('angry', (2.2, -2.4, 1.4), (0, 0, .42), 38)):
    tiger.pose(rig, p); studio.shot(f'f{i}.jpg', e, at, fov, (1000, 760)); i += 1
