import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, cage
reset(); c = cage.build(4096); print('TRIS', {n: tris(o) for n, o in c.items()}, sum(map(tris, c.values())))
studio.studio(samples=48)
S = lambda i, e, at, f: studio.shot(f'c{i}.jpg', e, at, f, (1000, 760))
S(0, (2.6, -2.6, 1.7), (0, 0, .58), 40); S(1, (3.4, 0, 1.2), (0, 0, .62), 40); S(2, (.2, -2.2, 1.1), (0, -1, .6), 36); S(3, (.0, -1.7, 2.3), (0, -.3, .5), 44)
cage.open_door(c, 105, .10, 110); S(4, (-2.0, -3.0, 1.8), (.1, -.2, .58), 42); S(5, (1.6, -1.0, 1.9), (0, -.2, 1.0), 40)
