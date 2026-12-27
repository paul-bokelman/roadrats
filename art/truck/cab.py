"""The cab, the one part kept from the first truck: built in that truck's sizes, then enlarged by GROW."""
import math
from mathutils import Vector, Matrix
from kit import *

GROW = Matrix.Translation((0, -1.0, .62)) @ Matrix.Diagonal((1.12, 1.06, 1.10, 1)) @ Matrix.Translation((0, .62, -.58))
def big(p): return GROW @ Vector(p)

#          z     half-w  front   back
LEVELS = [(.58, .800, -1.90, -.68), (.76, .872, -1.955, -.635), (1.40, .892, -1.965, -.62),
          (1.50, .872, -1.94, -.63), (1.59, .860, -1.89, -.635), (1.93, .808, -1.70, -.66), (2.03, .788, -1.645, -.675),
          (2.15, .752, -1.565, -.71)]
def cab_cols(w, f, b):
    m = (f+b)/2; ds, de = f+.27, b-.19
    return [(0, f-.035), (.03, f-.035), (.11, f-.033), (w*.70, f+.012), (w*.80, f+.035), (w*.945, f+.13), (w, ds),
            (w+.004, ds+.09), (w+.012, m+.02), (w+.004, de-.08), (w, de), (w*.965, b-.045), (w*.84, b), (.50, b+.005), (.44, b+.006), (0, b+.008)]
def ring(half):
    return [Vector(p) for p in half]+[Vector((-p[0], p[1], p[2])) for p in half[-2:0:-1]]

def cab():
    rows = [ring([(x, y, z) for x, y in cab_cols(w, f, b)]) for z, w, f, b in LEVELS]
    top = rows[-1]; mid = Vector((0, -1.13, 0))
    for s, z in ((.90, 2.225), (.66, 2.285), (.33, 2.315)):
        rows.append([Vector(((v.x)*s, mid.y+(v.y-mid.y)*s, z)) for v in top])
    n = len(top); seg = lambda c: min(c, n-1-c)
    def hole(r, c):
        s = seg(c)
        if 1 <= s <= 3 and 3 <= r <= 5: return True                 # windscreen
        if 13 <= s <= 14 and 3 <= r <= 5: return True               # back window
        return 6 <= s <= 9 and 1 <= r <= 5                          # doorway
    o = grid(rows, ['paint_main', 'paint_second', 'paint_inside', 'paint_inside'], lambda r, c: 1 if r >= 2 else 0, hole, True, Vector((0, mid.y, 2.325)))
    return worn(thin_inside(sub(o, 1, .045, -1, 2), 2, .24))

def door(side):
    rows = []
    at = lambda z: next(tuple(p+(q-p)*(z-a[0])/(b[0]-a[0]) for p, q in zip(a, b)) for a, b in zip(LEVELS, LEVELS[1:]) if a[0] <= z <= b[0])
    for z, w, f, b in map(at, (.76, 1.08, 1.40, 1.49, 1.56, 1.88, 1.96, 2.03)):
        c = cab_cols(w, f, b); ds, de = c[6][1]+.011, c[10][1]-.011
        ys = [ds, ds+.10, ds+.20, (ds+de)/2, de-.19, de-.10, de]
        zz = z+(.011 if z < .8 else -.011 if z > 2 else 0)
        rows.append([Vector((side*(w+(.008 if 0 < i < 6 else .002)), y, zz)) for i, y in enumerate(ys)])
    hole = lambda r, c: 1 <= c <= 4 and 3 <= r <= 5
    # keep a frame round the window: the hole starts one row above the belt
    o = grid(rows, ['paint_main', 'paint_second', 'paint_inside', 'paint_inside'], lambda r, c: 1 if r >= 2 else 0, hole)
    if (sum((p.normal.x for p in o.data.polygons))*side) < 0: o.data.flip_normals()
    return worn(thin_inside(sub(o, 1, .045, -1, 2), 2, .24))

def parts():
    """What belongs to the cab's body, in the first truck's sizes; also the panes."""
    B = []; shell = cab(); B.append(shell); tree = bvh([shell])
    move_near(shell, (.55, -.95, 2.28), .26, (0, 0, -.035))
    # belt moulding round the cab
    ctr = Vector((0, -1.25, 1.43))
    def belt(a0, a1, n):
        out = []
        for i in range(n+1):
            a = math.radians(a0+(a1-a0)*i/n); d = Vector((math.sin(a), math.cos(a), 0)); h, _, _, _ = tree.ray_cast(ctr+d*3, -d); out.append(h+d*.004)
        return out
    B += [tube(belt(63, -63, 14), .016, 'chrome', 6)]+[tube(belt(s*118, s*139, 4), .016, 'chrome', 6) for s in (1, -1)]
    for o, d, r, w, h, sd, m in (((2, -.72, .74), (-1, .0, 0), (0, 1, 0), .05, .06, 31, 'cloth_rust'), ((1.2, -.75, 3), (-.32, 0, -1), (0, 1, 0), .10, .05, 32, 'cloth_primer'), ((-.95, -1.45, 3), (.18, 0, -1), (0, 1, 0), .10, .06, 33, 'cloth_primer'), ((-.52, .5, 1.9), (0, -1, 0), (1, 0, 0), .10, .05, 34, 'cloth_primer')):
        B.append(decal(tree, o, d, r, blob(w, h, sd), m))
    # door seals, so no daylight shows round the doors from the seats
    def at(z): return next(tuple(p+(q-p)*(z-a[0])/(b[0]-a[0]) for p, q in zip(a, b)) for a, b in zip(LEVELS, LEVELS[1:]) if a[0] <= z <= b[0])
    zs = (.80, 1.10, 1.42, 1.70, 1.96); ln = []
    for z in zs: q = at(z); ln.append((q[1]-.050, q[2]+.27+.012, z))
    ln += [(at(2.02)[1]-.05, at(2.02)[2]+.36, 2.02), (at(2.02)[1]-.05, at(2.02)[3]-.28, 2.02)]
    for z in zs[::-1]: q = at(z); ln.append((q[1]-.050, q[3]-.19-.012, z))
    ln += [(at(.76)[1]-.05, -.93, .765), (at(.76)[1]-.05, -1.58, .765)]
    for s in (1, -1): B.append(tube([(s*x, y, z) for x, y, z in ln], .026, 'rubber', 4, True))
    # rubber round the glass
    def rim(pts, r=.02, mat='rubber'): return tube(smooth_path(pts, 2, True), r, mat, 5, True)
    ws = []
    def around(tree, plane_pts, d, lift):
        out = []
        for p in plane_pts:
            h, n, _, _ = tree.ray_cast(Vector(p), Vector(d)); out.append((h if h else Vector(p))-Vector(d)*lift)
        return out
    wz = lambda z: -1.94+(z-1.5)*(.295/.53)
    for s in (1, -1):
        c = [(.035, 1.525), (.09, 1.505), (.35, 1.505), (.59, 1.505), (.672, 1.545), (.678, 1.72), (.652, 1.965), (.59, 2.028), (.35, 2.022), (.09, 2.022), (.035, 1.99), (.035, 1.76)]
        P = [(s*x, wz(z)-.03+.07*(x/.7)**2.4, z) for x, z in c]
        B.append(rim(P, .025)); ws.append(mesh([Vector(p)+Vector((0, .02, 0)) for p in P], [tuple(range(len(P)))], 'glass', fix=False))
    P = [(x, -.640-(z-1.5)*.08, z) for x, z in [(.49, 1.56), (.43, 1.512), (0, 1.508), (-.43, 1.512), (-.49, 1.56), (-.49, 1.96), (-.43, 2.012), (0, 2.018), (.43, 2.012), (.49, 1.96)]]
    B.append(rim(P, .02))
    # sun visor, an eyebrow over the glass
    vis = []
    for t, (dz, dy) in enumerate(((0, .03), (.012, -.07), (-.022, -.17), (-.07, -.245))):
        vis.append([Vector((x*(1+.03*t), -1.60+dy+.13*abs(x/.72)**2.6, 2.115+dz-.035*abs(x/.72)**2.5)) for x in (-.74, -.62, 0, .62, .74)])
    v = grid(vis, 'paint_odd');
    if sum(p.normal.z for p in v.data.polygons) < 0: v.data.flip_normals()
    B.append(sub(v, 1, .026))
    for s in (1, -1):                                                                  # wipers
        B.append(tube([(s*.14, -2.00, 1.50), (s*.29, -1.945, 1.615), (s*.40, -1.905, 1.70)], .012, 'toy_ink', 6))
        B.append(tube([(s*.23, -1.932, 1.665), (s*.40, -1.888, 1.71), (s*.57, -1.835, 1.755)], .016, 'toy_ink', 6))
        B.append(lathe([(.03, 0), (.03, .03), (0, .036)], 8, (s*.14, -1.985, 1.50), (0, -1, .7), 'steel'))
    # seat, dash, controls
    for s, m in ((1, 'cloth_seat'), (-1, 'cloth_seat')):
        B.append(box((s*.375, -1.02, .93), (.73, .56, .20), m, .065, (.05, 0, 0), seg=2))
        B.append(box((s*.375, -.765, 1.24), (.73, .16, .56), m, .06, (-.13, 0, 0), seg=2))
        for i in (-1, 0, 1): B.append(box((s*.375+i*.18, -.858, 1.24), (.014, .014, .40), 'cloth_primer', 0, (-.13, 0, 0)))
    B.append(box((-.44, -1.05, 1.032), (.24, .055, .01), 'cloth_tape', .003, (.05, 0, .6))); B.append(box((-.44, -1.05, 1.032), (.24, .055, .012), 'cloth_tape', .003, (.05, 0, -.5)))
    B.append(box((0, -1.02, .76), (1.44, .50, .18), 'paint_dark', .02))
    B.append(box((0, -1.79, 1.36), (1.50, .22, .22), 'paint_main', .06, (.12, 0, 0), seg=2))
    xs = [-.79, -.70, -.38, 0, .38, .70, .79]; fy = lambda x: -1.905+.30*abs(x/.80)**4
    B.append(sub(grid([[Vector((x, fy(x)+(-1.63+.13*abs(x/.8)**4-fy(x))*t, z)) for x in xs] for t, z in ((0, 1.49), (.9, 1.485), (1, 1.45))], 'cloth_seat'), 1, .035))
    for x, r, m in ((.40, .086, 'paint_red'), (.20, .060, 'paint_red'), (.60, .060, 'toy_ink')):       # speed, fuel, heat
        c = (x, -1.690, 1.358); a = (0, 1, .12)
        B += [lathe([(r*1.15, -.02), (r*1.15, .02), (r, .026), (r*.94, .012)], 16, c, a, 'chrome'), lathe([(r*.96, .013), (0, .014)], 16, c, a, 'toy_face')]
        g = -.6 if x > .3 else .7
        B.append(box((x+r*.3*math.sin(g), -1.671, 1.360+r*.3*math.cos(g)), (.012, .006, r*.95), m, 0, (0, g, 0)))
        for i in range(7):
            q = math.radians(-120+40*i); B.append(box((x+r*.80*math.sin(q), -1.6735, 1.359+r*.80*math.cos(q)), (.008, .004, .018), 'toy_ink', 0, (0, q, 0)))
    B += [box((-.38, -1.685, 1.37), (.48, .02, .13), 'paint_second', .008, (.12, 0, 0)), box((-.38, -1.670, 1.40), (.10, .03, .022), 'chrome', .008)]
    B += [box((0, -1.675, 1.365), (.25, .05, .125), 'paint_dark', .016, (.12, 0, 0), seg=2), box((0, -1.646, 1.392), (.19, .012, .042), 'toy_face', .006, (.12, 0, 0)), box((.03, -1.638, 1.392), (.010, .008, .040), 'paint_red', 0, (.12, 0, 0))]      # the radio
    for x in (.30, .42, .56): B.append(box((x, -1.70, .78), (.085, .03, .13), 'steel', .01, (.5, 0, 0)))
    B.append(tube([(.40, -1.86, 1.00), (.40, -1.50, 1.275)], .034, 'paint_dark', 8))
    B += [tube([(0, -1.62, .66), (.0, -1.50, .98), (.02, -1.40, 1.16)], .016, 'steel', 6), lathe([(0, -.045), (.034, -.03), (.045, 0), (.034, .03), (0, .045)], 12, (.02, -1.395, 1.19), (0, .2, 1), 'paint_second')]
    # inside mirror with a pair of dice
    B += [box((0, -1.60, 1.955), (.27, .035, .085), 'chrome', .015, (.15, 0, 0)), tube([(0, -1.66, 2.03), (0, -1.61, 1.96)], .012, 'steel', 6),
          tube([(.05, -1.60, 1.93), (.055, -1.585, 1.80)], .005, 'cloth_rope', 4), tube([(.05, -1.60, 1.93), (.10, -1.585, 1.86)], .005, 'cloth_rope', 4),
          box((.055, -1.585, 1.775), (.062, .062, .062), 'paint_odd', .012, (.2, .3, .4)), box((.112, -1.58, 1.835), (.062, .062, .062), 'paint_odd', .012, (.5, .2, .9))]
    # side marker lamps on the roof edge
    for x in (-.42, 0, .42): B.append(lathe([(.05, 0), (.05, .014), (.036, .034), (0, .046)], 12, (x, -1.36-.02*(x == 0), 2.268+.014*(x == 0)), (0, -.3, 1), ['eye_amber', 'chrome'], [1, 0, 0]))

    return B, ws


KNOBS = {'radio_knob_L': (.072, -1.650, 1.338), 'radio_knob_R': (-.072, -1.650, 1.338)}
def knob(at): return [lathe([(.012, 0), (.012, .012), (.026, .014), (.027, .036), (.020, .042), (0, .042)], 14, at, (0, 1, .12), 'paint_second'), box(Vector(at)+Vector((0, .044, .020)), (.006, .006, .016), 'toy_ink', 0)]

def door_parts(side, mat, tree_out):
    """One door in the first truck's sizes; tree_out gets its surface, for the lettering."""
    s = side; d = door(s)
    if mat != 'paint_main': d.data.materials[0] = MATS[mat]
    dt = bvh([d]); D = [d]; tree_out.append(dt)
    D.append(box((s*.93, -.93, 1.33), (.034, .16, .036), 'chrome', .014, seg=2)); D.append(box((s*.91, -.985, 1.33), (.05, .034, .034), 'chrome', .008))
    for z in (.90, 1.28): D.append(tube([(s*.905, -1.70, z-.045), (s*.905, -1.70, z+.045)], .02, 'steel', 8))
    D.append(tube([(s*.885, -1.655, 1.425), (s*.905, -1.40, 1.425), (s*.908, -1.1, 1.425), (s*.897, -.83, 1.425)], .016, 'chrome', 6))
    D.append(box((s*.845, -1.02, 1.26), (.03, .11, .026), 'chrome', .01)); D.append(box((s*.842, -1.24, 1.02), (.03, .44, .05), 'cloth_seat', .015, seg=2))     # inside: handle, armrest
    for y, z, w, h, sd in ((-1.52, .79, .12, .035, 21), (-.94, .80, .06, .045, 22), (-1.60, 1.12, .022, .07, 23)): D.append(decal(dt, (s*2, y, z), (-s, 0, 0), (0, 1, 0), blob(w, h, sd+s), 'cloth_rust', 1 if w < .06 else 2))
    return D
