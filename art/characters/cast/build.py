"""blender -b -P build.py   the guy and his clothes (shapes.py) -> godot/cast/guy.glb
Each part is meshed finely from its shape, thinned out, put back exactly onto the shape and given the shape's own normals: few triangles
that still shade perfectly smooth. Skin that every top hides is left out. Skin is painted in greys (paint.py): the game gives it the
player's colour. A change to paint.py alone meshes nothing again."""
import bpy, sys, os, hashlib, time
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H)
from rig import Rig, S
import numpy as np, sdf, glb, guys, hand, keepers, paint, wrists, tired
OUT = os.path.join(H, '..', '..', '..', 'godot', 'cast', 'guy.glb'); CA = os.path.join(H, '.cache'); os.makedirs(CA, exist_ok=True)
own = open(f'{H}/keepers.py').read()
src = ''.join(open(f'{H}/{p}.py').read() for p in ('shapes', 'hand', '../concepts/guys', '../concepts/sdf'))
# triangles for each part (of what is left once the hidden ones are gone)
COUNT = dict(skin=5150, lap=3000, mouth=380, tongue=150, eye=90, hat=1000, hat_cap=600, hat_bill=400, hat_button=40, hat_badge=80, hat_band=250, vest=1600, polo=1000, polo_collar=380, polo_cuffs=320, polo_btn=40,
             shorts=700, shorts_waist=280, jacket=1100, polo_side=150, jacket_side=150, jacket_hem=360, jacket_cuff=160, jacket_collar=360, jacket_zip=320, jacket_patch=90, tag=110, tag_string=60, tag_price=30, bag=330, bag_strap=260, bag_zip=150, bag_pull=50, glasses=620, glasses_lens=160,
             tash=300, teeth=56, tooth=44, shorts_name=90, shorts_name3=170, shorts_button=60, shorts_flower=140, shorts_patch=260, shorts_patch_flowers=560, shorts_bib=300, shorts_strap=260, shorts_pocket=120, shorts_apron=560, shorts_tie=260, shorts_shirt=260,
             polo_collar_chain=420, polo_collar_coin=80, hat_frame=140, hat_window=60, hat_knob=70)
NEAR = 15000                        # and the skin as he sees it himself
MINE = ('Top_attendant', 'Top_overalls', 'Top_apron', 'Top_loud', 'Top_suit', 'Hat_attendant', 'Hat_mask', 'Hat_paper', 'Hat_wide', 'Extra_moustache')       # (keepers.py)
SUNK = .026                         # metres his skin lies deeper under the undershirt
COVERS = {'polo': ('polo_collar', 'shorts_waist', 'shorts'), 'shorts': ('shorts_waist',), 'jacket': ('jacket_collar', 'jacket_hem'), 'hat': ('hat_band',)}
LOOSE = ('tash', 'teeth', 'tooth', 'shorts_name', 'shorts_button', 'shorts_flower', 'polo_collar_', 'eye', 'tongue', 'tag', 'polo_btn', 'jacket_zip', 'bag', 'glasses', 'lap', 'polo_side', 'jacket_side')          # (nothing of these is inside him)
HERE = {('Top_polo', 'shorts_chain'): 56, ('Top_polo', 'shorts_patch'): 110, ('Top_polo', 'polo_cuffs'): 240}          # (where one part of that name gets by with fewer)
def count(n, node=''): return HERE.get((node.removesuffix('_near'), n)) or COUNT[max((c for c in COUNT if n.startswith(c)), key=len)]
def material(n, look):
    if look is None: return 'toy'
    if n.startswith('eye') or n == 'glasses_lens': return 'eye'
    return 'cloth' if float(look[1]) >= .5 and n not in ('mouth', 'bag') else 'toy'
def rgb(h): return [int(h[i:i + 2], 16) for i in (1, 3, 5)]
def dense(node, n, f, res):
    p = f'{CA}/{node}_{n}_{hashlib.md5((src + (own if node.startswith(MINE) else '') + node + n + str(res)).encode()).hexdigest()[:12]}.npz'
    if not os.path.exists(p):
        for o in os.listdir(CA):
            if o.startswith(f'{node}_{n}_') and len(o) == len(os.path.basename(p)): os.remove(f'{CA}/{o}')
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
def build(dressed=None, path=OUT):
    "dressed: only these parts, for a file of their own (the keepers' clothes)"
    t0 = time.time(); r = Rig(); parts = r.guy.parts(); out = {}; tris = {}
    skin = parts[0][2]; trunk = [i for i, b in enumerate(r.bones) if b[0] in ('pelvis', 'spine', 'chest', 'neck', 'head', 'jaw')]; arms = [i for i, b in enumerate(r.bones) if b[0][:4] in ('fore', 'uppe')]
    tops = {}
    for node, n, f, _, _ in parts:
        if node.startswith('Top_') and not n.startswith(('tag', 'polo_btn', 'jacket_zip', 'polo_side', 'jacket_side')): tops.setdefault(node, []).append(f)
    # what he sees of himself, looking down: his trunk, closed at the top. Only his own eyes get it, instead of the real one
    parts.append(('Lap', 'lap', sdf.inter(sdf.grow(r.guy.flesh, -.002), lambda P: P[:, 2] - .16 * P[:, 1] - .90, k=.03), .0085, None))
    # before his own eyes his arms and hands are finer, and the edges of his shirt where he looks down on them
    parts += [('skin_near', 'skin', skin, .0045, None)] + [(p[0] + '_near', p[1], p[2], p[3] * .75, p[4]) for p in parts if p[0].startswith('Top_')]
    if dressed: parts = dressed(r.guy)
    for node, n, f, res, look in parts:
        near = node.endswith('_near'); top = node.removesuffix('_near')
        X, Q = dense(node, n, f, res); T = np.concatenate([Q[:, :3], Q[:, [0, 2, 3]]]); keep = None
        if n == 'skin':
            X, T = drop(X, T, np.max([np.min([c(X) for c in top], axis=0) for top in tops.values()], axis=0) < np.where(np.min([np.linalg.norm(X - a[0], axis=1) for a in r.A], axis=0) < .23, -9, -.0065))       # (round the shoulders it stays: a moving arm opens the shirt there)
            keep = .4 * (r.weights(n, X)[:, arms].sum(1) > .3)             # finer where he bends, in his hands and round his mouth
            for h in r.hands: keep = np.maximum(keep, .8 * S(-.02, .03, (X - h['W']) @ h['d']) * (np.linalg.norm(X - h['W'], axis=1) < .25))
            keep = np.maximum(keep, .7 * (np.abs(paint.tan_line(r.guy, X) - .5) < .5 - 1e-3))        # (and along the edge of where the sun never got)
            keep = np.maximum(keep, np.maximum(.75 * (parts[1][2](X) < .035), .6 * (r.weights(n, X)[:, r.index['jaw']] > .02)))
        elif not n.startswith(LOOSE):
            if n != 'mouth': X, T = drop(X, T, (skin(X) < -.007) | (r.guy.flesh(X) < -.02))        # (nor what would lie in his mouth)
            over = [f2 for node2, n2, f2, _, _ in parts if node2 == top and n2.startswith(COVERS.get(n, ('-',))) and n2 != n]
            if over: X, T = drop(X, T, np.min([g(X) for g in over], axis=0) < -.004)
        if keep is None: keep = paint.fine(r.guy, node, n, X)
        X, T = thin(X, T, int(count(n, node) * (.88 if dressed else 1)) if not near else NEAR if n == 'skin' else count(n, node) * (1 if n.startswith(LOOSE) else 5), keep)
        for _ in range(3):
            g = sdf.grad(f, X, res * .35); s = f(X)[:, None] / np.maximum((g * g).sum(1, keepdims=True), .15); X = X - g * np.clip(s, -.004, .004)
        N = sdf.grad(f, X, res * .6); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6)
        if n == 'skin':             # (his head and trunk are few triangles: there the light goes by how he turns two centimetres round, and their edges don't show. Not his lips)
            wide = sdf.grad(f, X, .02); wide /= np.maximum(np.linalg.norm(wide, axis=1, keepdims=True), 1e-6); w = (paint.ramp(.05, .02, r.guy.flesh(X)) * paint.ramp(.02, .05, np.abs(r.guy.paper(X))))[:, None]
            N = N * (1 - w) + wide * w; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6)
        deep = SUNK * S(-.004, .014, -r.guy.vest(X))[:, None] * (r.guy.flesh(X) < .02)[:, None] if n == 'skin' else 0        # (under every shirt, or a moving shoulder would come through it)
        W = r.weights(n, X) if n != 'lap' else r.field(X, 0, 0); C = paint.colours(r.guy, node, n, X, N, look); m = material(n, look); split = {node: np.ones(len(T), bool)}      # (which triangles go to which mesh)
        if n == 'skin':
            h = (X[T].mean(1)[:, 2] > r.head_from) | (W[:, trunk].sum(1)[T] > .5).all(1)
            sleeve = np.max([np.min([c(X) for c in tops[top]], axis=0) for top in ('Top_polo', 'Top_jacket')], axis=0) < -.004; bare = sleeve[T].all(1) & (~h | (np.min([np.linalg.norm(X[T].mean(1) - a[0], axis=1) for a in r.A], axis=0) < .23)); split = {'Body_near': ~h & ~bare, 'Bare_near': bare} if near else {'Head': h & ~bare, 'Body': ~h & ~bare, 'Bare': bare}
        for where, pick in split.items():
            u, i = np.unique(T[pick], return_inverse=True); out.setdefault(where, {}).setdefault(m, []).append(((X - N * deep)[u], N[u], C[u], W[u], i.reshape(-1, 3))); tris[where] = tris.get(where, 0) + int(pick.sum())
            for k, Xk, Ck in [] if dressed else tired.stages(r.guy, where, n, X - N * deep, C, skin):       # as he is when he is tired: the same part, painted or moved
                out.setdefault(f'{where}_{k}', {}).setdefault(m, []).append((Xk[u], N[u], Ck[u], W[u], i.reshape(-1, 3)))
    for body, sides, rings, along, h, sd in [] if dressed else [q + z for q in (('Body', 11, 2, 0), ('Body_near', 24, 5, 4)) for z in zip(r.hands, 'LR')]:
        for n in hand.FINGERS:
            at = hand.digit(n, 'rest'); ra = hand.LINKS[n][2]
            for i, bone in enumerate((f'{n}_{sd}', f'{n}_tip_{sd}')):
                P, N, T = hand.link_mesh(at[i], at[i + 1], ra[i] * (1 - .005 * i), ra[i + 1], sides, rings, along); C = paint.finger(n, i, P, N, at[i], at[i + 1])
                if i == 1:              # (his nail: a plate of its own, so that it reads from his own eyes)
                    fine = body.endswith('_near'); q = hand.nail_mesh(at[1], at[2], ra[1] * .995, ra[2], paint.NAIL_UP.get(n, (0, 1, 0)), *((8, 6) if fine else (2, 2)))
                    flip = [np.sign((np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]) * nn[t[:, 0]]).sum()) for p, nn, t in ((P, N, T), q[:3])]
                    T = np.concatenate([T, (q[2] if flip[0] == flip[1] else q[2][:, ::-1]) + len(P)]); P = np.concatenate([P, q[0]]); N = np.concatenate([N, q[1]]); C = np.concatenate([C, paint.nail(q[3])])
                P = h['to'](P); N = N @ h['R']; f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
                if (f * N[T[:, 0]]).sum() < 0: T = T[:, ::-1]
                out[body]['toy'].append((P, N, C, r.only(P, bone), T)); tris[body] += len(T)
    for body in [] if dressed else ('Body', 'Body_near'):           # what is round his wrists: cloth, so it keeps its own colours
        for P, N, C, T in wrists.worn(skin, r.hands, body.endswith('_near')): out[body].setdefault('cloth', []).append((P, N, C, r.weights('band', P), T)); tris[body] += len(T)
    if not dressed:
        for mesh, m, P, N, C, T in tired.beads(r.guy, skin): out.setdefault(mesh, {}).setdefault(m, []).append((P, N, C, r.weights('skin', P.astype(np.float32)), T))
        trunk_and_legs = sdf.union(r.guy.flesh, sdf.union(*[guys.leg_tube(l, r.guy.lr) for l in r.guy.L]), k=.07); P, N, C, T = wrists.briefs(trunk_and_legs, r.guy.flesh.yc)
        for mesh in [q for q in out if q.startswith('Top_undershirt')]: out[mesh]['cloth'].append((P, N, C, r.weights('skin', P), T))      # (under his shirt, which rides up at the back)
        tris['Top_undershirt'] += len(T)
    hand.write_poses(os.path.join(os.path.dirname(OUT), 'hand_poses.tres'))
    for w in out:
        for m, ps in out[w].items():
            o = 0; Ts = []
            for p in ps: Ts.append(p[4] + o); o += len(p[0])
            out[w][m] = tuple(np.concatenate([p[i] for p in ps]) for i in range(4)) + (np.concatenate(Ts),)
    glb.write(path, r.bones, out)
    if dressed: print('BUILT', os.path.basename(path), round(time.time() - t0, 1), 's |', tris, flush=True); return
    most = lambda a: max(v for q, v in tris.items() if q.startswith(a) and not q.endswith('_near'))
    print('BUILT', 'most he can be', tris['Head'] + tris['Body'] + tris['Face'] + most('Hat') + max(tris['Top_undershirt'] + tris['Bare'], most('Top')) + most('Extra'), 'triangles,', len(r.bones), 'bones', round(time.time() - t0, 1), 's |', tris, flush=True)
if __name__ == '__main__': bpy.ops.wm.read_factory_settings(use_empty=True)
if __name__ == '__main__' and 'keepers' not in sys.argv: build()
if __name__ == '__main__': build(keepers.parts, OUT.replace('guy.glb', 'keepers.glb'))
