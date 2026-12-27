import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scene import *; import loose
reset(); world('noon', 16, road=False); P = loose.build(); [dress(s.material) for o in P.values() for s in o.material_slots]; T = lambda n: f'{REN}/q_{n}.jpg'; sz = (800, 480)
P['tumbleweed'].location = (0, 0, .44); P['hat'].location = (1.1, 0, .3); P['hat'].rotation_euler = (.4, .2, .3); P['newspaper'].location = (-1.1, 0, .4); P['newspaper'].rotation_euler = (.9, 0, .2); P['wreck'].location = (0, 30, 0)
shoot(T('a'), (.2, -4, 1.3), (0, 0, .35), 50, sz); shoot(T('b'), (.05, -1.7, .8), (0, 0, .42), 42, sz); shoot(T('c'), (7, 22, 4.5), (0, 30, .6), 40, sz); shoot(T('d'), (2, 27, 52), (0, 30, 0), 60, sz)
