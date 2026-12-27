"""The tiger's body, legs, paws and tail as one skin, with its stripes, claws and skeleton."""
from lib import *
from head import ORANGE, DEEP, GOLD, CREAM, SHADE, INK, PINK, finish, side_strokes, tooth, tidy, make_obj

HC = V(0, .665, .800)   # head centre
HS = 1.10               # head size
# joints: side, forward, up
J = dict(
    hips=V(0, -.52, .62), spine=V(0, -.22, .62), chest=V(0, .10, .62), neck=V(0, .38, .70), head=V(0, .60, .80),
    sho=V(.150, .335, .60), elb=V(.158, .285, .36), wri=V(.160, .345, .125), toe=V(.160, .46, .05),
    hip=V(.130, -.52, .56), kne=V(.165, -.415, .355), hoc=V(.165, -.650, .235), foo=V(.165, -.590, .065), ftoe=V(.165, -.44, .05))
TAIL = [V(0, -.76, .70), V(0, -.90, .63), V(0, -1.03, .50), V(0, -1.13, .37), V(0, -1.25, .31), V(0, -1.38, .35), V(0, -1.46, .46)]
TR = [.062, .052, .047, .046, .047, .051, .050]

TPATH = smooth_path(TAIL, 19); TRAD = np.interp(np.linspace(0, 6, 19), range(7), TR)

TOES = ((-.063, .072), (-.022, .104), (.023, .106), (.063, .076))

def paw(s, bone, c, w=1.0):
    """Chunky foot: pad, four round toes with grooves between."""
    s.add(bone, ell(c + V(0, -.005, .012), (.094 * w, .112, .066)), .05)
    for dx, df in TOES:
        s.add(bone, ell(c + V(dx * w, df, -.006), (.0290, .050, .047)), .010)

def body_sdf():
    s = Sculpt()
    s.add('chest', ell(V(0, .245, .615), (.215, .285, .245)), 0)
    s.add('spine', ell(V(0, -.08, .605), (.205, .34, .212)), .10)
    s.add('hips', ell(V(0, -.50, .625), (.200, .275, .220)), .10)
    s.add('neck', cone(V(0, .34, .70), V(0, .60, .815), .185, .150), .10)
    s.add('uparm.*', ell(V(.140, .325, .60), (.090, .150, .185)), .06)
    s.add('uparm.*', cone(V(.152, .315, .55), J['elb'], .108, .092), .06)
    s.add('fore.*', cone(J['elb'], J['wri'], .093, .080), .03)
    s.add('fore.*', ell(J['elb'] + V(0, -.028, .010), (.058, .055, .065)), .03)
    paw(s, 'paw.*', V(.160, .385, .062))
    s.add('thigh.*', ell(V(.125, -.515, .52), (.105, .185, .205)), .06)
    s.add('thigh.*', cone(V(.145, -.47, .46), J['kne'], .122, .094), .06)
    s.add('shin.*', cone(J['kne'], J['hoc'], .090, .060), .04)
    s.add('foot.*', cone(J['hoc'], J['foo'], .060, .058), .025)
    paw(s, 'hpaw.*', V(.165, -.520, .062), .96)
    for i in range(18): s.add(f'tail{i // 3 + 1}', cone(TPATH[i], TPATH[i + 1], TRAD[i], TRAD[i + 1]), .06 if i < 2 else .01)
    return s

def cast(f, start, d, dist):
    """March from outside towards a point, onto the skin."""
    p = start + d * dist; 
    for _ in range(60):
        h = f(p[None])[0]
        if h < 3e-4: break
        p = p - d * h * .9
        if (p - start) @ d < 0: return start
    return p

rng = np.random.default_rng(11)
def ring(f, c, axis_f, a0, a1, w, lean=0., wob=.0, prof='in', side=1, n=16):
    """Stripe round the body: c centre, angles measured from straight up, outwards. lean slides it back as it goes down."""
    pts = []; ph = rng.random() * 6
    for t in np.linspace(0, 1, n):
        a = a0 + (a1 - a0) * t; pts.append(cast(f, c + V(0, lean * t + wob * math.sin(t * 5 + ph), 0), A(side * math.sin(a), 0, math.cos(a)), .5))
    t = np.linspace(0, 1, n)
    ww = {'in': w * np.clip(1 - t ** 2.2, 0, 1) ** .8, 'both': w * np.sin(np.pi * np.clip(t * .94 + .03, 0, 1)) ** .8, 'out': w * np.clip(1 - (1 - t) ** 2.2, 0, 1) ** .8}[prof]
    return np.array(pts), ww

def limb(f, a, b, t, ang0, ang1, w, side, drop=.0, n=12, prof='both'):
    """Stripe round a leg at t between joints a and b. Angle 0 = outwards, + = forwards."""
    c = a + (b - a) * t; c = c * A(side, 1, 1); pts = []
    for u in np.linspace(0, 1, n):
        g = ang0 + (ang1 - ang0) * u; pts.append(cast(f, c + A(0, 0, drop * abs(u - .5) * -2), A(side * math.cos(g), -math.sin(g), 0), .135))
    u = np.linspace(0, 1, n); return np.array(pts), (w * np.sin(np.pi * np.clip(u * .94 + .03, 0, 1)) ** .7 if prof == 'both' else w * np.clip(1 - u ** 2.2, 0, 1) ** .8)

def stripes(f):
    S = []; Z = lambda y: .60
    for side in (1, -1):
        jit = lambda k: (rng.random() - .5) * k
        # (forward place, how far round it goes, width, lean)
        for i, (fw, end, w, lean) in enumerate([(.36, 1.15, .020, .05), (.255, 1.75, .023, .06), (.14, 1.35, .021, .03), (.035, 1.95, .024, .02), (-.075, 1.45, .021, -.01), (-.18, 2.0, .024, -.03),
                                 (-.285, 1.40, .021, -.03), (-.385, 1.75, .023, -.02), (-.485, 1.25, .021, .02), (-.585, 1.65, .022, .05), (-.68, 1.35, .019, .06)]):
            c = V(0, fw, .60); S.append(ring(f, c, 0, -.02, end + jit(.12), w, lean + jit(.02), .010, 'in', side))
            if i % 2 == 1:  # a short branch that makes the split, flame-like stripe
                S.append(ring(f, c + V(0, lean * .35 + .050, 0), 0, .80, end - .10, w * .55, lean * .5 - .012, .006, 'both', side))
        # stripes rising from the belly between the long ones
        for fw, a0, a1, w in ((.135, 2.30, 1.60, .015), (-.085, 2.4, 1.72, .016), (-.285, 2.45, 1.68, .015)):
            S.append(ring(f, V(0, fw + jit(.01), .60), 0, a0, a1, w, .02, .006, 'both', side))
        # neck collar
        for fw, end, w in ((.45, 1.6, .017),): S.append(ring(f, V(0, fw, .74), 0, 0, end, w, .03, .006, 'in', side))
        # legs
        P = {k: v for k, v in J.items()}
        for t, w in ((.15, .017), (.55, .017), (.95, .016)): S.append(limb(f, V(.152, .33, .50), P['elb'], t, -1.5, 1.05, w, side, .012))
        for t, w in ((.30, .015), (.62, .014)): S.append(limb(f, P['elb'], P['wri'], t, -1.7, 1.15, w, side, .010))
        for t, w in ((.02, .019), (.42, .019), (.84, .018)): S.append(limb(f, V(.15, -.52, .53), P['kne'], t, -1.75, .85, w, side, .02))
        for t, w in ((.35, .015), (.72, .014)): S.append(limb(f, P['kne'], P['hoc'], t, -1.7, 1.1, w, side, .008))
        S.append(limb(f, P['hoc'], P['foo'], .35, -1.6, 1.2, .012, side, .0))
    return S

def tail_t(P):
    """Place along the tail (0..6) and distance to its core."""
    b, bt = np.full(len(P), 9.), np.zeros(len(P))
    for i in range(18):
        d = TPATH[i + 1] - TPATH[i]; t = np.clip((P - TPATH[i]) @ d / (d @ d), 0, 1); e = np.linalg.norm(P - TPATH[i] - t[:, None] * d, axis=1); m = e < b; b[m] = e[m]; bt[m] = (i + t[m]) / 3
    return bt, b

def paint(o, f, size):
    unwrap(o); r = raster(o, size); P, N = r['P'], r['N']; Q = P.copy(); Q[:, 0] = np.abs(Q[:, 0]); x, fw, z = Q[:, 0], -Q[:, 1], Q[:, 2]
    n1, n2 = noise(P, 45), noise(P + 3, 13); j = (n1 - .5) * .008 + (n2 - .5) * .020
    tt, td = tail_t(P); tail = (td < .075) & (fw < -.79)
    ang = np.arctan2(x, z - .60); torso = ss(.30, .42, z)
    c = np.tile(ORANGE, (len(P), 1)); c = mix(c, DEEP, ss(.9, .1, ang) * torso * .60); c = mix(c, GOLD, ss(1.2, 1.9, ang) * torso * .75)
    leg = ss(.44, .36, z); c = mix(c, GOLD, leg * .25)
    trunk = np.minimum.reduce([ell(V(0, .245, .615), (.215, .285, .245))(Q), ell(V(0, -.08, .605), (.205, .34, .212))(Q), ell(V(0, -.50, .625), (.200, .275, .220))(Q)])
    belly = ss(.050, .030, trunk) * ss(2.12, 2.30, ang + j * 9) * (z > .30) * (fw > -.72)
    chest = ss(.36, .42, fw + j) * ss(.115, .095, x + j + np.clip(z - .55, 0, 1) * .10) * ss(.80, .76, z) * (N[:, 1] < .2)
    inner = np.where(fw > -.1, ss(.150, .128, x + j), ss(.148, .126, x + j)) * ss(.50, .42, z) * (z > .10) * ss(.2, -.15, N[:, 0] * np.sign(P[:, 0]))
    toes = ss(.112, .096, z + j * .8) * np.where(fw > 0, ss(.36, .385, fw + j), ss(-.550, -.525, fw + j))
    cream = np.maximum.reduce([belly, chest, inner, toes]) * ~tail; c = mix(c, CREAM, cream)
    d = paint_strokes(P, stripes(f)); st = ss(.0014, -.0014, d + (n1 - .5) * .002) * (1 - toes) * ~tail
    # tail rings and dark tip, cream below
    tc = np.tile(ORANGE, (len(P), 1)); tc = mix(tc, CREAM, ss(-.25, -.55, N[:, 2]) * ss(.5, 1.2, tt)); ph = (tt * 1.45 + .25 + (n1 - .5) * .05 + (n2 - .5) * .12) % 1
    rings = ss(.31, .29, np.abs(ph - .5) * 1.0 + .10 * ss(.1, -.4, N[:, 2]) + .02) * (tt < 5.1) * (tt > .35); tc = mix(tc, INK, np.maximum(rings, ss(5.02, 5.06, tt + j * 2)))
    c = np.where(tail[:, None], tc, c); c = mix(c, INK, st)
    c = mix(c, hexc('D98C80'), ss(.012, .004, z) * (N[:, 2] < -.6) * .8)
    # grooves between the toes
    return finish(r, c, f, 'body', fur=np.ones(len(P)), flow=A(.0, 1, -.35))

BONES = [  # name, head, tail, parent
    ('root', V(0, -.1, 0), V(0, .1, 0), None), ('hips', V(0, -.22, .62), J['hips'] + V(0, -.12, 0), 'root'), ('spine', V(0, -.22, .62), V(0, .08, .62), 'root'),
    ('chest', V(0, .08, .62), J['neck'], 'spine'), ('neck', J['neck'], J['head'], 'chest'), ('head', J['head'], J['head'] + V(0, .25, 0), 'neck'),
    *[(f'tail{i+1}', TAIL[i], TAIL[i + 1], 'hips' if i == 0 else f'tail{i}') for i in range(6)]]
LIMB = [('uparm', 'sho', 'elb', 'chest'), ('fore', 'elb', 'wri', 'uparm'), ('paw', 'wri', 'toe', 'fore'), ('thigh', 'hip', 'kne', 'hips'), ('shin', 'kne', 'hoc', 'thigh'), ('foot', 'hoc', 'foo', 'shin'), ('hpaw', 'foo', 'ftoe', 'foot')]
for sd, m in (('.L', A(1, 1, 1)), ('.R', A(-1, 1, 1))):
    for n, a, b, p in LIMB: BONES.append((n + sd, J[a] * m, J[b] * m, p if p in ('chest', 'hips') else p + sd))

def bind(o, W):
    n = len(o.data.vertices); names = list(W); M = np.stack([np.broadcast_to(W[k], n) for k in names], 1)
    top = np.sort(M, 1)[:, -4][:, None] if M.shape[1] > 4 else 0; M = np.where(M >= top, M, 0); M[M < .01] = 0; M /= M.sum(1, keepdims=True)
    for i, k in enumerate(names):
        idx = np.nonzero(M[:, i])[0]
        if len(idx):
            g = o.vertex_groups.new(name=k)
            for v in idx: g.add([int(v)], float(M[v, i]), 'REPLACE')

def build(size=2048, target=11500):
    f = body_sdf()
    dens = lambda P: ss(.17, .10, P[:, 2]) * .75 + .22 + .15 * ss(.5, .35, P[:, 2])
    o = sculpt_mesh('Body', f, (-.32, -.86, -.03), (.32, 1.56, 1.02), .0075, target)
    P = verts_of(o); P[:, 2] = np.maximum(P[:, 2], 0); set_verts(o, P)
    im, nm = paint(o, f, size); o.data.materials.append(material('Fur body', img=im, nimg=nm, rough=.55)); bind(o, f.weights(P, .022)); out = {o: None}
    cm = material('Claw', hexc('3A2A2E'), rough=.3, coat=.3)
    for x in (1, -1):
        for bone, c, w in (('paw', V(.160, .385, .062), 1), ('hpaw', V(.165, -.520, .062), .96)):
            for dx, df in TOES:
                t = tooth('Claw', c * A(x, 1, 1) + V(dx * w * x, df + .034, -.010), V(0, 1, -.35), .030, .0085, bend=V(0, -.004, -.010)); t.data.materials.append(cm); out[t] = bone + ('.L' if x > 0 else '.R')
    return out, f
