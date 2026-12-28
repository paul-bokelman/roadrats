"""blender -b --factory-startup -P look_bridge.py -- parts|bridge [width] [samples] [noon|golden] [views]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scene import *; import bridge, loose
W = int(ARGS[1]) if len(ARGS) > 1 else 900; S = int(ARGS[2]) if len(ARGS) > 2 else 16; mood = ARGS[3] if len(ARGS) > 3 else 'noon'; sz = (W, int(W * .6)); SP = 32.6; want = ARGS[4] if len(ARGS) > 4 else 'abcdefg'
reset(); world(mood, S); P = bridge.pieces(bridge.KIT); [dress(s.material) for o in P.values() for s in o.material_slots]; T = lambda n: f'{REN}/q_{n}.jpg'
if ARGS[0] == 'parts':
    x = 0
    for i, (n, o) in enumerate(P.items()): o.location = ((i % 5) * 4.6 - 9.2, (i // 5) * 3.4, 0 if n in ('gate', 'anchor', 'sign') else 1.0 if n != 'abutment' else 3.0)
    shoot(T('a'), (6, -14, 9), (0, 4, .6), 32, sz); shoot(T('b'), (2.6 + .4, 6.2, 1.9), (P['sign'].location.x, P['sign'].location.y, 1.4), 40, sz); sys.exit()
ravine(mood, SP / 2 + .6); B = bridge.assemble(P, SP); sag = .055 * SP
if 'a' in want: shoot(T('a'), (.42, SP / 2 + 13, 1.98), (.1, -4, 1.0), 24, sz)
if 'b' in want: shoot(T('b'), (-1.5, SP / 2 + 9.6, 1.75), (-1.75, 0, 1.0), 26, sz)
L = loose.build()
for s in [s for o in L.values() for s in o.material_slots]: dress(s.material)
loose.put(L, 'wreck', (3.2, 4.0, -52), 24); loose.hide(L)
r = rig(-1.6, z=-sag * .93, tigers=False, pitch=0)
if 'c' in want: shoot(T('c'), (-29, 13, 3.4), (0, 0, -2.6), 27, sz)
if 'd' in want: shoot(T('d'), (1.05, 6.9, 2.45 - sag * .9), (2.6, 3.4, -8), 15, sz)
if 'e' in want: shoot(T('e'), (.75, 6.0, 2.5 - sag * .9), (1.2, 18, -.6), 20, sz)
if 'f' in want: shoot(T('f'), (7.5, SP / 2 + 5, 4.4), (-.5, 0, -1.0), 28, sz)
if 'g' in want: shoot(T('g'), (2.3, 1.2, 1.6 - sag * .9), (3.1, 3.6, -52), 38, sz)
