"""The bridge at other lengths: blender -b --factory-startup -P look_span.py -- 45 60"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from herd import *; import bridge
from collections import Counter
for SP in map(float, ARGS):
    reset(); world('noon', 16); ravine('noon', SP / 2 + .6); P = bridge.pieces(bridge.KIT); [dress(s.material) for o in P.values() for s in o.material_slots]
    L = bridge.layout(SP); print('SPAN', SP, len(L), 'parts', dict(Counter(p[0] for p in L))); bridge.assemble(P, SP)
    shoot(f'{REN}/span_{SP:.0f}_side.jpg', (-SP * .85, SP * .4, 5), (0, 0, -3), 28, (900, 540)); shoot(f'{REN}/span_{SP:.0f}_front.jpg', (.4, SP / 2 + 12, 1.96), (.1, 0, .6), 24, (900, 540))
