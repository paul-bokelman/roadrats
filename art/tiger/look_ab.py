"""Cages A and B with the tiger: blender -b -P look_ab.py -- A quick|full [shot ...]. Writes renders/cage_new."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, tiger, cage_ab
from mathutils import Matrix
a = sys.argv[sys.argv.index('--') + 1:]; w, full, only = a[0], a[1] == 'full', a[2:]
import lib; lib.HERE = HERE + '/renders/cage_new'   # leaves out/ alone
reset(); rig, ms = tiger.build(size=2048 if full else 1024); c = cage_ab.build(w, 2048); print('TRIS', sum(map(tris, c.values())), {n: tris(o) for n, o in c.items()})
studio.studio(samples=96 if full else 32)
def S(n, e, at, f, size=(1920, 1200)):
    if not only or n in only: studio.shot(f'cage_new/{w}_{n}.jpg', e, at, f, size, 100 if full else 50)
def T(on, name='cage', y=.07, x=0):
    for o in ms: o.hide_render = not on
    rig.location = (x, y, cage_ab.FL); tiger.pose(rig, name)
opened = dict(door=102, bolt=.085, lock=1)
T(True); S('hero', (1.95, -3.35, 1.55), (.04, -.12, .57), 41); S('eye', (-.12 if w == 'A' else -.50, -2.10, 1.135) if w == 'A' else (-.50, -2.75, 1.55), (.02, -.60, .80), 44 if w == 'A' else 34); S('eye2', (.35, -1.75, 1.135), (.0, -.70, .86), 50); S('rust', (.75, -1.75, 1.25), (.42, -1.0, 1.05), 40); S('side', (4.2, -.1, 1.15), (0, 0, .64), 36); S('left', (-2.6, -2.9, 1.5), (0, -.10, .62), 38); S('above', (1.0, -.95, 3.2), (0, .0, .55), 50)
cage_ab.move(c, **opened, hatch=108); S('open', (-1.9, -4.0, 1.75), (.42, -.50, .72), 45); T(False); S('empty', (-1.7, -4.0, 2.0), (.42, -.50, .66), 45)
cage_ab.move(c, door=5, rack=1, rattle=7); T(True, 'angry_cage', .015, .03 if w == 'A' else -.04); S('angry', (.95, -3.2, 1.25), (.03 if w == 'A' else .10, -.40, .62), 43)
cage_ab.move(c); T(False); S('lock', (-.75, -2.4, .85), (-.36, -1.0, .52), 28); S('rear', (2.6, 2.9, 1.5), (0, 0, .6), 38)
