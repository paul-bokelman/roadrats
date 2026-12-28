"""Writes out/bridge_kit.glb, wreck.glb, tumbleweed.glb, dust_devil.glb (and its pictures), debris.glb. The cows: export_cow.py."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *; import bridge, loose, dust
V = dict(export_animations=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False)
reset(); P = bridge.pieces(bridge.KIT); export('bridge_kit.glb', list(P.values()), **V)
import json; json.dump([dict(part=n, bay=b, transform=[[round(M[r][c], 4) for c in range(4)] for r in range(3)]) for n, M, b in bridge.layout(32.6)], open(OUT + '/bridge_32m.json', 'w'))
if 'bridge' in ARGS: sys.exit()                 # (blender -b --factory-startup -P export.py -- bridge: only the bridge)
for f, w in (('wreck', ('wreck',)), ('tumbleweed', ('tumbleweed',)), ('debris', ('hat', 'newspaper'))):
    reset(); P = loose.build(w)
    if f == 'debris': P.update(bridge.pieces({'plank': bridge.KIT['plank_half_l']}))
    export(f + '.glb', list(P.values()), **V)
reset(); P = dust.build(True)
export('dust_devil.glb', list(P.values()), export_image_format='AUTO', **V)
for f in sorted(os.listdir(OUT)): print('OUT', f, os.path.getsize(f'{OUT}/{f}') // 1024, 'KB')
