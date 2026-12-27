import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from herd import *
W, S = int(ARGS[0]), int(ARGS[1]); sz = (W, int(W * .6)); T = lambda n: f'{REN}/q_{n}.jpg'
reset(); world('golden', S); H = Herd(); stampede(H, near=(0, 14)); rig(16)
shoot(T('a'), (9.5, 27, 5.2), (.5, 2, .8), 32, sz); shoot(T('b'), (.42, 14.5, 1.98), (.3, 0, 1.2), 24, sz); shoot(T('c'), (6, 60, 2.4), (0, 0, 1.6), 75, sz); shoot(T('d'), (-1.6, 10.4, 1.9), (1.6, 0, .9), 26, sz)
