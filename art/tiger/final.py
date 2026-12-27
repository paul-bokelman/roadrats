"""Everything for the review: blender -b -P final.py -- main|eyes|turn. Writes renders/final and out/*.glb"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import studio, tiger, cage, head
from mathutils import Vector
what = sys.argv[sys.argv.index('--') + 1]; OUT = HERE + '/renders/final/'; os.makedirs(OUT, exist_ok=True)
def show(objs, on):
    for o in objs: o.hide_render = not on
def turnaround():
    """The tiger in its cage, all the way round (the old red cage: the tiger alone)."""
    inside = cage.CAGE != 'old'; show(cs, inside); tiger.pose(rig, 'cage' if inside else 'stand'); at = A(0, .07, cage.FL) if inside else A(0, -.26, 0)
    for i in range(36):
        a = math.radians(-30 - i * 10); rig.rotation_euler = (0, 0, a); rig.location = Vector(rotz(math.degrees(a)) @ at)
        if inside: c['Cage'].rotation_euler = (0, 0, a)
        studio.shot(f'{OUT}turn_{i:02d}.jpg', (0, -4.1, 1.45) if inside else (0, -3.6, 1.15), (0, 0, .62 if inside else .50), 43, (1200, 750))
    c['Cage'].rotation_euler = (0, 0, 0); show(cs, False)
if what == 'eyes':   # every eye design: calm and angry, front and three-quarter, and through the bars. "eyes 2" for one
    for v in (sys.argv[sys.argv.index('--') + 2:] or head.FACES):
        reset(); rig, ms = tiger.build(v, 2048); c = cage.build(1024); show(c.values(), False); studio.studio(samples=96)
        for p, z in (('stand', .775), ('angry', .665)):
            tiger.pose(rig, p); studio.shot(f'{OUT}eye{v}_{p}_front.jpg', (0, -2.6, z + .04), (0, -.62, z), 15, (900, 800)); studio.shot(f'{OUT}eye{v}_{p}_34.jpg', (.95, -2.35, z + .16), (0, -.60, z - .02), 16.5, (900, 800))
        show(c.values(), True); rig.location = (0, .07, cage.FL); tiger.pose(rig, 'cage'); studio.shot(f'{OUT}eye{v}_cage.jpg', (-.50, -2.40, 1.28), (.03, -.45, .76), 27, (900, 1600))
    sys.exit()
reset(); rig, ms = tiger.build(); c = cage.build(4096); cs = list(c.values()); print('TRIS', sum(map(tris, ms)), sum(map(tris, cs)))
if what == 'turn': studio.studio(samples=128); turnaround(); sys.exit()
# ---- export ----
def export(path, objs, **k):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_image_format='AUTO', **k)
export(HERE + '/out/cage.glb', cs + [o for o in bpy.data.objects if o.name.startswith('Strap')], export_animations=False)   # Strap: cages A and B only
rig.animation_data_create()
for n in ('stand', 'cage', 'lie', 'angry', 'angry_cage'):
    act = bpy.data.actions.new(n); rig.animation_data.action = act; tiger.pose(rig, n)
    for b in rig.pose.bones:
        for f in (1, 2): b.keyframe_insert('rotation_quaternion', frame=f)
        if b.name == 'root':
            for f in (1, 2): b.keyframe_insert('location', frame=f)
    rig.animation_data.action = None; t = rig.animation_data.nla_tracks.new(); t.name = n; t.strips.new(n, 1, act); t.mute = True
for m in ms:
    if m.data.shape_keys: m.data.shape_keys.key_blocks['Snarl'].value = 0
for b in rig.pose.bones: b.rotation_quaternion = (1, 0, 0, 0); b.location = (0, 0, 0)
export(HERE + '/out/tiger.glb', [rig] + ms, export_animations=True, export_animation_mode='NLA_TRACKS', export_morph=True, export_skins=True)
# ---- pictures ----
studio.studio(samples=128); big = (1920, 1200); S = lambda n, e, at, f, sz=big: studio.shot(OUT + n + '.jpg', e, at, f, sz)
show(cs, False); tiger.pose(rig, 'stand'); S('stand', (2.3, -2.9, 1.15), (0, .12, .50), 36)
turnaround()
rig.rotation_euler = (0, 0, 0); rig.location = (0, 0, 0)
tiger.pose(rig, 'lie'); S('lie', (1.6, -2.7, 1.05), (0, .05, .33), 34); tiger.pose(rig, 'angry'); S('angry', (1.5, -2.75, .85), (0, .02, .50), 38)
show(cs, True); show(ms, False); S('cage', (2.1, -3.2, 1.75), (-.10, -.25, .56), 43)
cage.open_door(c, 100, .10, 112); S('cage_open', (-2.0, -3.9, 1.95), (.28, -.35, .70), 48); cage.open_door(c)
show(ms, True); rig.location = (0, .07, cage.FL); tiger.pose(rig, 'cage')
new = cage.CAGE != 'old'
S('hero', *(((1.95, -3.35, 1.55), (.04, -.12, .57), 41) if new else ((1.62, -3.35, 1.50), (-.16, -.25, .57), 42))); S('in_side', (4.0, -.1, 1.15), (0, 0, .65), 36); S('in_above', (1.0, -.65, 3.2), (.0, .02, .5), 53); S('in_eye', *(((-.12, -2.10, 1.135), (.02, -.60, .80), 44) if new else ((-.62, -2.25, 1.65), (.05, -.45, .55), 62)))   # a player's eyes are 1.135 m up
tiger.pose(rig, 'lie'); S('in_lie', (1.5, -3.3, 1.45), (-.16, -.25, .57), 42); tiger.pose(rig, 'angry_cage')
if new: import cage_ab; cage_ab.move(c, door=5, rack=1, rattle=7); rig.location = (.03, .015, cage.FL)
S('in_angry', (.75, -3.3, 1.15), (-.06, -.35, .60), 43)
