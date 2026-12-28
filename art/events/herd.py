"""Many copies of the cow, each in its own coat and moment. Only for pictures; the game does the same with the .glb files."""
from scene import *; import cow
COAT = ('rust', 'cream', 'sand', 'plum', 'belt', 'rust', 'cream', 'plum')       # (the game: StampedeLook.WEARS)
class Herd:
    def __init__(s, coats=None): s.src = {far: cow.build(far, coats or tuple(cow.COATS)) for far in (False, True)}; s.mats = {}; [s.hide(r, o) for r, o, _ in s.src.values()]
    def hide(s, r, o): r.hide_render = o.hide_render = True
    def add(s, at, yaw, coat, pose, t=0., far=False, scale=1., calf=False):
        """yaw 0 runs towards -y, 90 towards +x."""
        r0, o0, ims = s.src[far]; r = r0.copy(); r.data = r0.data; o = o0.copy(); o.parent = r; [stage.put(x) for x in (r, o)]; o.hide_render = False; o.modifiers['rig'].object = r
        for i, sl in enumerate(o.material_slots):
            k = (far, coat, i)
            if k not in s.mats: m = o0.material_slots[i].material.copy(); next(n for n in m.node_tree.nodes if n.type == 'TEX_IMAGE').image = ims[coat]; s.mats[k] = m
            sl.link = 'OBJECT'; sl.material = s.mats[k]
        for b in r.pose.bones: b.scale = (1, 1, 1)
        r.scale = (scale,) * 3
        if calf: cow.calf(r)
        r.location = at; r.rotation_euler = (0, 0, math.radians(yaw)); cow.pose(r, pose, t); return r
def stampede(H, n=30, seed=4, near=(0, 0)):
    """A loose river of cattle crossing the road from the right to the left (towards +x)."""
    r = random.Random(seed); at = []
    while len(at) < n:
        x, y = r.gauss(0, 9.5), r.gauss(0, 3.4) + 1.2 * math.sin(len(at))
        if abs(x) < 20 and all(((x - a) / 3.3) ** 2 + ((y - b) / 1.75) ** 2 > 1 for a, b in at): at.append((x, y))
    out = []
    for i, (x, y) in enumerate(at):
        calf = i % 9 == 4; far = math.hypot(x - near[0], y - near[1]) > 22; out.append(H.add((x, y, 0), 90 + r.gauss(0, 7), COAT[i % 8], 'gallop', r.random(), far, r.uniform(.94, 1.08), calf))
    return out
