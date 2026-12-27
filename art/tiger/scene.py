"""Tiger and cage together, for looking at. blender -b -P scene.py -- quick|full"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, tiger, cage
a = (sys.argv[sys.argv.index('--') + 1:] + ['quick'])[0]; full = a == 'full'
reset(); rig, ms = tiger.build(size=2048); c = cage.build(4096); print('TRIS', sum(map(tris, ms)), sum(map(tris, c.values())))
rig.location = (0, .07, cage.FL)
studio.studio(samples=128 if full else 40); sz = (1920, 1200) if full else (1000, 660); i = 0
def S(name, e, at, f): studio.shot(('hero_' if full else 't_') + name + '.jpg', e, at, f, sz)
tiger.pose(rig, 'cage'); S('0stand', (1.75, -3.05, 1.55), (0, -.10, .62), 38); S('1side', (4.0, -.1, 1.15), (0, 0, .62), 36)
S('2above', (1.05, -.35, 2.75), (0, -.05, .45), 50); S('3eye', (-.55, -2.05, 1.65), (-.02, -.45, .62), 58)
tiger.pose(rig, 'lie'); S('4lie', (1.45, -3.0, 1.45), (0, -.12, .56), 38)
tiger.pose(rig, 'angry_cage'); S('5angry', (1.35, -3.1, 1.25), (0, -.2, .62), 38)
