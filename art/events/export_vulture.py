"""Writes out/vulture.glb: a vulture seen from below, flat, for the flocks that circle far off (godot/events/vultures.gd flies it in a shader).
   blender -b --factory-startup -P export_vulture.py
Godot's axes: it flies to +Z, 5.2 across (larger than life: at 300 m a real one is a speck). Origin: its middle."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *; from parts import *
SPAN = 5.2; PLUM = (.17, .10, .15)
def vulture(m):
    half = SPAN / 2
    for s in (-1, 1):
        root_f, root_b = (s * .16, 0, .34), (s * .16, 0, -.30); elbow_f, elbow_b = (s * half * .55, .16, .42), (s * half * .55, .16, -.36); tip_f, tip_b = (s * half, .34, .30), (s * half * .97, .34, -.22)
        m._part([root_f, elbow_f, elbow_b, root_b], [(0, 1, 2, 3)], (0, 0, 0), PLUM, 'cloth', (0, 0, 0), 0., flat=True)       # the broad inner wing
        m._part([elbow_f, tip_f, tip_b, elbow_b], [(0, 1, 2, 3)], (0, 0, 0), PLUM, 'cloth', (0, 0, 0), 0., flat=True)        # the hand, held a little higher: a shallow V
        for k in range(3):                                                                                                     # the spread feathers that make it a vulture
            z = .26 - .22 * k; m._part([(s * half * .97, .34, z + .07), (s * half * 1.14, .40, z - .02), (s * half * .97, .34, z - .08)], [(0, 1, 2)], (0, 0, 0), PLUM, 'cloth', (0, 0, 0), 0., flat=True)
    m._part([(-.17, 0, .36), (0, 0, .66), (.17, 0, .36)], [(0, 1, 2)], (0, 0, 0), PLUM, 'cloth', (0, 0, 0), 0., flat=True)                       # a small head
    m._part([(-.17, 0, .36), (.17, 0, .36), (.17, 0, -.32), (-.17, 0, -.32)], [(0, 1, 2, 3)], (0, 0, 0), PLUM, 'cloth', (0, 0, 0), 0., flat=True)
    m._part([(-.17, 0, -.30), (.17, 0, -.30), (.30, 0, -.74), (-.30, 0, -.74)], [(0, 1, 2, 3)], (0, 0, 0), PLUM, 'cloth', (0, 0, 0), 0., flat=True)  # a short fan of a tail
reset(); P = pieces({'vulture': vulture})
export('vulture.glb', list(P.values()), export_animations=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False)
print('OUT vulture.glb', os.path.getsize(OUT + '/vulture.glb') // 1024, 'KB')
