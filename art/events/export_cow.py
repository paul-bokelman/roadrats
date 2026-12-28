"""Writes out/cow.glb, cow_far.glb and the coats (out/tex). blender -b --factory-startup -P export_cow.py"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *; import cow, json
STEPS = 20       # keys in one gallop, 30 a second: 0.67 s a stride
for far in (False, True):
    reset(); rig, o, _ = cow.build(far, tuple(cow.COATS)); bpy.context.scene.render.fps = 30; rig.animation_data_create()
    for n in (*cow.POSES, 'gallop'):
        act = bpy.data.actions.new(n); rig.animation_data.action = act
        for f in range(STEPS + 1) if n == 'gallop' else (0, 1):
            cow.pose(rig, n, (f / STEPS) % 1)
            for b in rig.pose.bones:
                b.keyframe_insert('rotation_quaternion', frame=f)
                if b.name == 'root': b.keyframe_insert('location', frame=f)
        rig.animation_data.action = None; t = rig.animation_data.nla_tracks.new(); t.name = n; t.strips.new(n, 0, act); t.mute = True
    for b in rig.pose.bones: b.rotation_quaternion = (1, 0, 0, 0); b.location = (0, 0, 0)
    export('cow_far.glb' if far else 'cow.glb', [rig, o], export_animations=True, export_animation_mode='NLA_TRACKS', export_skins=True, export_image_format='AUTO')
    v = verts_of(o); print('SIZE', o.name, 'bones', len(rig.data.bones), 'x', v[:, 0].min().round(2), v[:, 0].max().round(2), 'forward', (-v[:, 1]).min().round(2), (-v[:, 1]).max().round(2), 'up', v[:, 2].max().round(2))
import struct
def strip(path):
    """Keeps only what the poses use, so the game can scale bones itself (calves, short horns): turns for every bone but the horns, a place for the root."""
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n])
    for a in g['animations']:
        name = lambda c: g['nodes'][c['target']['node']]['name']          # (no pose touches the horns: the game turns them, skeleton by skeleton)
        a['channels'] = [c for c in a['channels'] if (c['target']['path'] == 'rotation' and not name(c).startswith('horn')) or (c['target']['path'] == 'translation' and name(c) == 'root')]
        used = sorted({c['sampler'] for c in a['channels']}); a['samplers'] = [a['samplers'][i] for i in used]
        for c in a['channels']: c['sampler'] = used.index(c['sampler'])
    j = json.dumps(g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4); rest = b[20 + n:]; open(path, 'wb').write(b[:8] + struct.pack('<I', 20 + len(j) + len(rest)) + struct.pack('<I', len(j)) + b[16:20] + j + rest)
for f in ('cow', 'cow_far'): strip(f'{OUT}/{f}.glb')
