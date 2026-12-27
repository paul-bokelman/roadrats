"""The stake-bed truck. build(palette) makes every part under one 'truck' empty and returns {name: object}."""
import bpy, math, random
from mathutils import Vector, Matrix
import kit
from kit import *

# each paint: (colour on the sides, colour where the sun has bleached it)
PALETTES = {
    'teal':   dict(main=('#3a9c93', '#9fd8c6'), second=('#e3cfa2', '#fbf0d4'), odd=('#cf5a3c', '#f0a382'), dark='#2c5f68'),
    'red':    dict(main=('#c0452f', '#ee9a7c'), second=('#e3cfa2', '#fbf0d4'), odd=('#4a9a9c', '#a5d8d0'), dark='#6d3038'),
    'yellow': dict(main=('#dc9a26', '#f8d886'), second=('#e6d6b4', '#fdf5e0'), odd=('#4682a4', '#a0c8d8'), dark='#6b4a3a'),
}
AXF, AXR, WR, WX = -2.33, 1.95, .46, .94     # axles, wheel radius, wheel offset

def ratio(side, top): return tuple(min(1, a/b) for a, b in zip(srgb(side), srgb(top)))

def materials(p):
    kit.MATS.clear()
    for n, r in (('main', .40), ('second', .42), ('odd', .40)):
        material('paint_'+n, p[n][1], r, coat=.2); kit.SIDE['paint_'+n] = ratio(*p[n])
    material('paint_dark', p['dark'], .5)
    material('chrome', '#e6e3da', .22, .75); material('steel', '#8d9094', .45, .5)
    material('frame', '#4b4250', .65); material('rubber', '#3b3640', .75); material('gum', '#4a434c', .6)
    material('wood', '#d2a677', .68); material('wood_rail', '#bd8c5e', .68); material('wood_new', '#ecc98d', .62)
    material('rope', '#e9cf97', .8); material('strap', p['odd'][0], .7)
    material('seat', '#a4563c', .5); material('tape', '#c9ccd0', .45); material('dash', '#f3e2ba', .5)
    material('lamp', '#fff3cf', .12, emit=.25); material('amber', '#ff9d2e', .25, emit=.15); material('red', '#e23a35', .25)
    material('face', '#fbf3dc', .4); material('ink', '#3a3040', .5); material('hole', '#2b2430', .9)
    material('engine', '#6f7f86', .5); material('primer', '#b9826a', .75); material('rust', '#a5624a', .8)
    material('glass', '#d8f1f2', .05, alpha=.16)

# ---------------------------------------------------------------- cab
#          z     half-w  front   back
LEVELS = [(.58, .800, -1.90, -.68), (.76, .872, -1.955, -.635), (1.40, .892, -1.965, -.62),
          (1.50, .872, -1.94, -.63), (1.59, .860, -1.89, -.635), (1.93, .808, -1.70, -.66), (2.03, .788, -1.645, -.675),
          (2.15, .752, -1.565, -.71)]
def cab_cols(w, f, b):
    m = (f+b)/2; ds, de = f+.27, b-.19
    return [(0, f-.035), (.03, f-.035), (.11, f-.033), (w*.70, f+.012), (w*.80, f+.035), (w*.945, f+.13), (w, ds),
            (w+.004, ds+.09), (w+.012, m+.02), (w+.004, de-.08), (w, de), (w*.965, b-.045), (w*.84, b), (.40, b+.005), (.31, b+.006), (0, b+.008)]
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
    o = grid(rows, ['paint_main', 'paint_second', 'dash', 'dash'], lambda r, c: 1 if r >= 2 else 0, hole, True, Vector((0, mid.y, 2.325)))
    return thin_inside(sub(o, 1, .045, -1, 2), 2, .34)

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
    o = grid(rows, ['paint_main', 'paint_second', 'dash', 'dash'], lambda r, c: 1 if r >= 2 else 0, hole)
    if (sum((p.normal.x for p in o.data.polygons))*side) < 0: o.data.flip_normals()
    return thin_inside(sub(o, 1, .045, -1, 2), 2, .34)

def nose_cols(z):
    k = 1 if z > 1 else .86+.14*max(0, (z-.5)/.5)
    return [(0, -3.03), (.17*k, -3.02), (.255*k, -3.0), (.35*k, -2.935), (.43*k, -2.80), (.485, -2.52), (.55, -2.18), (.64, -1.90)]
SEAM = 1.19
def nose():
    rows = []
    for z in (.50, .57, .68, 1.0, 1.10, SEAM-.004):
        h = [(x, y, z) for x, y in nose_cols(z)]
        rows.append([Vector((-x, y, z)) for x, y, z in h[:0:-1]]+[Vector(p) for p in h])
    c0 = 7
    hole = lambda r, c: c0-2 <= c <= c0+1 and 1 <= r <= 3
    return sub(grid(rows, ['paint_main', 'frame'], hole=hole), 1, .03, rim=True)

def hood():
    base = nose_cols(2); ff = [1, .96, .88, .62, .34, .10, 0, 0]
    crest = lambda y: 1.535+.060*math.sin(math.pi*max(0, min(1, (-1.9-y)/.85)))
    rows = []
    for f, sx, dy in ((0, 1, 0), (.10, 1.005, .0), (.38, .985, .035), (.68, .89, .10), (.88, .68, .22), (.97, .36, .36), (1, 0, .50)):
        h = []
        for (x, y), w in zip(base, ff):
            yy = y+dy*w if y < -1.95 else -1.995+.095*(x*sx/.64)**2
            h.append((x*sx, yy, SEAM+.004+(crest(yy)-SEAM)*f))
        rows.append([Vector((-x, y, z)) for x, y, z in h[:0:-1]]+[Vector(p) for p in h])
    # the last row folds onto the spine: weld it
    o = grid(rows, ['paint_main', 'frame'])
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    if o.data.polygons[len(o.data.polygons)//2].normal.z < 0 and sum(p.normal.z for p in o.data.polygons) < 0: o.data.flip_normals()
    return sub(o, 1, .028, rim=True)

FENDER = [  # y, z, inner x, outer x
    (-2.985, .47, .36, 1.12), (-3.05, .60, .35, 1.165), (-3.055, .80, .34, 1.19), (-2.95, .98, .37, 1.20), (-2.76, 1.10, .43, 1.20),
    (-2.50, 1.155, .47, 1.20), (-2.22, 1.145, .53, 1.20), (-1.96, 1.05, .62, 1.20), (-1.76, .88, .78, 1.195), (-1.60, .69, .80, 1.18),
    (-1.49, .575, .80, 1.165), (-1.39, .535, .80, 1.16)]
SECT = [(0, .13), (.12, .045), (.40, 0), (.70, .014), (.90, .08), (.985, .165), (1.0, .235), (.985, .262)]
def fender(side, mat):
    rows = []
    for i, (y, z, xi, xo) in enumerate(FENDER):
        a, b = FENDER[max(0, i-1)], FENDER[min(len(FENDER)-1, i+1)]
        t = Vector((0, b[0]-a[0], b[1]-a[1])).normalized(); n = Vector((0, -t.z, t.y))   # outward from the wheel
        k = 1 if i < 9 else (.72, .36, .16)[i-9]
        rows.append([Vector((side*(xi+(xo-xi)*s), y, z))-n*(d*k) for s, d in SECT])
    o = grid(rows, [mat, 'frame'])
    c = Vector((side*.9, AXF, .5))
    if sum((p.normal.dot(p.center-c)*p.area for p in o.data.polygons)) < 0: o.data.flip_normals()
    return sub(o, 1, .03, rim=True)

# ---------------------------------------------------------------- wheels
def wheel(name, c, side, parent, cap=True, r=WR, w=.30):
    k = r/WR; h = w/2
    prof = [(.265*k, -h*.60), (.34*k, -h*.99), (.405*k, -h*.96), (.440*k, -h*.74), (.452*k, -h*.35), (.452*k, h*.35), (.440*k, h*.74),
            (.405*k, h*.96), (.34*k, h*.99), (.285*k, h*.86), (.265*k, h*.55)]
    ax = (side, 0, 0); P = [lathe(prof, 28, c, ax, ['gum', 'paint_second'], [0, 0, 0, 0, 0, 0, 0, 0, 1, 0])]
    C = Vector(c); M = Matrix.Translation(C) @ frame_to(ax)
    for i in range(10):
        for s in (-1, 1):
            a = 2*math.pi*(i+(.25 if s > 0 else -.25))/10
            b = box((0, 0, 0), (.10*k, h*.84, .040*k), 'rubber', 0, taper=(.74, .84), open=True)
            b.data.transform(Matrix.Rotation(math.pi/2, 4, 'Y') @ Matrix.Rotation(math.pi/2, 4, 'Z'))
            b.data.transform(M @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Translation((.449*k, 0, s*h*.50))); P.append(b)
    P.append(lathe([(.285*k, h*.60), (.283*k, h*.86), (.262*k, h*.90), (.240*k, h*.70), (.205*k, h*.41), (0, h*.40)], 24, c, ax, 'paint_odd' if not cap else 'paint_main'))
    P.append(lathe([(.28*k, -h*.55), (.16*k, -h*.2), (0, -h*.2)], 10, c, ax, 'frame'))
    if cap:
        P.append(lathe([(.172*k, h*.42), (.172*k, h*.62), (.150*k, h*.80), (.090*k, h*.94), (.045*k, h*1.00), (0, h*1.03)], 14, c, ax, 'chrome'))
    else:
        for i in range(5):
            a = 2*math.pi*i/5
            n = lathe([(.026*k, 0), (.026*k, .035), (.0, .042)], 6, (0, 0, 0), (0, 0, 1), 'steel')
            n.data.transform(M @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Translation((.165*k, 0, h*.42))); P.append(n)
    return join(name, P, c, parent)

def build(palette='teal'):
    materials(PALETTES[palette]); rnd = random.Random(7); parts = {}
    root = link(bpy.data.objects.new('truck', None)); bpy.context.view_layer.update()
    def add(name, objs, pivot=(0, 0, 0), parent=root, basis=None):
        parts[name] = join(name, objs, pivot, parent, basis); return parts[name]

    # ---- body: cab shell, nose, chassis, seats, dash
    B = []; shell = cab(); ns = nose(); B += [shell, ns]
    tree = bvh([shell]); hood_o = hood()
    fl, fr = fender(1, 'paint_main'), fender(-1, 'paint_odd')
    move_near(fr, (-1.10, -2.86, 1.02), .27, (.05, .06, -.075))                       # dents
    move_near(fl, (1.13, -2.90, .74), .24, (-.05, .055, 0)); move_near(shell, (.55, -.95, 2.28), .26, (0, 0, -.035))
    # belt moulding round the cab
    ctr = Vector((0, -1.25, 1.43))
    def belt(a0, a1, n):
        out = []
        for i in range(n+1):
            a = math.radians(a0+(a1-a0)*i/n); d = Vector((math.sin(a), math.cos(a), 0)); h, _, _, _ = tree.ray_cast(ctr+d*3, -d); out.append(h+d*.004)
        return out
    B += [tube(belt(63, -63, 14), .016, 'chrome', 6)]+[tube(belt(s*118, s*139, 4), .016, 'chrome', 6) for s in (1, -1)]
    for o, d, r, w, h, sd, m in (((2, -.72, .74), (-1, .0, 0), (0, 1, 0), .05, .06, 31, 'rust'), ((1.2, -.75, 3), (-.32, 0, -1), (0, 1, 0), .10, .05, 32, 'primer'), ((-.95, -1.45, 3), (.18, 0, -1), (0, 1, 0), .10, .06, 33, 'primer'), ((-.52, .5, 1.9), (0, -1, 0), (1, 0, 0), .10, .05, 34, 'primer')):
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
    def rim(pts, r=.02, mat='rubber'): return tube(smooth_path(pts, 3, True), r, mat, 5, True)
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
    P = [(x, -.640-(z-1.5)*.08, z) for x, z in [(.36, 1.56), (.30, 1.51), (0, 1.505), (-.30, 1.51), (-.36, 1.56), (-.36, 1.96), (-.30, 2.015), (0, 2.02), (.30, 2.015), (.36, 1.96)]]
    B.append(rim(P, .02))
    # sun visor, an eyebrow over the glass
    vis = []
    for t, (dz, dy) in enumerate(((0, .03), (.012, -.07), (-.022, -.17), (-.07, -.245))):
        vis.append([Vector((x*(1+.03*t), -1.60+dy+.13*abs(x/.72)**2.6, 2.115+dz-.035*abs(x/.72)**2.5)) for x in (-.74, -.62, 0, .62, .74)])
    v = grid(vis, 'paint_odd');
    if sum(p.normal.z for p in v.data.polygons) < 0: v.data.flip_normals()
    B.append(sub(v, 1, .026))
    for s in (1, -1):                                                                  # wipers
        B.append(tube([(s*.14, -2.00, 1.50), (s*.29, -1.945, 1.615), (s*.40, -1.905, 1.70)], .012, 'ink', 6))
        B.append(tube([(s*.23, -1.932, 1.665), (s*.40, -1.888, 1.71), (s*.57, -1.835, 1.755)], .016, 'ink', 6))
        B.append(lathe([(.03, 0), (.03, .03), (0, .036)], 8, (s*.14, -1.985, 1.50), (0, -1, .7), 'steel'))
    # floor, firewall, engine
    B += [box((0, -1.28, .64), (1.58, 1.24, .06), 'frame', .015)]
    B += [box((0, -2.36, .88), (.40, .62, .34), 'engine', .05), box((0, -2.36, 1.09), (.24, .60, .13), 'paint_odd', .04)]
    B += [lathe([(0, -.05), (.10, -.05), (.165, -.03), (.165, .045), (.15, .06), (.03, .07), (.03, .10), (0, .10)], 20, (0, -2.26, 1.26), (0, 0, 1), 'paint_second'), tube([(0, -2.26, 1.12), (0, -2.26, 1.22)], .05, 'steel', 8)]
    for i in range(3): B.append(tube(smooth_path([(-.12, -2.52+i*.17, 1.12), (-.26, -2.50+i*.17, 1.17), (-.30, -2.36+i*.05, 1.02), (-.24, -2.3, .92)], 2), .014, 'red', 4))
    B += [box((0, -2.84, .90), (.56, .10, .52), 'frame', .02), box((0, -2.84, 1.17), (.46, .15, .075), 'chrome', .03, seg=2),
          tube(smooth_path([(.13, -2.80, 1.15), (.17, -2.66, 1.17), (.14, -2.54, 1.08)], 3), .035, 'rubber', 8)]
    # grille: tall and grinning, one loose tooth
    B.append(box((0, -2.925, .83), (.54, .03, .60), 'hole', 0))
    xs = [-.195, -.13, -.065, 0, .065, .13, .195]
    for i, x in enumerate(xs):
        yy = lambda z: -3.02+.55*x*x
        if i == 5: B.append(tube([(x*.90, yy(0)-.005, .60), (x*1.0, yy(0)-.022, .80), (x*1.28, yy(0)-.05, 1.0)], .0195, 'chrome', 8)); continue
        B.append(tube([(x*.88, yy(0), .565+.3*x*x), (x*.96, yy(0)-.014, .82), (x*1.04, yy(0), 1.11-.8*x*x)], .0205, 'chrome', 8))
    gr = []
    for i in range(28):                                                                # an egg, wide end up
        t = 2*math.pi*i/28; c, q = math.cos(t), math.sin(t); z = .835+.285*math.copysign(abs(q)**.62, q); w = .252+.032*(z-.835)/.285
        x = w*math.copysign(abs(c)**.62, c); gr.append((x, -3.038+.62*x*x, z))
    B.append(tube(gr, .036, 'paint_second', 6, True))
    # sills and running boards
    for s in (1, -1):
        B.append(box((s*.80, -1.08, .565), (.10, 1.12, .13), 'paint_dark', .02))
        B.append(box((s*.985, -1.02, .475), (.35, .96, .065), 'paint_dark', .026, seg=2))
        for i in range(4): B.append(box((s*(.88+.07*i), -1.02, .511), (.030, .80, .018), 'rubber', 0))
    # chassis
    for s in (1, -1):
        B += [box((s*.40, 1.25, .72), (.09, 3.7, .15), 'frame', 0), box((s*.40, -1.75, .54), (.09, 2.5, .12), 'frame', 0)]
        B.append(box((s*.40, AXR, .56), (.10, .95, .07), 'steel', .02, taper=(1, .7)))
        B.append(box((s*.62, AXF, .50), (.42, .09, .09), 'frame', .02))
    B += [tube([(-.80, AXR, .46), (.80, AXR, .46)], .055, 'frame', 8), lathe([(0, -.15), (.11, -.12), (.165, 0), (.11, .12), (0, .15)], 12, (0, AXR, .46), (0, 1, 0), 'steel'),
          tube([(0, -1.9, .66), (0, AXR-.1, .50)], .035, 'steel', 8)]
    B.append(tube(smooth_path([(-.25, -1.9, .58), (-.28, -.4, .54), (-.30, .6, .50), (-.52, 1.1, .52), (-.60, 2.5, .60), (-.66, 3.12, .50)], 1), .038, 'steel', 7))
    # fuel tank (near side), toolbox (off side)
    B += [lathe([(0, -.42), (.15, -.42), (.20, -.38), (.215, -.125), (.215, -.095), (.205, -.09), (.205, .09), (.215, .095), (.215, .125), (.20, .38), (.15, .42), (0, .42)], 16, (.86, .02, .66), (0, 1, 0), 'paint_second'),
          tube([(.98, .02, .72), (1.10, .02, .80)], .055, 'steel', 10)]
    B += [box((-.86, 1.02, .66), (.40, .42, .34), 'paint_odd', .03, seg=2), box((-1.065, 1.02, .70), (.03, .09, .10), 'chrome', .01),
          sub(box((-.92, .42, .67), (.20, .36, .42), 'paint_second', .05), 1), box((-1.02, .42, .67), (.02, .22, .05), 'paint_main', .008, (.75, 0, 0)), box((-1.02, .42, .67), (.02, .22, .05), 'paint_main', .008, (-.75, 0, 0)),
          tube([(-.92, .33, .87), (-.92, .33, .93), (-.92, .47, .93), (-.92, .47, .87)], .016, 'paint_second', 6), box((-.92, .42, .46), (.30, .44, .03), 'frame', .01), box((-1.03, .42, .60), (.012, .40, .035), 'rope', .005)]
    # seat, dash, controls
    for s, m in ((1, 'seat'), (-1, 'seat')):
        B.append(box((s*.375, -1.02, .93), (.73, .56, .20), m, .065, (.05, 0, 0), seg=2))
        B.append(box((s*.375, -.765, 1.24), (.73, .16, .56), m, .06, (-.13, 0, 0), seg=2))
        for i in (-1, 0, 1): B.append(box((s*.375+i*.18, -.858, 1.24), (.014, .014, .40), 'primer', 0, (-.13, 0, 0)))
    B.append(box((-.44, -1.05, 1.032), (.24, .055, .01), 'tape', .003, (.05, 0, .6))); B.append(box((-.44, -1.05, 1.032), (.24, .055, .012), 'tape', .003, (.05, 0, -.5)))
    B.append(box((0, -1.02, .76), (1.44, .50, .18), 'paint_dark', .02))
    B.append(box((0, -1.79, 1.36), (1.50, .22, .22), 'paint_main', .06, (.12, 0, 0), seg=2))
    xs = [-.79, -.70, -.38, 0, .38, .70, .79]; fy = lambda x: -1.905+.30*abs(x/.80)**4
    B.append(sub(grid([[Vector((x, fy(x)+(-1.63+.13*abs(x/.8)**4-fy(x))*t, z)) for x in xs] for t, z in ((0, 1.49), (.9, 1.485), (1, 1.45))], 'seat'), 1, .035))
    for x, r, m in ((.40, .086, 'red'), (.20, .060, 'red'), (.60, .060, 'ink')):       # speed, fuel, heat
        c = (x, -1.690, 1.358); a = (0, 1, .12)
        B += [lathe([(r*1.15, -.02), (r*1.15, .02), (r, .026), (r*.94, .012)], 16, c, a, 'chrome'), lathe([(r*.96, .013), (0, .014)], 16, c, a, 'face')]
        g = -.6 if x > .3 else .7
        B.append(box((x+r*.3*math.sin(g), -1.671, 1.360+r*.3*math.cos(g)), (.012, .006, r*.95), m, 0, (0, g, 0)))
        for i in range(7):
            q = math.radians(-120+40*i); B.append(box((x+r*.80*math.sin(q), -1.6735, 1.359+r*.80*math.cos(q)), (.008, .004, .018), 'ink', 0, (0, q, 0)))
    B += [box((-.38, -1.685, 1.37), (.48, .02, .13), 'paint_second', .008, (.12, 0, 0)), box((-.38, -1.670, 1.40), (.10, .03, .022), 'chrome', .008)]
    for x in (-.03, .06): B.append(lathe([(.012, 0), (.012, .03), (.024, .035), (.024, .055), (0, .06)], 10, (x, -1.695, 1.345), (0, 1, .12), 'paint_second'))
    for x in (.30, .42, .56): B.append(box((x, -1.70, .78), (.085, .03, .13), 'steel', .01, (.5, 0, 0)))
    B.append(tube([(.40, -1.86, 1.00), (.40, -1.50, 1.275)], .034, 'paint_dark', 8))
    B += [tube([(0, -1.62, .66), (.0, -1.50, .98), (.02, -1.40, 1.16)], .016, 'steel', 6), lathe([(0, -.045), (.034, -.03), (.045, 0), (.034, .03), (0, .045)], 12, (.02, -1.395, 1.19), (0, .2, 1), 'paint_second')]
    # inside mirror with a pair of dice
    B += [box((0, -1.60, 1.955), (.27, .035, .085), 'chrome', .015, (.15, 0, 0)), tube([(0, -1.66, 2.03), (0, -1.61, 1.96)], .012, 'steel', 6),
          tube([(.05, -1.60, 1.93), (.055, -1.585, 1.80)], .005, 'rope', 4), tube([(.05, -1.60, 1.93), (.10, -1.585, 1.86)], .005, 'rope', 4),
          box((.055, -1.585, 1.775), (.062, .062, .062), 'paint_odd', .012, (.2, .3, .4)), box((.112, -1.58, 1.835), (.062, .062, .062), 'paint_odd', .012, (.5, .2, .9))]
    # side marker lamps on the roof edge
    for x in (-.42, 0, .42): B.append(lathe([(.05, 0), (.05, .014), (.036, .034), (0, .046)], 12, (x, -1.36-.02*(x == 0), 2.268+.014*(x == 0)), (0, -.3, 1), ['amber', 'chrome'], [1, 0, 0]))
    add('body', B)

    # ---- hood, hinged at the windscreen
    H = [hood_o]; ht = bvh([hood_o])
    crest = []
    for y in (-2.985, -2.95, -2.90, -2.83, -2.75, -2.65, -2.52, -2.38, -2.22, -2.08, -1.985):
        h, n, _, _ = ht.ray_cast(Vector((0, y, 2.2)), Vector((0, 0, -1)))
        if h: crest.append(h+Vector((0, 0, .009)))
    H.append(tube(crest, [.012]+[.019]*9+[.014], 'chrome', 6))
    H.append(lathe([(0, -.20), (.016, -.16), (.040, -.03), (.044, .03), (.030, .075), (0, .092)], 12, crest[3]+Vector((0, .03, .062)), (0, -1, .10), 'chrome')); H.append(box(crest[3]+Vector((0, .02, .025)), (.03, .06, .06), 'chrome', .01))   # ornament
    for s in (1, -1):
        for i in range(3):                                                             # vents
            y = -2.30+i*.11; h, n, _, _ = ht.ray_cast(Vector((s*1.2, y, 1.30)), Vector((-s, 0, 0)))
            if h: H.append(box(h+n*.004, (.02, .055, .15), 'paint_second', .009, (0, -s*.12, 0)))
    pd = decal(ht, (.24, -2.13, 2), (0, 0, -1), (0, 1, 0), blob(.13, .085, 4), 'primer'); H.append(pd)
    H.append(decal(ht, (.36, -2.33, 2), (0, 0, -1), (0, 1, 0), blob(.05, .035, 9), 'primer'))
    add('hood', H, (0, -1.92, 1.52))

    # ---- fenders with their headlamps
    for s, f, nm, m in ((1, fl, 'fender_L', 'paint_main'), (-1, fr, 'fender_R', 'paint_odd')):
        F = [f]; c = Vector((s*.70, -2.92, 1.075)); a = Vector((s*.05 if s > 0 else -.12, -1, .03 if s > 0 else -.09))
        F.append(lathe([(0, -.24), (.09, -.215), (.158, -.10), (.183, .05), (.184, .09)], 28, c, a, m))
        F.append(lathe([(.186, .06), (.205, .085), (.196, .122), (.168, .118)], 28, c, a, 'chrome'))
        F.append(lathe([(.17, .118), (.145, .146), (.085, .170), (0, .178)], 28, c, a, 'lamp'))
        ft = bvh([f])
        h, n, _, _ = ft.ray_cast(Vector((s*1.02, -2.62, 2)), Vector((0, 0, -1)))
        F.append(lathe([(.034, -.02), (.034, .02), (.03, .025), (.028, .055), (.012, .072), (0, .074)], 10, h, (s*.15, -.15, 1), ['chrome', 'amber'], [0, 0, 1, 1, 1]))
        if s > 0:                                                                      # riveted patch
            q = Vector((-.62, 0, -.78)); o0 = Vector((1.13, -2.10, 1.05))-q; up = Vector((0, 1, 0)).cross(q).normalized()
            F.append(decal(ft, o0, q, (0, 1, 0), rrect(.145, .085, .025), 'paint_second', 4, .009))
            for a, b in ((.115, .058), (-.115, .058), (.115, -.058), (-.115, -.058)):
                h, n, _, _ = ft.ray_cast(o0+Vector((0, 1, 0))*a+up*b, q); F.append(lathe([(.014, .006), (.012, .016), (0, .019)], 6, h, n, 'steel'))
        else: F.append(decal(ft, (-1.02, -2.25, 2), (0, 0, -1), (0, 1, 0), blob(.10, .06, 12), 'primer'))
        for y, z, w, h, sd in (((-2.44, .945, .15, .030, 3), (-2.66, .93, .035, .022, 5)) if s > 0 else ((-2.52, .95, .17, .034, 6), (-2.26, .95, .04, .022, 2), (-1.74, .78, .09, .05, 4))):
            F.append(decal(ft, (s*2, y, z), (-s, 0, 0), (0, 1, 0), blob(w, h, sd), 'rust', 1 if w < .06 else 3, .006))
        add(nm, F)
    # ---- front bumper, tied on at one end
    pts = smooth_path([(-1.12, -2.98, .47), (-1.02, -3.12, .475), (-.60, -3.20, .485), (0, -3.225, .50), (.60, -3.20, .51), (1.02, -3.12, .51), (1.12, -2.98, .51)], 3)
    P = [tube(pts,   .098, 'chrome', 8, flat=.36, up=(0, 1, 0))]
    for s in (1, -1):
        P.append(box((s*.42, -3.225, .515), (.085, .085, .28), 'chrome', .03, seg=2)); P.append(box((s*.40, -3.05, .56), (.07, .30, .06), 'frame', .015))
    for i in range(3): P.append(tube(smooth_path([(-.74+i*.032, -3.24, .49), (-.735+i*.032, -3.19, .585), (-.73+i*.032, -3.12, .50), (-.735+i*.032, -3.19, .395)], 2, True), .016, 'rope', 5, True))
    add('bumper_front', P)

    # ---- doors: the near one carries a sun-bleached round sign
    for s, nm in ((1, 'door_L'), (-1, 'door_R')):
        d = door(s); dt = bvh([d]); D = [d]
        W = [(-1.52, 1.545), (-1.45, 1.51), (-1.20, 1.505), (-.96, 1.51), (-.90, 1.55), (-.90, 1.75), (-.915, 1.93), (-.96, 1.985), (-1.12, 1.99), (-1.27, 1.985), (-1.34, 1.94), (-1.44, 1.74)]
        D.append(box((s*.93, -.93, 1.33), (.03, .15, .03), 'chrome', .012)); D.append(box((s*.91, -.985, 1.33), (.05, .03, .03), 'chrome', .008))
        for z in (.90, 1.28): D.append(tube([(s*.905, -1.70, z-.045), (s*.905, -1.70, z+.045)], .02, 'steel', 8))
        D.append(tube([(s*.885, -1.655, 1.425), (s*.905, -1.40, 1.425), (s*.908, -1.1, 1.425), (s*.897, -.83, 1.425)], .016, 'chrome', 6))
        if s > 0:
            D.append(decal(dt, (2, -1.24, 1.06), (-1, 0, 0), (0, 1, 0), [(.205*math.cos(t*math.pi/12), .205*math.sin(t*math.pi/12)) for t in range(24)], 'paint_second', 3, .003, .97))
            cact = lambda w, h, a, b: [(x+a, y+b) for x, y in rrect(w, h, min(w, h)*.98, 4)]
            for li, q in enumerate((cact(.030, .125, 0, -.005), cact(.019, .050, .083, .025), cact(.019, .042, -.083, -.005), cact(.045, .017, .045, -.018), cact(.045, .017, -.045, -.040))):
                D.append(decal(dt, (2, -1.24, 1.06), (-1, 0, 0), (0, 1, 0), q, 'paint_main', 1, .008+.0014*li, .95))
        else: D.append(decal(dt, (-2, -1.10, .98), (1, 0, 0), (0, 1, 0), rrect(.20, .12, .03), 'paint_second', 3, .007))
        for y, z, w, h, sd in ((-1.52, .79, .11, .035, 21), (-.94, .80, .06, .045, 22), (-1.60, 1.12, .022, .07, 23)): D.append(decal(dt, (s*2, y, z), (-s, 0, 0), (0, 1, 0), blob(w, h, sd+s), 'rust', 1 if w < .06 else 2))
        arm = [(s*.90, -1.63, 1.45), (s*1.02, -1.72, 1.52), (s*1.10, -1.74, 1.66)]
        if s > 0: D += [tube(smooth_path(arm, 3), .012, 'steel', 6), lathe([(0, -.022), (.08, -.018), (.112, -.004), (.115, .012), (.10, .018)], 16, (1.105, -1.735, 1.70), (-.15, 1, 0), 'paint_main'), lathe([(.102, .015), (0, .016)], 16, (1.105, -1.735, 1.70), (-.15, 1, 0), 'chrome')]
        add(nm, D, (s*.895, -1.70, 1.1))

    # ---- deck
    K = []; n = 11; pw = 2.30/n
    for i in range(n):
        m = 'wood_new' if i == 7 else 'wood'; t = rnd.uniform(.84, 1)
        x = -1.15+pw*(i+.5)
        if i == 3:                                                                     # one short mended plank
            K += [box((x, .55, 1.07), (pw-.012, 2.19, .06), m, .010, tint=t), box((x, 2.453, 1.07), (pw-.012, 1.594, .06), 'wood_new', .010, tint=.95)]
        else: K.append(box((x, 1.35, 1.07), (pw-.012, 3.80, .06), m, .010, tint=t))
        for y in (-.42, 1.35, 3.12): K.append(lathe([(.014, .003), (0, .003)], 6, (x, y, 1.0995), (0, 0, 1), 'steel'))
    for s in (1, -1): K.append(box((s*1.145, 1.35, .975), (.07, 3.84, .13), 'paint_main', .018, seg=2))
    K += [box((0, -.53, .975), (2.28, .06, .13), 'paint_main', .018), box((0, 3.235, .975), (2.36, .07, .13), 'paint_main', .018, seg=2)]
    for y in (-.1, .65, 1.35, 2.55, 3.0): K.append(box((0, y, .915), (2.2, .09, .10), 'frame', 0))
    for s in (1, -1): K.append(box((s*.40, 1.35, .845), (.10, 3.75, .10), 'wood_rail', .01, tint=.7))
    for s in (1, -1):
        K.append(lathe([(.066, 0), (.066, .02), (.05, .04), (0, .052)], 14, (s*.98, 3.268, .975), (0, 1, 0), ['red', 'chrome'], [1, 0, 0]))
        K.append(lathe([(.05, 0), (.05, .016), (.036, .034), (0, .042)], 12, (s*1.178, -.36, .975), (s, 0, 0), ['amber', 'chrome'], [1, 0, 0]))
        K.append(box((s*.94, 2.56, .66), (.36, .028, .44), 'rubber', .01, (.06, 0, 0)))
        # rear step hangers
        K.append(box((s*.62, 3.16, .73), (.06, .045, .46), 'steel', .012))
    K += [box((0, 3.13, .50), (1.56, .26, .06), 'wood', .016, seg=2), box((0, 3.262, .50), (1.58, .02, .075), 'steel', .006), box((0, 3.275, .965), (.32, .012, .13), 'paint_second', .006)]
    # side stirrup, near side
    K += [tube([(1.12, .80, .93), (1.14, .80, .52), (1.14, 1.20, .52), (1.12, 1.20, .93)], .022, 'steel', 8), box((1.13, 1.0, .53), (.11, .36, .035), 'wood', .01)]
    # grab handles
    add('deck', K)

    # ---- stake rails, one node each
    def section(name, a, b, posts, mend=None, lean=0):
        a, b = Vector(a), Vector(b); L = (b-a).length; u = (b-a).normalized(); ang = math.atan2(u.y, u.x); inn = Vector((-u.y, u.x, 0)); S = []
        for i in range(posts):
            p = a+u*(.09+(L-.18)*i/(posts-1)); S.append(box((p.x, p.y, 1.32), (.085, .055, .64), 'wood_rail', .012, (0, 0, ang), rnd.uniform(.80, .95)))
            q = p-inn*.034; S.append(box((q.x, q.y, 1.075), (.115, .022, .11), 'steel', 0, (0, 0, ang)))
            for z in (1.245, 1.48):
                q = p-inn*.028; S.append(lathe([(.018, 0), (0, .012)], 6, (q.x, q.y, z), -inn, 'steel'))
        for j, z in enumerate((1.245, 1.48)):
            c = (a+b)/2+inn*.045; m = 'wood_new' if mend == j else 'wood_rail'
            S.append(box((c.x, c.y, z), (L-.02, .036, .165), m, .012, (0, (.022 if mend == j else rnd.uniform(-.006, .006)), ang), rnd.uniform(.88, 1)))
        add(name, S, tuple(a+Vector((0, 0, 1.1)))if a.z == 0 else tuple(a))
    ys = [-.50, .74, 1.98, 3.22]
    for k in range(3):
        section(f'rail_L{k+1}', (1.095, ys[k]+.012, 0), (1.095, ys[k+1]-.012, 0), 2, 1 if k == 1 else None)
        section(f'rail_R{k+1}', (-1.095, ys[k+1]-.012, 0), (-1.095, ys[k]+.012, 0), 2, 0 if k == 2 else None)
    section('rail_F', (-1.04, -.50, 0), (1.04, -.50, 0), 3)

    # ---- loose dressing: rope coil and a strap on the rails
    R = []
    for i in range(3):
        rr = .135+.012*(i % 2); R.append(tube([(1.175+  .024*i, .34+rr*math.cos(t*math.pi/6.5)*.85, 1.34+rr*1.15*math.sin(t*math.pi/6.5)) for t in range(13)], .021, 'rope', 5, True))
    R.append(tube([(1.10, .34, 1.575), (1.16, .345, 1.58), (1.25, .34, 1.50), (1.25, .34, 1.44)], .017, 'rope', 6))
    add('rope_coil', R, (1.15, .34, 1.5))
    ch = []; A, Z = Vector((1.09, 3.20, 1.46)), Vector((-1.09, 3.20, 1.46))            # tailgate chain
    N = 15; cp = [A.lerp(Z, t/N)-Vector((0, 0, .30*(1-(2*t/N-1)**2))) for t in range(N+1)]
    for i in range(N):
        d = (cp[i+1]-cp[i]).normalized(); m = (cp[i]+cp[i+1])/2; sd = Vector((0, 1, 0)) if i % 2 else Vector((0, 0, 1)); sd = (sd-d*sd.dot(d)).normalized()
        ch.append(tube([m+d*.104*math.cos(t*math.pi/3)+sd*.042*math.sin(t*math.pi/3) for t in range(6)], .017, 'steel', 3, True))
    add('tail_chain', ch, tuple(A))

    # ---- the small moving parts
    ax = Vector((0, .60, .80)).normalized(); sc = Vector((.40, -1.475, 1.295))
    Zb = ax; Xb = Vector((1, 0, 0)); Yb = Zb.cross(Xb); Bm = Matrix((Xb, Yb, Zb)).transposed()
    S = [tube([sc+(Xb*math.cos(t*math.pi/15)+Yb*math.sin(t*math.pi/15))*.225 for t in range(30)], .024, 'paint_second', 7, True)]
    for t in (90, 210, 330):
        d = Xb*math.cos(math.radians(t))+Yb*math.sin(math.radians(t)); S.append(tube([sc-ax*.03+d*.03, sc-ax*.02+d*.22], .015, 'chrome', 6, flat=1.0))
    S.append(lathe([(0, -.07), (.045, -.07), (.055, -.03), (.055, 0), (.03, .016), (0, .018)], 14, sc, ax, 'paint_odd'))
    add('steering_wheel', S, sc, basis=Bm)
    add('handbrake', [tube([(.02, -1.30, .70), (.02, -1.33, 1.02), (.02, -1.30, 1.18)], .018, 'steel', 6), tube([(.02, -1.312, 1.14), (.02, -1.285, 1.27)], .031, 'paint_odd', 10), box((.02, -1.30, .71), (.10, .16, .07), 'frame', .015)], (.02, -1.30, .70))
    fa = Vector((.12, 0, .08)).normalized(); fc = Vector((1.10, .02, .80))
    add('fuel_cap', [lathe([(.07, 0), (.078, .012), (.078, .04), (.06, .055), (0, .058)], 14, fc, fa, 'red'), box(fc+fa*.066, (.024, .11, .03), 'red', .008, (0, math.atan2(.12, .08), 0))], fc)
    add('radiator_cap', [lathe([(.05, 0), (.058, .01), (.058, .035), (.045, .05), (0, .055)], 14, (0, -2.84, 1.205), (0, 0, 1), 'red'), box((0, -2.84, 1.262), (.095, .024, .026), 'red', .008)], (0, -2.84, 1.205))
    add('windscreen', ws)
    for nm, x, y in (('wheel_FL', WX, AXF), ('wheel_FR', -WX, AXF), ('wheel_RL', WX, AXR), ('wheel_RR', -WX, AXR)):
        parts[nm] = wheel(nm, (x, y, WR), 1 if x > 0 else -1, root, cap=nm != 'wheel_RR')
    parts['spare'] = wheel('spare', (0, 0, 0), 1, root, cap=False, r=.40, w=.24)
    parts['spare'].matrix_world = Matrix.Translation((-.10, -1.02, 2.435)) @ Matrix.Rotation(math.radians(-90), 4, 'Y') @ Matrix.Rotation(.5, 4, 'X')
    rp = []
    for y, w in ((-.17, .36), (.15, .37)):                                             # pulled tight over the tyre, hooked on the gutter
        P = [(-.755, 2.11), (-.735, 2.18), (-.10-w-.02, 2.535), (-.10-w+.06, 2.572), (-.10, 2.578), (-.10+w-.06, 2.572), (-.10+w+.02, 2.535), (.735, 2.18), (.755, 2.11)]
        rp.append(tube([(x, -1.02+y, z) for x, z in P], .034, 'strap', 6, flat=.28, up=(0, .001, 1)))
        for x in (-.755, .755): rp.append(box((x, -1.02+y, 2.115), (.03, .085, .05), 'steel', 0))
        rp.append(box((.42, -1.02+y, 2.462), (.085, .10, .03), 'steel', 0, (0, .87, 0)))
    add('spare_straps', rp, (0, -1.02, 2.3))
    return root, parts

def tris(parts): return {k: sum(len(p.vertices)-2 for p in o.data.polygons) for k, o in parts.items()}

def standins():
    material('bean1', '#4a7fe0', .4); material('bean2', '#f2c33c', .5); material('cage', '#5a4c58', .5); material('tiger', '#f08a2c', .6); material('eye', '#ffffff', .2); material('pupil', '#221b28', .3)
    out = []
    def bean(name, c, yaw, m):
        P = [lathe([(0, .28), (.13, .285), (.22, .34), (.268, .46), (.28, .62), (.27, .85), (.25, 1.12), (.24, 1.34), (.205, 1.48), (.13, 1.57), (.06, 1.60), (0, 1.605)], 24, (0, 0, 0), (0, 0, 1), m)]; sub(P[0], 1)
        for s in (1, -1):
            P += [tube([(s*.10, 0, .02), (s*.10, 0, .40)], .075, m, 12), sub(box((s*.105, -.04, .045), (.15, .26, .09), m, .03), 1),
                  tube(smooth_path([(s*.22, 0, 1.08), (s*.33, -.04, .90), (s*.36, -.10, .70)], 3), .056, m, 14)]
            P += [lathe([(.088*math.sin(t*math.pi/12), -.088*math.cos(t*math.pi/12)) for t in range(13)], 28, (s*.095, -.19, 1.32), (0, 0, 1), 'eye'), lathe([(0, -.02), (.03, -.014), (.034, .004), (0, .012)], 20, (s*.095, -.272, 1.315), (0, -1, 0), 'pupil')]
        o = join(name, P); o.matrix_world = Matrix.Translation(c) @ Matrix.Rotation(yaw, 4, 'Z'); out.append(o); return o
    bean('person_a', (.72, 2.78, 1.1), 3.6, 'bean1'); bean('person_b', (-.80, -.02, 1.1), 2.75, 'bean2')
    C = Vector((0, 1.40, 1.1)); L, W, H = 2.0, 1.1, 1.2; P = []
    for z in (.05, H-.04):
        for s in (1, -1): P += [box(C+Vector((s*(W/2-.03), 0, z)), (.06, L, .08), 'cage', .015), box(C+Vector((0, s*(L/2-.03), z)), (W, .06, .08), 'cage', .015)]
    P.append(box(C+Vector((0, 0, .05)), (W-.05, L-.05, .05), 'wood', .01))
    for i in range(10):
        for s in (1, -1): P.append(tube([C+Vector((s*(W/2-.03), -L/2+.1+i*(L-.2)/9, .05)), C+Vector((s*(W/2-.03), -L/2+.1+i*(L-.2)/9, H-.04))], .017, 'cage', 6))
    for i in range(6):
        x = -W/2+.09+i*(W-.18)/5
        for s in (1, -1): P.append(tube([C+Vector((x, s*(L/2-.03), .05)), C+Vector((x, s*(L/2-.03), H-.04))], .017, 'cage', 6))
        P.append(tube([C+Vector((x, -L/2, H-.02)), C+Vector((x, L/2, H-.02))], .017, 'cage', 6))
    P.append(lathe([(0, -.72), (.2, -.66), (.30, -.4), (.31, .3), (.26, .6), (0, .72)], 20, C+Vector((0, 0, .42)), (0, 1, 0), 'tiger'))
    out.append(join('cage', P)); return out
