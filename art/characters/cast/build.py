"""blender -b -P build.py -- [letters]   the approved shapes -> godot/cast/models/<id>.glb
Each part is meshed finely from its shape, thinned out, put back exactly onto the shape and given the shape's own normals: few triangles
that still shade perfectly smooth. Skin that clothes hide is left out."""
import bpy, sys, os, hashlib, time
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H)
from rig import Rig, IDS, S
import numpy as np, sdf, guys, glb
OUT = os.path.join(H, '..', '..', '..', 'godot', 'cast', 'models'); CA = os.path.join(H, '.cache'); os.makedirs(CA, exist_ok=True)
src = open(H + '/rig.py').read().split('def _bones')[0] + ''.join(open(f'{H}/../concepts/{p}.py').read() for p in ('guys', 'sdf'))
# triangles for each part (of what is left once the hidden ones are gone)
SKIN = dict(A=6900, B=7300, C=7600, D=7000, E=6600, F=6400)
COUNT = dict(tash=560, hat=1500, hatband=400, sock=330, stripe=300, sandal=560, mouth=130, tongue=130, eye=110, vest=1300, cap=760, button=40, badge=90, bill=560, lid=420, strap=260, bag=330, zip=170, pull=50,
             chat=800, chatband=180, hair=1500, shorts=1300, waist=300, pocket=150, polo=1300, cuff=230, cuffs=440, collar=520, btn=40, shoe=300, tooth=130, jacket=1600, hem=420, string=60, tag=120, price=30, lap=420)
def count(k, n):
    if n == 'skin': return SKIN[k]
    if k == 'B' and n == 'mouth': return 380
    if k == 'F' and n == 'zip': return 520
    return COUNT[max((c for c in COUNT if n.startswith(c)), key=len)]
def material(n, look):
    if look == 'skin': return 'toy'
    if n.startswith('eye'): return 'eye'
    if n.startswith('sandal'): return 'rubber'
    return 'cloth' if float(look[1]) >= .5 and n not in ('mouth', 'bag', 'shoe0', 'shoe1') else 'toy'
# the game's sky is bluer than the light he was approved in: these two are warmed so that they look as approved
TINT = dict(A='#F2A42A', C='#2FA88A')
def rgb(h): return [int(h[i:i + 2], 16) for i in (1, 3, 5)]
def dense(k, n, f, res):
    p = f'{CA}/{k}_{n}_{hashlib.md5((src + k + n + str(res) + ('+' if n in ('hatband', 'chatband', 'zip') else '')).encode()).hexdigest()[:12]}.npz'
    if not os.path.exists(p):
        for o in os.listdir(CA):
            if o.startswith(f'{k}_{n}_'): os.remove(f'{CA}/{o}')
        X, Q, _ = sdf.mesh(f, res); np.savez(p, X=X, Q=Q)
    z = np.load(p); return z['X'], z['Q']
def thin(X, T, want, keep=None):
    "collapse to about `want` triangles; keep: 0..1 a vertex, 1 = leave more triangles here"
    me = bpy.data.meshes.new('m'); me.from_pydata(X.tolist(), [], T.tolist()); o = bpy.data.objects.new('m', me); bpy.context.scene.collection.objects.link(o)
    d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, want / max(len(T), 1)); d.use_collapse_triangulate = True
    if keep is not None:
        g = o.vertex_groups.new(name='g')
        for lv in range(1, 11):
            i = np.nonzero(np.round(keep * 10) == lv)[0]
            if len(i): g.add(i.tolist(), lv / 10, 'REPLACE')
        d.vertex_group = 'g'; d.invert_vertex_group = True; d.vertex_group_factor = 1.0
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    V = np.empty(len(e.vertices) * 3, np.float32); e.vertices.foreach_get('co', V); I = np.empty(len(e.loop_triangles) * 3, np.int32); e.loop_triangles.foreach_get('vertices', I)
    bpy.data.objects.remove(o); return V.reshape(-1, 3), I.reshape(-1, 3)
def drop(X, T, gone):
    T = T[~gone[T].all(1)]; u, i = np.unique(T, return_inverse=True); return X[u], i.reshape(-1, 3)
def build(k):
    t0 = time.time(); r = Rig(k); fs = {n: f for n, f, _, _ in r.parts}; skin = fs['skin']; col = TINT.get(k, guys.GUYS[k][2]); out = {'Body': {}, 'Head': {}, 'Lap': {}}; total = 0; log = []
    cloth = [f for n, f, _, l in r.parts if l != 'skin' and not n.startswith(('eye', 'tash', 'tag', 'string', 'price', 'tooth', 'btn', 'zip', 'hair', 'tongue', 'pull', 'lid')) and not (n == 'mouth' and k != 'B')]
    trunk = [i for i, b in enumerate(r.bones) if b[0] in ('pelvis', 'spine', 'chest', 'neck', 'head', 'jaw', 'ear_L', 'ear_R')]
    # what he sees of himself, looking down: his trunk, closed at the top. Only his own eyes get it, instead of the real one
    lap = ('lap', sdf.inter(sdf.grow(r.body, -.003), sdf.below(r.head_from + (-.2 if k == 'E' else .01)), k=.05), .012, 'skin')
    for n, f, res, look in r.parts + [lap]:
        if n == 'hatband': f = (lambda q: lambda P: q(P - np.array([0, 0, .009], np.float32)) - .005)(f)
        if n == 'chatband': f = sdf.grow(f, .0035)
        if n == 'zip' and k == 'F': f = (lambda q: lambda P: q(P + np.array([0, .004, 0], np.float32)))(f)
        X, Q = dense(k, n, f, res); T = np.concatenate([Q[:, :3], Q[:, [0, 2, 3]]]); keep = None
        if n == 'skin':
            hid = np.min([c(X) for c in cloth], axis=0) < -.0065 if cloth else np.zeros(len(X), bool)
            if k == 'A': hid |= X[:, 2] > 1.70
            X, T = drop(X, T, hid)
            keep = np.zeros(len(X))                                      # finer where he bends and in his hands
            for h in r.hands: keep = np.maximum(keep, .55 * S(-.02, .03, (X - h['W']) @ h['d']) * (np.linalg.norm(X - h['W'], axis=1) < .25))
            keep = np.maximum(keep, .4 * (r.weights(n, X)[:, [i for i, b in enumerate(r.bones) if b[0][:4] in ('fore', 'uppe')]].sum(1) > .3))
            if k == 'E': keep = np.maximum(keep, .6 * (r.weights(n, X)[:, [i for i, b in enumerate(r.bones) if b[0][:3] == 'ear']].sum(1) > .2))
            if k == 'D': keep = np.maximum(keep, .7 * (np.linalg.norm(X - [0, -.23, 1.235], axis=1) < .1))
            if k == 'A': keep = np.maximum(keep, .9 * (np.linalg.norm(X * [1, 0, 1] - [0, 0, 1.42], axis=1) < .075) * (X[:, 1] < -.1))      # (his nose)
        elif n in ('vest', 'shorts', 'polo', 'jacket', 'waist', 'collar', 'hem', 'strap', 'mouth', 'hat', 'bill', 'cap', 'bag', 'chat') or n.startswith(('sock', 'cuff', 'stripe', 'pocket')):
            if not (n == 'mouth' and k != 'B'): X, T = drop(X, T, skin(X) < -.007)
            over = [f2 for n2, f2, _, _ in r.parts if (n, n2) in (('hat', 'hatband'), ('chat', 'chatband'), ('polo', 'collar'), ('polo', 'waist'), ('polo', 'shorts'), ('shorts', 'waist'), ('jacket', 'collar'), ('jacket', 'hem'), ('polo', 'cuffs')) or (n == 'jacket' and n2.startswith('cuff')) or (n[:4] == 'sock' and n2 == 'sandal' + n[4:])]
            if over: X, T = drop(X, T, np.min([g(X) for g in over], axis=0) < -.004)
        if n == 'lid': X, T = drop(X, T, r.body(X) < .0012)
        X, T = thin(X, T, count(k, n), keep)
        for _ in range(3):
            g = sdf.grad(f, X, res * .35); s = f(X)[:, None] / np.maximum((g * g).sum(1, keepdims=True), .15); X = X - g * np.clip(s, -.004, .004)
        N = sdf.grad(f, X, res * .6); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6)
        W = r.weights(n, X); C = np.tile(rgb(col if look == 'skin' else look[0]), (len(X), 1)); m = material(n, look); total += len(T) * (n != 'lap'); log.append(f'{n} {len(T)}')
        head = X[T].mean(1)[:, 2] > r.head_from
        if n not in ('skin', 'vest', 'collar', 'polo', 'jacket') and not n.startswith('btn'): head[:] = W[:, [i for i, b in enumerate(r.bones) if b[0] in ('head', 'eyes', 'mouth', 'tash_L', 'tash_R', 'jaw', 'lid', 'hair', 'hair_tip')]].sum() > .5 * len(X)
        elif n == 'skin': head |= (W[:, trunk].sum(1)[T] > .5).all(1)
        elif k == 'E' and (n in ('collar', 'polo') or n.startswith('btn')): head = (W[:, trunk].sum(1)[T] > .5).all(1) & ((X[T].mean(1)[:, 2] > r.head_from - .26) | (n[:3] == 'btn'))      # (it would hide his hands from him)
        else: head[:] = False
        for where, pick in ((('Lap', head | True),) if n == 'lap' else (('Head', head), ('Body', ~head))):
            if pick.any(): u, i = np.unique(T[pick], return_inverse=True); out[where].setdefault(m, []).append((X[u], N[u], C[u], W[u], i.reshape(-1, 3)))
    for w in out:
        for m, ps in out[w].items():
            o = 0; Ts = []
            for p in ps: Ts.append(p[4] + o); o += len(p[0])
            out[w][m] = tuple(np.concatenate([p[i] for p in ps]) for i in range(4)) + (np.concatenate(Ts),)
    os.makedirs(OUT, exist_ok=True); glb.write(f'{OUT}/{IDS[k]}.glb', r.bones, out)
    print('BUILT', IDS[k], total, 'triangles', len(r.bones), 'bones', round(time.time() - t0, 1), 's |', ', '.join(log), flush=True)
if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; bpy.ops.wm.read_factory_settings(use_empty=True)
    for k in (a[0] if a else 'ABCDEF'): build(k)
