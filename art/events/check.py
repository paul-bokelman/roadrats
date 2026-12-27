"""Reads the finished .glb files back: python3 check.py"""
import json, struct, os, sys
D = os.path.dirname(os.path.abspath(__file__)) + '/out/'
for f in sorted(x for x in os.listdir(D) if x.endswith('.glb')):
    b = open(D + f, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); A = g['accessors']; t = lambda m: sum(A[p['indices']]['count'] // 3 for p in m['primitives'])
    print(f, sum(t(m) for m in g['meshes']), 'triangles;', 'materials', [m['name'] + ('/' + m['alphaMode'] if 'alphaMode' in m else '') for m in g['materials']], 'images', [i.get('name') for i in g.get('images', [])], 'attributes', sorted({a for m in g['meshes'] for p in m['primitives'] for a in p['attributes']}))
    if g.get('skins'): print('   bones', len(g['skins'][0]['joints'])); print('   animations', {a['name']: (len(a['channels']), sorted({c['target']['path'] for c in a['channels']}), round(max(A[s['input']]['max'][0] for s in a['samplers']), 3)) for a in g['animations']})
    if '-v' in sys.argv or not g.get('skins'): print('   parts', {g['nodes'][i]['name']: t(g['meshes'][g['nodes'][i]['mesh']]) for i in range(len(g['nodes'])) if 'mesh' in g['nodes'][i]})
