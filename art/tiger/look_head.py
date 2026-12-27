import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, head, time
reset(); a = sys.argv[sys.argv.index('--') + 1:]; v = a[0] if a else None; t = time.time()
o = head.build(v, 1024); print('built', time.time() - t, sum(tris(x) for x in o))
studio.studio(samples=32)
for x in o: x.location.z += .5
studio.shot('h_front.jpg', (0, -1.6, .55), (0, 0, .49), 24, (900, 800))
studio.shot('h_34.jpg', (.95, -1.25, .75), (0, -.03, .49), 26, (900, 800))
studio.shot('h_side.jpg', (1.6, -.1, .5), (0, -.05, .49), 26, (900, 800))
for x, b in o.items():
    if b == 'jaw':
        from mathutils import Matrix, Vector
        h = Vector(head.HINGE) + Vector((0, 0, .5)); x.matrix_world = Matrix.Translation(h) @ Matrix.Rotation(math.radians(34), 4, 'X') @ Matrix.Translation(-h) @ x.matrix_world
studio.shot('h_open.jpg', (.6, -1.45, .6), (0, 0, .47), 26, (900, 800))
print('done', time.time() - t)
