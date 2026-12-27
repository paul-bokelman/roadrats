"""The tiger's head: skull and ears, jaw, eyes, lids, nose, teeth, tongue, whiskers. Head space: origin at skull centre."""
from lib import *

ORANGE, DEEP, GOLD = hexc('F07F16'), hexc('D9550C'), hexc('FBA22E')
CREAM, SHADE = hexc('FFECCB'), hexc('EBC79A')
INK = hexc('2B1620'); PINK, MOUTH = hexc('E9897F'), hexc('8E2333')

# Four mean eyes to choose from; change FACE to switch the whole tiger. All sit sunk in the skull under a heavy brow (refs/eyes).
# r ball size, at (side, forward, up), yaw/slant how the opening faces out and rises to its outer corner, wide half width,
# up/low how far it opens, bend how curved the lids are (low = ruled flat), iris and pupil (half width, half height), gaze turn
# out and lift up, colours (middle, edge, glow), hl highlight size, rim thickness, brow (drop, weight), over/under white
# patches (across, up, half width, half height in eye sizes), mark black brow stripe, dark socket paint, angry (upper, lower, tilt).
BASE = dict(r=.052, at=(.092, .114, .050), yaw=24, slant=20, wide=55, up=13, low=26, bend=(.42, .75), iris=42, pupil=(10, 10), gaze=14, lift=3,
            colours=('F5B01A', 'B85A08', 'FFD84A'), flat=False, hl=.34, rim=8, brow=(46, .025), over=(.42, 1.26, .84, .36), under=(.18, -.36, 1.05, .66),
            mark=.21, dark=0., lid='B9480C', angry=(1, 12, 9))
FACES = {
  '1': dict(BASE),                                                                                     # the glare: small amber eye cut flat by a heavy brow
  '2': dict(BASE, slant=29, wide=60, up=12, low=17, bend=(.55, .62), iris=62, pupil=(4.5, 19), colours=('FFC61C', 'E07A0C', 'FFE458'), hl=0,
            rim=7, brow=(44, .023), under=(.16, -.26, 1.15, .50), mark=.17, angry=(0, 5, 7)),               # the slit: long, slanted, reptile pupil
  '3': dict(BASE, r=.055, slant=23, wide=58, up=9, low=36, bend=(.10, .62), iris=120, pupil=(8, 15), colours=('FFCB12',) * 3, flat=True, hl=0,
            rim=12, brow=(42, .025), over=(.36, 1.10, .92, .34), mark=0., angry=(2, 13, 11)),               # the poster: flat yellow under one ruled black line
  '4': dict(BASE, r=.050, at=(.092, .109, .050), slant=21, up=15, low=24, iris=44, pupil=(4.6, 4.6), gaze=13, colours=('FFF0B4', 'E3AE3C', 'FFFBE6'), hl=0,
            rim=7, brow=(48, .027), over=(.40, 1.34, .88, .32), under=(.16, -.52, 1.10, .74), mark=0., dark=1., lid='3A1C22', angry=(2, 10, 9)),  # the ghost: pale, pinprick, dark sockets
}
FACE = '4'   # the owner's choice (2026-12-26); '3' is his backup
def eye_axes(face, side=1):
    """Which way the eye opening faces: along (inner to outer corner), out, over. side -1 mirrors it."""
    y, t = math.radians(face['yaw']), math.radians(face['slant']); out = V(math.sin(y), math.cos(y), 0); h = V(math.cos(y), -math.sin(y), 0); z = A(0, 0, 1)
    m = A(side, 1, 1); return (h * math.cos(t) + z * math.sin(t)) * m, out * m, (z * math.cos(t) - h * math.sin(t)) * m
def on_eye(face, along, over, k=1.0, side=1):
    """Point on the ball: `along` degrees towards the outer corner, `over` degrees up round the corner-to-corner hinge."""
    h, d, n = eye_axes(face, side); a, o = np.radians(along), np.radians(over); r = face['r'] * k
    return r * (np.sin(a)[..., None] * h + (np.cos(a) * np.cos(o))[..., None] * d + (np.cos(a) * np.sin(o))[..., None] * n)
def eye_at(face, side=1): x, f, z = face['at']; return V(x * side, f, z)
HINGE = V(0, .015, -.105)
EAR = V(.158, -.045, .140)

def head_sdf(face):
    s = Sculpt()
    s.add('head', ell(V(0, -.01, .02), (.205, .185, .180)), 0)
    s.add('head', ell(V(.120, -.005, -.065), (.120, .125, .120)), .08)      # cheeks
    s.add('head', cone(V(0, .08, .085), V(0, .235, -.012), .082, .058), .06)  # nose bridge
    s.add('head', ell(V(.058, .205, -.058), (.082, .088, .062)), .035)      # muzzle puffs
    ec, er = eye_at(face), face['r']; h, d, n = eye_axes(face); ER = np.stack([h, d, n], 1); at = lambda a, o, k: ec + on_eye(face, A(a), A(o), k)[0]
    s.add('head', ell(ec, (er * 1.22, er * 1.17, er * 1.17), ER), .035)                       # the lids' bulge
    bo, bw = face['brow']
    s.add('head', cone(at(-64, bo - 6, 1.20), at(52, bo + 14, 1.24), bw, bw * .84), .026)       # heavy brow, driven down at the nose
    s.add('head', cone(at(-70, bo + 4, 1.30), V(.020, .172, .078), bw * .62, .013), .018)        # knotted together over the nose
    s.add('head', cone(at(-10, -78, 1.05), at(60, -60, 1.10), .017, .016), .04)               # cheekbone under it
    # ruff: three chunky tufts a side, swept back and down
    s.add('head', cone(V(.165, -.020, -.020), V(.272, -.075, -.052), .058, .016), .03)
    s.add('head', cone(V(.150, -.015, -.085), V(.252, -.060, -.152), .058, .016), .02)
    s.add('head', cone(V(.105, -.010, -.125), V(.184, -.045, -.232), .054, .016), .02)
    # ears: cupped discs
    R = rotz(-14) @ roty(24) @ rotx(8)
    c = EAR + V(.012, 0, .045)
    s.add('ear.*', ell(c, (.068, .032, .074), R), .03)
    s.cut(ell(c + R @ V(0, .034, .004), (.046, .029, .050), R), .012)
    s.cut(ell(ec, (er * 1.10,) * 3), 0)                                                    # room for ball and lids
    s.cut(ell(ec + d * er * 1.0 - n * er * .15, (er * .92, er * .9, er * .58), ER), .008)                    # the opening
    s.cut(ell(V(0, .085, -.128), (.088, .150, .048)), .012)  # mouth roof
    return s

def jaw_sdf():
    s = Sculpt()
    s.add('jaw', ell(V(0, .156, -.126), (.086, .104, .048)), 0)
    s.add('jaw', cone(V(.070, .110, -.125), V(.108, .010, -.112), .042, .036), .04)
    s.add('jaw', ell(V(0, .195, -.150), (.050, .045, .036)), .03)      # chin
    s.add('jaw', ell(V(0, .05, -.135), (.095, .07, .035)), .04)
    s.cut(ell(V(0, .115, -.088), (.066, .115, .034)), .01)
    return s

def side_strokes(f, defs, n=16):
    """defs: (points as (side,fwd,up), widest) on the left side, mirrored; points get snapped onto the surface."""
    out = []
    for pts, w, *o in defs:
        p = smooth_path([V(*q) for q in pts], n); p = snap(f, p, 8); t = np.linspace(0, 1, n)
        prof = o[0] if o else 'both'
        ww = w * (np.sin(np.pi * np.clip(t * .92 + .04, 0, 1)) ** .85 if prof == 'both' else np.sqrt(np.clip(1 - t, 0, 1)) if prof == 'in' else np.ones(n))
        out.append((p, ww)); q = p * A(-1, 1, 1); out.append((q, ww))
    return out

HEAD_STRIPES = [
  # forehead: centre mark, then arches
  ([(0, .13, .150), (0, .08, .185), (0, .0, .200)], .013),
  ([(.030, .125, .160), (.040, .06, .190), (.036, -.03, .200)], .012),
  ([(.012, .150, .120), (.050, .135, .150), (.090, .09, .165)], .011),
  ([(.080, .100, .160), (.085, .04, .185), (.075, -.05, .19)], .012),
  # temples, sweeping out of the eye corners
  ([(.150, .105, .075), (.185, .06, .085), (.205, -.02, .080)], .014),
  ([(.165, .095, .030), (.205, .04, .035), (.228, -.04, .020)], .015),
  ([(.170, .095, -.015), (.215, .03, -.020), (.245, -.06, -.030)], .015),
  ([(.165, .095, -.065), (.205, .03, -.085), (.225, -.05, -.110)], .015),
  ([(.135, .105, -.110), (.165, .04, -.140), (.165, -.03, -.185)], .014),
  # back of the head
  ([(.0, -.13, .150), (.06, -.13, .140), (.13, -.12, .100)], .017),
  ([(.0, -.18, .070), (.07, -.17, .060), (.14, -.14, .020)], .017),
]

def paint_head(o, f, face, size, name):
    unwrap(o); r = raster(o, size); P, N = r['P'], r['N']; Q = P.copy(); Q[:, 0] = np.abs(Q[:, 0]); x, fw, z = Q[:, 0], -Q[:, 1], Q[:, 2]
    n1, n2 = noise(P, 45), noise(P + 3, 14); j = (n1 - .5) * .006 + (n2 - .5) * .010
    ec_, er = eye_at(face), face['r']; hx, dx, nx = eye_axes(face); on = lambda a, o, k=1.12: ec_ + on_eye(face, A(a), A(o), k)[0]
    c = mix(ORANGE, GOLD, ss(.02, -.12, z) * .7); c = mix(c, DEEP, ss(.06, .20, z) * .55 * ss(.12, -.02, fw))
    c = mix(c, DEEP, ss(.05, .0, x) * ss(.05, .16, fw) * ss(.02, .1, z) * .25)
    E = lambda cc, rr: np.sqrt(((Q - V(*cc)) ** 2 / A(rr[0], rr[1], rr[2]) ** 2).sum(1))
    cream = np.zeros(len(P))
    def region(cc, rr, soft=.10): return ss(1 + soft, 1 - soft, E(cc, rr) + j * 6)
    cream = np.maximum(cream, region((.058, .235, -.070), (.090, .115, .068)))      # muzzle
    q = Q - ec_; u, v, w = q @ hx / er, q @ nx / er, q @ dx / er; jj = j / er
    patch = lambda cu, cv, ru, rv, lean=0: ss(1.06, .94, (np.abs((u - cu) / ru) ** (2.6 if lean else 2) + np.abs((v - cv - lean * (u - cu)) / (rv * (1 + lean * (u - cu) / ru))) ** (2.6 if lean else 2)) ** (1 / (2.6 if lean else 2)) + jj * .8) * ss(-.1, .15, w)
    cream = np.maximum(cream, np.maximum(patch(*face['over'], .38), patch(*face['under'])))   # white over the brow and under the eye
    cream = np.maximum(cream, region((.165, .02, -.125), (.105, .15, .088)))       # cheeks
    cream = np.maximum(cream, ss(-.095, -.115, z + j))
    c = mix(c, CREAM, cream)
    c = mix(c, SHADE, cream * ss(-.10, -.20, z) * .5)
    # ears: dark back with pale spot, cream-pink cup
    R = rotz(-14) @ roty(24) @ rotx(8); ec = EAR + V(.012, 0, .045); q = (Q - ec) @ R; ear = ss(-.044, -.030, q[:, 2]) * (ell(A(0, 0, 0), (.068, .032, .074))(q) < .010)
    back = ear * ss(.004, -.006, -q[:, 1] + j * .6); c = mix(c, INK, back)
    c = mix(c, CREAM, back * ss(1.1, .9, np.sqrt((q[:, 0] / .032) ** 2 + ((q[:, 2] - .020) / .028) ** 2)))
    cup = ear * ss(1.12, .98, np.sqrt((q[:, 0] / .046) ** 2 + ((q[:, 2] - .004) / .050) ** 2)) * (-q[:, 1] > .0)
    c = mix(c, CREAM, cup); c = mix(c, PINK, cup * ss(1.0, .55, np.sqrt((q[:, 0] / .042) ** 2 + ((q[:, 2] + .004) / .044) ** 2)))
    d = paint_strokes(P, side_strokes(f, HEAD_STRIPES)); st = ss(.0012, -.0012, d + (n1 - .5) * .002) * (1 - ear)
    c = mix(c, INK, st)
    # the dark tear line from the inner corner down beside the nose; drawn flat on the eye's face
    def flat(pts, w0, w1):
        p = smooth_path([V(a, 0, b) for a, b in pts], 14); return ss(.02, -.02, paint_strokes(np.stack([u, np.zeros(len(u)), v], 1), [(p, np.linspace(w0, w1, 14))]) + jj * .1) * ss(-.25, -.1, w)
    tear = flat([(-.70, -.02), (-.93, -.20), (-1.06, -.46), (-1.13, -.72)], .16, .055)
    m_ = face['mark']; sock = face['dark'] * ss(1.12, .84, np.hypot((u - .04) / 1.30, (v - .02) / .80) + jj) * ss(-.2, .1, w)
    c = mix(c, hexc('3A1C22'), sock * .94); c = mix(c, INK, tear)
    if m_:   # a black stripe riding the brow, lowest and thickest at the nose
        q_ = smooth_path([V(-1.02, 0, .50), V(-.30, 0, .74), V(.50, 0, .93), V(1.22, 0, .98)], 18); wd = m_ * np.interp(np.linspace(0, 1, 18), [0, .22, .6, 1], [.55, 1, .8, .12])
        c = mix(c, INK, ss(.02, -.02, paint_strokes(np.stack([u, np.zeros(len(u)), v], 1), [(q_, wd)]) + jj * .1) * ss(-.25, -.1, w))
    c = mix(c, INK, ss(.001, -.001, paint_strokes(P, side_strokes(f, [([(.012, .150, .112), (.015, .178, .084), (.011, .200, .060)], .0062)], 12))))   # frown lines
    # whisker dots and the line under the nose
    dots = [((.070 + .022 * i, .27 - .016 * i, -.048 - .020 * k)) for k in range(3) for i in range(3) if not (k == 2 and i == 2)]
    dp = [(np.stack([s] * 2), np.full(2, .0048)) for s in snap(f, np.array([V(*q) for q in dots]), 8)]; dp += [(p * A(-1, 1, 1), w) for p, w in dp]
    c = mix(c, INK, ss(.001, -.001, paint_strokes(P, dp)) * .9)
    c = mix(c, INK, ss(.0045, .003, x) * (fw > .2) * (z < -.03))
    # inside of the mouth, dark lip line round it
    md = ell(V(0, .085, -.128), (.088, .150, .048))(Q); c = mix(c, INK, ss(.0075, .005, md)); c = mix(c, MOUTH, ss(-.002, -.006, -np.abs(md) * 0 + md) * 0 + (np.abs(md) < .0035) * (N[:, 2] < .3))
    return finish(r, c, f, name, fur=1 - np.clip(back * 0 + (np.abs(md) < .004), 0, 1), lit=ss(1.35, 1.05, np.hypot(u / 1.1, v)) * ss(-.1, .15, w) * .8)

def finish(r, c, f, name, fur=1.0, flow=A(.15, 1, -.25), lit=0.):
    """Soft painted shading in the creases, fine combed fur, and a matching bump map."""
    P, N = r['P'], r['N']; o = ao(f, P, N); shade = np.maximum(ss(.35, .95, o), lit)   # lit: keep the crease shading light here
    c = c * mix(hexc('B06A58'), A(1, 1, 1), shade)
    fl = flow / np.linalg.norm(flow); s1 = np.cross(fl, A(0, 0, 1)); s1 /= np.linalg.norm(s1); s2 = np.cross(fl, s1)
    def h(X):
        wob = (noise(X, 9) - .5) * .05
        q = np.stack([(X @ fl) * 28, (X @ s1 + wob) * 190, (X @ s2 + wob) * 190], 1); q2 = q * A(1.9, 2.1, 2.1) + 5
        return noise(q, 1) * .65 + noise(q2, 1) * .35
    h0 = h(P); e = .0012; c = c * (1 + ((h0 - .5) * .13 * fur))[:, None]
    gT, gB = (h(P + r['T'] * e) - h0) / e, (h(P + r['B'] * e) - h0) / e; amp = .0007 * fur
    n = np.stack([-gT * amp, -gB * amp, np.ones(len(P))], 1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    return to_image(name, r, c), to_image(name + '_n', r, n * .5 + .5, True, base=(.5, .5, 1))

def ball(name, c, r, seg=20, rings=12, scale=(1, 1, 1)):
    """Sphere whose pole points forward, so painted rings are clean."""
    vs, fs = [], []
    for i in range(rings + 1):
        a = math.pi * i / rings
        for k in range(seg):
            b = 2 * math.pi * k / seg; vs.append(V(math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)) * r * A(*scale) + c)
    for i in range(rings):
        for k in range(seg): fs.append((i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k))
    return tidy(make_obj(name, vs, fs))

def tidy(o):
    activate(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-6); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT'); return o

def tube(name, path, radii, seg=8, cap=True):
    path = np.asarray(path); vs, fs = [], []; n = len(path); up = A(.3, .2, 1.)
    for i, p in enumerate(path):
        t = path[min(i + 1, n - 1)] - path[max(i - 1, 0)]; t /= np.linalg.norm(t); s = np.cross(t, up); s /= np.linalg.norm(s); u = np.cross(s, t)
        for k in range(seg): a = 2 * math.pi * k / seg; vs.append(p + radii[i] * (s * math.cos(a) + u * math.sin(a)))
    for i in range(n - 1):
        for k in range(seg): fs.append((i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k))
    if cap: fs += [tuple(range(seg)), tuple(range((n - 1) * seg, n * seg))]
    return tidy(make_obj(name, vs, fs))

def tooth(name, base, direction, length, r, bend=A(0, 0, 0), n=6):
    d = np.asarray(direction, float); d /= np.linalg.norm(d); t = np.linspace(0, 1, 5)
    return tube(name, [base + d * length * u + np.asarray(bend) * u * u for u in t], [r * (1 - u ** 1.7) ** .75 + .0006 for u in t], n)

def eye_image(name, face, size=512):
    """Eye picture looking straight on; the ball is unwrapped flat from the front, edge = 90 degrees round."""
    g = (np.arange(size) + .5) / size * 2 - 1; X, Y = np.meshgrid(g, g); X, Y = X.ravel(), Y.ravel(); R = np.hypot(X, Y) * 90; a = np.arctan2(Y, X); aa = .35
    ir, (pw, ph) = face['iris'], face['pupil']; mid, rimc, glow = map(hexc, face['colours']); full = lambda col: np.tile(col, (size * size, 1)); t = R / ir
    edge = lambda d, k: ss(1 + aa / k, 1 - aa / k, d)
    gold = full(mid)
    if not face['flat']:
        gold = mix(gold, rimc, ss(.58, 1.0, t) * .9); gold = mix(gold, glow, ss(.80, .35, t) * ss(.25, -.6, Y * 90 / ir) * .9)   # darker edge, light low down
        gold = gold * (1 + .05 * np.sin(a * 26 + np.sin(a * 5) * 2) * ss(.36, .6, t) * ss(1., .8, t))[:, None]
        gold = mix(gold, rimc * .8, ss(2, 24, Y * 90) * .55)                                         # shadow of the brow
    c = mix(full(INK), mix(full(rimc * .55), gold, edge(t / .94, ir)), edge(t, ir)) if not face['flat'] else gold
    slit = (np.abs(X * 90 / pw) ** 1.5 + np.abs(Y * 90 / ph) ** 1.5) ** (1 / 1.5) if pw != ph else R / pw
    c = mix(c, INK * .45, edge(slit, pw))
    if face['hl']: c = mix(c, A(1, 1, 1), edge(np.hypot(X * 90 + pw * .85, Y * 90 - pw * .45) / (pw * face['hl']), pw * face['hl']))
    im = bpy.data.images.new(name, size, size); px = np.ones((size * size, 4), np.float32); px[:, :3] = c; im.pixels.foreach_set(px.ravel())
    os.makedirs(HERE + '/out/tex', exist_ok=True); im.filepath_raw = f'{HERE}/out/tex/{name}.png'; im.file_format = 'PNG'; im.save(); return im

def lid_edge(face, along, upper):
    """Where the lid stops, degrees over the hinge: nearly straight above, round below, meeting at the corners."""
    t = along / face['wide']; k = np.clip(1 - t * t, 0, 1)
    return face['up'] * k ** face['bend'][0] * (1 + .16 * t) if upper else -face['low'] * k ** face['bend'][1] * (1 - .06 * t)

def lid(name, face, upper=True, side=1, seg=20, rings=4):
    """Thin skin-coloured shell on the ball with a fine dark edge, already open. Turn about the hinge to close."""
    s = 1 if upper else -1; al = np.linspace(-84, 84, seg + 1); e = lid_edge(face, al, upper); k = 1.075 if upper else 1.048
    rim = face['rim'] + 3.5 * ss(-20, -56, al) if upper else 4.5 + 4.5 * ss(-20, -56, al)          # a little heavier at the inner corner
    rows = [on_eye(face, al, e + s * 1.5, 1.0, side), on_eye(face, al, e, k - .02, side), on_eye(face, al, e + s * rim * .4, k + .012, side), on_eye(face, al, e + s * rim, k, side)]
    for t in np.linspace(0, 1, rings + 1)[1:]: rows.append(on_eye(face, al, (e + s * rim) * (1 - t) + s * 112 * t, k - .035 * min(1, t * 2), side))
    vs = np.concatenate(rows); w = seg + 1; fs, mat = [], []
    for i in range(len(rows) - 1):
        for q in range(seg): fs.append((i * w + q, i * w + q + 1, (i + 1) * w + q + 1, (i + 1) * w + q)); mat.append(1 if i < 3 else 0)
    o = make_obj(name, vs, fs); o.data.polygons.foreach_set('material_index', mat); n = o.data.polygons[seg * 4 + seg // 2]
    if np.dot(np.array(n.normal), np.array(n.center)) < 0: o.data.flip_normals()
    return o

def nose_sdf():
    s = Sculpt(); s.add('head', ell(V(.018, .272, .004), (.034, .026, .022)), 0); s.add('head', ell(V(0, .280, -.012), (.022, .022, .024)), .03)
    return s

def build(variant=None, size=2048, target=7000, prefix=''):
    """Returns {object: bone}. Everything in head space."""
    face = FACES[variant or FACE]; out = {}; p = prefix
    f = head_sdf(face); o = sculpt_mesh(p + 'Head', f, (-.33, -.36, -.27), (.33, .28, .34), .005, target + 2600,
                    density=lambda P: .6 + .4 * np.exp(-(((P * A(1, 1, 1) * np.where(np.arange(3) == 0, np.sign(P[:, :1]), 1) - eye_at(face)) / (face['r'] * 1.4)) ** 2).sum(1)), factor=.3)
    im, nm = paint_head(o, f, face, size, p + 'head'); o.data.materials.append(material(p + 'Fur head', img=im, nimg=nm, rough=.55)); out[o] = f
    j = jaw_sdf(); o = sculpt_mesh(p + 'Jaw', j, (-.2, -.30, -.24), (.2, .10, -.04), .004, 1300); unwrap(o); r = raster(o, max(size // 4, 512)); P, N = r['P'], r['N']; Q = P * A(1, 1, 1); Q[:, 0] = np.abs(Q[:, 0])
    c = np.tile(CREAM, (len(P), 1)); c = mix(c, SHADE, ss(-.14, -.19, P[:, 2]) * .5); md = ell(V(0, .115, -.088), (.066, .115, .034))(Q)
    inside = ss(.004, .002, np.abs(md)) * (N[:, 2] > -.2); c = mix(c, INK, ss(.017, .014, md) * (P[:, 2] > -.125)); c = mix(c, PINK * .8 + MOUTH * .2, inside)
    im, nm = finish(r, c, j, p + 'jaw', fur=1 - inside); o.data.materials.append(material(p + 'Fur jaw', img=im, nimg=nm, rough=.55)); out[o] = 'jaw'
    # nose
    ns = nose_sdf(); o = sculpt_mesh(p + 'Nose', ns, (-.07, -.33, -.06), (.07, -.23, .05), .003, 420); o.data.materials.append(material(p + 'Nose', hexc('D2525F'), rough=.28, coat=.4)); o.data.materials.append(material(p + 'Nostril', INK, rough=.6))
    for x in (1, -1):
        n = ball(p + 'Nostril', A(0, 0, 0), 1, 8, 5); set_verts(n, (verts_of(n) * A(.0115, .007, .0068)) @ roty(-25 * x).T + V(.027 * x, .2915, -.0065)); n.data.materials.append(o.data.materials[1]); out[n] = 'head'
    out[o] = 'head'
    # eyes and lids
    im = eye_image(p + 'eye', face); em = material(p + 'Eye', img=im, rough=.45 if face['flat'] else .22, coat=0. if face['flat'] else .25)
    skin, upskin, rim = material(p + 'Lid', hexc('3A1C22') if face['dark'] else CREAM * .97, rough=.55), material(p + 'Lid up', hexc(face['lid']), rough=.6), material(p + 'Lid rim', INK, rough=.45); er = face['r']
    for sd, x in (('L', 1), ('R', -1)):
        c = eye_at(face, x); o = ball(f'{p}Eye.{sd}', A(0, 0, 0), er, 28, 16); uv = o.data.uv_layers.new(name='uv'); co = verts_of(o) / er
        ang = np.arccos(np.clip(-co[:, 1], -1, 1)) / (math.pi / 2); rad = np.maximum(np.hypot(co[:, 0], co[:, 2]), 1e-6); k = np.minimum(ang, 1.0)
        U = np.stack([co[:, 0] / rad * k, co[:, 2] / rad * k], 1) * .5 + .5
        for l in o.data.loops: uv.data[l.index].uv = U[l.vertex_index]
        set_verts(o, verts_of(o) @ (rotz(face['gaze'] * x) @ rotx(-face['lift'])).T); o.data.materials.append(em); o.location = c; out[o] = f'eye.{sd}'
        for up in (True, False):
            l = lid(f'{p}Lid {"up" if up else "low"}.{sd}', face, up, x); l.data.materials.append(upskin if up else skin); l.data.materials.append(rim); l.location = c; out[l] = f'lid_{"up" if up else "low"}.{sd}'
    # teeth
    tm = material(p + 'Tooth', hexc('FFFFFA'), rough=.25, coat=.3)
    def T(nm_, *a, bone='head', **k): t = tooth(p + nm_, *a, **k); t.data.materials.append(tm); out[t] = bone
    for x in (1, -1):
        T('Fang up', V(.052 * x, .236, -.088), V(.05 * x, .06, -1), .066, .0150, bend=V(0, -.010, 0), n=8)
        T('Fang low', V(.044 * x, .222, -.104), V(.10 * x, .05, 1), .046, .0120, bend=V(0, -.006, 0), bone='jaw')
        for i in range(2): T('Front up', V((.011 + .017 * i) * x, .262 - .004 * i, -.090), V(0, 0, -1), .018, .0086)
        for i in range(2): T('Front low', V((.010 + .015 * i) * x, .232, -.094), V(0, 0, 1), .017, .0070, bone='jaw')
        for i in range(3):
            T('Side up', V((.068 + .004 * i) * x, .180 - .036 * i, -.090), V(0, 0, -1), .028 - .004 * i, .0125)
            T('Side low', V((.066 + .008 * i) * x, .165 - .036 * i, -.100), V(0, 0, 1), .024 - .003 * i, .0115, bone='jaw')
    # tongue
    ts = Sculpt(); ts.add('jaw', cone(V(0, .03, -.112), V(0, .175, -.108), .030, .026), 0); ts.add('jaw', cone(V(.018, .04, -.112), V(.020, .18, -.106), .020, .018), .02); ts.cut(cone(V(0, .06, -.076), V(0, .20, -.074), .006, .006), .02)
    o = sculpt_mesh(p + 'Tongue', ts, (-.07, -.24, -.17), (.07, .04, -.06), .004, 360); o.data.materials.append(material(p + 'Tongue', hexc('EE7683'), rough=.3, coat=.3)); out[o] = 'jaw'
    # whiskers: thick, few, curved
    wm = material(p + 'Whisker', hexc('FFFBF0'), rough=.4)
    for x in (1, -1):
        for i, (z, dz, L) in enumerate(((-.040, .045, .19), (-.062, -.005, .21), (-.084, -.055, .17))):
            a = V(.105 * x, .235, z); t = np.linspace(0, 1, 6); pts = [a + V(L * u * x, -.05 * u - .05 * u * u, dz * u - .05 * u * u) for u in t]
            w = tube(p + 'Whisker', pts, [.0034 * (1 - u) + .0008 for u in t], 5); w.data.materials.append(wm); out[w] = 'head'
    return out

def lid_turn(face, side, close, brow=0.):
    """Rotation that closes a lid by `close` degrees about its hinge and tips its inner end down by `brow`."""
    from mathutils import Matrix, Vector
    h, d, _ = eye_axes(face, side); return np.array(Matrix.Rotation(math.radians(close), 3, Vector(h * side)) @ Matrix.Rotation(math.radians(brow * side), 3, Vector(d)))
