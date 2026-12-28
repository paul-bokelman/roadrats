"""The farm trailer: a flat deck, an iron ring at each corner. Its origin is on the ground under the middle of the deck; the eye of its drawbar is EYE."""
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
    def rail(s):                                                                       # the painted beam down each side: the left one took a knock and is bent out and down behind the wheels; chips to the primer and to rust
        if s < 0: P = [box((s*(W-.01), -1.075, DECK-.105), (.075, 1.60, .13), 'paint_main', .02, (-.030, 0, s*.006), seg=2), box((s*(W-.018), .775, DECK-.105), (.075, 2.20, .13), 'paint_main', .02, (.022, 0, -s*.008), seg=2), box((s*(W-.006), -.30, DECK-.125), (.088, .06, .15), 'steel_rust', .012)]      # the right one sags in the middle, where it was mended with a strap of iron
        else: P = [box((W-.012, -.62, DECK-.10), (.075, L-1.20, .13), 'paint_main', .02, (0, 0, -.006), seg=2), box((W+.028, 1.235, DECK-.118), (.075, 1.30, .13), 'paint_main', .02, (-.030, 0, -.062), seg=2), box((W-.005, .60, DECK-.10), (.085, .07, .14), 'steel_rust', .012, (0, 0, -.03))]
        t = bvh(P)
        for i in range(12):
            y = rnd.uniform(-L/2+.1, L/2-.1); P.append(decal(t, (s*3, y, DECK-.105+rnd.uniform(-.03, .03)), (-s, 0, 0), (0, 1, 0), blob(rnd.uniform(.04, .16), rnd.uniform(.018, .045), 70+i+int(s)), 'cloth_rust' if i % 3 else 'cloth_primer', 2))
        return [p for p in P if p]
    K = []; ws = [rnd.uniform(.13, .29) for _ in range(17)]; k = L/sum(ws); ws = [w*k for w in ws]; y = -L/2
    for i, pw in enumerate(ws):                                                        # boards across: no two as wide, their ends where the saw happened to fall, one short, one sprung
        y += pw; yc = y-pw/2; m = 'wood_new' if i == 6 else 'wood_paint' if i in (2, 12) else 'wood_old'; w = 2*W+rnd.uniform(-.17, .07); x = rnd.uniform(-.045, .045)
        if i == 14: K.append(board((-.24, yc, DECK-.035), (2*W-.52, pw-.014, .07), m, (0, 0, .012), .92, seg=1, wob=.004)); continue
        lift = (0, .016, rnd.uniform(-.008, .008)) if i == 9 else (0, rnd.uniform(-.004, .004), rnd.uniform(-.009, .009))
        K.append(board((x+(.012 if i == 9 else 0), yc, DECK-.035+(.010 if i == 9 else 0)), (w, pw-.014, .07), m, lift, rnd.uniform(.80, 1.10), seg=1, wob=.005))
        for s in (1, -1):
            if not (i == 9 and s > 0): K.append(nail((s*.62+rnd.uniform(-.02, .02), yc+rnd.uniform(-.02, .02), DECK-.001), (0, 0, 1), .016, .005))
    for s in (1, -1):
        K += [box((s*.62, 0, DECK-.13), (.10, L-.04, .12), 'steel_rust', .014), ]+rail(s)
        K.append(box((s*.62, .35, .60), (.09, 1.15, .07), 'steel_frame', .02)); K.append(box((s*.62, .35, .74), (.07, .14, .24), 'steel_frame', .01))
        K.append(lathe([(.062, 0), (.062, .018), (.046, .038), (0, .048)], 14, (s*.92, L/2+.012, DECK-.20), (0, 1, 0), ['eye_red' if s > 0 else 'eye_amber', 'steel'], [1, 0, 0])); K.append(box((s*.92, L/2-.04, DECK-.20), (.16, .09, .16), 'steel_frame', .016))
    add('taillight_glow', [lathe([(.048, .037), (.032, .046), (0, .051)], 10, (s*.92, L/2+.012, DECK-.20), (0, 1, 0), 'glow_red') for s in (1, -1)], (0, L/2, DECK-.20))      # shown, faint, when the truck's lamp is lit
    for y in (-L/2+.03, -.9, .35, 1.2, L/2-.03): K.append(box((0, y, DECK-.12), (2.2, .07, .09), 'steel_rust', .012))
    for y in AXLES: K.append(tube([(-.86, y, R_WHEEL), (.86, y, R_WHEEL)], .045, 'steel_frame', 8))
    for s in (1, -1):                                                                  # bare hubs, for when a wheel is gone; pockets for stakes long gone, two stubs left
        for a in AXLES:
            K.append(lathe([(0, 0), (.13, 0), (.145, .02), (.145, .13), (.09, .16), (0, .16)], 10, (s*.80, a, R_WHEEL), (s, 0, 0), 'steel_rust'))
            for i in range(5): t = i*2*math.pi/5+.3; K.append(tube([(s*.95, a+.06*math.cos(t), R_WHEEL+.06*math.sin(t)), (s*.99, a+.06*math.cos(t), R_WHEEL+.06*math.sin(t))], .011, 'steel', 4))
        for i, y in enumerate((-1.05, -.35, .35, 1.05)):
            K.append(box((s*(W+.055), y, DECK-.09), (.07, .11, .15), 'steel_rust', .012))
            if (s, i) in ((1, 3), (-1, 0)): K.append(board((s*(W+.055), y, DECK+.02+.06*i/3), (.05, .075, .26+.12*i/3), 'wood_old', (.05*s, .04, 0), .9, 1, .006))
    th = .13; rx, rz = Vector((-math.cos(th), 0, math.sin(th))), Vector((math.sin(th), 0, math.cos(th))); so = Vector((.34, L/2+.03, DECK-.265))      # what somebody thought would help
    K.append(board(so, (.92, .034, .26), 'wood_cream', (0, -th, 0), 1, 1, .006)); K.append(words('FRAGILE', .17, 'toy_red', so+Vector((0, .018, 0)), rx, rz, None, .004, .95, .003, 1.0, 0, 3)); K.append(nail(so+rx*-.36+rz*.07+Vector((0, .018, 0)), (0, 1, 0), .022, .012))
    add('deck', K)
    # an iron ring at each corner, for the ropes
    S = []; A = {}
    for i, (sx, sy) in enumerate(((1, -1), (-1, -1), (1, 1), (-1, 1))):
        p = Vector((sx*.95, sy*1.55, DECK)); out = Vector((sx, sy*.8, 0)).normalized(); side = Vector((-out.y, out.x, 0)); A[f'anchor_{i+1}'] = p+Vector((0, 0, .06)); lay = rnd.uniform(.5, 1.0)
        S.append(box(p+Vector((0, 0, .012)), (.24, .24, .028), 'steel', .010, (0, 0, math.atan2(out.y, out.x)+.785+rnd.uniform(-.2, .2)), seg=1))
        S.append(tube([p+side*(.05*math.cos(t))+Vector((0, 0, .02+.05*abs(math.sin(t)))) for t in [j*math.pi/6 for j in range(7)]], .020, 'steel', 5))
        c = p+Vector((0, 0, .035)); u = (out*math.sin(lay)+Vector((0, 0, math.cos(lay)))).normalized(); S.append(tube([c+u*.10+(u*math.cos(t)+side*math.sin(t))*.10 for t in [j*math.pi/7 for j in range(14)]], .024, 'steel_rust', 6, True))
    add('rings', S)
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
    for s in (1, -1):                                                                  # where the tiger's straps went; still here until nothing asks for them
        for k, y in (('F', -.30), ('B', .42)): A[f"strap_{'L' if s > 0 else 'R'}{k}"] = Vector((s*.86, y, DECK+.05))
    empty('eye', e, root); empty('cage', (0, 0, DECK), root)
    for k, p in A.items(): empty(k, p, root)
    return root, parts

def straw(at, r, n, rnd, up=.35):
    out = []
    for i in range(n):
        a, q = rnd.uniform(0, 6.28), r*rnd.random()**.6; p = Vector(at)+Vector((q*math.cos(a), q*math.sin(a), .010+.05*(1-q/r)*rnd.random())); b = rnd.uniform(0, 6.28); l = rnd.uniform(.07, .15); d = Vector((math.cos(b), math.sin(b), rnd.uniform(-.05, up)*(1-q/r)))*l
        out.append(tube([p-d*.5, p+Vector((0, 0, .012)), p+d*.5], .0085, 'cloth_hay' if i % 3 else 'cloth_hay_dark', 3))
    return out
