import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, head, body, time
reset(); t = time.time(); b, f = body.build(1024); h = head.build(size=1024)
for o in h: o.location = o.location + __import__('mathutils').Vector(body.HC)
print('TRIS', sum(tris(x) for x in b), sum(tris(x) for x in h), time.time() - t)
studio.studio(samples=32)
for n, e in (('side', (3.6, .1, .75)), ('34', (2.2, -2.7, 1.25)), ('front', (0, -3.6, .85)), ('back', (-2.1, 2.9, 1.7))): studio.shot(f'b_{n}.jpg', e, (0, .15, .52), 40, (1100, 760))
