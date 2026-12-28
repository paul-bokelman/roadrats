"""The farm truck: a rounded cab, tall plank walls, an open back. build(palette) returns (root, {name: object}).
Built in metres, x = the truck's left, y = backwards, z = up; the origin is on the ground."""
import bpy, math, random
from mathutils import Vector, Matrix
import kit, cab
from kit import *

# each paint: (colour on the sides, colour where the sun has bleached it)
PALETTES = {
    'turquoise': dict(main=('#3f978f', '#a4dccb'), second=('#e0cda4', '#fbf0d6'), odd=('#8a4f45', '#b67f6c'), dark='#2f5a62', sign='#f2e4c6', door=('#c9523a', '#f0a688')),
    'blue':      dict(main=('#5487b0', '#b3d3e4'), second=('#e0cda4', '#fbf0d6'), odd=('#b08a4c', '#e2c88e'), dark='#38506c', sign='#f2e4c6', door=('#5487b0', '#b3d3e4')),
    'cream':     dict(main=('#d9c492', '#f8ecc9'), second=('#3f978f', '#a4dccb'), odd=('#3f978f', '#a4dccb'), dark='#5b4a50', sign='#2f6f70', door=('#d9c492', '#f8ecc9')),
}
R_WHEEL, W_WHEEL = .50, .32
AXLE_F, AXLE_R, X_F, X_R = -2.78, 2.00, .99, 1.00
DECK, BED0, BED1, IN = 1.10, -.94, 3.66, 1.18       # floor's top; its front and back; half the width between the walls
RAIL = .75                                           # the walls' top rail, above the floor
OPEN = ((.50, 1.30), (2.86, 3.66))                  # two openings a side, steps under them
LEAN = Matrix.Translation((0, 0, .7)) @ Matrix.Rotation(math.radians(2.2), 4, 'Y') @ Matrix.Translation((0, 0, -.7))      # the cab sags to the driver's side
HITCH = Vector((0, 3.80, .55))
GATE = Vector((0, 3.675, 1.055)); GATE_H = .54      # the tailgate's hinge; how far it reaches

def ratio(side, top): return tuple(min(1, a/b) for a, b in zip(srgb(side), srgb(top)))

def materials(p):
    kit.MATS.clear(); kit.SIDE.clear()
    for n, r in (('main', .46), ('second', .46), ('odd', .5), ('door', .46)):
        material('paint_'+n, p[n][1], r, coat=.1); kit.SIDE['paint_'+n] = ratio(*p[n])
    material('paint_hold', '#f3cf6e', .5); kit.SIDE['paint_hold'] = ratio('#e2a02a', '#f3cf6e'); material('paint_dark', p['dark'], .5); material('paint_inside', '#d9d5ca', .55); material('toy_seal', '#473a52', .8); material('toy_dirt', '#a98a72', .8); material('paint_card', '#4f9d94', .55); kit.SIDE['paint_card'] = ratio('#3c8780', '#4f9d94'); material('paint_bare', '#b3b6b0', .4); kit.SIDE['paint_bare'] = ratio('#a3a7a3', '#b3b6b0'); material('paint_stain', '#b9a27e', .7); material('paint_stain2', '#cdbf9f', .7); material('paint_red', '#c23c33', .45)
    material('chrome', '#d9d3c8', .34, .7); material('steel', '#94929b', .5, .4); material('steel_frame', '#4d4452', .65); material('steel_rust', '#7d5650', .75); material('steel_engine', '#6f7480', .55)
    material('rubber', '#3b3543', .75); material('rubber_tyre', '#4b4450', .7); material('rubber_hole', '#2c2433', .9)
    material('wood', '#c49f76', .8); material('wood_old', '#a8917c', .85); material('wood_new', '#e3c08a', .75); material('wood_paint', '#86aaa0', .8); material('wood_cream', '#dccba6', .8)
    material('cloth_rope', '#e2c78e', .9); material('cloth_strap', '#c8553f', .8); material('cloth_seat', '#8d5246', .8); material('cloth_tape', '#c9c4c8', .7); material('cloth_primer', '#b98a76', .85); material('cloth_rust', '#8e5647', .9)
    material('cloth_hay', '#edc67a', .95); material('cloth_hay_dark', '#cf9f5a', .95); material('toy_cream', '#f2e4c6', .5); material('toy_red', '#c8483b', .45); material('toy_sign', p['sign'], .5); material('toy_mustard', '#d9a63c', .45)
    material('eye_lamp', '#fff0cb', .2, emit=.15); material('glow_lamp', '#fff1c4', .2, emit=1.); material('glow_red', '#8f1f1c', .3, emit=.6); material('eye_amber', '#ff9d2e', .3, emit=.15); material('eye_red', '#d9352f', .3)
    material('toy_bone', '#efe2c4', .6); material('toy_face', '#fbf3dc', .4); material('toy_ink', '#3a3040', .5); material('toy_sky', '#8cc4cf', .5)
    material('glass', '#d8f1f2', .05, alpha=.14)

# ---------------------------------------------------------------- the front
NOSE = [(0, -3.47), (.20, -3.465), (.40, -3.44), (.54, -3.37), (.60, -3.20), (.625, -2.95), (.66, -2.66), (.74, -2.38)]
SEAM = 1.30
def nose():
    rows = []
    for z in (.58, .66, .77, 1.12, 1.20, SEAM-.004):
        k = 1 if z > 1 else .92+.08*max(0, (z-.58)/.42); h = [(x*k, y, z) for x, y in NOSE]
        rows.append([Vector((-x, y, z)) for x, y, z in h[:0:-1]]+[Vector(p) for p in h])
    o = sub(grid(rows, ['paint_main', 'steel_frame'], hole=lambda r, c: 4 <= c <= 9 and 2 <= r <= 2), 1, .03, rim=True); return worn(o)

def hood():
    """Broad, with a raised middle; it slopes down to the nose, so the driver sees the road over it."""
    ff = [1, .96, .86, .55, .30, .10, 0, 0]; crest = lambda y: 1.545-.23*max(0, min(1, (-2.38-y)/.98)); rows = []
    for f, sx, dy in ((0, 1, 0), (.14, 1.012, -.005), (.50, 1.0, .015), (.78, .93, .05), (.92, .74, .12), (.965, .46, .20), (1, .20, .27), (1.0, 0, .30)):
        h = []
        for i, ((x, y), w) in enumerate(zip(NOSE, ff)):
            yy = y+dy*w if i < 7 else -2.46+.10*(x*sx/.74)**2
            h.append((x*sx, yy, SEAM+.004+(crest(yy)-SEAM)*f))
        rows.append([Vector((-x, y, z)) for x, y, z in h[:0:-1]]+[Vector(p) for p in h])
    o = grid(rows, ['paint_main', 'steel_frame']); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    if sum(p.normal.z for p in o.data.polygons) < 0: o.data.flip_normals()
    return worn(sub(o, 1, .028, rim=True))

FENDER = [  # y, z, inner x, outer x
    (-3.42, .52, .50, 1.13), (-3.49, .64, .49, 1.17), (-3.51, .86, .48, 1.20), (-3.46, 1.08, .49, 1.215), (-3.31, 1.225, .52, 1.22),
    (-3.02, 1.29, .56, 1.22), (-2.70, 1.29, .60, 1.22), (-2.42, 1.215, .68, 1.22), (-2.22, 1.05, .86, 1.215), (-2.08, .84, .90, 1.20),
    (-1.96, .69, .90, 1.185), (-1.84, .625, .90, 1.18)]
SECT = [(0, .12), (.12, .035), (.40, 0), (.72, .008), (.91, .06), (.985, .145), (1.0, .235), (.985, .268)]
def fender(side, mat):
    rows = []
    for i, (y, z, xi, xo) in enumerate(FENDER):
        a, b = FENDER[max(0, i-1)], FENDER[min(len(FENDER)-1, i+1)]
        t = Vector((0, b[0]-a[0], b[1]-a[1])).normalized(); n = Vector((0, -t.z, t.y)); k = 1 if i < 9 else (.72, .36, .16)[i-9]
        rows.append([Vector((side*(xi+(xo-xi)*s), y, z))-n*(d*k) for s, d in SECT])
    o = grid(rows, [mat, 'steel_frame']); c = Vector((side*.9, AXLE_F, .5))
    if sum((p.normal.dot(p.center-c)*p.area for p in o.data.polygons)) < 0: o.data.flip_normals()
    return worn(sub(o, 1, .03, rim=True))

# ---------------------------------------------------------------- wheels
def wheel(name, c, side, parent, r=R_WHEEL, w=W_WHEEL, rim='paint_main', wall='paint_second', cap='chrome', twin=0, lugs=10, tread=True, seg=24):
    """twin: a second tyre this far further in. cap None: bare nuts."""
    k = r/.46; h = w/2; ax = (side, 0, 0); C = Vector(c); P = []
    for t in ((0, twin) if twin else (0,)):
        cc = C-Vector((side*t, 0, 0)); M = Matrix.Translation(cc) @ frame_to(ax)
        prof = [(.265*k, -h*.60), (.34*k, -h*.99), (.405*k, -h*.96), (.440*k, -h*.74), (.452*k, -h*.35), (.452*k, h*.35), (.440*k, h*.74), (.405*k, h*.96), (.34*k, h*.99), (.285*k, h*.86), (.265*k, h*.55)]
        P.append(lathe(prof, seg if not t else 18, cc, ax, ['rubber_tyre', wall or 'rubber_tyre'], [0, 0, 0, 0, 0, 0, 0, 0, 1, 0]))
        for i in range(lugs if tread else 0):
            for s in ((-1, 1) if not t else (1,)):
                a = 2*math.pi*(i+(.25 if s > 0 else -.25))/lugs; b = box((0, 0, 0), (.10*k, h*.84, .040*k), 'rubber', 0, taper=(.74, .84), open=True)
                b.data.transform(Matrix.Rotation(math.pi/2, 4, 'Y') @ Matrix.Rotation(math.pi/2, 4, 'Z')); b.data.transform(M @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Translation((.449*k, 0, s*h*.50))); P.append(b)
    M = Matrix.Translation(C) @ frame_to(ax)
    P.append(lathe([(.285*k, h*.60), (.283*k, h*.86), (.262*k, h*.90), (.240*k, h*.70), (.205*k, h*.41), (0, h*.40)], seg-2, c, ax, rim))
    P.append(lathe([(.28*k, -h*.55), (.16*k, -h*.2), (0, -h*.2)], 10, C-Vector((side*twin, 0, 0)), ax, 'steel_frame'))
    if cap: P.append(lathe([(.172*k, h*.42), (.172*k, h*.62), (.150*k, h*.80), (.090*k, h*.94), (.045*k, h*1.00), (0, h*1.03)], 16, c, ax, cap))
    else:
        P.append(lathe([(.085*k, h*.40), (.085*k, h*.72), (.06*k, h*.84), (0, h*.86)], 12, c, ax, 'steel_rust'))
        for i in range(6):
            n = lathe([(.026*k, 0), (.026*k, .035), (.0, .042)], 6, (0, 0, 0), (0, 0, 1), 'steel'); n.data.transform(M @ Matrix.Rotation(2*math.pi*i/6, 4, 'Z') @ Matrix.Translation((.150*k, 0, h*.42))); P.append(n)
    return join(name, P, c, parent)

# ---------------------------------------------------------------- boards
def board(c, size, mat, rot=(0, 0, 0), tint=1., seg=2, wob=.004, bevel=.013): return box(c, size, mat, bevel, rot, tint, seg, wob=wob)
def nail(p, axis, r=.016, h=.010): return lathe([(r, 0), (0, h)], 6, p, axis, 'steel_rust')

def broken(y0, y1, x, z, h, t, mat, side):
    """A board snapped off: long splinters at y1."""
    r = random.Random(5); n = 5; pts = [(y0, z-h/2)]+[(y1-(.02 if i % 2 else .15)*r.uniform(.6, 1.2)+.06*(i/n), z-h/2+h*i/(n-1)) for i in range(n)]+[(y0, z+h/2)]
    vs = [Vector((x+s*t/2, a, b)) for s in (-1, 1) for a, b in pts]; m = len(pts)
    o = mesh(vs, [tuple(range(m)), tuple(range(2*m-1, m-1, -1))]+[(i, (i+1) % m, m+(i+1) % m, m+i) for i in range(m)], mat); uv = o.data.uv_layers.new(name='UVMap')
    for l in o.data.loops: v = o.data.vertices[l.vertex_index].co; uv.data[l.index].uv = (v.y+3, v.z)
    b = o.modifiers.new('b', 'BEVEL'); b.width = .010; b.segments = 1; return apply(o)

def build(palette='turquoise'):
    materials(PALETTES[palette]); rnd = random.Random(7); parts = {}
    root = link(bpy.data.objects.new('truck', None)); bpy.context.view_layer.update()
    def add(name, objs, pivot=(0, 0, 0), parent=root, basis=None, lean=False):
        if lean: move(objs, LEAN); pivot = LEAN @ Vector(pivot) if tuple(pivot) != (0, 0, 0) else pivot; basis = LEAN.to_3x3() @ basis if basis else None
        parts[name] = join(name, objs, pivot, parent, basis); return parts[name]
    # ---- cab, nose, engine
    B, panes = cab.parts(); move(B, cab.GROW); move(panes, cab.GROW); ns = nose(); B.append(ns)
    B.append(box((0, -1.72, .69), (1.84, 1.36, .06), 'steel_frame', .015))
    ey, ez = -.52, .03
    B += [box((0, -2.36+ey, .88+ez), (.42, .62, .34), 'steel_engine', .05), box((0, -2.36+ey, 1.09+ez), (.26, .60, .13), 'paint_red', .04, seg=2)]
    B += [lathe([(0, -.05), (.10, -.05), (.175, -.03), (.175, .045), (.16, .06), (.03, .07), (.03, .10), (0, .10)], 20, (0, -2.26+ey, 1.28+ez), (0, 0, 1), 'paint_second'), tube([(0, -2.26+ey, 1.12+ez), (0, -2.26+ey, 1.24+ez)], .05, 'steel', 8)]
    for i in range(3): B.append(tube(smooth_path([(-.13, -2.52+i*.17+ey, 1.12+ez), (-.28, -2.50+i*.17+ey, 1.17+ez), (-.32, -2.36+i*.05+ey, 1.02+ez), (-.25, -2.3+ey, .92+ez)], 2), .016, 'toy_red', 4))
    B += [box((0, -3.30, .905), (.70, .11, .56), 'steel_frame', .02), box((0, -3.30, 1.19), (.56, .16, .08), 'chrome', .03, seg=2), tube(smooth_path([(.15, -3.26, 1.18), (.20, -3.10, 1.21), (.16, -2.98, 1.10)], 3), .04, 'rubber', 8), box((.44, -2.75, 1.05), (.22, .34, .22), 'toy_ink', .02), box((.44, -2.75, 1.17), (.23, .35, .03), 'toy_red', .01)]
    # the grille: a crooked grin with fat teeth, one gone, one gold
    B.append(box((0, -3.40, .945), (1.06, .03, .40), 'rubber_hole', 0)); front = lambda x: -3.485+.40*abs(x)**2.6
    lip_t = lambda x: 1.045+.080*(abs(x)/.5)**2+.030*x/.5; lip_b = lambda x: .735+.250*(abs(x)/.5)**2.2+.030*x/.5; gx = [-.56+i*.08 for i in range(15)]
    for lo, hi in ((lambda x: .690, lip_b), (lip_t, lambda x: 1.140)):                # the paint round the mouth
        g = grid([[Vector((x, front(x)+.014, f(x))) for x in gx] for f in (lo, hi)], 'paint_main')
        if sum(p.normal.y for p in g.data.polygons) > 0: g.data.flip_normals()
        B.append(g)
    lx = [-.52+i*.08 for i in range(14)]; B.append(tube([(x, front(x)-.014, lip_t(x)) for x in lx]+[(x, front(x)-.014, lip_b(x)) for x in lx[::-1]], .052, 'paint_second', 6, True))
    g = grid([[Vector((x, front(x)+.05, f(x))) for x in gx] for f in (lip_b, lip_t)], 'rubber_hole')      # the dark of the mouth
    if sum(p.normal.y for p in g.data.polygons) > 0: g.data.flip_normals()
    B.append(g)
    for i in range(6):                                                                 # six big teeth hang from the top lip; one is gone, one is gold
        x = -.39+i*.156+rnd.uniform(-.008, .008); h = (lip_t(x)-lip_b(x))*(.80 if abs(x) > .3 else .66)
        if i != 4: B.append(box((x, front(x)-.004, lip_t(x)-.022-h/2), (.132, .05, h), 'toy_mustard' if i == 1 else 'toy_bone', .028, (0, rnd.uniform(-.06, .06), 0), rnd.uniform(.94, 1.04)))
    # sills, running boards
    for s in (1, -1):
        B.append(box((s*.90, -1.62, .60), (.12, 1.30, .14), 'paint_dark', .02)); B.append(box((s*1.055, -1.42, .52), (.34, 1.00, .07), 'paint_dark', .028, seg=2))
        for i in range(4): B.append(box((s*(.95+.07*i), -1.42, .559), (.032, .84, .018), 'rubber', 0))
    # roped on to the left half of the roof: a rolled mattress on a bent rack, a shovel, a bucket; the right half is for riding
    rk = [(.03, -1.86), (.70, -1.84), (.72, -1.12), (.05, -1.14)]; B.append(tube([(x, y, 2.575+.014*i) for i, (x, y) in enumerate(rk)], .020, 'steel_rust', 6, True))
    for x, y in rk: B.append(tube([(x, y, 2.58), (x*.96, y, 2.40)], .018, 'steel_rust', 6))
    mc = Vector((.36, -1.50, 2.715)); n = 11; B.append(lathe([(0, -.44)]+[(.142+.006*(i % 2), -.43+.86*i/n) for i in range(n+1)]+[(0, .44)], 12, mc, (.05, 1, .02), ['toy_cream', 'toy_red'], [0]+[i % 2 for i in range(n)]+[0]))
    for y in (-.27, .24): B.append(tube([mc+Vector((.165*math.cos(t), y, .165*math.sin(t)-.02)) for t in [i*math.pi/6 for i in range(12)]], .016, 'cloth_rope', 4, True))
    B.append(tube(smooth_path([(.72, -1.52, 2.58), (.62, -1.50, 2.78), (.36, -1.49, 2.878), (.12, -1.47, 2.80), (.04, -1.50, 2.59)], 3), .014, 'cloth_rope', 4))
    B += [tube([(.63, -1.02, 2.615), (.645, -1.93, 2.60)], .019, 'wood_new', 6), tube([(.645, -1.90, 2.60), (.647, -2.02, 2.60)], .026, 'steel', 6), box((.65, -2.14, 2.585), (.23, .27, .022), 'steel_rust', .008, (.10, 0, .06), taper=(.9, .8))]      # a shovel along the rack, for the sand
    bk = Vector((.76, -1.09, 2.38)); B += [lathe([(0, -.13), (.085, -.13), (.115, .10), (.122, .11)], 12, bk, (-.06, .10, 1), 'paint_second'), tube([bk+Vector((.11*math.cos(t), .02, .10+.17*abs(math.sin(t)))) for t in [i*math.pi/6 for i in range(7)]], .009, 'steel', 4)]      # a bucket hangs off its back corner
    for x, zz, sh, m, sd in ((.66, 1.90, blob(.062, .062, 41, 14, .04), 'toy_mustard', 0), (.66, 1.90, blob(.028, .028, 42, 10, .04), 'toy_red', 1), (.655, 1.755, rrect(.075, .038, .012, 3), 'toy_sky', 0), (-.665, 1.775, rrect(.07, .045, .012, 3), 'toy_red', 0), (-.665, 1.775, rrect(.045, .014, .005, 2), 'toy_cream', 1)):      # stickers on the cab's back, where the riders look all day
        B.append(decal(bvh([B[0]]), cab.big((x, .5, zz)), (0, -1, 0), (1, .12 if x < .66 else -.06, 0) if not sd else (1, 0, 0), sh, m, 2, .005+.004*sd))
    it = bvh([B[0]]); up = Vector((0, 0, 1))                                              # inside, what the driver looks at all day: a stained headliner, a taped tear, chips round the glass
    for x, y, w, h, sd in ((.36, -1.30, .17, .11, 51), (-.36, -1.22, .12, .15, 52), (.55, -1.00, .10, .08, 53), (-.08, -.93, .20, .09, 54)):
        B += [decal(it, cab.big((x, y, 1.7)), up, (1, .2*sd % 3 - .3, 0), blob(w, h, sd, 16, .22), 'paint_stain', 2, .004), decal(it, cab.big((x+.008, y+.006, 1.7)), up, (1, 0, 0), blob(w*.84, h*.82, sd, 16, .22), 'paint_stain2', 2, .0065)]
    for a in (.5, -.6): B.append(decal(it, cab.big((.05, -1.12, 1.7)), up, (1, a, 0), rrect(.085, .017, .004, 2), 'cloth_tape', 2, .008+.002*a))
    for to, w, h, sd in (((.80, -1.80, 1.62), .020, .045, 61), ((.86, -1.70, 2.07), .035, .013, 62), ((.30, -1.95, 2.10), .05, .012, 63), ((-.80, -1.82, 1.60), .018, .04, 64), ((-.45, -1.95, 2.09), .04, .012, 65)):
        o = cab.big((.1, -1.2, 1.75)); d = cab.big(to)-o; B.append(decal(it, o, d, up.cross(d), blob(w, h, sd, 12, .3), 'toy_dirt', 2, .004))
    for s in (1, -1):                                                                  # hinge pins, for when a door is gone
        for z in (.90, 1.28): B += [tube([cab.big((s*.893, -1.70, z-.06)), cab.big((s*.893, -1.70, z+.07))], .013, 'steel', 6), box(cab.big((s*.875, -1.69, z-.052)), (.06, .06, .03), 'steel_frame', .008), box(cab.big((s*.900, -1.745, z+.005)), (.012, .075, .085), 'steel', .004, (0, 0, s*.5))]      # and a leaf of each hinge, bent out
    move(B, LEAN); move(panes, LEAN)                                                   # all of the cab sags to the left; what follows stands straight
    # chassis
    for s in (1, -1):
        B += [box((s*.42, 1.30, .80), (.10, 4.70, .16), 'steel_frame', .012), box((s*.42, -2.2, .60), (.10, 2.5, .13), 'steel_frame', .012)]
        B.append(box((s*.42, AXLE_R, .62), (.11, 1.0, .08), 'steel', .02, taper=(1, .7))); B.append(box((s*.64, AXLE_F, .54), (.46, .10, .10), 'steel_frame', .02))
    B += [tube([(-.85, AXLE_R, .50), (.85, AXLE_R, .50)], .06, 'steel_frame', 8), lathe([(0, -.16), (.12, -.13), (.18, 0), (.12, .13), (0, .16)], 14, (0, AXLE_R, .50), (0, 1, 0), 'steel'), tube([(0, -2.3, .70), (0, AXLE_R-.1, .54)], .04, 'steel', 8), box((0, .9, .80), (.8, .10, .12), 'steel_frame', .01)]
    for s in (1, -1):
        B.append(box((s*.42, -3.52, .60), (.08, .30, .07), 'steel_frame', .015))        # what the bumper hangs on
        for y, x0, x1 in ((AXLE_F, .76, .955), (AXLE_R, .58, .97)):                    # bare hubs, for when a wheel is gone
            B.append(lathe([(0, 0), (.15, 0), (.165, .02), (.165, x1-x0-.03), (.10, x1-x0), (0, x1-x0)], 12, (s*x0, y, R_WHEEL), (s, 0, 0), 'steel_rust'))
            B.append(lathe([(.165, x1-x0-.030), (.168, x1-x0-.012), (.105, x1-x0+.004)], 12, (s*x0, y, R_WHEEL), (s, 0, 0), 'steel'))      # scraped bright where it has dragged
            for i in range(5): t = i*2*math.pi/5+.3; B.append(tube([(s*(x1-.01), y+.07*math.cos(t), R_WHEEL+.07*math.sin(t)), (s*(x1+.035), y+.07*math.cos(t), R_WHEEL+.07*math.sin(t))], .013, 'steel', 4))
    # a fat stack behind the door, leaning out and back
    B += [tube(smooth_path([(-.35, -2.1, .60), (-.55, -1.1, .60), (-1.02, -.86, .66), (-1.12, -.86, .86), (-1.13, -.87, 1.5), (-1.17, -.84, 2.25), (-1.235, -.76, 2.61), (-1.295, -.645, 2.785)], 2), .052, 'steel_rust', 8), tube([(-1.128, -.87, 1.22), (-1.166, -.843, 2.12)], .094, 'chrome', 10)]
    B += [lathe([(.062, 0), (.064, .02), (0, .026)], 10, (-1.312, -.612, 2.847), (-.3, .5, 1), 'steel_rust'), tube([(-1.290, -.662, 2.760), (-1.300, -.590, 2.807), (-1.304, -.572, 2.831)], .014, 'steel_rust', 6)]        # its flap, on a hinge at the back
    # fuel tank under the RIGHT side (the pumps' hoses reach there), its filler big and low; a box under the left
    B += [lathe([(0, -.45), (.13, -.45), (.185, -.435), (.216, -.395), (.222, -.35), (.222, .35), (.216, .395), (.185, .435), (.13, .45), (0, .45)], 18, (-.96, .06, .74), (0, 1, 0), 'paint_second'), tube([(-1.05, .06, .725), (-1.225, .06, .765)], .092, 'steel', 12)]
    for y in (-.25, .37): B.append(tube([(-.96+.232*math.cos(a), y, .74+.232*math.sin(a)) for a in [i*math.pi/7 for i in range(14)]], .018, 'steel_rust', 4, True))
    B += [box((.98, .10, .76), (.42, .72, .36), 'paint_odd', .035, seg=2), box((1.196, .10, .80), (.03, .10, .11), 'chrome', .012), box((1.193, .10, .90), (.012, .66, .018), 'toy_ink', 0)]
    # a tin lid on the dash, where the pills live
    dash = bvh([o for o in B if o and o.data.materials[0].name.startswith('cloth_seat')]); pills, _, _, _ = dash.ray_cast(cab.big((-.15, -1.735, 1.9)), Vector((0, 0, -1)))
    B.append(lathe([(0, .004), (.062, .004), (.064, .030), (.072, .032), (.076, .024), (.074, -.006), (0, -.006)], 18, pills, (0, 0, 1), 'paint_second'))
    rc = (0, -3.30, 1.225); B += move([lathe([(.055, 0), (.064, .01), (.064, .04), (.05, .055), (0, .06)], 14, rc, (0, 0, 1), 'paint_red'), box((0, -3.30, 1.283), (.11, .028, .024), 'paint_red', .008)], LEAN)
    add('body', B); parts['windscreen'] = join('windscreen', panes, (0, 0, 0), root)
    # ---- bonnet, hinged at the windscreen
    hd = hood(); move_near(hd, (-.30, -3.18, 1.38), .30, (0, 0, -.03)); move_near(hd, (.50, -3.05, 1.40), .36, (.01, -.02, -.022)); ht = bvh([hd]); H = [hd]; crest = []
    for y in (-3.36, -3.34, -3.32, -3.20, -3.05, -2.88, -2.70, -2.54, -2.47):
        h, n, _, _ = ht.ray_cast(Vector((0, y, 2.4)), Vector((0, 0, -1)))
        if h: crest.append(h+Vector((0, 0, .002)))
    H.append(tube(crest, [.008]+[.012]*(len(crest)-2)+[.009], 'chrome', 6))
    hh, _, _, _ = ht.ray_cast(Vector((0, -5, crest[0].z-.075)), Vector((0, 1, 0))); hc = (hh+Vector((0, -.03, 0))) if hh else crest[0]+Vector((0, -.06, -.075)); H += [box(hc, (.20, .13, .12), 'cloth_seat', .045, seg=2), box(hc+Vector((0, 0, -.045)), (.26, .15, .03), 'steel_rust', .012)]
    for sd, pts in ((1, [(.04, 0, 0), (.32, .02, -.015), (.60, .0, -.025), (.87, -.07, -.02), (1.05, -.17, .035)]), (-1, [(.04, 0, 0), (.28, .03, -.01), (.50, .03, -.02), (.60, .01, -.01)])):      # a steer's horns; the right one snapped
        q = smooth_path([hc+Vector((sd*x, y, z)) for x, y, z in pts], 3); n = len(q)-1; H.append(tube(q, [.072*(1-i/n)**.8+.007 if sd > 0 else .072-.026*i/n for i in range(n+1)], 'toy_bone', 8))
    for i in range(3):
        y = -2.86+i*.13; h, n, _, _ = ht.ray_cast(Vector((-1.4, y, 1.385)), Vector((1, 0, 0)))
        if h: H.append(box(h+n*.004, (.022, .064, .08), 'paint_second', .010, (0, .10, 0)))
    for text, y, z, sz, cross in (('7', .52, -2.70, .11, 1), ('12', .37, -2.72, .11, 1), ('3', .21, -2.74, .15, 0)):      # on the hood's top, where the driver reads it: y is x here, z is y
        H.append(words(text, sz, 'toy_sign', (y, z, 3), (-1, .06, 0), (-.06, -1, 0), ht, .006, .96, .003, 1.0, 0, 9))
        if cross:
            for k in (.38, -.30): H.append(decal(ht, (y, z, 3), (0, 0, -1), (-1, k, 0), rrect(.075 if text == '12' else .055, .011, .004, 2), 'paint_red', 2, .012))
    for x, y, w, h, sd in ((.30, -2.72, .15, .09, 4), (.42, -2.98, .055, .04, 9), (-.34, -2.62, .10, .13, 14)): H.append(decal(ht, (x, y, 3), (0, 0, -1), (0, 1, 0), blob(w, h, sd), 'cloth_primer'))
    add('hood', [h for h in H if h], (0, -2.42, 1.54), lean=True)
    # ---- front wings with their lamps, a lid over each eye
    for s, nm, m in ((1, 'fender_L', 'paint_main'), (-1, 'fender_R', 'paint_odd')):
        f = fender(s, m); move_near(f, (s*1.18, -3.40, .78) if s > 0 else (-1.15, -3.36, 1.14), .28, (-s*.05, .06, 0) if s > 0 else (.05, .05, -.08)); ft = bvh([f]); F = [f]
        c = Vector((s*.86, -3.47, .995)); a = Vector((s*.03 if s > 0 else -.10, -1, .02 if s > 0 else -.08)).normalized()
        F.append(lathe([(0, -.10), (.150, -.08), (.190, .0), (.194, .055)], 28, c, a, m))
        if s > 0: piv = c+a*.09; lamp = [lathe([(.196, .03), (.214, .055), (.204, .092), (.172, .088)], 28, c, a, 'chrome'), lathe([(.175, .088), (.148, .116), (.085, .140), (0, .148)], 28, c, a, 'eye_lamp')]
        else:                                                                          # an empty socket; its lamp hangs by the wire
            F += [lathe([(.176, .048), (.10, .060), (0, .064)], 20, c, a, 'rubber_hole'), lathe([(.196, .03), (.210, .050), (.198, .078), (.172, .062)], 20, c, a, 'steel_rust')]
            piv = c+a*.075+Vector((.04, 0, -.05)); q = piv+Vector((.085, -.11, -.275)); d = Vector((.30, -.72, -.62)).normalized()
            lamp = [tube(smooth_path([piv, piv+Vector((.05, -.08, -.05)), q+Vector((-.03, .07, .12)), q-d*.06], 3), .013, 'rubber', 5), lathe([(0, -.115), (.10, -.085), (.138, -.02), (.142, .03)], 16, q, d, 'chrome'), lathe([(.144, .01), (.158, .03), (.150, .062), (.127, .058)], 16, q, d, 'chrome'), lathe([(.129, .058), (.105, .080), (.06, .094), (0, .099)], 16, q, d, 'eye_lamp', tint=.8)]
        rows = []                                                                      # the lid
        X = Vector((1, 0, 0)); X = (X-a*X.dot(a)).normalized(); Z = X.cross(a).normalized(); Z = Z if Z.z > 0 else -Z
        for d, rr in ((.02, .206), (.10, .222), (.17, .222), (.205, .216)): rows.append([c+a*d+(X*math.cos(t)+Z*math.sin(t))*rr for t in [math.radians(16+i*14.8) for i in range(11)]])
        v = grid(rows, m); 
        if sum(p.normal.z for p in v.data.polygons) < 0: v.data.flip_normals()
        v.data.transform(Matrix.Translation(c+Z*(.045 if s > 0 else -.050)) @ Matrix.Rotation(math.radians(-15 if s > 0 else -20), 4, a) @ Matrix.Translation(-c))      # one brow raised, one lid drooping over the dead eye
        F.append(worn(sub(v, 0, .022)))
        h, n, _, _ = ft.ray_cast(Vector((s*1.02, -3.02, 2)), Vector((0, 0, -1))); F.append(lathe([(.040, -.02), (.040, .02), (.035, .025), (.032, .060), (.014, .080), (0, .083)], 12, h, (s*.12, -.15, 1), ['chrome', 'eye_amber'], [0, 0, 1, 1, 1]))
        if s > 0:                                                                      # a riveted patch
            q = Vector((-.62, 0, -.78)); o0 = Vector((1.16, -2.52, 1.14))-q; up = Vector((0, 1, 0)).cross(q).normalized(); F.append(decal(ft, o0, q, (0, 1, 0), rrect(.15, .085, .025), 'paint_second', 4, .009))
            for i, j in ((.12, .058), (-.12, .058), (.12, -.058), (-.12, -.058)):
                h, n, _, _ = ft.ray_cast(o0+Vector((0, 1, 0))*i+up*j, q)
                if h: F.append(lathe([(.015, .006), (.013, .018), (0, .021)], 6, h, n, 'steel'))
        for y, z, w, h, sd in (((-2.90, 1.08, .16, .032, 3), (-3.16, 1.06, .04, .024, 5)) if s > 0 else ((-3.0, 1.08, .19, .036, 6), (-2.66, 1.09, .045, .024, 2), (-2.16, .92, .09, .05, 4))): F.append(decal(ft, (s*2, y, z), (-s, 0, 0), (0, 1, 0), blob(w, h, sd), 'cloth_rust', 1 if w < .06 else 3, .006))
        add(nm, F, lean=True); add('headlight_'+nm[-1], lamp, piv, lean=True)
        if s > 0: add('headlight_glow', [lathe([(.171, .091), (.147, .120), (.085, .144), (0, .152)], 20, c, a, 'glow_lamp')], piv, lean=True)      # shown when the lamp is lit
    # ---- bumper, tied on at one end
    pts = smooth_path([(-1.20, -3.46, .455), (-1.10, -3.62, .46), (-.64, -3.70, .485), (0, -3.725, .525), (.64, -3.70, .56), (1.10, -3.62, .58), (1.20, -3.46, .585)], 2); P = [tube(pts, .118, 'chrome', 8, flat=.36, up=(0, 1, 0))]
    for s in (1, -1): P.append(box((s*.46, -3.728, .525+s*.03), (.10, .10, .32), 'chrome', .038, seg=2))
    for i in range(3): P.append(tube(smooth_path([(-.80+i*.036, -3.745, .50), (-.795+i*.036, -3.69, .615), (-.79+i*.036, -3.60, .51), (-.795+i*.036, -3.69, .39)], 2, True), .018, 'cloth_rope', 5, True))
    add('bumper_front', P, (-.80, -3.69, .50))
    # ---- doors, with the farm's name; a mirror on each
    for s, nm in ((1, 'L'), (-1, 'R')):
        t = []; D = cab.door_parts(s, 'paint_door' if s > 0 else 'paint_main', t); move(D, cab.GROW); dt = bvh([D[0]]); rt = (0, s, 0); mid = Vector((s*1.05, -1.645, 1.20)); up = Vector((0, 0, 1))
        if s > 0:                                                                      # a door off an ice lorry: its name rolled over, the farm's written on the patch
            D.append(words('ICE', .36, 'paint_door', mid+up*.15, rt, up, dt, .004, .62, 0, 1.0, 0, 2))
            D.append(decal(dt, (s*2, -1.63, 1.085), (-s, 0, 0), (0, 1, .07), rrect(.43, .175, .03), 'paint_main', 4, .006))
            for text, size, dz in (('LITTLE HOPE', .125, -.055), ('FARM', .150, -.19)): D.append(words(text, size, 'toy_sign', mid+up*dz, rt, Vector((0, -.07*s, 1)).normalized(), dt, .011, .97, .003, 1.0, 0, 4))
        else:
            for text, size, dz, m, arc in (('LITTLE HOPE', .160, .120, 'toy_sign', .028), ('FARM', .200, -.045, 'toy_sign', 0), ('HAY  EGGS  ADVICE', .080, -.205, 'toy_sign', 0)):
                D.append(words(text, size, m, mid+up*dz, rt, up, dt, .006, .97, .003, 1.0, arc, 3+s))
            D.append(decal(dt, (s*2, -1.925, .995), (-s, 0, 0), (0, 1, -.05), rrect(.155, .052, .02), 'paint_second', 3, .009))     # "ADVICE" painted out
        base = cab.big((s*.90, -1.63, 1.45)); c = Vector((s*1.27, -2.23, 1.93)); arm = smooth_path([base, base+Vector((s*.15, -.06, .06)), c+Vector((0, .02, -.17)), c+Vector((0, .02, -.02))], 3)
        a = Vector((-s*.18, 1, 0)).normalized(); sx = Vector((0, 0, 1)).cross(a).normalized(); bk = [c+sx*x+Vector((0, 0, z)) for x, z in rrect(.095, .155, .06, 5)]
        def slab(o0, o1, k, m): vs = [p*1 for p in [c+(q-c)*k+a*o0 for q in bk]+[c+(q-c)*k+a*o1 for q in bk]]; n = len(bk); return mesh(vs, [tuple(range(n)), tuple(range(2*n-1, n-1, -1))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)], m)
        D += [tube(arm, .015, 'steel', 6), slab(-.035, .010, 1, 'paint_second' if s > 0 else 'paint_main'), slab(.006, .016, .84, 'chrome')]; add('door_'+nm, D, cab.big((s*.895, -1.70, 1.1)), lean=True)
    # ---- the bed: floor, side rails
    K = []; n = 11; pw = 2*IN/n; mid = (BED0+BED1)/2; L = BED1-BED0
    for i in range(n):
        x = -IN+pw*(i+.5); t = rnd.uniform(.86, 1.02); z = DECK-.035
        if i == 3: K += [board((x, BED0+1.45, z), (pw-.014, 2.88, .07), 'wood', tint=t, wob=.002, seg=1), board((x, BED0+3.755, z), (pw-.014, 1.68, .07), 'wood_new', tint=.96, wob=.002, seg=1)]
        else: K.append(board((x, mid, z), (pw-.014, L, .07), 'wood', tint=t, wob=.002, seg=1))
        for y in (BED0+.35, mid-.1, BED1-.35): K.append(nail((x+rnd.uniform(-.03, .03), y, DECK-.001), (0, 0, 1), .015, .005))
    for s in (1, -1): K.append(box((s*1.215, mid, DECK-.085), (.065, L+.04, .15), 'paint_main', .02))
    K += [box((0, BED0-.005, DECK-.10), (2.42, .06, .13), 'paint_main', .018), box((0, BED1-.03, DECK-.115), (2.42, .08, .13), 'steel_rust', .018)]
    for y in (-.6, .15, .95, 2.75, 3.3): K.append(box((0, y, DECK-.115), (2.3, .10, .09), 'steel_frame', 0))
    for s in (1, -1): K.append(box((s*.42, mid, DECK-.19), (.11, L-.1, .06), 'wood_old', 0, tint=.7))
    for s in (1, -1):
        K.append(lathe([(.075, 0), (.075, .02), (.058, .045), (0, .058)], 16, (s*1.05, BED1+.012, DECK-.23), (0, 1, 0), ['eye_red', 'chrome'], [1, 0, 0])); K.append(box((s*1.05, BED1-.04, DECK-.23), (.19, .09, .19), 'steel_frame', .02))
        for y in (BED0+.12, 2.05): K.append(lathe([(.045, 0), (.045, .014), (.032, .030), (0, .037)], 10, (s*1.247, y, DECK-.085), (s, 0, 0), ['eye_amber', 'chrome'], [1, 0, 0]))
        K.append(box((s*.88, AXLE_R+.68, .72), (.56, .030, .52), 'rubber', .012, (.06, 0, 0)))
        for q in (.48, .98): K.append(box((s*q, BED1-.10, .74), (.05, .05, .48), 'steel_rust', .010))      # a hanging step each side of the hitch
        K += [box((s*.73, BED1-.09, .50), (.62, .30, .06), 'wood_old', .018), box((s*.73, BED1+.068, .50), (.63, .022, .080), 'steel_rust', .008)]
        for a, b in OPEN:                                                              # two big treads under each opening
            for y in (a+.07, b-.07): K.append(tube([(s*1.20, y, DECK-.10), (s*1.26, y, .86), (s*1.565, y, .30)], .030, 'steel_rust', 6, flat=.6, up=(0, 1, 0)))
            for z, x0, x1, m in ((.38, 1.30, 1.58, 'wood_new' if (s, a) == (1, OPEN[0][0]) else 'wood_old'), (.74, 1.22, 1.44, 'wood_old')):
                K.append(board((s*(x0+x1)/2, (a+b)/2+rnd.uniform(-.02, .02), z-.028), (x1-x0, b-a-.08+rnd.uniform(-.03, .03), .056), m, (0, rnd.uniform(-.03, .03), rnd.uniform(-.02, .02)), rnd.uniform(.9, 1.05), 1, .006, .016)); K.append(box((s*(x1-.012), (a+b)/2, z-.03), (.03, b-a-.12, .07), 'paint_hold', .012))
        for x in (-.92, .92): K.append(box((x, GATE.y-.035, GATE.z-.03), (.20, .05, .07), 'steel_rust', .012))      # what the tailgate hangs on
    K += [box((-.78, BED1+.022, DECK-.105), (.34, .014, .14), 'paint_second', .008)]
    # the hitch: a beam, a jaw, the pin apart
    y = HITCH.y; K += [box((0, BED1-.14, .62), (.94, .12, .16), 'steel_rust', .02), box((0, BED1-.04, .555), (.24, .14, .26), 'steel_rust', .025, seg=2)]
    for z in (.485, .615): K.append(box((0, y-.03, z), (.22, .30, .038), 'steel', .016, seg=2))
    for s in (1, -1): K.append(tube([Vector((s*.30, BED1-.06, .60))+Vector((.045*math.cos(t), 0, .045*math.sin(t))) for t in [i*math.pi/4 for i in range(8)]], .014, 'steel_rust', 5, True))
    # ---- the walls: waist-high, three boards and a fat rail to hold; two openings a side
    xs, xp = IN+.022, IN+.078; rows = [DECK+.125+i*.205 for i in range(3)]; top = DECK+RAIL-.045; POSTS = (OPEN[0][0]-.04, OPEN[0][1]+.04, OPEN[1][0]-.04, BED1-.04); R = {}
    WOOD = {(1, 0, 1): 'wood_paint', (1, 1, 1): 'wood_paint', (1, 1, 2): 'wood_new', (-1, 0, 0): 'wood_cream', (-1, 1, 2): 'wood_paint', (-1, 1, 0): 'wood_new', (-1, 0, 2): 'wood_old'}
    def pipe(pts, r=.042, sag=.022): q = [Vector(p)+Vector((0, 0, rnd.uniform(-sag, sag))) for p in pts]; return tube(smooth_path(q, 2), r, 'paint_hold', 8)
    def grab(x, y):                                                                    # a tall post with a knob, to pull oneself up by
        lx, ly = rnd.uniform(-.045, .045), rnd.uniform(-.055, .055); t = Vector((x+lx, y+ly, DECK+1.10+rnd.uniform(-.05, .04)))
        return [tube([(x, y, DECK-.17), (x+lx*.3, y+ly*.3, DECK+.5), t], .038, 'paint_hold', 8), lathe([(.038, -.03), (.062, .0), (.058, .04), (.03, .062), (0, .066)], 10, t, (lx, ly, 1), 'paint_hold'), box((x, y, DECK-.10), (.11, .13, .14), 'steel_frame', .014)]
    for s in (1, -1):
        sd = 'L' if s > 0 else 'R'
        for k, (a, b) in enumerate(((BED0, POSTS[0]), (POSTS[1], POSTS[2]))):
            for y, fat in (((a+.07, 1),) if k == 0 else (((a+b)/2+.04, 0),)):
                h = RAIL+(.05 if fat else -.085); w = .11 if fat else .07; K.append(box((s*(xp+(.01 if fat else 0)), y, DECK-.10+(h+.10)/2), (w, w+.03, h+.10), 'steel_rust', .016, (rnd.uniform(-.02, .02), 0, 0), rnd.uniform(.88, 1.1), seg=2))
            for i, z in enumerate(rows):
                m = WOOD.get((s, k, i), 'wood_old'); e0, e1 = rnd.uniform(-.02, .05), rnd.uniform(-.02, .06); y0, y1 = a+.005-(e0 if k else 0), b+.03+e1
                K.append(board((s*xs, (y0+y1)/2, z+rnd.uniform(-.008, .008)), (.046, y1-y0, .180+rnd.uniform(-.016, .010)), m, (rnd.uniform(-.026, .026)+(.03 if m == 'wood_new' else 0), 0, 0), rnd.uniform(.84, 1.08) if m == 'wood_old' else rnd.uniform(.94, 1.03), 1, .006))
                for y in (a+.07, b-.0) if k == 0 else (a, (a+b)/2+.04, b):
                    for dz in (-.045, .045): K.append(nail((s*(xs-.023), y, z+dz), (-s, 0, 0)))
            R[f'rail_{sd}{k+1}'] = [pipe([(s*xp, a+(.04 if k == 0 else 0), top), (s*xp, (a+b)/2, top), (s*xp, b, top)])]
        for i, y in enumerate(POSTS): R[f'rail_post_{sd}{i+1}'] = grab(s*xp, y)
    yf = BED0+.030
    for x in (-.62, .58): K.append(box((x, yf-.052, DECK-.05+(RAIL-.03)/2), (.09, .055, RAIL-.03), 'steel_rust', .014, (0, rnd.uniform(-.02, .02), 0)))
    for i, z in enumerate(rows):
        K.append(board((rnd.uniform(-.02, .02), yf, z), (2*IN-.01+rnd.uniform(-.03, .02), .046, .182), 'wood_cream' if i == 1 else 'wood_old', (0, rnd.uniform(-.016, .016), 0), rnd.uniform(.86, 1.06), 1, .006))
        for x in (-1.10, -.62, .58, 1.10): K.append(nail((x, yf+.022, z), (0, 1, 0)))
    R['rail_F'] = [pipe([(-xp, BED0+.04, top), (0, yf-.05, top), (xp, BED0+.04, top)])]
    hy = BED0+.045; R['rail_cab'] = [tube(smooth_path([(.97, hy, DECK-.15), (.965, hy, DECK+.6), (.95, hy, 2.18), (.84, hy, 2.305), (.30, hy-.01, 2.330), (-.20, hy, 2.345), (-.345, hy, 2.25), (-.42, hy, 2.02), (-.45, hy, top+.01)], 3), .040, 'paint_hold', 8)]      # a hoop behind the cab that comes down on the front rail: the right is open, the way up to the roof
    for x in (-1.02, -.60): K.append(tube([(x, BED0-.055, 1.98), (x, BED0-.04, 2.17), (x, BED0+.14, 2.185)], .017, 'steel_rust', 5))
    K += [board((-.81, BED0+.065, 2.212), (.54, .27, .056), 'wood_new', (0, .02, .03), .98, 1, .006, .016), box((-.81, BED0+.19, 2.21), (.50, .03, .07), 'paint_hold', .012)]      # the step from the bales to the roof
    add('bed', K); add('taillight_glow', [lathe([(.060, .044), (.040, .056), (0, .062)], 12, (s*1.05, BED1+.012, DECK-.23), (0, 1, 0), 'glow_red') for s in (1, -1)], (0, BED1, DECK-.23))
    rr = [tube(smooth_path([(-.74, -1.90, 2.40), (-.755, -1.86, 2.64), (-.77, -1.50, 2.70), (-.755, -1.15, 2.66), (-.74, -1.11, 2.40)], 3), .034, 'paint_hold', 8)]; add('rail_roof', rr, (-.76, -1.50, 2.55), lean=True)
    for nm, P in R.items():
        v = [q.co for o in P for q in o.data.vertices]; c = sum(v, Vector())/len(v); add(nm, P, (c.x, c.y, DECK if 'post' in nm else c.z))
    # ---- the tailgate, down; its chains, tight
    g = GATE; T = []; w = 2*IN-.02
    for i, (m, t) in enumerate((('wood_old', .95), ('wood_paint', 1), ('wood_old', 1.05))): T.append(board((0, g.y+.10+i*.175, DECK-.030), (w, .163, .052), m, tint=t, wob=.003))
    for x in (-1.02, 1.02): T.append(box((x, g.y+.27, DECK-.075), (.09, GATE_H-.03, .042), 'steel_rust', .012, (0, 0, x*.03)))
    for text, dy, sd in (('IF YOU CAN READ THIS', .385, 6), ('I LOST MY TRAILER', .175, 7)): T.append(words(text, .128, 'toy_cream', (.01*sd-.06, g.y+dy, DECK-.058), Vector((-1, .012*(sd-6.5), 0)).normalized(), (0, 1, 0), None, .004, .96, .004, 1.0, 0, sd))      # read from behind, when it is shut
    for s in (1, -1): T.append(tube([(s*(w/2-.03), g.y+.44+.05*math.cos(t), DECK+.028+.05*math.sin(t)) for t in [i*math.pi/4 for i in range(8)]], .015, 'steel_rust', 5, True))
    for x in (-.92, .92): T.append(tube([(x-.08, g.y, g.z-.02), (x+.08, g.y, g.z-.02)], .028, 'steel_rust', 8))
    add('tailgate', T, g)
    for s in (1, -1):
        top = Vector((s*(IN+.04), BED1-.03, DECK+.98)); end = Vector((s*(w/2-.03), g.y+.44, DECK+.06)); add('chain_'+('L' if s > 0 else 'R'), chain([top, end], .105, .015, .036), top)
    # ---- small moving parts
    ax = Vector((0, .60, .80)).normalized(); sc = cab.big((.40, -1.475, 1.295)); Xb = Vector((1, 0, 0)); Yb = ax.cross(Xb); Bm = cab.facing(ax)     # in the game its own Y is up and Z is the column, towards the driver
    S = [tube([sc+(Xb*math.cos(t*math.pi/15)+Yb*math.sin(t*math.pi/15))*.25 for t in range(30)], .027, 'paint_second', 7, True)]
    for t in (90, 210, 330): d = Xb*math.cos(math.radians(t))+Yb*math.sin(math.radians(t)); S.append(tube([sc-ax*.03+d*.03, sc-ax*.02+d*.245], .017, 'chrome', 6))
    S.append(lathe([(0, -.07), (.05, -.07), (.06, -.03), (.06, 0), (.033, .018), (0, .02)], 14, sc, ax, 'paint_odd')); add('steering_wheel', S, sc, basis=Bm, lean=True)
    p = cab.big((.02, -1.30, .70)); q = lambda *a: cab.big(a); add('handbrake', [tube([p, q(.02, -1.33, 1.02), q(.02, -1.30, 1.18)], .020, 'steel', 6), tube([q(.02, -1.312, 1.14), q(.02, -1.285, 1.27)], .036, 'paint_red', 10), box(q(.02, -1.30, .71), (.11, .17, .08), 'steel_frame', .015)], p, lean=True)
    face = cab.facing()
    for nm, at in cab.KNOBS.items(): P = cab.knob(at); move(P, cab.GROW); add(nm, P, cab.big(at), basis=face, lean=True)
    for nm in cab.DIALS: P, at = cab.needle(nm); move(P, cab.GROW); add('needle_'+nm, P, cab.big(at), basis=cab.facing(cab.AXG, cab.UPG) if nm == 'gas' else face, lean=True)
    for s, nm in ((1, 'L'), (-1, 'R')): P, at = cab.visor(s); move(P, cab.GROW); add('visor_'+nm, P, cab.big(at), lean=True)
    P, at = cab.dice(); move(P, cab.GROW); add('dice', P, cab.big(at), lean=True)
    at, _, _, _ = dash.ray_cast(cab.big((-.63, -1.70, 1.9)), Vector((0, 0, -1))); P = cab.hen((0, 0, 0)); move(P, Matrix.Translation(at-Vector((0, 0, .002))) @ Matrix.Scale(1.25, 4)); add('dash_hen', P, at)
    hb = Vector((1.01, -2.20, 1.66)); hd = Vector((.16, -1, .10)).normalized(); add('hooter', [lathe([(0, -.058), (.040, -.045), (.056, -.010), (.050, .030), (.022, .058)], 10, hb, hd, 'paint_red'), lathe([(.020, .05), (.018, .16), (.030, .24), (.062, .30), (.082, .325), (.078, .330)], 12, hb, hd, 'toy_mustard'), tube([hb+Vector((-.01, .02, -.02)), hb+Vector((-.09, .03, -.07))], .012, 'toy_ink', 5)], hb, lean=True)      # a bicycle hooter by the driver's window: its bulb is the origin, squeeze it
    fa = Vector((-.175, 0, .04)).normalized(); fc = Vector((-1.222, .06, .764)); add('fuel_cap', [lathe([(.112, 0), (.124, .014), (.124, .052), (.100, .070), (0, .074)], 18, fc, fa, 'paint_red'), box(fc+fa*.086, (.036, .175, .044), 'paint_red', .012, (0, math.atan2(-.175, .04), 0), seg=2)], fc)
    h = HITCH; add('hitch_pin', [lathe([(0, -.13), (.026, -.12), (.030, -.10), (.030, .10), (.050, .105), (.050, .130), (0, .135)], 12, h, (0, 0, 1), 'chrome'), tube([h+Vector((.060*math.cos(t), 0, .185+.060*math.sin(t))) for t in [i*math.pi/6 for i in range(12)]], .015, 'paint_red', 6, True)], h)
    for nm, x, y, tw in (('wheel_FL', X_F, AXLE_F, 0), ('wheel_FR', -X_F, AXLE_F, 0), ('wheel_RL', X_R, AXLE_R, .325), ('wheel_RR', -X_R, AXLE_R, .325)):
        parts[nm] = wheel(nm, (x, y, R_WHEEL), 1 if x > 0 else -1, root, w=W_WHEEL if not tw else .29, twin=tw, rim='paint_odd' if nm == 'wheel_RR' else 'paint_main', cap=None if tw else 'chrome', wall='paint_second' if nm != 'wheel_RR' else None)
    # ---- places
    E = {'seat_driver': cab.big((.375, -1.02, 1.035)), 'seat_passenger': cab.big((-.375, -1.02, 1.035)), 'hitch': HITCH, 'exhaust': (-1.31, -.61, 2.855), 'bed_floor': (0, mid, DECK), 'cab_roof': (0, -1.60, 2.54), 'steam': LEAN @ Vector(rc), 'dash_light': LEAN @ cab.big(cab.POD+cab.AXG*.26+cab.UPG*.05), 'headlight': LEAN @ Vector((.865, -3.63, 1.0)),
         'spot_hay_1': (-.83, -.40, DECK), 'spot_hay_2': (-.82, -.40, DECK+.42), 'spot_hay_3': (-.35, -.42, DECK), 'spot_hay_4': (.89, -.42, DECK), 'spot_hay_5': (.48, 1.78, DECK), 'spot_crate': (-.86, 1.64, DECK), 'spot_cooler': (.36, -.60, DECK), 'spot_gas_cans': (-1.00, 2.16, DECK), 'spot_meat': (-.30, 3.05, DECK), 'spot_pills': pills+Vector((0, 0, .005)), 'fuel_filler': fc, 'spot_spare': (.90, 2.32, DECK), 'spot_rope': (-1.13, 2.2, DECK+.62)}
    for nm, at in E.items(): empty(nm, at, root)
    return root, parts

def tris(parts): return {k: sum(len(p.vertices)-2 for p in o.data.polygons) for k, o in parts.items()}
