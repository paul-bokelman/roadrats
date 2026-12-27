import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, tiger, time
reset(); t = time.time(); rig, ms = tiger.build(size=1024); print('TRIS', {o.name: tris(o) for o in ms}, sum(map(tris, ms)), time.time() - t)
studio.studio(samples=32); i = 0
for p, a, z in (('stand', -50, 1.1), ('stand', 0, .8), ('lie', -45, 1.2), ('lie', 2, .9), ('angry', -55, .85), ('angry', -5, .9)):
    tiger.pose(rig, p); r = 3.4; at = (0, .1, .45 if p != 'lie' else .28)
    studio.shot(f'p{i}.jpg', (r * math.cos(math.radians(a)), .1 + r * math.sin(math.radians(a)), z), at, 38, (1000, 660)); i += 1
