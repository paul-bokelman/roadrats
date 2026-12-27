"""The whole tiger: skin, head, skeleton and poses."""
from lib import *; import head, body
from body import HC, HS, J
from mathutils import Matrix, Vector

def hp(p): return np.asarray(p) * HS + HC   # head space to world

def snarl(P, side_ok=True):
    """How the face moves for a snarl: lips up, nose crinkled back, brows down. P in head space."""
    Q = P.copy(); Q[:, 0] = np.abs(Q[:, 0]); g = lambda c, r: np.exp(-(((Q - c) / r) ** 2).sum(1))[:, None]; sx = np.sign(P[:, 0:1])
    D = g(V(.075, .235, -.075), .055) * V(0, -.012, .030) + g(V(0, .27, .0), .045) * V(0, -.010, .014) + g(V(.082, .165, .096), .036) * V(-.004, .013, -.030)
    D = D + g(V(.100, .160, .000), .030) * V(0, .003, .009)   # cheek pushed up under the eye
    D = D + g(V(.105, .15, -.10), .05) * V(0, -.01, .018); D[:, 0:1] += g(V(.090, .23, -.06), .05) * .010 * sx
    return D

def build(variant=None, size=2048, body_tris=11600, head_tris=6800):
    variant = variant or head.FACE
    b, _ = body.build(size, body_tris); h = head.build(variant, size, head_tris)
    face = head.FACES[variant]; arm = bpy.data.armatures.new('TigerRig'); rig = bpy.data.objects.new('TigerRig', arm); bpy.context.scene.collection.objects.link(rig)
    B = list(body.BONES); ups = {}
    B.append(('jaw', hp(head.HINGE), hp(V(0, .20, -.14)), 'head'))
    for sd, x in (('.L', 1), ('.R', -1)):
        m = A(x, 1, 1); B.append(('ear' + sd, hp(head.EAR * m), hp((head.EAR + A(.03, 0, .10)) * m), 'head')); e = hp(head.eye_at(face, x)); _, d, up = head.eye_axes(face, x)
        for n in ('eye', 'lid_up', 'lid_low'): B.append((n + sd, e, e + d * .08, 'head')); ups[n + sd] = up   # their own X is the line through the eye's corners
    activate(rig); bpy.ops.object.mode_set(mode='EDIT')
    for n, a, c, p in B:
        eb = arm.edit_bones.new(n); eb.head = a; eb.tail = c
        if p: eb.parent = arm.edit_bones[p]
        if n in ups: eb.align_roll(Vector(ups[n]))
    bpy.ops.object.mode_set(mode='OBJECT')
    bits = []
    for o, w in h.items():
        P = verts_of(o) + np.array(o.location); o.location = (0, 0, 0); n = len(P)
        moves = not (o.name.startswith(('Fang', 'Front', 'Side', 'Eye', 'Lid')) or w == 'jaw'); D = snarl(P) * HS if moves else np.zeros_like(P)
        W = {k: v for k, v in w.weights(P, .02).items()} if callable(w) else {w: np.ones(n)}
        set_verts(o, hp(P)); body.bind(o, W); o.shape_key_add(name='Basis'); k = o.shape_key_add(name='Snarl'); k.data.foreach_set('co', (hp(P) + D).ravel())
        if not callable(w) and o.name != 'Jaw': bits.append(o)
    for o, w in b.items():
        if w: body.bind(o, {w: np.ones(len(o.data.vertices))}); o.shape_key_add(name='Basis'); o.shape_key_add(name='Snarl'); bits.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in bits: o.select_set(True)
    main = next(o for o in bits if o.name.startswith('Eye.L')); bpy.context.view_layer.objects.active = main; bpy.ops.object.join(); main.name = 'Face bits'
    out = [o for o in bpy.data.objects if o.type == 'MESH']
    for o in out:
        o.parent = rig; m = o.modifiers.new('rig', 'ARMATURE'); m.object = rig
    rig['face'] = variant; return rig, out

def reach(a, b, c, want):
    """Turns (upper, lower) that bring joint c to `want` for a two-part limb a-b-c, side view, bending the way it already bends."""
    f = lambda p: np.array([-p[1], p[2]]); A0, B0, C0, W = f(a), f(b), f(c), f(want); ang = lambda v: math.atan2(v[1], v[0])
    l1, l2 = np.linalg.norm(B0 - A0), np.linalg.norm(C0 - B0); d = W - A0; L = min(np.linalg.norm(d), (l1 + l2) * .995); bend = np.sign(np.cross(B0 - A0, C0 - B0))
    k = math.acos(np.clip((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1)); up = ang(d) - bend * k; el = A0 + l1 * np.array([math.cos(up), math.sin(up)])
    t = lambda x: math.degrees((x + math.pi) % (2 * math.pi) - math.pi)
    return -t(up - ang(B0 - A0)), -t(ang(W - el) - ang(C0 - B0))

# Turns in degrees about world axes (x: + nose down / legs back, y: roll, z: yaw). 'abs' legs are held against the body's own turn.
SIDES = ('.L', '.R')
def pose(rig, name):
    p = {b.name: [0, 0, 0] for b in rig.data.bones}; loc = A(0, 0, 0); sn = 0; face = head.FACES[rig['face']]; turn = {}
    def lids_(up, low, brow=0):
        """Degrees each lid closes from calm; brow tips the upper one down at the nose."""
        for s, k in ((SIDES[0], 1), (SIDES[1], -1)): turn['lid_up' + s] = head.lid_turn(face, k, up, brow); turn['lid_low' + s] = head.lid_turn(face, k, -low)
    def leg(s, names, angs, yaw=0, roll=0):
        prev = 0
        for i, (n, a) in enumerate(zip(names, angs)): p[n + s] = [a - prev, roll if i == 0 else 0, yaw if i == 0 else 0]; prev = a
    F, H = ('uparm', 'fore', 'paw'), ('thigh', 'shin', 'foot', 'hpaw')
    def plant(s, names, move, foot=0):
        """Keep a paw on the floor, moved by `move` from where it stands."""
        if names is F: a, b = reach(J['sho'] + loc, J['elb'] + loc, J['wri'] + loc, J['wri'] + move); leg(s, names, (a, b, 0))
        else:
            want = J['foo'] + move + (J['hoc'] - J['foo']) @ rotx(foot).T; a, b = reach(J['hip'] + loc, J['kne'] + loc, J['hoc'] + loc, want); leg(s, names, (a, b, foot, 0))
    glare = lambda: [p[k + s].__setitem__(slice(None), v) for s, q in ((SIDES[0], 1), (SIDES[1], -1)) for k, v in (('ear', [-20, 14 * q, 0]),)]   # ears back even at rest
    if name in ('stand', 'cage', 'lie', 'blink'): glare()
    if name == 'stand': lids_(0, 0); p['head'] = [5, 0, 0]
    if name == 'cage':     # standing, tail wrapped forward so it fits the cage
        lids_(0, 0); p['head'] = [4, 0, 0]
        for i, a in enumerate((20, 28, 34, 34, 30, 26)): p[f'tail{i+1}'] = [-6, 0, a]
        p['neck'] = [6, 0, 0]
    if name == 'blink': lids_(face['up'] + face['low'] - 9, 16)   # both lids shut
    if name in ('lie', 'sleepy'):
        loc = A(0, .02, -.372); lids_(0 if name == 'lie' else 44, 0)
        leg('.L', F, (62, -63, 0)); leg('.R', F, (58, -65, 0), yaw=5)
        for s in SIDES: leg(s, H, (-58, 6, -66, 0), roll=-8 if s == '.L' else 8)
        p['neck'] = [2, 0, 0]; p['head'] = [4, 0, -14]
        for i, a in enumerate((34, 30, 34, 32, 28, 22)): p[f'tail{i+1}'] = [(-26, 8, 26, 22, 4, -12)[i], 0, a]
    if name in ('angry', 'angry_cage'):
        loc = A(0, .05, -.075); lids_(*face['angry']); sn = 1; p['jaw'] = [38, 0, 0]; p['neck'] = [14, 0, 0]; p['head'] = [-16, 0, 0]
        for s, k in (('.L', 1), ('.R', -1)): p['ear' + s] = [-48, 26 * k, 0]
        plant('.L', F, V(0, .13, 0)); plant('.R', F, V(0, -.06, 0)); plant('.L', H, V(0, -.08, 0)); plant('.R', H, V(0, .07, 0))
        for i, a in enumerate((34, 26, 14, -10, -34, -40)): p[f'tail{i+1}'] = [a, 0, 10] if name == 'angry' else [(14, 10, 6, 0, -16, -24)[i], 0, (26, 34, 34, 28, 20, 14)[i]]
    for b in rig.pose.bones:
        x, y, z = p[b.name]; R = Matrix(turn.get(b.name, rotz(z) @ roty(y) @ rotx(x)).tolist()); M = b.bone.matrix_local.to_3x3(); b.rotation_mode = 'QUATERNION'
        b.rotation_quaternion = (M.inverted() @ R @ M).to_quaternion(); b.location = M.inverted() @ Vector(loc) if b.name == 'root' else (0, 0, 0)
    for o in rig.children:
        if o.type == 'MESH' and o.data.shape_keys: o.data.shape_keys.key_blocks['Snarl'].value = sn
    bpy.context.view_layer.update()
