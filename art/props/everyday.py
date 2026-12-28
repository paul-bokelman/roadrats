"""The everyday set: things people carry, throw, drink, feed to the tiger or fall over. Every one stands or lies on its origin."""
from base import *
import lib
PROPS = {}
def prop(f): PROPS[f.__name__] = f; return f
def board(c, size, mat='wood', rot=(0, 0, 0), t=1., bevel=.010, seg=2, wob=.003): return box(c, size, mat, bevel, rot, t, seg, wob=wob)
def nail(p, axis, r=.011, mat='steel_dark'): return lathe([(r, -.002), (r*.9, r*.45), (0, r*.65)], 7, p, axis, mat)
def spike(p, d, l, r, mat): d = Vector(d).normalized(); p = Vector(p); return tube([p-d*l*.3, p+d*l*.7], [r, r*.55], mat, 3)
def chip(t, p, d, w, h, seed, mat, right=None, lift=.0006, rough=.4, n=9):
    """A worn or stained place on whatever lies at p, looking along d."""
    d = Vector(d).normalized(); right = Vector(right) if right else d.orthogonal(); return decal(t, Vector(p)-d*.25, d, right, blob(w, h, seed, n, rough), mat, 1, lift)
@prop
def crate():
    """Nailed together from whatever there was. 0.58 x 0.46 x 0.42, hollow; its lid lifts off."""
    a, b, h = .56, .44, .385; P = []; r = random.Random(7)
    for i in range(3):
        z = .068+i*.127
        for s in (-1, 1): P.append(board((r.uniform(-.012, .012), s*(b/2), z), (a+.012+r.uniform(-.02, .075), .032, .114+r.uniform(-.012, .006)), {(1, 1): 'wood_new', (0, -1): 'wood_red', (2, 1): 'wood_grey', (0, 1): 'wood_old'}.get((i, s), 'wood'), (0, R(6.5 if (i, s) == (2, -1) else 0 if (i, s) == (1, -1) else r.uniform(-2.2, 2.2)), 0), jit(r.random(), .10), seg=2, wob=.002 if (i, s) == (1, -1) else .006)); P.append(board((s*(a/2), r.uniform(-.01, .01), z), (.032, b-.03+r.uniform(-.01, .02), .114+r.uniform(-.012, .006)), {(2, 1): 'wood_old', (1, -1): 'wood_blue', (0, 1): 'wood_grey'}.get((i, s), 'wood'), (R(r.uniform(-2.5, 2.5)), 0, 0), jit(r.random(), .10), seg=2, wob=.006))
    for x in (-1, 1):
        for y in (-1, 1):
            P.append(board((x*(a/2-.032), y*(b/2+.025), h/2+.003), (.072+r.uniform(-.008, .02), .026, h), 'wood_dark', (0, R(r.uniform(-3.5, 3.5)), 0), t=r.uniform(.9, 1.2), bevel=.009, seg=2, wob=.005)); P += [nail((x*(a/2-.032)+r.uniform(-.012, .012), y*(b/2+.038), .068+i*.127+r.uniform(-.02, .02)), (0, y, 0), .016) for i in range(3)]
    P.append(board((0, 0, .022), (a-.02, b-.02, .024), 'wood_old', t=.7, bevel=0, seg=1))
    for s in (-1, 1): P.append(tube(smooth_path([(s*(a/2+.012), -.075, .285), (s*(a/2+.040), -.060, .245), (s*(a/2+.046), 0, .232), (s*(a/2+.040), .060, .245), (s*(a/2+.012), .075, .285)], 2), .0175, 'cloth_hemp', 6)); P += [box((s*(a/2+.020), y, .29), (.026, .040, .040), 'cloth_hemp_dark', .010) for y in (-.075, .075)]
    F = flat((0, -b/2-.0185, .195), (1, 0, 0), (0, 0, 1)); P += scrawl('SOCKS', F, (-.155, -.043), .088, .052, .017, .0155, 'toy_red_d', seed=4, wob=.05)
    t = bvh(P); P += [chip(t, (.13, -b/2-.02, .075), (0, 1, 0), .011, .017, 3, 'wood_dark', (1, 0, 0), .001, .15), chip(t, (-a/2-.02, .06, .20), (1, 0, 0), .010, .016, 5, 'wood_dark', (0, 1, 0), .001, .15)]
    o = part('crate', P); L = []
    for i in range(4): L.append(board((r.uniform(-.02, .02), -.174+i*.116, .014), (a+.03+(-.05, .07, .0, .04)[i], .108+r.uniform(-.008, .004), .030), ('wood', 'wood_new', 'wood_grey', 'wood_old')[i], (0, 0, R((1.5, -1.2, 4.5, -.8)[i])), jit(r.random(), .09), seg=2, wob=.006))
    for x in (-.17, .17): L.append(board((x, 0, .040), (.066, b-.03+(.03 if x > 0 else -.02), .026), 'wood_dark', (0, 0, R(3.5 if x > 0 else -2)), t=1.05, bevel=.009, seg=2)); L += [nail((x+r.uniform(-.012, .012), -.174+i*.116, .053), (0, 0, 1), .016) for i in range(4)]
    part('lid', move(L, Matrix.Translation((0, 0, h+.003))), (0, 0, h+.003), o); grip('grip_two_a', (a/2+.046, 0, .232), (0, 1, 0), o); grip('grip_two_b', (-a/2-.046, 0, .232), (0, 1, 0), o); return o

@prop
def water_jug():
    """A big soft plastic one, more than half full. 0.28 wide, 0.42 high."""
    pr = [(0, .012), (.105, .012), (.122, 0), (.134, .006), (.140, .022), (.140, .115), (.134, .125), (.140, .135), (.140, .222), (.1395, .228), (.140, .234), (.134, .246), (.140, .258), (.139, .285), (.124, .318), (.085, .346), (.050, .358), (.043, .366), (.043, .392)]
    o = lathe(pr, 24, (0, 0, 0), (0, 0, 1), ['eye_water_deep', 'eye_water'], [0]*9+[1]*9); tint(o, lambda p, n: .90+.16*max(0, min(1, p.z/.23)) if p.z < .229 else 1.10+.12*min(1, (p.z-.23)/.1)); kit.move_near(o, (.02, -.14, .30), .075, (0, .020, -.006)); P = [o]
    P.append(tube(smooth_path([(0, .052, .372), (.012, .110, .392), (-.010, .156, .350), (.008, .160, .285), (0, .130, .255)], 3), [.0235]*13, 'eye_water', 8, tint=1.16)); t = bvh(P[:1])
    F = round_(.1405, .18, 0, 0, 0, .0010); P += [ribbon([(-.105, -.12), (-.105, .02)], .013, F, 'eye_shine', 2), ribbon([(-.082, -.055), (-.082, .015)], .006, F, 'eye_shine', 2), ribbon([(.118, .075), (.118, .10)], .010, F, 'eye_shine', 2)]
    G = round_(.1405, .080, 3, .012, 0, .0010); P.append(sheet([(-.034, -.056, .055), (-.010, -.058, .057), (.012, -.055, .058), (.034, -.057, .054)], G, 'cloth_tape', 6)); P += scrawl('WATER', lambda a, b, l=0: G(a, b, l+.0008), (-.046, -.018), .036, .0150, .0060, .0062, seed=8)
    j = part('water_jug', P); part('cap', [lathe([(.060, 0), (.066, .004), (.068, .034), (.058, .046), (0, .050)], 14, (0, 0, .376), (0, 0, 1), 'toy_cap')]+[box((.067*math.cos(q), .067*math.sin(q), .396), (.012, .016, .034), 'toy_cap', .004, (0, 0, q), 1.12) for q in (0, 1.0, 2.1, 3.2, 4.2, 5.3)], (0, 0, .376), j); grip('grip_r', (0, .146, .320), parent=j); grip('grip_l', (0, .146, .320), parent=j); grip('grip_two_a', (.14, 0, .15), parent=j); grip('grip_two_b', (-.14, 0, .15), parent=j); return j

# ---------- beer ----------
BOT = [(0, .006), (.024, .006), (.030, 0), (.0345, .004), (.0355, .012), (.0355, .112), (.0335, .128), (.0245, .150), (.0168, .168), (.0150, .186), (.0150, .198)]
def lip(): return lathe([(.0150, .196), (.0182, .198), (.0186, .206), (.0176, .213), (.0125, .214), (.0118, .205)], 14, (0, 0, 0), (0, 0, 1), 'eye_amber')
def beer_label(torn=False):
    F = round_(.0355, .066, 0, 0, 0, .0006); K = lambda a, b, l=0: F(a, b, l+.0004); P = []
    rows = [(-.029, -.042, .042), (-.010, -.042, .042), (.010, -.042, .042), (.029, -.042, .042)] if not torn else [(-.029, -.042, .042), (-.012, -.042, .038), (.002, -.042, .020), (.013, -.041, .009), (.022, -.036, -.006)]
    P.append(sheet(rows, F, 'cloth_label', 9)); P.append(sheet([(-.029, -.042, .042), (-.0235, -.042, .042)], lambda a, b, l=0: F(a, b, l+.0002), 'toy_red', 9))
    if not torn: P.append(sheet([(.0235, -.042, .042), (.029, -.042, .042)], lambda a, b, l=0: F(a, b, l+.0002), 'toy_red', 9))
    sunp = [K(-.0+.0115*math.cos(a), .0035+.0115*math.sin(a)) for a in np.linspace(0, math.pi, 11)]; hill = [K(a, .0030, .0002) for a in (.020, .010, 0, -.010, -.020)]
    if not torn:
        P.append(face_out(mesh(sunp, [tuple(range(11))], 'toy_sun', fix=False), F)); P += [ribbon([(.0145*math.cos(a), .0035+.0145*math.sin(a)), (.0185*math.cos(a), .0035+.0185*math.sin(a))], .0020, K, 'toy_sun', 1, False) for a in np.linspace(.12, math.pi-.12, 7)]; P.append(ribbon([(-.024, .0028), (-.008, .0022), (.008, .0034), (.024, .0026)], .0018, K, 'toy_red_d', 1))
    P += scrawl('OLD DUST', K, (-.0225, -.0185), .0145, .0046, .0014, .0021, 'toy_red_d', seed=2, wob=.02); return P
def bottle(full, low=False):
    n = 9 if low else 18; o = lathe(BOT if not low else BOT[3:], n, (0, 0, 0), (0, 0, 1), ['eye_amber', 'eye_amber_l']); tint(o, (lambda p, n: (.90+.25*max(0, 1-p.z/.03)*0 if p.z < .150 else 1.9)) if full else (lambda p, n: 1.75+.3*min(1, p.z/.2))); P = [o]
    if low: return P+[lathe([(.0205, .198), (.0212, .206), (.0175, .216), (0, .217)], 9, (0, 0, 0), (0, 0, 1), 'paint_mustard'), sheet([(-.029, -.05, .05), (.029, -.05, .05)], round_(.0355, .066, 0, 0, 0, .001), 'cloth_label', 6)]
    P.append(lip()); t = bvh(P[:1])
    def on(a, z, l=0): d = Vector((math.sin(a), -math.cos(a), 0)); h, *_ = t.ray_cast(d*.1+Vector((0, 0, z)), -d); return (h or d*.0355+Vector((0, 0, z)))+d*(.0004+l)
    for pts, w in (([(-.80, .101), (-.80, .122), (-.84, .140), (-.95, .160)], .15), ([(-.80, .012), (-.80, .030)], .13), ([(1.05, .104), (1.05, .124), (1.08, .136)], .08)):   # light on the glass
        rows = [on(a+s*w*(.5 if 0 < k < len(pts)-1 else .28), z) for k, (a, z) in enumerate(pts) for s in (-1, 1)]; o = mesh(rows, [(2*k, 2*k+1, 2*k+3, 2*k+2) for k in range(len(pts)-1)], 'eye_shine', fix=False)
        if sum(p.normal.dot(Vector((p.center.x, p.center.y, 0))) for p in o.data.polygons) < 0: o.data.flip_normals()
        P.append(o)
    return P
@prop
def beer_bottle():
    """Old Dust: the sun going down behind nothing. 0.071 wide, 0.215 high."""
    b = part('beer_bottle', bottle(True)+beer_label()); n = 28; o = lathe([(.0198, .1985), (.0216, .1990), (.0212, .2060), (.0180, .2155), (.0120, .2180), (0, .2185)], n, (0, 0, 0), (0, 0, 1), 'paint_mustard')
    for i, v in enumerate(o.data.vertices):
        if v.co.z < .2065: k = 1.10 if (i % n) % 2 else .99; v.co.x *= k; v.co.y *= k
    part('cap', [o], (0, 0, .1985), b); grip('grip_r', (0, 0, .085), parent=b); grip('grip_l', (0, 0, .085), parent=b); return b
@prop
def beer_bottle_empty():
    b = part('beer_bottle_empty', bottle(False)+beer_label(True)+[lathe([(.0125, .2105), (0, .205)], 10, (0, 0, 0), (0, 0, 1), 'eye_amber_d')]); grip('grip_r', (0, 0, .085), parent=b); grip('grip_l', (0, 0, .085), parent=b); return b
def jag(prof, n, lo, hi, seed, up=1):
    """A piece of the bottle ending in teeth: a thick shell; the broken edge is paler."""
    r = random.Random(seed); e = [r.uniform(lo, hi) if i % 2 else (lo+hi)/2-up*(hi-lo)*.45 for i in range(n)]; rows = []
    for q, z in prof: rows.append([Vector((q*math.cos(2*math.pi*i/n), q*math.sin(2*math.pi*i/n), z)) for i in range(n)])
    out = [Vector((.0352*math.cos(2*math.pi*i/n), .0352*math.sin(2*math.pi*i/n), e[i])) for i in range(n)]; inn = [Vector((v.x*.86, v.y*.86, v.z+.001*up)) for v in out]
    return kit.grid(rows+[out, inn]+[[Vector((v.x*.84, v.y*.84, v.z)) for v in row] for row in rows[::-1]], ['eye_amber', 'eye_amber_l'], lambda a, b: 1 if a == len(rows) else 0, wrap=True)
@prop
def beer_broken_neck():
    """What stays in the hand. Its origin is where the bottle's was."""
    o = part('beer_broken_neck', [jag([(.0150, .198), (.0150, .186), (.0168, .168), (.0245, .150), (.0335, .128)], 14, .062, .118, 3, -1), lip()], sharp=35); o.data.transform(Matrix.Translation((0, 0, -.062))); grip('grip_r', (0, 0, .105), parent=o); grip('grip_l', (0, 0, .105), parent=o); return o
@prop
def beer_broken_base():
    return part('beer_broken_base', [jag([(.0005, .006), (.024, .006), (.030, 0), (.0345, .004), (.0355, .012)], 14, .022, .060, 5)], sharp=35)
def shard(seed, w, h):
    def f():
        r = random.Random(seed); pts = [(-w/2, -h*.3), (w*.1, -h/2), (w/2, -h*.1), (w*.22, h/2), (-w*.3, h*.25)]; vs = [Vector((a+r.uniform(-.003, .003), b, .0025+.0035-16*a*a*.5+k)) for k in (0, .0042) for a, b in pts]; n = len(pts); o = mesh(vs, [tuple(range(n))[::-1], tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)], ['eye_amber', 'eye_amber_l'], [0, 0]+[1]*n); o.data.transform(Matrix.Translation((0, 0, -min(v.co.z for v in o.data.vertices)))); return part(f'beer_shard_{seed}', [o], sharp=30)
    return f
for i, (w, h) in enumerate(((.040, .052), (.030, .036), (.026, .024))): PROPS[f'beer_shard_{i+1}'] = shard(i+1, w, h)

# ---------- meat ----------
@prop
def meat():
    """The tiger's dinner: a leg of something, dressed like a bouquet. 0.70 x 0.32 x 0.31, along x."""
    C = .152; A = np.array; ax = A([.82, -.55, .14]); ax = ax/np.linalg.norm(ax)            # the cut face looks to the side and to whoever carries it
    def body(P):
        d = lib.ell((.085, 0, C), (.205, .150, .150))(P); d = lib.smin(d, lib.cone((-.02, .0, C-.006), (-.215, .012, C-.02), .118, .046)(P), .07); d = lib.smin(d, lib.ell((.06, .07, C+.045), (.13, .09, .095))(P), .05); return lib.smax(d, (P-A([.150, 0, C])) @ ax, .020)
    o = sdf(body, (-.30, -.19, -.03), (.30, .19, .34), .0052, 720, 'toy_skin'); shade(o, .72, 1.12); P = [o]; X = Vector((-ax[1], ax[0], 0)).normalized()*-1; N = Vector(ax); Y = N.cross(X); X = Y.cross(N); O = Vector((.150, 0, C)); t = bvh([o])
    def F(a, b, l=0): return O+X*a+Y*b+N*(l+.0012)
    ring = []
    for i in range(30):                                                                  # find the edge of the cut face
        q = 2*math.pi*i/30; d = X*math.cos(q)+Y*math.sin(q); lo = .02
        while lo < .2 and body(np.array([O+d*lo-N*.004]))[0] < 0: lo += .002
        ring.append(lo)
    ring = [(ring[i-1]+ring[i]+ring[(i+1) % 30])/3 for i in range(30)]
    def disc(k, m, l, wob=0, seed=1, c=(0, 0)):
        r = random.Random(seed); return face_out(mesh([F(c[0], c[1], l+.0015)]+[F(c[0]+ring[i]*k*(1+r.uniform(-wob, wob))*math.cos(2*math.pi*i/30), c[1]+ring[i]*k*(1+r.uniform(-wob, wob))*math.sin(2*math.pi*i/30), l) for i in range(30)], [(0, i+1, (i+1) % 30+1) for i in range(30)], m, fix=False), F)
    P += [disc(.985, 'toy_fat', .000), disc(.86, 'toy_meat', .0014, .035, 2)]; bx, by = .018, -.012
    P += [ribbon([(a+bx*0, b) for a, b in q], w, lambda a, b, l=0: F(a, b, l+.0040), 'toy_fat', 3) for q, w in (([(-.095, .030), (-.060, .045), (-.040, .082)], .010), ([(-.085, -.040), (-.050, -.035), (-.028, -.070)], .009), ([(.062, .060), (.070, .025), (.100, .015)], .009), ([(.050, -.078), (.070, -.048)], .008), ([(-.052, .006), (-.036, .010)], .007))]
    P += [lathe([(.036, -.01), (.036, .007), (.030, .011), (.021, .011), (.018, .006), (0, .006)], 16, F(bx, by), N, ['toy_bone', 'toy_marrow'], [0, 0, 0, 0, 1])]
    b = sdf(lambda Q: lib.smin(lib.smin(lib.cone((-.20, .010, C-.018), (-.330, .018, C-.028), .026, .021)(Q), lib.ell((-.352, -.004, C-.018), (.030, .027, .030))(Q), .014), lib.ell((-.350, .042, C-.040), (.028, .026, .027))(Q), .014), (-.40, -.05, .05), (-.17, .09, .19), .0036, 230, 'toy_bone'); shade(b, .82, 1.04); P.append(b); M = 24; r = random.Random(5); rows = []
    for x, g in ((-.262, .012), (-.235, .006), (-.205, .004), (-.175, .010), (-.12, .012), (-.06, .013), (-.01, .016), (.022, .030), (.042, .050)):      # the paper, pleated and flaring
        row = []; c = Vector((x, .006 if x < -.1 else 0, C-.012 if x < -.1 else C))
        for i in range(M):
            q = 2*math.pi*i/M; d = Vector((0, math.cos(q), math.sin(q))); h = .015
            while h < .24 and body(np.array([c+d*h]))[0] < 0: h += .003
            pl = (.006 if i % 2 else -.001)*(1 if x > -.19 else .5); e = (.030 if (i*7) % 5 < 2 else -.012)*r.uniform(.5, 1.2) *.8 if x > .04 else (.006 if (i*7) % 5 < 2 else -.003) if x > .02 else 0; f = g+pl; z = c+d*(h+f)+Vector((e, 0, 0)); z.z = max(.004, z.z); row.append(z)
        rows.append(row)
    pa = kit.grid(rows, 'cloth_paper', wrap=True)
    if sum(p.normal.dot(p.center-Vector((p.center.x, 0, C)))*p.area for p in pa.data.polygons) < 0: pa.data.flip_normals()
    shade(pa, .84, 1.06, 0, .30); m = pa.modifiers.new('s', 'SOLIDIFY'); m.thickness = .005; m.offset = 1; apply(pa); P.append(pa); tie = [rows[2][i]+Vector((0, 0, .001)) for i in range(0, M, 2)]; cc = Vector((-.205, .006, C-.012)); tie = [cc+(v-cc)*1.05 for v in tie]; P += [tube(tie, .0075, 'cloth_twine', 5, True), tube([v+Vector((.016, 0, 0)) for v in tie], .0075, 'cloth_twine', 5, True)]
    k = min(tie, key=lambda v: v.y-v.z); P += [tube(smooth_path([k, k+Vector((-.05*s-.005, -.030, .030)), k+Vector((-.075*s, -.036, -.004)), k+Vector((-.02*s, -.018, -.004)), k], 2), .0070, 'cloth_twine', 5) for s in (1, -1)]+[tube([k, k+Vector((-.02, -.020, -.030)), k+Vector((-.012, -.018, -.062))], .0065, 'cloth_twine', 4), box(k+Vector((0, -.010, 0)), (.024, .020, .022), 'cloth_twine', .007)]
    o = part('meat', P, sharp=55); lo = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -lo))); grip('grip_two_a', (.13, 0, .15), parent=o); grip('grip_two_b', (-.20, 0, .13), parent=o); return o

# ---------- off the truck ----------
@prop
def plank():
    """The long plank that bridges a washout: 3.0 x 0.45 x 0.07, along x. One fat grey-gold board, sawn by eye, warped a little (it has to
    lie as ground), split at one end, a knot, two old nails and what is left of a red stripe."""
    L, W, T = 2.94, .44, .07; n = 25; r = random.Random(11); q = rrect(W/2, T/2, .022, 3); sec = q[:3]+[(W/2-.022-(W-.044)*k/5, T/2) for k in range(1, 5)]+q[3:9]+[(-W/2+.022+(W-.044)*k/3, -T/2) for k in range(1, 3)]+q[9:]; C = len(sec); rows = []; streak = [r.uniform(.86, 1.08) for _ in sec]
    for i in range(n):
        u = i/(n-1); x = (u-.5)*L; w = 1+.035*math.sin(u*7.3+1)+.02*math.sin(u*19+2)-(.05 if i in (0, n-1) else 0); bow = .010*math.sin(u*math.pi*2.2+.4); tw = R(2.2)*math.sin(u*5+1.3); side = .008*math.sin(u*4.1)
        row = []
        for a, b in sec:
            y, z = a*w, b*(1+.10*math.sin(u*11+a*9)); y, z = y*math.cos(tw)-z*math.sin(tw), y*math.sin(tw)+z*math.cos(tw)
            row.append(Vector((x+(.05*a/(W/2) if i == 0 else -.085*a/(W/2)-.02 if i == n-1 else 0), y+side, z+T/2+.004+bow)))
        rows.append(row)
    o = kit.grid(rows, ['wood', 'wood_old', 'wood_red'], lambda i, c: 2 if 15 <= i <= 16 and sec[c][1] > 0 and (i*5+c*3) % 7 != 0 else (1 if 2 <= c <= 6 and (c*7+i//5) % 4 == 0 else 0), wrap=True)
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
    for i in (0, n-1): bm.faces.new([bm.verts[i*C+k] for k in range(C)][::(1 if i else -1)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); kit.paint(o)
    uv = o.data.uv_layers.new(name='UVMap')
    for p in o.data.polygons:
        for li in p.loop_indices: q = o.data.vertices[o.data.loops[li].vertex_index].co; uv.data[li].uv = (q.x+3.1, q.y+.7 if abs(p.normal.z) > .5 else q.z+.2)
    a = o.data.color_attributes['Col']
    for v, d in zip(o.data.vertices, a.data):
        k = v.index % C; u = v.co.x/L+.5; e = min(u, 1-u); t = streak[k]*(1+.05*math.sin(u*23+k))*(.80+.2*min(1, e/.06))*(1.05 if v.co.z > T/2 else .84); d.color = (t*1.02, t, t*.97, 1)
    w = o.data.attributes['Wear']
    for p in o.data.polygons:
        if abs(p.normal.z) < .8 or abs(p.center.x) > L/2-.08:
            for li in p.loop_indices: w.data[li].value = .35
    cut(o, mesh([(1.60, -.050, -.1), (1.60, .020, -.1), (.98, -.030, -.1), (1.60, -.050, .2), (1.60, .020, .2), (.98, -.030, .2)], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], 'wood_split'))
    cut(o, mesh([(-1.60, .10, -.1), (-1.60, .135, -.1), (-1.22, .125, -.1), (-1.60, .10, .2), (-1.60, .135, .2), (-1.22, .125, .2)], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], 'wood_split'))
    P = [o]; t = bvh(P); top = (0, 0, -1)
    P += [chip(t, (.42, .06, .3), top, .075, .050, 2, 'wood_dark', (1, .1, 0), .0012, .2), chip(t, (.425, .058, .3), top, .040, .026, 3, 'wood_old', (1, .1, 0), .0022, .2), chip(t, (.43, .056, .3), top, .016, .011, 4, 'wood_dark', (1, .1, 0), .0032, .2)]      # the knot
    P += [chip(t, (x, y, .3), top, a, b, i+6, m, (1, .05, 0), .0012, .5) for i, (x, y, a, b, m) in enumerate(((-.95, -.15, .22, .020, 'wood_split'), (-.2, .17, .30, .016, 'wood_split'), (.95, .13, .16, .014, 'wood_dark'), (-.55, .02, .19, .010, 'wood_dark'), (1.2, -.14, .20, .016, 'wood_split'), (-1.3, -.03, .10, .05, 'wood_dark')))]
    P += [nail((x, y, T+.012), (.1, .05, 1), .020) for x, y in ((-1.32, .11), (1.18, -.13), (1.24, .15))]
    P += [tube([(-1.25, -.12, .05), (-1.25, -.12, .082), (-1.235, -.11, .092), (-1.17, -.08, .090)], .011, 'steel_rust', 6), lathe([(.024, -.004), (.024, .004)], 7, (-1.166, -.078, .090), (.9, .4, .1), 'steel_rust')]
    o = part('plank', [p for p in P if p]); grip('grip_two_a', (-.75, 0, T/2), (1, 0, 0), o); grip('grip_two_b', (-1.25, 0, T/2), (1, 0, 0), o); return o

@prop
def shovel():
    """1.18 long, along x, blade at the left end (+x). Lies on its back."""
    z = .052; P = [tube(smooth_path([(-.42, 0, z+.004), (-.24, .030, z+.012), (-.02, -.022, z+.010), (.14, .012, z+.004), (.27, 0, z-.002)], 3), [.0235, .0245, .026, .027, .0265, .025, .0245, .026, .027, .026, .025, .025, .0255], 'wood_new', 10), tube([(.17, 0, z+.001), (.30, 0, z-.004), (.36, 0, z-.012)], [.026, .027, .020], 'steel', 10)]
    P += [tube(smooth_path([(-.40, 0, z+.004), (-.455, -.052, z+.004), (-.520, -.060, z+.004)], 2), .0155, 'wood_new', 7), tube(smooth_path([(-.40, 0, z+.004), (-.455, .052, z+.004), (-.520, .060, z+.004)], 2), .0155, 'wood_new', 7), tube([(-.530, -.086, z+.004), (-.518, .082, z+.004)], .0240, 'toy_red', 9), tube([(-.375, 0, z+.0045), (-.425, 0, z+.0045)], .0245, 'cloth_tape', 9)]
    rows = [];                                                                           # the dished blade
    for x, w, d, lift in ((.305, .110, .004, .010), (.325, .136, .012, .006), (.38, .150, .024, .000), (.46, .152, .030, -.003), (.54, .138, .028, -.002), (.60, .100, .018, .003), (.638, .056, .008, .008), (.652, .014, .003, .012)): rows.append([Vector((x-.010*abs(q)**2 if x < .33 else x, w*q, z-.034+lift+d*(q*q*1.6-.6)+.012)) for q in (-1, -.72, -.36, 0, .36, .72, 1)])
    b = kit.grid(rows, 'steel'); m = b.modifiers.new('s', 'SOLIDIFY'); m.thickness = .014; m.offset = 0; apply(b); m = b.modifiers.new('b', 'BEVEL'); m.width = .005; m.segments = 1; m.limit_method = 'ANGLE'; m.angle_limit = R(50); apply(b); wa = b.data.attributes['Wear']
    for p in b.data.polygons:
        if p.center.x > .59 or abs(p.center.y) > .125:
            for l in p.loop_indices: wa.data[l].value = .25
    tint(b, lambda p, n: 1.22 if p.x > .60 else .95); P.append(b); t = bvh([b]); P += [chip(t, (x, y, .2), (0, 0, -1), a, c, i, 'steel_rust', (1, .2, 0), .0012, .4) for i, (x, y, a, c) in enumerate(((.40, .055, .035, .022), (.47, -.06, .045, .020), (.36, -.03, .018, .012)))]; P.append(tube([(.34, 0, z-.012), (.46, 0, z-.034)], [.018, .008], 'steel', 8)); P += [nail((x, 0, z+.026), (0, 0, 1), .008) for x in (.205, .25)]
    o = part('shovel', P); lo = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -lo))); grip('grip_two_a', (.10, 0, z-lo), (1, 0, 0), o); grip('grip_two_b', (-.522, 0, z-lo), (0, 1, 0), o); return o

def rock(name, size, layers, seed, tilt, n):
    """A piece of the desert's red rock: beds of hard and soft stone, one shoved out, one worn back, a corner gone."""
    def f():
        r = random.Random(seed); X, Y, Z = size; tot = sum(h for h, *_ in layers); z = 0; P = []; c0 = r.uniform(0, 6.28)
        cn = [(2*math.pi*(i+r.uniform(-.22, .22))/7, r.uniform(.90, 1.06)) for i in range(7)]; cn = [Vector((math.cos(a)*q, math.sin(a)*q)) for a, q in cn]
        base = []                                                                         # seven straight broken sides, corners a little blunt
        for i in range(7):
            u, v = cn[i], cn[(i+1) % 7]; base += [u.lerp(v, t) for t in ((.08, .5, .92) if n == 21 else (.07, .93))]
        for li, (h, k, m) in enumerate(layers):
            h = h/tot*Z; e = [1+r.uniform(-.014, .014) for _ in base]; dx, dy = r.uniform(-.012, .012)*X, r.uniform(-.012, .012)*Y; q = min(h*.16, X*.026); rows = []; last = li == len(layers)-1
            def ring(inset, zz):
                out = []
                for a in range(n):
                    t = math.atan2(base[a].y, base[a].x); c, s_ = math.cos(t), math.sin(t); w = base[a].length*e[a]*k
                    gone = max(0, math.cos(t-c0)-.45)/.55*(0, .06, .30, .36, .52)[li+(5-len(layers) if len(layers) > 3 else li)]; w *= 1-gone
                    out.append(Vector(((X/2*w-inset)*c+dx, (Y/2*w-inset)*s_+dy, zz)))
                return out
            rows = [ring(q*1.3, z-.002), ring(q*.3, z+q*.35), ring(0, z+q), ring(X*.004, z+h-q), ring(q*.35, z+h-q*.3), ring(q*1.3, z+h)]
            top = ring(q*1.3, z+h); mid = sum(top, Vector())/n; rows.append([v.lerp(mid, .5)+Vector((0, 0, r.uniform(-.004, .008)*Z*2)) for v in top]); mid = mid+Vector((0, 0, .012*Z))
            o = kit.grid(rows, m, wrap=True, cap=mid); tint(o, lambda p, nn, z=z, h=h: (.86+.16*max(0, min(1, (p.z-z)/h)))*(1.07 if nn.z > .8 else 1.0)); P.append(o); z += h*.985
        T = Matrix.Rotation(R(tilt), 4, 'Y') @ Matrix.Rotation(R(tilt*.5), 4, 'X'); move(P, T)
        lo = min(v.co.z for o in P for v in o.data.vertices); g = lo+Z*.10
        for o in P:                                                                       # it has settled: a flat foot
            for v in o.data.vertices: v.co.z = max(0, v.co.z-g)
        o = part(name, P, sharp=80)
        if X < .25: grip('grip_r', (0, 0, Z*.42), parent=o); grip('grip_l', (0, 0, Z*.42), parent=o)
        else: grip('grip_two_a', (X*.47, 0, Z*.4), parent=o); grip('grip_two_b', (-X*.47, 0, Z*.4), parent=o)
        return o
    return f
PROPS['rock_small'] = rock('rock_small', (.175, .150, .120), ((.42, .99, 'plaster_red'), (.13, .955, 'plaster_pale'), (.45, 1.0, 'plaster_rock')), 5, 11, 14)
PROPS['rock_big'] = rock('rock_big', (.50, .41, .35), ((.36, 1.0, 'plaster_red'), (.08, .965, 'plaster_pale'), (.27, 1.0, 'plaster_rock'), (.07, .955, 'plaster_pale'), (.26, .97, 'plaster_red')), 11, 10, 21)

@prop
def traffic_cone():
    """Borrowed. 0.38 square, 0.55 high, leaning a little."""
    b = box((0, 0, .020), (.38, .38, .040), 'rubber_cone', .014, seg=2, tint=.80); s = b.modifiers.new('b', 'BEVEL'); s.width = .02; apply(b); P = [b]; q = lambda z: .137-.110*(z-.036)/.50
    zs = [.036, .05, .16, .165, .25, .265, .268, .36, .375, .378, .46, .536]; pr = [(.150, .036), (.140, .046)]+[(q(z), z) for z in zs[1:]]+[(.024, .548), (.016, .546), (.014, .50), (0, .49)]; n = len(pr)-1; mat = [0]*n
    for i in range(n):
        z = (pr[i][1]+pr[i+1][1])/2
        if .165 <= z <= .265 or .375 <= z <= .46 and i < n-3: mat[i] = 1
        if i >= n-2: mat[i] = 2
    c = lathe(pr, 20, (0, 0, 0), (0, 0, 1), ['rubber_cone', 'rubber_white', 'rubber_dark'], mat)
    for v in c.data.vertices: v.co.x += .035*max(0, (v.co.z-.05)/.5)**2+.07*max(0, (v.co.z-.40)/.15)**2; v.co.z -= .03*max(0, (v.co.z-.40)/.15)**2
    kit.move_near(c, (-.06, -.09, .27), .14, (.040, .060, 0)); kit.move_near(c, (.10, .08, .12), .10, (-.03, -.03, 0)); b.data.transform(Matrix.Rotation(R(7), 4, 'Z') @ Matrix.Rotation(R(1.5), 4, 'X')); tint(c, lambda p, n: .86+.18*min(1, p.z/.45)); P.append(c); t = bvh(P)
    P += [chip(t, (x*.3, -.3, z), (-x*.0, 1, 0), a, h, i, m, (1, 0, s), .0012, .45) for i, (x, z, a, h, m, s) in enumerate(((.10, .215, .028, .010, 'rubber_scuff', .35), (.24, .115, .034, .009, 'rubber_scuff', -.2), (-.05, .415, .012, .008, 'rubber_cone', .1)))]+[chip(t, (x, y, .3), (0, 0, -1), .05, .012, i, 'rubber_scuff', (1, .5*i-.4, 0), .0012, .5) for i, (x, y) in enumerate(((.165, -.10), (-.09, -.168)))]
    o = part('traffic_cone', P, sharp=45); grip('grip_r', (.020, 0, .42), parent=o); grip('grip_l', (.020, 0, .42), parent=o); return o

@prop
def cattle_skull():
    """It has seen people like you before. 0.66 across the horns, 0.44 long. Rests on its teeth, looks ahead."""
    A = np.array; E = lib.ell; K = lib.cone; sm = lib.smin; eye = (.090, .030, .158); rot = lib.rotx(0)
    def f(P):
        Q = P.copy(); Q[:, 0] = np.abs(Q[:, 0]); d = E((0, .105, .150), (.098, .095, .082))(Q)
        for g, k in ((K((0, .06, .135), (0, -.165, .072), .072, .046), .05), (E((0, -.195, .062), (.056, .050, .040)), .03), (E((.076, .055, .172), (.046, .050, .036)), .025), (K((.075, .02, .110), (.045, -.10, .062), .026, .016), .02), (K((.05, .13, .195), (.125, .125, .205), .040, .032), .03)): d = sm(d, g(Q), k)
        d = lib.smax(d, -E(eye, (.042, .040, .034))(Q), .012); d = lib.smax(d, -E((.021, -.205, .088), (.013, .050, .024))(Q), .008); d = lib.smax(d, -E((0, -.02, .010), (.042, .13, .050))(Q), .012); return lib.smax(d, .006-P[:, 2], .006)
    o = sdf(f, (-.18, -.27, -.02), (.18, .24, .27), .0052, 1150, 'toy_bone')
    def col(p, n):
        q = Vector((abs(p.x), p.y, p.z)); e = Vector(((q.x-eye[0])/.042, (q.y-eye[1])/.040, (q.z-eye[2])/.034)).length; s = Vector(((q.x-.021)/.013, (q.y+.205)/.050, (q.z-.088)/.024)).length; k = min(e, s)
        return (.34, .22, .28) if k < 1.02 else (.62, .50, .52) if k < 1.12 else tuple(c*(.80+.24*min(1, p.z/.17)) for c in (1, .97, .92))
    tint(o, col); P = [o]; t = bvh(P)
    for s in (-1, 1):
        pts = smooth_path([(s*.115, .125, .204), (s*.185, .118, .212), (s*.262, .098, .240), (s*.315, .070, .295), (s*.325, .050, .360)], 3); n = len(pts); h = tube(pts, [.033*(1-i/(n-1))**.8+.006 for i in range(n)], 'toy_bone_d', 9); tint(h, lambda p, n: (lambda k: (1.0-.60*k, 1.0-.68*k, 1.0-.52*k))(max(0, min(1, (abs(p.x)-.19)/.12)))); P.append(h); P.append(lathe([(.034, -.010), (.0375, 0), (.034, .010)], 11, (s*.128, .1245, .2045), (1, -.05*s, .03*s), 'toy_bone_d', tint=.86))
        for i in range(4): P.append(box((s*(.026+.0065*i), -.140+.036*i, .018), (.020, .031, .034), 'toy_bone', .007, tint=.92))
    P += [ribbon(q, w, lambda a, b, l=0: (lambda h: (h[0]+Vector((0, 0, .0012))) if h[0] else Vector((a, b, .2)))(t.ray_cast(Vector((a, b, .5)), Vector((0, 0, -1)))), 'toy_marrow', 2) for q, w in (([(.012, .155), (-.002, .120), (.010, .085), (.000, .045)], .0052), ([(-.002, .120), (-.024, .100)], .0042))]
    o = part('cattle_skull', P, sharp=70); grip('grip_two_a', (.20, .115, .215), (1, 0, 0), o); grip('grip_two_b', (-.20, .115, .215), (1, 0, 0), o); return o

# ---------- money ----------
def note_art(F, W=.150, H=.066, simple=False):
    """Fifty of something: a cactus in an oval. Nobody's real money."""
    P = [ribbon([(-W/2+.007+(W-.014)*i/9, -H/2+.006) for i in range(10)], .0022, F, 'cloth_note_d', 1, False), ribbon([(-W/2+.007+(W-.014)*i/9, H/2-.006) for i in range(10)], .0022, F, 'cloth_note_d', 1, False), ribbon([(-W/2+.007, -H/2+.006), (-W/2+.007, H/2-.006)], .0022, F, 'cloth_note_d', 1, False), ribbon([(W/2-.007, -H/2+.006), (W/2-.007, H/2-.006)], .0022, F, 'cloth_note_d', 1, False)]
    P.append(sheet([(b, -.024*math.sqrt(max(0, 1-(b/.0225)**2)), .024*math.sqrt(max(0, 1-(b/.0225)**2))) for b in (-.0225, -.018, -.010, 0, .010, .018, .0225)], F, 'cloth_note_l', 5)); G = lambda a, b, l=0: F(a, b, l+.0005)
    P += [ribbon([(0, -.018), (0, .015)], .0075, G, 'cloth_note_d', 1), ribbon([(-.0115, .008), (-.0115, -.002), (-.001, -.004)], .0046, G, 'cloth_note_d', 1), ribbon([(.0115, .011), (.0115, .002), (.001, .000)], .0046, G, 'cloth_note_d', 1)]
    return P+scrawl('50', F, (-.060, -.013), .026, .0105, .004, .0042, 'cloth_note_d', 2, 0, 2)+scrawl('50', F, (.035, -.013), .026, .0105, .004, .0042, 'cloth_note_d', 2, 0, 2)
@prop
def cash_note():
    """One note, caught by the wind. 0.15 x 0.066, curled; both sides."""
    W, H = .150, .066; N = 10; kx = [-W/2+W*i/N for i in range(N+1)]; kz = [.011+.0085*math.sin(a*38+.4) for a in kx]; f = lambda a, b: float(np.interp(a, kx, kz))
    F = lambda a, b, l=0: Vector((a, b, f(a, b)+.0004+l)); B = lambda a, b, l=0: Vector((-a, b, f(-a, b)-.0004-l)); P = [sheet([(-H/2, -W/2, W/2), (H/2, -W/2, W/2)], g, 'cloth_note', N) for g in (F, B)]
    for g in (F, B):
        G = lambda a, b, l=0, g=g: g(a, b, l+.0007); P += note_art(G)
    o = part('cash_note', P, sharp=80); lo = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -lo))); grip('grip_r', (0, -.028, .012), (0, 1, 0), o); return o
@prop
def cash_roll():
    """Everybody's money, in a rubber band. 0.13 long, 0.085 thick, along x."""
    rr = .040; L = .126; r = random.Random(2); n = 26; P = []; Z = rr+.001
    rows = []
    for x, k in ((-L/2, .97), (-L/2+.003, 1), (-L*.12, 1), (-.010, .90), (.010, .90), (L*.12, 1), (L/2-.003, 1), (L/2, .97)): rows.append([Vector((x, rr*k*(1+.018*math.sin(3*a))*math.cos(a), Z+rr*k*(1+.018*math.sin(3*a))*math.sin(a))) for a in (2*math.pi*i/n for i in range(n))])
    P.append(shade(kit.grid(rows, 'cloth_note', wrap=True), .80, 1.06))
    if sum(p.normal.dot(p.center-Vector((p.center.x, 0, Z))) for p in P[0].data.polygons) < 0: P[0].data.flip_normals()
    for s in (-1, 1):                                                                    # the ends: note upon note
        c = Vector((s*L/2, 0, Z)); m = 40; P.append(lathe([(rr*.99, 0), (rr*.90, .0012), (.010, -.002), (.006, -.010), (0, -.010)], n, c, (s, 0, 0), ['cloth_note_l', 'cloth_note_d'], [0, 0, 0, 1])); g = lambda a, b, l=0, s=s, c=c: c+Vector((s*(.0010+l+.0014*0), a*s, b))
        for t in range(4): q0 = .012+.0068*t; P.append(ribbon([((q0+.0068*i/14)*math.cos(2*math.pi*i/14+t), (q0+.0068*i/14)*math.sin(2*math.pi*i/14+t)) for i in range(14)], .0020 if t % 2 else .0026, g, 'cloth_note_d' if t % 2 else 'cloth_note', 1, False))
    def on(a, b, l=0): t = b/rr; k = (rr*(1+.018*math.sin(3*(t+1.9))))+.0012+l; return Vector((a, -k*math.sin(t+1.9-math.pi/2)*-1*-1 if 0 else k*math.cos(t+R(118)), Z+k*math.sin(t+R(118))))
    wrap = lambda a, b, l=0: Vector((a, (rr+.0010+l)*math.cos(math.pi-R(50)-b/rr*-1*-1), Z+(rr+.0010+l)*math.sin(math.pi-R(50)-b/rr)))
    P.append(sheet([(b, -L/2+.002, L/2-.004) for b in np.linspace(-.034, .034, 7)], lambda a, b, l=0: wrap(a, b, l+.0006), 'cloth_note', 1)); art = lambda a, b, l=0: wrap(a*.80, b, l+.0012)
    P += scrawl('50', art, (-.066, -.013), .028, .0125, .005, .0050, 'cloth_note_d', 2, 0, 2)+scrawl('50', art, (.032, -.013), .028, .0125, .005, .0050, 'cloth_note_d', 2, 0, 2)+[ribbon(q, .0024, art, 'cloth_note_d', 1, False) for q in ([(-.072, -.028), (.072, -.028)], [(-.072, .028), (.072, .028)])]
    P.append(tube([(.002*math.sin(a*2), (rr*.93+.003)*math.cos(a), Z+(rr*.93+.003)*math.sin(a)) for a in (2*math.pi*i/22 for i in range(22))], .0062, 'rubber_band', 6, True)); P.append(tube([(.010*math.sin(a+.6), (rr*.94+.005)*math.cos(a), Z+(rr*.94+.005)*math.sin(a)) for a in (2*math.pi*i/22 for i in range(22))], .0055, 'rubber_band', 6, True))
    o = part('cash_roll', P, sharp=55); lo = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -lo))); grip('grip_r', (.0, 0, rr), (1, 0, 0), o); grip('grip_l', (0, 0, rr), (1, 0, 0), o); return o

@prop
def lantern():
    """For under the truck and for nights. 0.17 wide, 0.33 high; `flame` is lit: hide it for out."""
    P = [lathe([(0, 0), (.074, 0), (.082, .006), (.082, .040), (.074, .056), (.045, .066), (.038, .082), (.050, .086), (.050, .094), (0, .094)], 20, (0, 0, 0), (0, 0, 1), ['paint_blue', 'steel'], [0]*5+[1]*4), lathe([(.046, .205), (.052, .208), (.052, .220), (.030, .232), (.030, .246), (.050, .252), (.044, .266), (.018, .276), (0, .277)], 18, (0, 0, 0), (0, 0, 1), ['paint_blue', 'steel'], [0, 0, 0, 1, 1, 0, 0, 0])]
    shade(P[0], .84, 1.05); P += [tube(smooth_path([(s*.070, 0, .052), (s*.086, 0, .085), (s*.086, 0, .185), (s*.072, 0, .216), (s*.045, 0, .218)], 2), .0125, 'paint_blue', 7) for s in (-1, 1)]; P.append(lathe([(.014, 0), (.016, .003), (.016, .012), (0, .014)], 9, (.045, -.030, .058), (.35, -.25, 1), 'steel')); P.append(tube([(.0600*math.cos(a), .0600*math.sin(a), .150) for a in (2*math.pi*i/16 for i in range(16))], .0065, 'steel_dark', 5, True)); P += [tube([(.0385*math.cos(a), .0385*math.sin(a), .094), (.0600*math.cos(a), .0600*math.sin(a), .150), (.0480*math.cos(a), .0480*math.sin(a), .207)], .0058, 'steel_dark', 4) for a in (R(-38), R(218), R(90))]; P.append(box((0, 0, .098), (.014, .006, .012), 'steel_dark', .002))
    t = bvh(P[:2]); P += [chip(t, (.3*math.cos(a), .3*math.sin(a), z), (-math.cos(a), -math.sin(a), 0), w, h, i, 'steel_rust', (-math.sin(a), math.cos(a), 0)) for i, (a, z, w, h) in enumerate(((-1.9, .014, .024, .006), (-1.1, .034, .010, .007), (.4, .012, .026, .006), (2.4, .016, .022, .008)))]; F = lambda a, b, l=0: round_(.0545, .150)(a, b, l); P.append(ribbon([(-.036, -.030), (-.036, .024)], .0055, F, 'eye_shine', 2))
    o = part('lantern', P); part('glass', [lathe([(.040, .094), (.054, .118), (.0565, .142), (.050, .180), (.042, .206)], 18, (0, 0, 0), (0, 0, 1), 'glass')], parent=o); fl = lathe([(0, 0), (.011, .008), (.0145, .020), (.0095, .038), (0, .062)], 9, (0, 0, .100), (0, 0, 1), 'glow_flame'); tint(fl, lambda p, n: (1.0, 1.05, .9) if p.z < .13 else (1., .62, .28)); part('flame', [fl], parent=o)
    b = tube(smooth_path([(-.088, 0, .205), (-.092, -.01, .262), (-.055, -.02, .318), (0, -.022, .332), (.055, -.02, .318), (.092, -.01, .262), (.088, 0, .205)], 3), .0090, 'steel', 6); w = tube([(-.040, -.0215, .329), (0, -.022, .334), (.040, -.0215, .329)], .0190, 'wood_red', 8); part('handle', [b, w], (0, 0, .205), o); grip('grip_r', (0, -.022, .331), (1, 0, 0), o); grip('grip_l', (0, -.022, .331), (1, 0, 0), o); return o
