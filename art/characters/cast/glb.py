"Writes a skinned .glb: all bones unturned at rest, so that a pose is simply how far something has turned."
import json, struct, numpy as np
def game(P): return np.column_stack([-P[:, 0], P[:, 2], P[:, 1]])      # concept space to the game's: he looks along -Z
def write(path, bones, meshes):
    """bones: [(name, parent, place)]; meshes: {name: {material: (points, normals, colours sRGB 0-255, weights (n, bones), triangles)}}"""
    buf = bytearray(); views, acc = [], []
    def add(a, kind, comp, target=None, norm=False, lim=False):
        while len(buf) % 4: buf.append(0)
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=a.nbytes, **({'target': target} if target else {}))); buf.extend(a.tobytes())
        d = dict(bufferView=len(views) - 1, componentType=comp, count=len(a), type=kind)
        if norm: d['normalized'] = True
        if lim: d['min'], d['max'] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    ix = {b[0]: i for i, b in enumerate(bones)}; at = game(np.array([b[2] for b in bones], float)); nodes = []
    for i, (n, p, _) in enumerate(bones):
        d = dict(name=n, translation=(at[i] - (at[ix[p]] if p else 0)).tolist()); c = [j for j, b in enumerate(bones) if b[1] == n]
        if c: d['children'] = c
        nodes.append(d)
    inv = np.tile(np.eye(4), (len(bones), 1, 1)); inv[:, 3, :3] = -at            # (column-major)
    skin = dict(joints=list(range(len(bones))), inverseBindMatrices=add(inv.astype('<f4').reshape(-1, 16), 'MAT4', 5126), skeleton=0)
    mats, ms, top = [], [], [0]
    for name, parts in meshes.items():
        prims = []
        for m, (P, N, C, W, T) in parts.items():
            if m not in mats: mats.append(m)
            J = np.argsort(-W, axis=1)[:, :4]; w = np.take_along_axis(W, J, 1); w[w < .004] = 0; w /= w.sum(1, keepdims=True); J[w == 0] = 0
            prims.append(dict(material=mats.index(m), indices=add(T.astype('<u4').reshape(-1), 'SCALAR', 5125, 34963), attributes=dict(
                POSITION=add(game(P).astype('<f4'), 'VEC3', 5126, 34962, lim=True), NORMAL=add(game(N).astype('<f4'), 'VEC3', 5126, 34962),
                COLOR_0=add(np.column_stack([C, np.full(len(C), 255)]).astype('u1'), 'VEC4', 5121, 34962, norm=True),
                JOINTS_0=add(J.astype('<u2'), 'VEC4', 5123, 34962), WEIGHTS_0=add(w.astype('<f4'), 'VEC4', 5126, 34962))))
        ms.append(dict(name=name, primitives=prims)); nodes.append(dict(name=name, mesh=len(ms) - 1, skin=0)); top.append(len(nodes) - 1)
    while len(buf) % 4: buf.append(0)
    g = dict(asset=dict(version='2.0', generator='roadrats cast'), scene=0, scenes=[dict(nodes=top)], nodes=nodes, meshes=ms, skins=[skin], accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(buf))],
             materials=[dict(name=m, pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0)) for m in mats])
    j = json.dumps(g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4)
    open(path, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(buf)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(buf), 0x004E4942) + bytes(buf))
