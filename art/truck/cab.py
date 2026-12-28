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
    return [(0, f-.035), (.016, f-.035), (.11, f-.033), (w*.70, f+.012), (w*.80, f+.035), (w*.945, f+.13), (w, ds),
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
        if 1 <= s <= 3 and 2 <= r <= 6: return True                 # windscreen, down to the belt: the road is read from the seat
        if 13 <= s <= 14 and 3 <= r <= 5: return True               # back window
        return 6 <= s <= 9 and 1 <= r <= 5                          # doorway
    # inside: teal metal below the windows, bare worn metal round them, a cream headliner
    o = grid(rows, ['paint_main', 'paint_second', 'paint_second', 'paint_card', 'paint_bare', 'paint_inside'], lambda r, c: 0 if r < 2 else 1 if r <= 6 else 2, hole, True, Vector((0, mid.y, 2.325)))
    return worn(thin_inside(sub(o, 1, .045, -1, 3), 3, .24))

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
    o = grid(rows, ['paint_main', 'paint_second', 'paint_card', 'paint_bare'], lambda r, c: 1 if r >= 2 else 0, hole)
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
    B += [tube(belt(63, -63, 14), .016, 'chrome', 6)]+[tube(belt(s*118, s*129, 3), .016, 'chrome', 6) for s in (1, -1)]
    for o, d, r, w, h, sd, m in (((2, -.72, .74), (-1, .0, 0), (0, 1, 0), .05, .06, 31, 'cloth_rust'), ((1.2, -.75, 3), (-.32, 0, -1), (0, 1, 0), .10, .05, 32, 'cloth_primer'), ((-.95, -1.45, 3), (.18, 0, -1), (0, 1, 0), .10, .06, 33, 'cloth_primer'), ((-.52, .5, 1.9), (0, -1, 0), (1, 0, 0), .10, .05, 34, 'cloth_primer')):
        B.append(decal(tree, o, d, r, blob(w, h, sd), m))
    # door seals, so no daylight shows round the doors from the seats
    def at(z): return next(tuple(p+(q-p)*(z-a[0])/(b[0]-a[0]) for p, q in zip(a, b)) for a, b in zip(LEVELS, LEVELS[1:]) if a[0] <= z <= b[0])
    zs = (.80, 1.10, 1.42, 1.70, 1.96); ln = []
    for z in zs: q = at(z); ln.append((q[1]-.050, q[2]+.27+.012, z))
    ln += [(at(2.02)[1]-.05, at(2.02)[2]+.36, 2.02), (at(2.02)[1]-.05, at(2.02)[3]-.28, 2.02)]
    for z in zs[::-1]: q = at(z); ln.append((q[1]-.050, q[3]-.19-.012, z))
    ln += [(at(.76)[1]-.05, -.93, .765), (at(.76)[1]-.05, -1.58, .765)]
    for s in (1, -1): B.append(tube([(s*x, y, z) for x, y, z in ln], .026, 'toy_seal', 4, True))
    # rubber round the glass
    def rim(pts, r=.02, mat='toy_seal'): return tube(smooth_path(pts, 2, True), r, mat, 5, True)
    ws = []
    def around(tree, plane_pts, d, lift):
        out = []
        for p in plane_pts:
            h, n, _, _ = tree.ray_cast(Vector(p), Vector(d)); out.append((h if h else Vector(p))-Vector(d)*lift)
        return out
    wz = lambda z: -1.94+(z-1.5)*(.295/.53)
    for s in (1, -1):
        c = [(.021, 1.405), (.08, 1.383), (.35, 1.383), (.59, 1.383), (.672, 1.425), (.678, 1.72), (.655, 2.055), (.59, 2.125), (.35, 2.122), (.08, 2.122), (.021, 2.09), (.021, 1.76)]      # tall, and the post between the two panes thin: the road is read through it
        P = [(s*x, wz(z)-.03+.07*(x/.7)**2.4, z) for x, z in c]
        B.append(rim(P, .017)); ws.append(mesh([Vector(p)+Vector((0, .02, 0)) for p in P], [tuple(range(len(P)))], 'glass', fix=False))
    P = [(x, -.640-(z-1.5)*.08, z) for x, z in [(.49, 1.56), (.43, 1.512), (0, 1.508), (-.43, 1.512), (-.49, 1.56), (-.49, 1.96), (-.43, 2.012), (0, 2.018), (.43, 2.012), (.49, 1.96)]]
    B.append(rim(P, .02))
    # sun visor, an eyebrow over the glass
    vis = []
    for t, (dz, dy) in enumerate(((0, -.006), (.012, -.06), (-.008, -.12), (-.032, -.165))):
        vis.append([Vector((x*(1+.03*t), -1.575+dy+.13*abs(x/.72)**2.6, 2.205+dz-.035*abs(x/.72)**2.5)) for x in (-.74, -.62, 0, .62, .74)])
    v = grid(vis, 'paint_odd');
    if sum(p.normal.z for p in v.data.polygons) < 0: v.data.flip_normals()
    B.append(sub(v, 1, .026))
    for s in (1, -1):                                                                  # wipers, parked along the bottom edge: the road is clear
        B.append(tube([(s*.14, -2.045, 1.370), (s*.25, -2.042, 1.378), (s*.37, -2.024, 1.388)], .010, 'toy_ink', 6))
        B.append(tube([(s*.16, -2.030, 1.390), (s*.37, -2.016, 1.390), (s*.57, -1.987, 1.390)], .012, 'toy_ink', 6))
        B.append(lathe([(.03, 0), (.03, .03), (0, .036)], 8, (s*.14, -2.03, 1.365), (0, -1, .7), 'steel'))
    B += bench()
    # the dash: speed behind the wheel; gas and heat beside it, where both of them can read them; the radio; a glovebox
    B.append(box((0, -1.79, 1.320), (1.50, .22, .15), 'paint_main', .05, (.12, 0, 0), seg=2))
    xs = [-.79, -.70, -.38, 0, .38, .70, .79]; fy = lambda x: -1.905+.30*abs(x/.80)**4
    B.append(sub(grid([[Vector((x, fy(x)+(-1.63+.13*abs(x/.8)**4-fy(x))*t, z)) for x in xs] for t, z in ((0, 1.392), (.5, 1.425), (.9, 1.458), (1, 1.440))], 'cloth_seat'), 1, .035))      # the dash top dips to the glass
    for n, (x, r, sweep) in DIALS.items(): B += dial(n, x, r, sweep)
    B += [box((GLOVE, -1.685, 1.37), (.27, .02, .135), 'paint_second', .010, (.12, 0, 0), seg=2), box((GLOVE, -1.668, 1.405), (.09, .03, .022), 'chrome', .008)]
    B += [box((RADIO, -1.675, 1.36), (.23, .05, .135), 'paint_dark', .016, (.12, 0, 0), seg=2), box((RADIO, -1.647, 1.392), (.18, .012, .044), 'toy_face', .006, (.12, 0, 0)), box((RADIO+.03, -1.639, 1.392), (.010, .008, .040), 'paint_red', 0, (.12, 0, 0))]
    for i in range(5): B.append(box((RADIO+.066-.033*i, -1.640, 1.382), (.005, .006, .014), 'toy_ink', 0, (.12, 0, 0)))
    for x in (.30, .42, .56): B.append(box((x, -1.70, .78), (.085, .03, .13), 'steel', .01, (.5, 0, 0)))
    B.append(tube([(.40, -1.86, 1.00), (.40, -1.50, 1.275)], .034, 'paint_dark', 8))
    B += [tube([(0, -1.62, .66), (.0, -1.50, .98), (.02, -1.40, 1.16)], .016, 'steel', 6), lathe([(0, -.045), (.034, -.03), (.045, 0), (.034, .03), (0, .045)], 12, (.02, -1.395, 1.19), (0, .2, 1), 'paint_second')]
    mr = (.15, .16, .10); mc = Vector((.012, -1.574, 1.948))                           # the mirror: small, hung crooked, cracked
    B += [box(mc, (.185, .030, .066), 'chrome', .012, mr, seg=2), box(mc+Vector((0, .0125, -.002)), (.158, .012, .044), 'toy_sky', .004, mr), tube([(0, -1.66, 2.03), (.004, -1.60, 1.985), mc+Vector((0, -.012, .02))], .010, 'steel', 5)]
    B.append(tube([mc+Vector((.045, .0195, .020)), mc+Vector((.020, .0195, -.002)), mc+Vector((.030, .0195, -.024))], .0022, 'toy_ink', 3))
    # side marker lamps on the roof edge
    for x in (-.42, 0, .42): B.append(lathe([(.05, 0), (.05, .014), (.036, .034), (0, .046)], 12, (x, -1.36-.02*(x == 0), 2.268+.014*(x == 0)), (0, -.3, 1), ['eye_amber', 'chrome'], [1, 0, 0]))

    return B, ws


# ---------------------------------------------------------------- what the driver looks at all day
GLOVE, RADIO = -.600, -.330
#        x, radius, how far the needle swings either side of straight up
DIALS = {'speed': (.40, .086, 120), 'gas': (.11, .088, 60), 'heat': (-.165, .042, 60)}       # the gas stands on the dash in a red pod, where the driver can't miss it; the small one died long ago and is taped over
AX = Vector((0, 1, .12)).normalized(); UP = Vector((0, -.12, 1)).normalized()
POD = Vector((-.33, -1.745, 1.545)); AXG = Vector((.67, .76, .10)).normalized(); UPG = (Vector((0, 0, 1))-AXG*AXG.z).normalized()       # the gas dial: its middle, the way it looks (at the driver's eyes), its up
def aim(name): return (POD, AXG, UPG) if name == 'gas' else (Vector((DIALS[name][0], -1.690, 1.344)), AX, UP)
def facing(ax=AX, up=None):
    """Axes for what turns facing the driver: in the game its own Y is up and Z comes towards him."""
    Y = -Vector(ax).normalized(); X = Y.cross(up).normalized() if up else Vector((-1, 0, 0)); return Matrix((X, Y, X.cross(Y))).transposed()
def dial(name, x, r, sweep):
    c, AX, UP = aim(name); U = UP.cross(AX); on = lambda u, v, l=0: c+U*u+UP*v+AX*(.0145+l); P = []
    def flat(pts, mat, l=.001):
        o = mesh([on(u, v, l) for u, v in pts], [tuple(range(len(pts)))], mat, fix=False)
        if o.data.polygons[0].normal.dot(AX) < 0: o.data.flip_normals()
        P.append(o)
    pt = lambda q, k: (r*k*math.sin(math.radians(q)), r*k*math.cos(math.radians(q)))
    def arc(q0, q1, k0, k1, mat): qs = [q0+(q1-q0)*i/5 for i in range(6)]; [flat([pt(a, k0), pt(b, k0), pt(b, k1), pt(a, k1)], mat) for a, b in zip(qs, qs[1:])]
    P += [lathe([(r*1.17, -.02), (r*1.17, .020), (r*1.10, .030), (r*1.0, .028), (r*.95, .012)], 24, c, AX, 'chrome'), lathe([(r*.97, .0135), (0, .0145)], 24, c, AX, 'toy_face')]
    n = 9 if sweep > 90 else 5
    for i in range(n):
        q = -sweep+2*sweep*i/(n-1); w = 3.4 if i % 2 == 0 else 2; flat([pt(q-w, .90), pt(q+w, .90), pt(q+w*1.2, .72 if i % 2 == 0 else .78), pt(q-w*1.2, .72 if i % 2 == 0 else .78)], 'toy_ink', .0015)
    say = lambda t, u, v, k, m='toy_ink': P.append(words(t, k, m, on(u, v, 0), U, UP, None, .0015))
    if name == 'speed': arc(75, 124, .72, .92, 'toy_red')
    elif name == 'gas':                                                                # a fat red end, a hand-painted E and F, a pump; its pod bolted on to the dash
        P += [lathe([(0, -.075), (r*.80, -.070), (r*1.14, -.035), (r*1.20, -.004), (r*1.20, .016)], 20, c, AX, 'paint_red'), box(c+Vector((0, .01, -r*1.2)), (.085, .075, .07), 'paint_red', .02, seg=2)]
        arc(-66, -26, .58, .95, 'toy_red'); say('E', -r*.56, -r*.16, r*.56, 'toy_red'); say('F', r*.58, -r*.16, r*.56)
        k = r/.078*.8; y0 = -.058*r/.078; q = lambda x0, x1, z0, z1, m='toy_ink', l=.0015: flat([(x0*k, y0+z0*k), (x1*k, y0+z0*k), (x1*k, y0+z1*k), (x0*k, y0+z1*k)], m, l)
        q(-.015, .009, -.017, .017); q(-.019, .013, -.021, -.015); q(-.010, .004, .003, .012, 'toy_face', .0022); q(.009, .015, -.004, .001); q(.015, .020, -.013, .012); q(.011, .020, .009, .014)
    else:
        for t, w in ((.6, .34), (-.75, .30)): cs, sn = math.cos(t), math.sin(t); flat([(r*(a*cs-b*sn), r*(a*sn+b*cs)) for a, b in ((-1.45, -w), (1.4, -w), (1.45, w), (-1.4, w))], 'cloth_tape', .033 if t > 0 else .036)
    return P
def needle(name):
    """Modelled at nought: turned left as far as it goes."""
    x, r, sweep = DIALS[name]; c, AX, UP = aim(name); U = UP.cross(AX); q = math.radians(-sweep); f = lambda u, v, l: c+U*(u*math.cos(q)+v*math.sin(q))+UP*(v*math.cos(q)-u*math.sin(q))+AX*l
    w = .011 if name == 'gas' else .0065*r/.078; pts = [(-w, -r*.22), (w, -r*.22), (w*.45, r*.80), (-w*.45, r*.80)]; n = 4; o = mesh([f(u, v, l) for l in (.0185, .0235) for u, v in pts], [(3, 2, 1, 0), (4, 5, 6, 7)]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)], 'paint_red')
    return [o, lathe([(.014, .016), (.014, .026), (.009, .030), (0, .030)], 12, c, AX, 'toy_ink')], c

def bench():
    """One wide sprung bench: pleats, a hollow where the driver sits, a split seam and tape."""
    N = 48; xs = [-.745+1.49*i/N for i in range(N+1)]; P = []
    def sheet(prof, out, hollow):
        rows = []
        for k, (y, z, ny, nz, soft) in enumerate(prof):
            row = []
            for x in xs:
                e = max(0, (abs(x)-.665)/.08); lip = .030*e*e; pl = .024*(1-abs(math.sin(math.pi*(x+.745)/.149)))**1.5 if abs(x) < .68 else 0
                d = -(pl*soft+lip)-hollow*soft*math.exp(-((x-.375)/.19)**2)-hollow*.4*soft*math.exp(-((x+.375)/.19)**2); row.append(Vector((x, y+ny*d, z+nz*d)))
            rows.append(row)
        o = grid(rows, 'cloth_seat')
        if sum(p.normal.dot(Vector(out)) for p in o.data.polygons) < 0: o.data.flip_normals()
        for i, c in enumerate(o.data.color_attributes['Col'].data):                         # dark in the seams, rubbed pale where people sit
            x = xs[i % (N+1)]; soft = prof[i//(N+1)][4]; g = (1-abs(math.sin(math.pi*(x+.745)/.149)))**2*(abs(x) < .68)*min(1, soft*1.5); u = soft*max(math.exp(-((x-.375)/.17)**2), .6*math.exp(-((x+.375)/.17)**2))
            t = (1-.42*g)*(1+.28*u); c.color = (t, t*(1+.06*u), t*(1+.08*u), 1)
        return o
    top = sheet([(-1.285, .84, -1, 0, 0), (-1.312, .90, -1, 0, .3), (-1.312, .975, -1, .2, .5), (-1.285, 1.030, -.6, .8, .9), (-1.22, 1.050, 0, 1, 1), (-1.10, 1.045, 0, 1, 1), (-.98, 1.038, 0, 1, 1), (-.86, 1.034, 0, 1, .8), (-.78, 1.020, 0, 1, .2)], (0, -.3, 1), .016)
    k = lambda z: -.842+(z-1.0)*.13
    back = sheet([(k(1.0), 1.0, -1, 0, .2), (k(1.06)-.012, 1.06, -1, 0, 1), (k(1.18)-.020, 1.18, -1, 0, 1), (k(1.32)-.020, 1.32, -1, 0, 1), (k(1.43)-.012, 1.43, -1, 0, .9), (k(1.49)+.004, 1.495, -.7, .7, .6), (k(1.51)+.05, 1.525, 0, 1, .3), (k(1.51)+.11, 1.515, 0, 1, 0), (k(1.4)+.14, 1.40, 0, 0, 0)], (0, -1, .3), .012)
    P += [top, back, box((0, -1.02, .80), (1.46, .50, .28), 'paint_dark', .02)]
    for s in (1, -1): P += [box((s*.735, -1.03, .93), (.03, .50, .17), 'cloth_seat', .012), box((s*.728, -.755, 1.25), (.03, .12, .46), 'cloth_seat', .012, (-.13, 0, 0))]
    P += [tube([(x, -1.318, .905) for x in (-.72, 0, .72)], .012, 'paint_second', 6), tube([(x, k(1.5)-.002-.006, 1.502) for x in (-.70, 0, .70)], .011, 'paint_second', 6)]
    t = bvh([top]); down = (0, 0, -1)
    P += [decal(t, (.615, -1.17, 2), down, (.25, 1, 0), blob(.085, .024, 12, 14, .5), 'cloth_rope', 3, .003), decal(t, (.60, -1.21, 2), down, (1, .2, 0), rrect(.060, .018, .004, 2), 'cloth_tape', 3, .006)]      # the split, and what was done about it
    P += [decal(t, (-.44, -1.08, 2), down, (1, d, 0), rrect(.105, .024, .004, 2), 'cloth_tape', 5, l) for d, l in ((.75, .005), (-.6, .007))]
    return P

def visor(s):
    """Folded up under the roof; turns about X. The driver keeps a picture of a hen on his."""
    h = Vector((s*.355, -1.560, 2.150)); d = Vector((0, .155, .050)).normalized(); n = Vector((1, 0, 0)).cross(d)
    if n.z > 0: n = -n
    P = [box(h+d*.085, (.47, .165, .026), 'cloth_seat', .012, (math.atan2(d.z, d.y), 0, 0), seg=2), tube([h+Vector((-.21, 0, 0)), h+Vector((.21, 0, 0))], .010, 'chrome', 6)]
    if s > 0:
        o = h+d*.084+Vector((.02, 0, 0)); r = Vector((-.99, .0, 0)); u = -d; f = lambda a, b, l: o+r*a+u*b+n*(.0135+l)       # seen from the seat: his right, and down towards the glass is up
        u = d; q = .10
        def plate(pts, m, l):
            g = mesh([f(a*math.cos(q)-b*math.sin(q), b*math.cos(q)+a*math.sin(q), l) for a, b in pts], [tuple(range(len(pts)))], m, fix=False)
            if g.data.polygons[0].normal.dot(n) < 0: g.data.flip_normals()
            P.append(g)
        at = lambda c, sh: [(a+c[0], b+c[1]) for a, b in sh]
        plate(rrect(.062, .058, .004, 2), 'toy_face', .001); plate(at((0, .006), rrect(.052, .043, .003, 2)), 'toy_sky', .002); plate(at((0, -.027), rrect(.052, .010, .002, 2)), 'toy_mustard', .003)
        plate(at((-.004, -.006), blob(.026, .019, 3, 14, .08)), 'toy_cream', .004); plate(at((.016, .012), blob(.011, .015, 4, 12, .08)), 'toy_cream', .0045); plate([(-.034, .014), (-.018, -.002), (-.024, -.010)], 'toy_cream', .0045)
        plate(at((.016, .028), blob(.009, .006, 5, 9, .3)), 'toy_red', .005); plate([(.026, .016), (.038, .011), (.026, .007)], 'eye_amber', .005); plate(at((.019, .015), blob(.0024, .0024, 1, 6, 0)), 'toy_ink', .006)
        P.append(box(o+d*.062+n*.018, (.03, .022, .010), 'chrome', .004, (math.atan2(d.z, d.y), 0, 0)))
    else:                                                                              # a dream-catcher hangs off the other one, out of the road's way
        top = h+Vector((-.075, .012, -.012)); c = top+Vector((.004, .004, -.088)); R = .056; ring = lambda t, r=R: c+Vector((r*math.cos(t), .004*math.sin(t*2), r*math.sin(t)))
        P += [tube([top, ring(math.pi/2)], .003, 'toy_cream', 3), tube([ring(i*math.pi/6) for i in range(12)], .0075, 'cloth_rope', 5, True)]
        for i in range(5): P.append(tube([ring(i*math.pi*.4+.3), ring(i*math.pi*.4+.3+math.pi*.8)], .0022, 'toy_cream', 3))      # a star of thread
        P.append(lathe([(0, -.008), (.009, 0), (0, .008)], 6, c, (0, 1, 0), 'toy_sky'))
        for i, (t, l, m) in enumerate(((3.75, .050, 'toy_face'), (4.71, .075, 'paint_red'), (5.65, .045, 'toy_face'))):
            q = ring(t); e = q+Vector((.004*(i-1), 0, -l)); P += [tube([q, e], .002, 'toy_cream', 3), lathe([(0, -.066), (.008, -.05), (.011, -.02), (0, 0)], 5, e, (.1*(i-1), .25, 1), m), lathe([(0, -.006), (.006, 0), (0, .006)], 5, e, (0, 0, 1), 'toy_mustard')]
    return P, h

def hen(c):
    """A tin hen on a spring; she nods. Turns about her own foot."""
    c = Vector(c); P = [lathe([(.030, 0), (.030, .008), (.024, .012), (0, .012)], 14, c, (0, 0, 1), 'paint_dark')]
    P.append(tube([c+Vector((.010*math.cos(i*1.05), .010*math.sin(i*1.05), .012+i*.0011)) for i in range(25)], .003, 'steel', 4))
    b = c+Vector((0, 0, .068)); fw = Vector((.80, .60, 0))
    P += [lathe([(0, -.040), (.018, -.034), (.031, -.016), (.034, .004), (.027, .024), (.014, .036), (0, .040)], 14, b, fw+Vector((0, 0, .15)), 'toy_cream'), lathe([(0, -.024), (.018, -.016), (.021, .004), (.017, .022), (.010, .031), (0, .034)], 12, b+fw*.026+Vector((0, 0, .034)), fw*.15+Vector((0, 0, 1)), 'toy_cream')]
    P += [lathe([(.009, 0), (0, .020)], 6, b+fw*.043+Vector((0, 0, .046)), fw, 'eye_amber'), lathe([(.0, -.012), (.007, -.006), (.007, .004), (0, .010)], 7, b+fw*.041+Vector((0, 0, .030)), (0, 0, 1), 'paint_red')]
    for i, z in enumerate((.066, .072, .066)): P.append(lathe([(0, -.010), (.008, -.003), (.007, .006), (0, .010)], 7, b+fw*(.036-.012*i)+Vector((0, 0, z)), (0, 0, 1), 'paint_red'))
    side = Vector((-fw.y, fw.x, 0))
    for s in (1, -1): P += [lathe([(.0045, 0), (.0035, .003), (0, .004)], 7, b+fw*.034+side*s*.0165+Vector((0, 0, .046)), side*s+fw*.3, 'toy_ink'), lathe([(0, -.006), (.014, -.003), (.016, .002), (0, .007)], 9, b-fw*.004+side*s*.031+Vector((0, 0, .002)), side*s, 'paint_second')]
    for i in (-1, 0, 1): P.append(lathe([(0, -.016), (.009, -.004), (.008, .010), (0, .022)], 7, b-fw*.036+side*i*.009+Vector((0, 0, .026)), Vector((0, 0, 1))-fw*.7+side*i*.3, 'paint_red' if i else 'toy_ink'))
    return P

def dice():
    h = Vector((-0.600, -1.565, 2.115)); return [tube([h, (-0.595, -1.558, 2.000)], .006, 'cloth_rope', 4), tube([h, (-0.550, -1.558, 2.060)], .006, 'cloth_rope', 4), box((-0.595, -1.558, 1.975), (.062, .062, .062), 'paint_odd', .012, (.2, .3, .4), seg=2), box((-0.538, -1.553, 2.035), (.062, .062, .062), 'paint_odd', .012, (.5, .2, .9), seg=2)], h

KNOBS = {'radio_knob_L': (RADIO+.070, -1.650, 1.333), 'radio_knob_R': (RADIO-.070, -1.650, 1.333)}
def knob(at): return [lathe([(.012, 0), (.012, .012), (.026, .014), (.027, .036), (.020, .042), (0, .042)], 14, at, (0, 1, .12), 'paint_second'), box(Vector(at)+Vector((0, .044, .020)), (.006, .006, .016), 'toy_ink', 0)]

def door_parts(side, mat, tree_out):
    """One door in the first truck's sizes; tree_out gets its surface, for the lettering."""
    s = side; d = door(s)
    if mat != 'paint_main': d.data.materials[0] = MATS[mat]; d.data.materials[2] = MATS[mat]      # a door off another lorry is its colour inside too
    dt = bvh([d]); D = [d]; tree_out.append(dt)
    D.append(box((s*.93, -.93, 1.33), (.034, .16, .036), 'chrome', .014, seg=2)); D.append(box((s*.91, -.985, 1.33), (.05, .034, .034), 'chrome', .008))
    for z in (.90, 1.28): D.append(tube([(s*.905, -1.70, z-.045), (s*.905, -1.70, z+.045)], .02, 'steel', 8))
    D.append(tube([(s*.885, -1.655, 1.425), (s*.905, -1.40, 1.425), (s*.908, -1.1, 1.425), (s*.897, -.83, 1.425)], .016, 'chrome', 6))
    D.append(box((s*.845, -1.02, 1.26), (.03, .11, .026), 'chrome', .01)); D.append(box((s*.842, -1.24, 1.02), (.03, .44, .05), 'cloth_seat', .015, seg=2))     # inside: handle, armrest
    k = Vector((s*.838, -1.46, 1.13)); D += [lathe([(.030, 0), (.030, .010), (.018, .020), (0, .022)], 12, k, (-s, 0, 0), 'chrome'), tube([k+Vector((-s*.018, 0, 0)), k+Vector((-s*.030, .055, -.055))], .010, 'chrome', 6), lathe([(0, 0), (.017, .004), (.019, .024), (.012, .034), (0, .036)], 10, k+Vector((-s*.022, .058, -.058)), (-s, 0, 0), 'paint_second')]      # the window's crank
    for y, z, w, h, sd in ((-1.52, .79, .12, .035, 21), (-.94, .80, .06, .045, 22), (-1.60, 1.12, .022, .07, 23)): D.append(decal(dt, (s*2, y, z), (-s, 0, 0), (0, 1, 0), blob(w, h, sd+s), 'cloth_rust', 1 if w < .06 else 2))
    for y, z, w, h, sd, m in ((-1.25, .84, .15, .045, 31, 'toy_dirt'), (-1.52, .95, .05, .06, 32, 'toy_dirt'), (-1.05, 1.36, .07, .022, 33, 'toy_dirt'), (-1.60, 1.30, .03, .05, 34, 'toy_dirt'), (-.92, .92, .04, .03, 35, 'toy_dirt')):      # kicked and elbowed for years
        D.append(decal(dt, (s*.3, y, z), (s, 0, 0), (0, 1, 0), blob(w, h, sd+s), m, 2))
    return D
