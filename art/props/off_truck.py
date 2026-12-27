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
    for x in (-.24, .24): P.append(tube(smooth_path([(x, -.236, .02), (x, -.238, .40), (x, 0, .402), (x, .238, .40), (x, .236, .02)], 2), .011, 'cloth_rust', 5))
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
        for y in (-1, 1): P.append(box((x*(a/2-.03), y*(b/2-.03), h/2), (.05, .05, h), 'wood_old', .008))
    for i in range(3):
        z = .07+i*.13
        for y in (-1, 1): P.append(board((0, y*(b/2), z), (a, .026, .105), 'wood', t=.9+.05*i, seg=1, bevel=.009, wob=.004))
        for x in (-1, 1): P.append(board((x*(a/2), 0, z), (.026, b+.02, .105), 'wood', t=.95, seg=1, bevel=.009, wob=.004))
    P.append(box((0, 0, .03), (a-.03, b-.03, .03), 'wood_old', 0)); P += straw((0, 0, .27), .19, 26, r, .2); P.append(box((0, 0, .25), (a-.07, b-.07, .02), 'cloth_hay', 0)); P.append(words('EGGS', .13, 'toy_red', (0, -b/2-.013, .20), (1, 0, 0), (0, 0, 1), None, .003, seed=2))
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
    body = box((0, 0, .17), (.62, .40, .34), 'toy_red', .05, seg=3, taper=(1.04, 1.05)); band = box((0, 0, .305), (.650, .424, .035), 'toy_cream', .012)
    for o in (body, band): cut(o, box((0, 0, .235), (.545, .325, .37), 'toy_cream', .035, seg=2))
    P = [body, band]
    for s in (1, -1): P.append(tube(smooth_path([(s*.325, -.10, .27), (s*.375, -.09, .22), (s*.375, .09, .22), (s*.325, .10, .27)], 2), .016, 'toy_cream', 6))
    P.append(lathe([(.026, 0), (.026, .03), (0, .034)], 10, (.20, -.205, .07), (0, -1, 0), 'toy_cream')); t = bvh([body])
    P += [chip(t, p, (0, 1, 0), w, h, i, 'toy_meat_l', (1, 0, q), .0010, .45) for i, (p, w, h, q) in enumerate((((-.23, -.25, .055), .045, .012, .2), ((.05, -.25, .11), .030, .006, -.35), ((-.10, -.25, .23), .020, .005, .1)))]
    c = part('cooler', dusty(P)); L = [box((0, 0, .375), (.68, .455, .09), 'toy_cream', .034, seg=3), box((0, 0, .328), (.52, .30, .02), 'toy_cream', .006, tint=.94), box((0, -.232, .33), (.09, .02, .07), 'chrome', .008)]
    t = bvh(L[:1]); L += [chip(t, p, (0, 0, -1), w, h, i, 'toy_cream_d', (1, q, 0), .001, .45) for i, (p, w, h, q) in enumerate((((-.2, .12, .43), .045, .010, .4), ((.18, -.14, .43), .055, .012, .1)))]
    part('lid', dusty(L), (0, .206, .335), c); r = random.Random(3); I = [box((0, 0, .19), (.550, .330, .09), 'toy_ice', .012, tint=.9)]
    for i in range(24): s = r.uniform(.052, .074); I.append(box((r.uniform(-.22, .22), r.uniform(-.115, .115), .235+r.uniform(-.006, .012)), (s, s*.95, s*.8), 'toy_ice' if i % 3 else 'toy_ice_d', .010, [r.uniform(0, 3) for _ in range(3)], r.uniform(.94, 1.08)))
    for x, y, rx, ry in ((-.16, .02, 1.05, .25), (-.03, -.05, 1.15, -.5), (.09, .05, -1.0, .35), (.17, -.04, 1.1, -.25)): I += move(bottle(True, low=True), Matrix.Translation((x, y, .245)) @ Matrix.Rotation(ry, 4, 'Z') @ Matrix.Rotation(rx, 4, 'X') @ Matrix.Translation((0, 0, -.11)))
    part('inside', I, (0, 0, .16), c); grip('grip_two_a', (.375, 0, .22), (0, 1, 0), c); grip('grip_two_b', (-.375, 0, .22), (0, 1, 0), c); return c

@prop
def gas_can():
    """His can, chipped; `cap` screws off, `spout` rides on its side."""
    P = [box((0, 0, .20), (.17, .36, .40), 'paint_red', .032, seg=3)]; t = bvh(P)
    for s in (1, -1):
        for a in (.62, -.62): P.append(box((s*.086, 0, .19), (.016, .30, .030), 'paint_red', .006, (a, 0, 0)))
    for x in (-.045, 0, .045): P.append(tube(smooth_path([(x, -.09, .395), (x, -.075, .455), (x, .055, .455), (x, .07, .395)], 2), .0125, 'paint_red', 6))
    P.append(tube([(0, .115, .385), (0, .150, .435)], .034, 'steel', 10)); P += [box((.090, -.135, z), (.014, .046, .020), 'steel', .004) for z in (.10, .27)]
    P += [chip(t, p, d, w, h, i, m, n) for i, (p, d, w, h, m, n) in enumerate([((-.1, -.13, .33), (1, 0, 0), .020, .012, 'steel', (0, 1, 0)), ((-.1, .11, .045), (1, 0, 0), .032, .012, 'steel_rusty', (0, 1, .1)), ((.1, .13, .33), (-1, 0, 0), .014, .017, 'steel', (0, 1, 0)), ((.1, .05, .035), (-1, 0, 0), .042, .011, 'steel_rusty', (0, 1, 0)), ((.03, -.2, .33), (0, 1, 0), .013, .020, 'steel', (1, 0, 0)), ((-.02, -.2, .045), (0, 1, 0), .034, .012, 'steel_rusty', (1, 0, 0))])]
    w = part('gas_can', dusty(P)); ax = Vector((0, .57, .82)).normalized()
    def hang(o, M): o.matrix_world = M; bpy.context.view_layer.update(); o.parent = w; o.matrix_parent_inverse = w.matrix_world.inverted()
    hang(part('cap', [lathe([(.042, 0), (.042, .03), (.03, .04), (0, .042)], 12, (0, 0, 0), (0, 0, 1), 'toy_mustard')]), Matrix.Translation((0, .150, .433)) @ kit.frame_to(ax))
    hang(part('spout', [tube(smooth_path([(0, 0, .02), (0, 0, .15), (0, -.012, .20), (0, -.055, .245)], 3), [.0165]*7+[.0145, .0130, .0120], 'steel', 9), lathe([(.018, 0), (.026, .002), (.026, .026), (.018, .032)], 12, (0, 0, 0), (0, 0, 1), 'toy_mustard')]), Matrix.Translation((.114, -.135, .055)))
    grip('mouth', (0, .150, .435), ax, w); grip('grip_r', (0, -.01, .452), (0, 1, 0), w); grip('grip_l', (0, -.01, .452), (0, 1, 0), w); return w

@prop
def rope_coil():
    """His coil, laid down flat, its strands showing."""
    def rope(p, r, closed=False):
        o = tube(p, r, 'cloth_rope', 6, closed, twist=2*math.pi/28 if closed else .3); o.data.materials.append(MATS['cloth_rope_dark'])
        for i, f in enumerate(o.data.polygons):
            if len(f.vertices) == 4 and i % 6 in (0, 3): f.material_index = 1
        return o
    P = []
    for i in range(4): q = .145+.014*(i % 2); P.append(rope([(q*1.2*math.sin(t*math.pi/14), q*math.cos(t*math.pi/14)*.85, .024+.034*i+.004*math.sin(t*math.pi/7+i)) for t in range(28)], .022, True))
    z = .148; P.append(rope(smooth_path([(-.02, -.02, z-.03), (.045, -.075, z+.004), (.13, -.115, z+.012), (.205, -.10, z-.03), (.225, -.09, z-.115)], 3), .019)); P.append(lathe([(.021, -.014), (.023, 0), (.021, .014)], 9, (.223, -.092, z-.098), (.1, .05, -1), 'cloth_rust'))
    o = part('rope_coil', dusty(P), sharp=70); lo = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -lo))); grip('grip_r', (.178, 0, .075), (0, 1, 0), o); grip('grip_l', (-.178, 0, .075), (0, 1, 0), o); return o

@prop
def spare_wheel():
    """The truck's own front wheel (truck.wheel: 1.0 across, 0.32 thick, painted rim, pale wall, hubcap). Lies flat, hubcap up."""
    h = .16; k = .50/.46; Z = (0, 0, h); up = (0, 0, 1)
    P = [lathe([(q*k, z*h) for q, z in ((.265, -.60), (.34, -.99), (.405, -.96), (.440, -.74), (.452, -.35), (.452, .35), (.440, .74), (.405, .96), (.34, .99), (.285, .86), (.265, .55))], 24, Z, up, ['rubber', 'paint_second'], [0]*8+[1, 0])]
    for i in range(10):
        for s in (-1, 1): b = box((0, 0, 0), (.10*k, h*.84, .040*k), 'rubber_lug', .006, taper=(.74, .84)); P += move([b], Matrix.Translation(Z) @ Matrix.Rotation(2*math.pi*(i+(.25 if s > 0 else -.25))/10, 4, 'Z') @ Matrix.Translation((.449*k, 0, s*h*.50)) @ Matrix.Rotation(math.pi/2, 4, 'Y') @ Matrix.Rotation(math.pi/2, 4, 'Z'))
    P += [lathe([(.285*k, h*.60), (.283*k, h*.86), (.262*k, h*.90), (.240*k, h*.70), (.205*k, h*.41), (0, h*.40)], 22, Z, up, 'paint_main'), lathe([(.28*k, -h*.55), (.16*k, -h*.2), (0, -h*.2)], 12, Z, up, 'steel_frame'), lathe([(.172*k, h*.42), (.172*k, h*.62), (.150*k, h*.80), (.090*k, h*.94), (.045*k, h), (0, h*1.03)], 16, Z, up, 'chrome')]
    o = part('spare_wheel', [tint(fix(p), lambda p, n: (.985, .94, .88)) for p in P]); grip('grip_two_a', (.45, 0, h), parent=o); grip('grip_two_b', (-.45, 0, h), parent=o); return o
