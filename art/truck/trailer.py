"""The farm trailer. Its origin is on the ground under the middle of the deck; the eye of its drawbar is EYE."""
import bpy, math, random
from mathutils import Vector, Matrix
from kit import *
from truck import board, nail, wheel, broken
DECK, L, W = 1.00, 3.70, 1.15           # floor's top, length, half the width
EYE = Vector((0, -(L/2+1.35), .55)); R_WHEEL, AXLES, X = .42, (-.10, .80), .98
NOSE = Vector((.57, -(L/2+.28), .45)); NOSE_R, NOSE_DROP = .15, .30     # the nose wheel's middle, wound up; standing it is NOSE_DROP lower
def build():
    rnd = random.Random(11); parts = {}; root = link(bpy.data.objects.new('trailer', None)); bpy.context.view_layer.update()
    def add(name, objs, pivot=(0, 0, 0), parent=root, basis=None): parts[name] = join(name, objs, pivot, parent, basis); return parts[name]
    K = []; n = 18; pw = L/n
    for i in range(n):                                                                 # boards across, their ends uneven
        y = -L/2+pw*(i+.5); m = 'wood_new' if i == 6 else 'wood_paint' if i == 13 else 'wood_old'; w = 2*W+rnd.uniform(-.05, .02)
        if i == 16: K.append(board((-.20, y, DECK-.035), (2*W-.40, pw-.014, .07), m, seg=1, wob=.004, tint=.92)); continue
        K.append(board((rnd.uniform(-.012, .012), y, DECK-.035), (w, pw-.014, .07), m, (0, 0, rnd.uniform(-.004, .004)), rnd.uniform(.84, 1.08), seg=1, wob=.004))
        for s in (1, -1): K.append(nail((s*.62, y, DECK-.001), (0, 0, 1), .016, .005))
    for s in (1, -1):
        K += [box((s*.62, 0, DECK-.13), (.10, L-.04, .12), 'steel_rust', .014), box((s*(W-.02), 0, DECK-.115), (.05, L, .09), 'steel_rust', .012)]
        K.append(box((s*.62, .35, .60), (.09, 1.15, .07), 'steel_frame', .02)); K.append(box((s*.62, .35, .74), (.07, .14, .24), 'steel_frame', .01))
        K.append(lathe([(.062, 0), (.062, .018), (.046, .038), (0, .048)], 14, (s*.92, L/2+.012, DECK-.20), (0, 1, 0), ['eye_red' if s > 0 else 'eye_amber', 'steel'], [1, 0, 0])); K.append(box((s*.92, L/2-.04, DECK-.20), (.16, .09, .16), 'steel_frame', .016))
    for y in (-L/2+.03, -.9, .35, 1.2, L/2-.03): K.append(box((0, y, DECK-.12), (2.2, .07, .09), 'steel_rust', .012))
    for y in AXLES: K.append(tube([(-.86, y, R_WHEEL), (.86, y, R_WHEEL)], .045, 'steel_frame', 8))
    K.append(box((-.30, L/2+.018, DECK-.12), (.32, .014, .13), 'paint_second', .008, (0, .09, 0)))
    add('deck', K)
    # low sides: four stakes, one board; the far one has come loose at the back
    for s, nm in ((1, 'side_L'), (-1, 'side_R')):
        S = []; q = [-L/2+.10+(L-.20)*i/3 for i in range(4)]
        for i, y in enumerate(q): S.append(box((s*(W+.030), y, DECK+.13), (.065, .085, .60), 'steel_rust' if not (s < 0 and i == 1) else 'wood_new', .013, seg=2))
        S.append(board((s*(W-.028), (q[0]+q[2])/2+.02, DECK+.31), (.042, q[2]-q[0]+.16, .17), 'wood_old', (.004, 0, 0), .95)); S.append(board((s*(W-.028), (q[2]+q[3])/2+.08, DECK+(.31 if s > 0 else .26)), (.042, q[3]-q[2]-.03, .165), 'wood_cream' if s > 0 else 'wood_old', (0 if s > 0 else -.085, 0, 0), 1))
        for y in q:
            for dz in (.27, .35): S.append(nail((s*(W-.05), y, DECK+dz), (-s, 0, 0)))
        add(nm, S, (s*W, 0, DECK))
    # drawbar: two bars to one ring
    e = EYE; f = -L/2; D = []
    for s in (1, -1): D.append(tube(smooth_path([(s*.62, f+.35, DECK-.15), (s*.60, f-.02, DECK-.24), (s*.34, f-.55, .60), (s*.045, e.y+.22, .55)], 2), .048, 'steel_rust', 7, flat=1.0))
    D += [tube([(0, f+.2, DECK-.22), (0, f-.35, .62), (0, e.y+.16, .55)], .040, 'steel_rust', 8), box((0, e.y+.20, .55), (.17, .20, .11), 'steel', .025, seg=2), box((0, f-.56, .615), (.72, .07, .07), 'steel_rust', .014)]
    D.append(tube([e+Vector((.072*math.cos(t), .072*math.sin(t), 0)) for t in [i*math.pi/8 for i in range(16)]], .028, 'steel', 8, True))
    D += [tube([(.44, f-.28, .92), (.44, f-.28, .50)], .040, 'steel', 10), tube([(.44, f-.28, .53), (.44, f-.28, .495)], .050, 'steel_rust', 10), box((.44, f-.28, .72), (.13, .11, .16), 'steel_rust', .02, seg=2), tube([(.44, f-.28, .90), (.54, f-.28, .92), (.54, f-.28, 1.0)], .015, 'steel', 6)]
    add('drawbar', D, e)
    # the nose wheel on its jack: the leg slides in the sleeve, the wheel turns on the leg's stub
    c = NOSE; add('nose_leg', [tube([(.44, c.y, c.z+.45), (.44, c.y, c.z+.10), (.436, c.y+.012, c.z+.03), (.440, c.y+.006, c.z-.012)], .026, 'steel', 10), tube([(.425, c.y, c.z), (c.x+.056, c.y, c.z)], .017, 'steel_rust', 8), box((.444, c.y, c.z+.012), (.052, .085, .10), 'steel_rust', .014, (.06, 0, 0), seg=2)], c)
    r = NOSE_R; h = .045; ax = Vector((1, .035, .05)); P = [lathe([(r*.60, -h*.80), (r*.80, -h), (r*.94, -h*.82), (r, -h*.35), (r, h*.35), (r*.94, h*.82), (r*.80, h), (r*.60, h*.80)], 20, c, ax, 'rubber_tyre')]      # it sits a little crooked on its hub, so it wobbles
    P += [lathe([(0, -h*.62), (r*.30, -h*.62), (r*.62, -h*.84), (r*.66, -h*.70)], 18, c, ax, 'paint_second'), lathe([(r*.66, h*.70), (r*.62, h*.84), (r*.52, h*.66), (r*.30, h*.45), (0, h*.45)], 18, c, ax, 'paint_second'), lathe([(.036, -.050), (.036, .036), (.026, .050), (0, .052)], 10, c, (1, 0, 0), 'steel_rust')]
    q = ax.normalized(); u = q.orthogonal().normalized(); v = q.cross(u)
    for i in range(4): t = i*math.pi/2+.4; P.append(lathe([(.011, 0), (.011, .010), (0, .014)], 6, c+(u*math.cos(t)+v*math.sin(t))*r*.40+q*h*.52, q, 'steel_rust'))
    add('nose_wheel', P, c)
    # the box on it: the stepping stone
    by, bz, bh = f-.53, .665, .20; T = [box((0, by, bz+bh/2), (.72, .50, bh), 'paint_odd', .028, seg=2), box((0, by-.258, bz+bh-.03), (.10, .02, .09), 'chrome', .01)]
    for s in (1, -1): T.append(box((s*.24, by-.004, bz+bh/2), (.045, .512, bh+.004), 'steel_rust', .008))
    add('toolbox', T, (0, by, bz)); lid = [box((0, by, bz+bh+.022), (.76, .54, .046), 'paint_odd', .020, seg=2)]
    for i in range(5): lid.append(box((-.26+i*.13, by, bz+bh+.047), (.040, .44, .012), 'rubber', 0))
    add('toolbox_lid', lid, (0, by+.26, bz+bh))
    # safety chain, slack; from the drawbar to the truck's beam
    add('safety_chain', chain([(.10, e.y+.30, .53), (.20, e.y+.08, .36), (.30, e.y-.19, .56)], .085, .013, .031), (.10, e.y+.30, .53))
    for nm, x, y, a in (('wheel_FL', X, AXLES[0], dict(rim='paint_main', wall='paint_second', cap='chrome')), ('wheel_FR', -X, AXLES[0], dict(rim='paint_odd', wall=None, cap=None)), ('wheel_RL', X, AXLES[1], dict(rim='steel_rust', wall=None, cap=None)), ('wheel_RR', -X, AXLES[1], dict(rim='paint_second', wall='paint_second', cap=None))):
        parts[nm] = wheel(nm, (x, y, R_WHEEL), 1 if x > 0 else -1, root, r=R_WHEEL, w=.25, lugs=8, seg=20, **a)
    # strap rings, two a side
    S = []; A = {}
    for s in (1, -1):
        for k, y in (('F', -.30), ('B', .42)):
            p = Vector((s*.86, y, DECK)); A[f"strap_{'L' if s > 0 else 'R'}{k}"] = p+Vector((0, 0, .05)); S.append(box(p+Vector((0, 0, .010)), (.15, .13, .022), 'steel', .008)); S.append(tube([p+Vector((0, .055*math.cos(t), .050+.050*math.sin(t))) for t in [i*math.pi/5 for i in range(10)]], .017, 'steel', 4, True))
    add('strap_rings', S)
    # a little hay left in the corners
    S = []
    for cx, cy, r, c in ((.80, 1.45, .26, 18), (-.86, -1.35, .22, 14), (.72, -1.55, .16, 7)): S += straw((cx, cy, DECK), r, c, rnd)
    add('hay_left', S)
    empty('eye', e, root); empty('cage', (0, 0, DECK), root)
    for k, p in A.items(): empty(k, p, root)
    return root, parts

def straw(at, r, n, rnd, up=.35):
    out = []
    for i in range(n):
        a, q = rnd.uniform(0, 6.28), r*rnd.random()**.6; p = Vector(at)+Vector((q*math.cos(a), q*math.sin(a), .010+.05*(1-q/r)*rnd.random())); b = rnd.uniform(0, 6.28); l = rnd.uniform(.07, .15); d = Vector((math.cos(b), math.sin(b), rnd.uniform(-.05, up)*(1-q/r)))*l
        out.append(tube([p-d*.5, p+Vector((0, 0, .012)), p+d*.5], .0085, 'cloth_hay' if i % 3 else 'cloth_hay_dark', 3))
    return out
