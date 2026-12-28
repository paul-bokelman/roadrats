"""The truck's own loose things (art/truck/things.py), taken over as they were and made ready to be held, opened and looked at
up close: hay bale, egg crate and eggs, cooler, gas can, rope coil, spare wheel. Same shapes, sizes and colours as in the truck's pictures."""
from base import *
from everyday import board, spike, chip, bottle
PROPS = {}
def prop(f): PROPS[f.__name__] = f; return f
def dusty(P):
    """The truck's things are dustier near the ground (kit.fade): the same here."""
    for o in P: tint(fix(o), lambda p, n: (lambda d: (1-.03*d, 1-.12*d, 1-.24*d))(max(0, min(1, (.80-p.z)/.55))))
    return P
def straw(at, r, n, rnd, up=.35):
    out = []
    for i in range(n):
        a, q = rnd.uniform(0, 6.28), r*rnd.random()**.6; p = Vector(at)+Vector((q*math.cos(a), q*math.sin(a), .010+.05*(1-q/r)*rnd.random())); b = rnd.uniform(0, 6.28); l = rnd.uniform(.07, .15); d = Vector((math.cos(b), math.sin(b), rnd.uniform(-.05, up)*(1-q/r)))*l
        out.append(tube([p-d*.5, p+Vector((0, 0, .012)), p+d*.5], .0085, 'cloth_hay' if i % 3 else 'cloth_hay_dark', 3))
    return out

@prop
def hay_bale():
    """His, with the straw itself laid on it: strands in the pressed layers, which show from close by."""
    r = random.Random(2); o = box((0, 0, .21), (1.0, .52, .42), 'cloth_hay', 0); s = o.modifiers.new('s', 'SUBSURF'); s.subdivision_type = 'SIMPLE'; s.levels = 3; apply(o)
    for v in o.data.vertices:                                                          # pulled in by the string, bulging between
        x, y, z = v.co.x/.5, v.co.y/.26, (v.co.z-.21)/.21; c = max(abs(y), abs(z)); k = 1-.10*math.exp(-((abs(v.co.x)-.24)/.05)**2); e = 1-.07*max(0, abs(y*z)-.55)/.45-.05*max(0, abs(x)-.8)/.2*c
        v.co.y *= k*e; v.co.z = .21+(v.co.z-.21)*k*e; v.co.x *= 1-.05*max(0, c-.7)/.3; n = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1)))*.012; v.co += n; v.co.z = max(.0, v.co.z)
    a = o.data.color_attributes['Col']; rows = {}
    for i, d in enumerate(a.data): c = o.data.vertices[i].co; t = rows.setdefault((round(c.z/.052), round(c.y/.065)), r.uniform(.80, 1.08))*r.uniform(.95, 1.04); d.color = (t, t*.99, t*.95, 1)
    P = [o]; t = bvh(P); q = random.Random(9)
    for i in range(118):                                                                # broad flat straws, pressed along the layers, bending with the bale
        f = i % 11; u, v = q.uniform(-.44, .44), q.uniform(.03, .38)
        if f < 4: o_, d, along = (u, -.5, v), (0, 1, 0), (1, 0, 0)
        elif f < 6: o_, d, along = (u, .5, v), (0, -1, 0), (1, 0, 0)
        elif f < 9: o_, d, along = (u, q.uniform(-.22, .22), .7), (0, 0, -1), (1, 0, 0)
        else: s = 1 if f == 9 else -1; o_, d, along = (.8*s, q.uniform(-.21, .21), v), (-s, 0, 0), (0, 1, 0)
        d = Vector(d); w = R(q.gauss(0, 13)); e = Vector(along)*math.cos(w)+(-d).cross(Vector(along))*math.sin(w); g = (-d).cross(e)*q.uniform(.0055, .0085); l = q.uniform(.055, .115); vs = []
        for k in (-1, -.35, .35, 1):
            for y in (-1, 1):
                h, *_ = t.ray_cast(Vector(o_)+e*l*k+g*y*(.75 if abs(k) == 1 else 1), d)
                if h: vs.append(h-d*(.0045 if abs(k) < 1 else .0015))
        if len(vs) < 8: continue
        m = mesh(vs, [(2*k, 2*k+1, 2*k+3, 2*k+2) for k in range(3)], ('cloth_hay_pale', 'cloth_hay_dark', 'cloth_hay_pale', 'cloth_hay')[i % 4], None, (.97, .96, .97, .88)[i % 4], fix=False)
        if m.data.polygons[1].normal.dot(d) > 0: m.data.flip_normals()
        P.append(m)
    for x, k in ((-.24, .03), (.24, -.04)): P.append(tube(smooth_path([(x+k, -.236, .02), (x+k*.5, -.238, .40), (x, 0, .402), (x-k*.6, .238, .40), (x-k, .236, .02)], 2), .021, 'cloth_twine_teal', 5)); P.append(box((x+.01, -.06, .418), (.06, .052, .036), 'cloth_twine_teal_d', .012, (.3, .2, .5), .9))
    for i in range(30):                                                                 # a few ends that have sprung out: flat, and hugging it
        s = r.choice((-1, 1)); f = r.random()
        o_, d, e = ((s*.8, r.uniform(-.2, .2), r.uniform(.05, .37)), (-s, 0, 0), (s*.55, r.uniform(-1, 1), r.uniform(-.5, .5))) if f < .45 else ((r.uniform(-.44, .44), s*.5, r.uniform(.05, .37)), (0, -s, 0), (r.choice((-1, 1)), s*.30, r.uniform(-.4, .4))) if f < .75 else ((r.uniform(-.44, .44), r.uniform(-.2, .2), .7), (0, 0, -1), (r.choice((-1, 1)), r.uniform(-.5, .5), .30))
        h, *_ = t.ray_cast(Vector(o_), Vector(d))
        if not h: continue
        e = Vector(e).normalized(); l = r.uniform(.06, .10); P.append(tube([h-e*.03, h+e*l*.5, h+e*l-Vector(d)*-.012], [.0095, .0095, .0075], ('cloth_hay', 'cloth_hay_pale', 'cloth_hay_dark')[i % 3], 4, flat=.42, up=tuple(-Vector(d))))
    o = part('hay_bale', dusty(P), sharp=60); grip('grip_two_a', (.36, -.02, .17), parent=o); grip('grip_two_b', (-.36, -.02, .17), parent=o); return o

EGG = [(0, -.05), (.028, -.04), (.043, -.008), (.040, .02), (.024, .05), (0, .062)]
def egg_shape(): return lathe(EGG, 12, (0, 0, 0), (0, 0, 1), 'toy_cream')
@prop
def egg_crate():
    """His egg crate: open, four eggs on straw, each a part of its own."""
    P = []; a, b, h = .58, .46, .40; r = random.Random(4)
    for x in (-1, 1):
        for y in (-1, 1): hh = h+r.uniform(-.02, .085); P.append(box((x*(a/2-.03), y*(b/2-.03), hh/2), (.058, .058, hh), 'wood_dark' if (x, y) == (1, -1) else 'wood_old', .012, (R(r.uniform(-3, 3)), R(r.uniform(-4, 4)), 0), r.uniform(.9, 1.1), 1))
    for i in range(3):
        z = .07+i*.13
        for y in (-1, 1): P.append(crooked((0, y*(b/2), z), (a+.03, .030, .105 if (i, y) == (1, -1) else .105+r.uniform(-.014, .004)), 'wood_cream' if i == 1 else {(0, -1): 'wood_grey', (2, 1): 'wood_blue', (0, 1): 'wood_old'}.get((i, y), 'wood'), i*7+y, 0 if (i, y) == (1, -1) else 2.4, 0 if (i, y) == (1, -1) else .045, .09, .010, 1))
        for x in (-1, 1): P.append(crooked((x*(a/2), 0, z), (.030, b+.03, .105+r.uniform(-.014, .004)), 'wood_cream' if i == 1 else {(2, -1): 'wood_old'}.get((i, x), 'wood'), i*5+x+40, 5.5 if (i, x) == (2, 1) else 2.2, .04, .09, .010, 1))
    P.append(box((0, 0, .03), (a-.03, b-.03, .03), 'wood_old', 0)); P += straw((0, 0, .27), .19, 26, r, .2); P.append(box((0, 0, .25), (a-.07, b-.07, .02), 'cloth_hay', 0)); P.append(words('EGGS', .13, 'toy_red', (0, -b/2-.0215, .20), (1, 0, 0), (0, 0, 1), None, .004, seed=2))
    o = part('egg_crate', dusty(P))
    for i, (x, y) in enumerate(((-.12, .02), (.05, -.07), (.14, .08), (-.02, .10))): e = part(f'egg_{i+1}', dusty([egg_shape()])); e.matrix_world = Matrix.Translation((x, y, .305)) @ kit.frame_to((.4, .2, 1)); bpy.context.view_layer.update(); e.parent = o; e.matrix_parent_inverse = o.matrix_world.inverted()
    grip('grip_two_a', (a/2+.013, 0, .20), parent=o); grip('grip_two_b', (-a/2-.013, 0, .20), parent=o); return o

@prop
def egg():
    """One egg out of the crate, lying on its side."""
    o = part('egg', move([egg_shape()], Matrix.Translation((0, 0, .043)) @ Matrix.Rotation(math.pi/2, 4, 'Y'))); lo = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -lo))); grip('grip_r', (0, 0, .042), (1, 0, 0), o); grip('grip_l', (0, 0, .042), (1, 0, 0), o); return o
@prop
def egg_broken():
    """What is left of it: a splat and two halves of shell."""
    r = random.Random(4); n = 18; k = [1+r.uniform(-.28, .28) for _ in range(n)]; k = [(k[i-1]+2*k[i]+k[(i+1) % n])/4 for i in range(n)]
    ring = lambda q, z: [Vector((q*k[i]*math.cos(2*math.pi*i/n), q*k[i]*math.sin(2*math.pi*i/n), z)) for i in range(n)]
    P = [kit.grid([ring(.098, 0), ring(.092, .005), ring(.070, .007)], 'eye_white', wrap=True, cap=Vector((0, 0, .007))), lathe([(.036, .005), (.033, .015), (.020, .022), (0, .024)], 14, (.010, -.008, 0), (0, 0, 1), 'eye_yolk')]
    for prof, x, y, a, s in ((EGG[:3], -.062, .050, (.55, -.45, .7), 3), (EGG[:2:-1]+[EGG[2]], .078, .046, (.2, .75, .62), 8)):
        m = 12; r = random.Random(s); pr = [(q, abs(z)-(.05 if s == 3 else .062)) for q, z in prof]; pr = [(q, -z) for q, z in pr]; rows = [[Vector((q*math.cos(2*math.pi*i/m), q*math.sin(2*math.pi*i/m), z+(r.uniform(-.009, .007) if c == 2 else 0))) for i in range(m)] for c, (q, z) in enumerate((max(q, .001), z) for q, z in pr[:3])]
        inner = [[Vector((v.x*.88, v.y*.88, v.z+.003)) for v in row] for row in rows[::-1]]; o = kit.grid(rows+inner, 'toy_cream', wrap=True); P += move([o], Matrix.Translation((x, y, .026)) @ kit.frame_to(a))
    o = part('egg_broken', P, sharp=60); lo = min(v.co.z for v in o.data.vertices)
    for v in o.data.vertices: v.co.z = max(0, v.co.z)
    return o

@prop
def cooler():
    """His cooler, hollow now: the lid turns on its back edge, `inside` is ice and four beers."""
    body = box((0, 0, .17), (.62, .40, .34), 'toy_red', .06, seg=3, taper=(1.04, 1.05)); band = box((0, 0, .305), (.650, .424, .035), 'toy_cream', .012)
    for o in (body, band): cut(o, box((0, 0, .235), (.545, .325, .37), 'toy_cream', .035, seg=2))
    P = [body, band]
    for s in (1, -1): P.append(tube(smooth_path([(s*.325, -.10, .27), (s*.380, -.09, .215+.012*s), (s*.380, .09, .225-.012*s), (s*.325, .10, .27)], 2), .0235, 'toy_cream', 6))
    P.append(lathe([(.036, 0), (.038, .03), (.024, .042), (0, .044)], 10, (.20, -.205, .075), (.1, -1, 0), 'toy_cream')); dent(body, (-.30, -.20, .12), .16, (.030, .030, 0)); shade(body, .82, 1.08); t = bvh([body])
    P += [chip(t, p, (0, 1, 0), w, h, i, 'toy_meat_l', (1, 0, q), .0010, .45) for i, (p, w, h, q) in enumerate((((-.23, -.25, .055), .045, .012, .2), ((.05, -.25, .11), .030, .006, -.35), ((-.10, -.25, .23), .020, .005, .1)))]
    c = part('cooler', dusty(P)); L = [box((0, 0, .380), (.70, .47, .10), 'toy_cream', .040, seg=3, taper=(.96, .95)), box((0, 0, .328), (.52, .30, .02), 'toy_cream', .006, tint=.94), box((0, -.240, .33), (.11, .026, .08), 'chrome', .010)]; dent(L[0], (.22, .10, .44), .16, (0, 0, -.022)); shade(L[0], .90, 1.06)
    t = bvh(L[:1]); L += patch(t, (.17, .06, .6), (0, 0, -1), .095, .030, 6, 'cloth_tape', (1, .5, 0), None, .002)+patch(t, (.15, .10, .6), (0, 0, -1), .080, .028, 8, 'cloth_tape_edge', (1, -.4, 0), None, .003); L = move([x for x in L if x], Matrix.Rotation(R(-3.5), 4, 'Z')); L += [chip(t, p, (0, 0, -1), w, h, i, 'toy_cream_d', (1, q, 0), .001, .45) for i, (p, w, h, q) in enumerate((((-.2, .12, .43), .045, .010, .4), ((.18, -.14, .43), .055, .012, .1)))]
    part('lid', dusty(L), (0, .206, .335), c); r = random.Random(3); I = [box((0, 0, .19), (.550, .330, .09), 'toy_ice', .012, tint=.9)]
    for i in range(24): s = r.uniform(.052, .074); I.append(box((r.uniform(-.22, .22), r.uniform(-.115, .115), .235+r.uniform(-.006, .012)), (s, s*.95, s*.8), 'toy_ice' if i % 3 else 'toy_ice_d', .010, [r.uniform(0, 3) for _ in range(3)], r.uniform(.94, 1.08)))
    for x, y, rx, ry in ((-.16, .02, 1.05, .25), (-.03, -.05, 1.15, -.5), (.09, .05, -1.0, .35), (.17, -.04, 1.1, -.25)): I += move(bottle(True, low=True), Matrix.Translation((x, y, .245)) @ Matrix.Rotation(ry, 4, 'Z') @ Matrix.Rotation(rx, 4, 'X') @ Matrix.Translation((0, 0, -.11)))
    part('inside', I, (0, 0, .16), c); grip('grip_two_a', (.375, 0, .22), (0, 1, 0), c); grip('grip_two_b', (-.375, 0, .22), (0, 1, 0), c); return c

@prop
def gas_can():
    """A fat red jerry can that has been dropped off every truck in the county: a belly, a lean, two dents, a cream patch riveted on,
    three fat handles of different heights. `cap` screws off; the crooked `spout` rides on its side."""
    body = stack([(.004, .070, .145, .05), (.030, .100, .180, .05), (.110, .112, .190, .055, .002, 0, 1), (.220, .106, .184, .055, .006, -.004, 2), (.320, .096, .174, .055, .011, -.008, 3), (.372, .082, .160, .055, .014, -.010, 4), (.398, .050, .125, .045, .015, -.011, 4)], 'paint_red')
    shade(body, .80, 1.10); dent(body, (-.12, .07, .25), .11, (.030, 0, 0)); dent(body, (.13, -.10, .12), .09, (-.024, .004, 0)); dent(body, (.0, -.20, .33), .08, (0, .020, -.008)); daub(body, (.12, .05, .30), .13, 1.10); daub(body, (-.11, -.08, .08), .12, .86)
    P = [body]; t = bvh(P)
    for s in (1, -1):
        for q in (1, -1): P.append(tint(on_skin(t, [(s*.3, q*(-.125+.25*k/6)+.005*s, .075+.24*k/6) for k in range(7)], (-s, 0, 0), .0125, 'paint_red', 6, .45), lambda p, n: 1.12))
    for x, zz, rr in ((-.052, .452, .0150), (.006, .464, .0165), (.058, .448, .0145)): P.append(tube(smooth_path([(x+.012, -.10, .385), (x+.014, -.085, zz), (x+.016, .05, zz+.006), (x+.014, .068, .385)], 2), rr, 'paint_red_d', 6))
    P.append(tube([(.014, .100, .375), (.016, .140, .425)], .040, 'steel', 10)); P += [box((.108, -.135, z), (.020, .050, .024), 'steel', .005) for z in (.10, .26)]
    P += patch(t, (.3, .03, .20), (-1, 0, 0), .060, .048, 5, 'paint_second', (0, 1, .12), 'steel_dark', n=7)
    P += [chip(t, p, d, w, h, i, m, n) for i, (p, d, w, h, m, n) in enumerate([((-.3, -.11, .33), (1, 0, 0), .030, .018, 'steel', (0, 1, 0)), ((-.3, .10, .05), (1, 0, 0), .045, .018, 'steel_rusty', (0, 1, .1)), ((.3, -.12, .33), (-1, 0, 0), .022, .024, 'steel', (0, 1, 0)), ((.3, .06, .045), (-1, 0, 0), .055, .016, 'steel_rusty', (0, 1, 0)), ((.03, -.4, .30), (0, 1, 0), .020, .028, 'steel', (1, 0, 0)), ((-.02, -.4, .05), (0, 1, 0), .045, .016, 'steel_rusty', (1, 0, 0))])]
    w = part('gas_can', dusty([p for p in P if p])); ax = Vector((0, .57, .82)).normalized()
    def hang(o, M): o.matrix_world = M; bpy.context.view_layer.update(); o.parent = w; o.matrix_parent_inverse = w.matrix_world.inverted()
    hang(part('cap', [lathe([(.052, 0), (.054, .008), (.052, .034), (.036, .046), (0, .048)], 12, (0, 0, 0), (0, 0, 1), 'toy_mustard'), box((0, 0, .05), (.085, .018, .016), 'toy_mustard', .006, (0, 0, .5))]), Matrix.Translation((.016, .142, .425)) @ kit.frame_to(ax))
    hang(part('spout', [tube(smooth_path([(0, 0, .02), (.004, .004, .09), (-.010, -.006, .15), (.002, -.030, .205), (.006, -.085, .235)], 3), [.0200]*9+[.0185, .0170, .0160, .0175], 'steel', 9), lathe([(.022, 0), (.032, .003), (.032, .030), (.022, .036)], 12, (0, 0, 0), (0, 0, 1), 'toy_mustard')]), Matrix.Translation((.134, -.135, .050)))
    grip('mouth', (.016, .142, .428), ax, w); grip('grip_r', (.020, -.01, .462), (0, 1, 0), w); grip('grip_l', (.020, -.01, .462), (0, 1, 0), w); return w

@prop
def rope_coil():
    """Rope, and nothing else, from across the yard: three fat loops of hemp thrown down one on the other, none the same, strands
    showing, a loose end with a red whipping. 0.50 x 0.21 x 0.40."""
    def rope(p, r, closed=False):
        o = tube(p, r, 'cloth_hemp', 6, closed, twist=2*math.pi/20 if closed else .45); o.data.materials.append(MATS['cloth_hemp_dark']); o.data.materials.append(MATS['cloth_hemp_pale'])
        for i, f in enumerate(o.data.polygons):
            if len(f.vertices) == 4: f.material_index = (1, 0, 2, 1, 0, 0)[i % 6]
        return o
    P = []; n = 20
    for i, (q, sx, sy, dx, dy, tilt, ph) in enumerate(((.165, 1.22, .86, 0, 0, .004, 0), (.150, 1.18, .92, .022, -.012, .014, 1.3), (.158, 1.05, .90, -.030, .018, .030, 2.7))):
        P.append(rope([(dx+q*sx*math.sin(t*2*math.pi/n), dy+q*sy*math.cos(t*2*math.pi/n), .035+.054*i+tilt*math.sin(t*2*math.pi/n+ph)+.006*math.sin(t*4*math.pi/n+i)) for t in range(n)], .034, True))
    z = .150; P.append(rope(smooth_path([(-.11, -.10, z), (-.02, -.165, z-.01), (.10, -.185, z-.04), (.20, -.175, .060), (.265, -.11, .034), (.262, -.02, .034)], 3), .030))
    P.append(lathe([(.032, -.022), (.036, 0), (.032, .022)], 9, (.264, -.045, .034), (0, 1, 0), 'toy_red')); P.append(lathe([(.030, 0), (.034, .012), (.022, .030), (0, .034)], 8, (.262, -.014, .034), (0, 1, 0), 'cloth_hemp_pale'))
    o = part('rope_coil', dusty(P), sharp=70); lo = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -lo))); grip('grip_r', (.19, 0, .10), (0, 1, 0), o); grip('grip_l', (-.19, 0, .10), (0, 1, 0), o); return o

@prop
def spare_wheel():
    """The truck's own front wheel (truck.wheel: 1.0 across, 0.32 thick, painted rim, pale wall, hubcap). Lies flat, hubcap up."""
    h = .16; k = .50/.46; Z = (0, 0, h); up = (0, 0, 1)
    P = [lathe([(q*k, z*h) for q, z in ((.265, -.60), (.34, -.99), (.405, -.96), (.440, -.74), (.452, -.35), (.452, .35), (.440, .74), (.405, .96), (.34, .99), (.285, .86), (.265, .55))], 24, Z, up, ['rubber', 'paint_second'], [0]*8+[1, 0])]
    for i in range(10):
        for s in (-1, 1): b = box((0, 0, 0), (.10*k, h*.84, .040*k), 'rubber_lug', .006, taper=(.74, .84)); P += move([b], Matrix.Translation(Z) @ Matrix.Rotation(2*math.pi*(i+(.25 if s > 0 else -.25))/10, 4, 'Z') @ Matrix.Translation((.449*k, 0, s*h*.50)) @ Matrix.Rotation(math.pi/2, 4, 'Y') @ Matrix.Rotation(math.pi/2, 4, 'Z'))
    P += [lathe([(.285*k, h*.60), (.283*k, h*.86), (.262*k, h*.90), (.240*k, h*.70), (.205*k, h*.41), (0, h*.40)], 22, Z, up, 'paint_main'), lathe([(.28*k, -h*.55), (.16*k, -h*.2), (0, -h*.2)], 12, Z, up, 'steel_frame'), lathe([(.172*k, h*.42), (.172*k, h*.62), (.150*k, h*.80), (.090*k, h*.94), (.045*k, h), (0, h*1.03)], 16, Z, up, 'chrome')]
    dent(P[-1], (.10*k, .05*k, h*2.0), .12, (0, 0, -.022)); t = bvh(P[:1])
    for q, ww, hh, sd, m, st in ((.9, .050, .105, 3, 'rubber_patch', 'toy_cream'), (3.7, .042, .060, 9, 'rubber_patch_2', 'toy_ink'), (5.2, .036, .045, 5, 'rubber_patch', 'toy_cream')):
        P += patch(t, (.385*math.cos(q), .385*math.sin(q), 1), (0, 0, -1), ww, hh, sd, m, (math.cos(q), math.sin(q), 0), st, .004, 8)
    o = part('spare_wheel', [tint(fix(p), lambda p, n: (.985, .94, .88)) for p in P if p]); grip('grip_two_a', (.45, 0, h), parent=o); grip('grip_two_b', (-.45, 0, h), parent=o); return o
