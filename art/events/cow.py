"""One longhorn that works as thirty: skin, horns, eyes, skeleton, poses, three coats, and the same again for the far herd.
Faces V's forward. 1.5 m at the shoulder."""
from common import *
from mathutils import Matrix, Vector

# ---------- where things are (side, forward, up) ----------
J = dict(hips=V(0, -.40, 1.10), spine=V(0, -.40, 1.10), chest=V(0, .12, 1.08), neck=V(0, .60, 1.16), head=V(0, 1.03, 1.36),
         sho=V(.190, .43, .98), kne=V(.175, .46, .43), fet=V(.175, .45, .135), toe=V(.175, .56, .03),
         hip=V(.170, -.70, 1.00), sti=V(.205, -.55, .70), hoc=V(.185, -.84, .43), hto=V(.185, -.78, .05))
TAIL = [V(0, -1.00, 1.36), V(0, -1.13, 1.22), V(0, -1.17, 1.00), V(0, -1.18, .80), V(0, -1.19, .60), V(0, -1.20, .42)]
PITCH = 36                                              # how far the face hangs down
HC, HR = V(0, 1.16, 1.36), rotx(PITCH)                  # head space: origin in the skull, face along +forward
hp = lambda p: np.asarray(p) @ HR.T + HC                # head space to world
hq = lambda P: (P - HC) @ HR                            # and back
class Tilt:
    """A head-space shape, asked about in the world."""
    def __init__(s, f): s.f = f
    def __call__(s, P): return s.f(hq(P))
EYE, ER = V(.160, .120, .070), .080
YAW, LIFT = 42, 5                                       # wide-set: each looks its own way
def gaze(side=1):
    y, l = math.radians(YAW), math.radians(LIFT); return V(math.sin(y) * math.cos(l) * side, math.cos(y) * math.cos(l), math.sin(l))
HINGE = V(0, .05, -.10); EAR = V(.165, -.045, .075)
HORN = [V(.075, -.055, .150), V(.22, -.065, .190), V(.42, -.055, .165), V(.62, .00, .150), V(.80, .085, .235), V(.90, .150, .400), V(.915, .175, .560)]
HORN_R = [.066, .064, .058, .050, .040, .028, .010]

def hoof(s, bone, c):
    s.add(bone, ell(c + V(0, -.045, .045), (.072, .070, .058)), .03)
    for d in (-1, 1): s.add(bone, ell(c + V(.037 * d, .022, .030), (.040, .088, .058)), .012)

def skin_sdf():
    s = Sculpt(); h = lambda b, f, k: s.add(b, Tilt(f), k)
    s.add('chest', ell(V(0, .40, 1.02), (.330, .400, .400)), 0)
    s.add('chest', ell(V(0, .36, 1.30), (.135, .300, .190)), .16)                      # withers
    s.add('spine', ell(V(0, -.13, .950), (.390, .560, .385)), .15)                     # the barrel
    s.add('hips', ell(V(0, -.66, 1.08), (.285, .360, .315)), .16)
    s.add('hips', cone(V(.05, -.50, 1.375), V(.205, -.56, 1.335), .060, .085), .13)     # hip bones stick out
    s.add('hips', cone(V(.05, -.95, 1.330), V(.120, -.985, 1.235), .060, .060), .10)    # pin bones
    s.add('spine', cone(V(0, .16, 1.440), V(0, -.16, 1.325), .045, .040), .07); s.add('hips', cone(V(0, -.16, 1.325), V(0, -.52, 1.400), .040, .045), .07); s.add('hips', cone(V(0, -.52, 1.400), V(0, -.95, 1.375), .045, .050), .06)          # the ridge of the back
    s.add('neck', cone(V(0, .58, 1.12), V(0, 1.02, 1.33), .265, .190), .14)
    s.add('neck', cone(V(0, 1.00, 1.10), V(0, .86, .80), .050, .062), .07); s.add('chest', cone(V(0, .86, .80), V(0, .66, .60), .062, .085), .08)   # dewlap
    # head
    h('head', ell(V(0, .0, .0), (.180, .195, .170)), .06)
    h('head', ell(V(0, -.05, .125), (.135, .100, .085)), .06)                         # poll, between the horns
    h('head', cone(V(0, .10, .015), V(0, .42, -.045), .145, .118), .08)               # long flat face
    h('head', ell(V(0, .475, -.055), (.192, .128, .118)), .07)                        # muzzle
    h('head', ell(V(.075, .06, -.105), (.090, .190, .095)), .06)                      # cheeks
    h('head', ell(EYE + V(-.020, -.030, .010), (.088, .098, .092)), .05)  # the socket
    R = rotz(8) @ roty(12) @ rotx(-18); c = EAR + V(.145, -.030, -.012)
    h('ear.*', cone(EAR + V(-.03, 0, 0), EAR + V(.06, -.012, .0), .040, .040), .03)
    h('ear.*', ell(c, (.140, .036, .075), R), .03)
    s.cut(Tilt(ell(c + V(.008, .034, -.002), (.105, .026, .045), R)), .012)
    s.cut(Tilt(ell(EYE, (ER * 1.03,) * 3)), .004)
    s.cut(Tilt(ell(V(0, .40, -.186), (.142, .220, .052))), .014)                      # roof of the mouth
    # legs
    s.add('uparm.*', ell(V(.175, .42, .93), (.125, .200, .270)), .10)
    s.add('uparm.*', cone(V(.180, .43, .80), J['kne'], .120, .078), .08)
    s.add('fore.*', ell(J['kne'] + V(0, .015, 0), (.092, .094, .100)), .04)
    s.add('fore.*', cone(J['kne'], J['fet'], .068, .062), .04)
    s.add('hoof.*', ell(J['fet'], (.076, .080, .072)), .035)
    hoof(s, 'hoof.*', V(.175, .505, 0))
    s.add('thigh.*', ell(V(.165, -.68, .90), (.135, .250, .300)), .10)
    s.add('thigh.*', cone(V(.185, -.62, .82), J['sti'], .165, .125), .08)
    s.add('shin.*', cone(J['sti'], J['hoc'], .118, .066), .06)
    s.add('shin.*', ell(J['hoc'] + V(0, -.018, .02), (.066, .080, .075)), .03)
    s.add('foot.*', cone(J['hoc'], J['hto'] + V(0, 0, .09), .062, .060), .03)
    s.add('foot.*', ell(J['hto'] + V(0, -.005, .09), (.074, .080, .070)), .03)
    hoof(s, 'foot.*', V(.185, -.745, 0))
    # tail and its brush
    t = smooth_path(TAIL, 13); tr = np.interp(np.linspace(0, 5, 13), range(6), [.062, .040, .034, .032, .034, .030])
    for i in range(12): s.add(f'tail{min(i // 3, 3) + 1}', cone(t[i], t[i + 1], tr[i], tr[i + 1]), .05 if i < 2 else .01)
    s.add('tail4', cone(V(0, -1.185, .62), V(0, -1.20, .44), .042, .098), .04); s.add('tail4', cone(V(0, -1.20, .44), V(0, -1.235, .20), .098, .016), .02)
    return s

def jaw_sdf():
    s = Sculpt(); s.add('jaw', ell(V(0, .375, -.163), (.128, .155, .048)), 0); s.add('jaw', cone(V(.055, .30, -.150), V(.085, .06, -.115), .050, .045), .05)
    s.add('jaw', ell(V(0, .16, -.140), (.090, .140, .040)), .04); s.cut(ell(V(0, .37, -.112), (.078, .125, .026)), .01); return s

def nose_sdf():
    s = Sculpt(); s.add('head', ell(V(0, .538, -.016), (.128, .072, .086)), 0); s.add('head', ell(V(.074, .548, .002), (.060, .062, .060)), .03)
    s.cut(ell(V(.082, .602, .002), (.026, .034, .021), roty(-28)), .012); s.cut(ell(V(0, .612, -.045), (.007, .030, .050)), .010); return s

def tube(name, path, radii, seg=8):
    path = np.asarray(path); n = len(path); vs, fs = [], []
    for i, p in enumerate(path):
        t = path[min(i + 1, n - 1)] - path[max(i - 1, 0)]; t = t / np.linalg.norm(t); a = np.cross(t, A(0, .3, 1.)); a /= np.linalg.norm(a); u = np.cross(a, t)
        vs += [p + radii[i] * (a * math.cos(2 * math.pi * k / seg) + u * math.sin(2 * math.pi * k / seg)) for k in range(seg)]
    fs = [(i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k) for i in range(n - 1) for k in range(seg)] + [tuple(range(seg)), tuple(range((n - 1) * seg, n * seg))]
    return make_obj(name, vs, fs)

def shell(name, c, r, d, seg, rings, start=0., end=180.):
    """Part of a ball round the direction d: from `start` to `end` degrees away from it."""
    d = d / np.linalg.norm(d); a = np.cross(d, A(0, 0, 1)); a /= np.linalg.norm(a); u = np.cross(a, d); vs, fs = [], []
    for i in range(rings + 1):
        t = math.radians(start + (end - start) * i / rings); vs += [c + r * (d * math.cos(t) + math.sin(t) * (a * math.cos(2 * math.pi * k / seg) + u * math.sin(2 * math.pi * k / seg))) for k in range(seg)]
    fs = [(i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k) for i in range(rings) for k in range(seg)]
    return make_obj(name, vs, fs)

def lid(name, side, seg, rings, k=1.11):
    """The upper lid: a slice of a ball that turns about the line through the eye's corners. Its own edge is folded in, so it looks thick."""
    d = gaze(side); a = np.cross(d, A(0, 0, 1)); a /= np.linalg.norm(a); u = np.cross(a, d); vs, fs = [], []; c = EYE * A(side, 1, 1)
    over = [26, 26] + list(np.linspace(31, 165, rings)); rad = [.97, 1.06] + [k] * rings
    for o, q in zip(over, rad):
        for t in np.linspace(-90, 90, seg + 1):
            t_, o_ = math.radians(t), math.radians(o); vs.append(c + ER * q * (math.sin(t_) * a + math.cos(t_) * (math.cos(o_) * d + math.sin(o_) * u)))
    n = seg + 1; fs = [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(len(over) - 1) for j in range(seg)]
    return make_obj(name, vs, fs)

# ---------- paint ----------
PLUM, MILK, PINK, MOUTH = hexc('2E2031'), hexc('F6E9CF'), hexc('DE8C84'), hexc('8A2B3A')
COATS = {   # body, dark, light, brush, nose, horn root, horn tip
    'rust': dict(body='8E4531', deep='66302C', pale='C98A62', brush='5A2A2A', nose='C97F78', patch=0),
    'cream': dict(body='F1DFBB', deep='D9B98C', pale='FBF0D8', brush='8A4A32', nose='E59A8E', patch=1),
    'plum': dict(body='5D3C49', deep='43293A', pale='8C6262', brush='3A2433', nose='8E5A62', patch=0)}
SKIN, HORNS, JAW, TONGUE, NOSE, BALL, LID, HAIR = range(8)
LOCKS = [((.000, -.045, .205), (.012, .085, .215), (.018, .190, .120), .062), ((.060, -.040, .200), (.085, .075, .195), (.098, .165, .100), .052), ((-.060, -.045, .200), (-.080, .070, .205), (-.070, .185, .125), .054),
         ((.030, -.030, .215), (.060, .110, .180), (.052, .215, .085), .044), ((-.030, -.030, .215), (-.040, .110, .185), (-.022, .235, .075), .046)]

def paint(o, part, f, coat, size, name, far=False):
    k = {n: hexc(v) if isinstance(v, str) else v for n, v in COATS[coat].items()}
    r = raster(o, size, [part.astype(float)[:, None]]); P, N = r['P'], r['N']; pt = np.round(r['X'][0][:, 0]).astype(int); n = len(P)
    if far: P = np.where((pt == SKIN)[:, None], snap(f, P, 8), P); N = np.where((pt == SKIN)[:, None], grad(f, P), N)      # the coarse mesh cuts corners: paint what the fine one has there
    Q = P.copy(); Q[:, 0] = np.abs(Q[:, 0]); H = hq(Q); x, z, fw = Q[:, 0], P[:, 2], -P[:, 1]; hx, hf, hz = H[:, 0], -H[:, 1], H[:, 2]; full = lambda c: np.tile(c, (n, 1))
    n1, n2, n3 = noise(P, 34), noise(P + 3, 9), noise(P + 9, 3.1); j = (n1 - .5) * .016 + (n2 - .5) * .040
    head = ss(.02, .0, Tilt(ell(V(0, .18, -.02), (.36, .50, .30)))(Q)) * ss(.88, 1.10, fw)
    # the coat: darker on top and below the knee, paler underneath
    c = full(k['body']); c = mix(c, k['deep'], ss(1.22, 1.46, z + j) * .55 * (1 - head)); c = mix(c, k['pale'], ss(.86, .66, z + j) * ss(.30, .10, x) * (z > .55) * .8)
    c = mix(c, k['deep'], ss(.52, .34, z + j) * .85)
    if k['patch']:
        B = np.zeros(n)      # big clean patches, not the same on both sides
        for cc, rr in (((.34, -.22, 1.12), .36), ((-.30, .32, 1.10), .34), ((-.22, -.72, 1.12), .33), ((.24, -.95, .95), .22), ((.22, .62, 1.18), .24), ((-.38, -.12, .80), .17), ((.30, .28, .76), .15), ((-.20, .95, 1.42), .16)):
            B = np.maximum(B, ss(1.04, .96, np.linalg.norm((P - V(*cc)) * A(1, .92, 1.05), axis=1) / rr + (n2 - .5) * .95 + (n3 - .5) * 1.25))
        B = np.maximum(B, ss(.02, .0, np.abs(Tilt(ell(EYE, (.105, .125, .105)))(Q)) * 0 + Tilt(ell(EYE, (.108, .130, .108)))(Q) + j * .8)); B = np.maximum(B, (hx > .185) * (hf < .06) * (hz > -.12) * head)   # round the eyes, the ears
        c = mix(c, hexc('9A4A30'), B)
    else:
        blaze = ss(.055, .040, hx + j * .5 - ss(.05, .30, hf) * .045) * ss(-.02, .02, hz - .02 + hf * .16) * head * (hf > .08); c = mix(c, MILK, blaze * (1. if coat == 'rust' else .92))
        sock = ss(.335, .315, z + j * 1.2) * (fw < 0 if coat == 'rust' else fw > 0); c = mix(c, MILK, sock * .95)
        c = mix(c, MILK, ss(1.04, .96, np.linalg.norm((Q - V(0, -.05, .56)) * A(1.25, .55, 1.6), axis=1) / .30 + (n2 - .5) * .8) * .95)    # belly
    if coat == 'rust':      # white flecks thrown over the flank and rump
        B = ss(.655, .675, noise(P + 21, 5.5) * .75 + noise(P + 40, 17) * .25 + ss(.28, .0, np.abs(z - .92)) * .10 - ss(.45, .85, fw) * .5 - head - ss(.72, .60, z)); c = mix(c, MILK, B * .92)
    rib = ss(.35, 1., np.sin((fw + z * .22) * 2 * math.pi / .105)) * ss(.30, .22, np.abs(fw + .10)) * ss(.20, .12, np.abs(z - 1.06)) * (x > .2); c = c * (1 - .10 * rib)[:, None]
    # a pale ring round the nose, and the inside of the ears
    c = mix(c, mix(full(MILK), full(k['pale']), full(.25)[:, 0]), ss(.375, .420, hf + j * .4) * head); c = mix(c, PINK, ss(.004, -.004, Tilt(ell(EAR + V(.153, .004, -.014), (.112, .036, .054), rotz(8) @ roty(12) @ rotx(-18)))(Q)) * (N @ HR[:, 1] < .2) * .9)
    c = mix(c, k['deep'] * .8, ss(.012, .0, np.minimum(np.abs(hz + .128 + (hf - .40) * .05) - .004, 1)) * head * (hf > .22) * (hx > .09) * .7)           # the line of the mouth
    if far: c = mix(c, k['nose'], ss(.56, .58, hf) * head * (hz > -.10))
    c = mix(c, PLUM * 1.25, ss(.112, .100, z))                                                                                                          # hooves
    c = mix(c, k['brush'], ss(.60, .56, z + j) * (fw < -1.08))                                                                                          # tail brush
    # soft shade in the creases, and combed hair
    o_ = ao(f, P, N, (.03, .08, .16, .28)); c = c * mix(hexc('A8685E'), A(1, 1, 1), ss(.30, .92, o_)); q = np.stack([P[:, 0] * 95, (P[:, 1] + P[:, 2] * .35 + (n2 - .5) * .10) * 15, (P[:, 2] - P[:, 1] * .25 + (n2 - .5) * .08) * 95], 1); hair = noise(q, 1) * .65 + noise(q * 2.1 + 5, 1) * .35
    c = c * (1 + (hair - .5) * .16 * (z > .13))[:, None]
    # the other parts
    t = np.clip((hx - .07) / .86, 0, 1) + np.clip((hz - .22) / .9, 0, 1); hc = mix(mix(full(hexc('B98F68')), full(hexc('F3E2BE')), ss(.0, .20, t + (n1 - .5) * .10)), full(hexc('5A3B42')), ss(.98, 1.14, t + (n1 - .5) * .06)); hc = hc * (1 + .05 * np.sin(t * 95 + n2 * 5) * ss(.35, .1, t))[:, None]
    jc = mix(mix(full(MILK), full(k['pale']), full(.25)[:, 0]), k['body'], ss(.30, .20, hf + j)); jc = mix(jc, MOUTH, ss(.006, .0, ell(V(0, .37, -.108), (.080, .127, .030))(H)))
    nc = mix(full(k['nose']), k['nose'] * .82, ss(.0, -.08, hz)); nc = mix(nc, PLUM, np.maximum(ss(.004, -.002, ell(V(.082, .602, .002), (.027, .036, .022), roty(-28))(H)), .6 * ss(.004, -.001, ell(V(0, .612, -.045), (.008, .030, .051))(H))))
    g = gaze(1); e = (H - EYE) / np.linalg.norm(H - EYE, axis=1, keepdims=True); a = np.cross(g, A(0, 0, 1)); a /= np.linalg.norm(a); u = np.cross(a, g); ea, eu = np.degrees(np.arctan2(e @ a, e @ g)), np.degrees(np.arcsin(np.clip(e @ u, -1, 1)))
    iris = np.hypot(ea / 43, eu / 41); pup = (np.abs(ea / 29) ** 2.6 + np.abs(eu / 17) ** 2.6) ** (1 / 2.6)
    bc = mix(full(MILK), hexc('D98A7C'), ss(58, 80, np.degrees(np.arccos(np.clip(e @ g, -1, 1)))) * .8); bc = mix(bc, hexc('6B3A2C'), ss(1.03, .97, iris)); bc = mix(bc, hexc('A8683A'), ss(.95, .6, iris) * ss(0, -26, eu) * .8); bc = mix(bc, PLUM * .8, np.maximum(ss(1.05, .95, pup), ss(.86, .94, iris) * ss(1.04, .98, iris)))
    bc = mix(bc, hexc('FFF8EA'), ss(1.1, .9, np.hypot((ea - 11 * np.sign(P[:, 0]) * 0 + 12) / 7, (eu - 15) / 7)))
    if far: bc = mix(bc, k['body'] * .86 if not k['patch'] else hexc('9A4A30'), (eu > 20).astype(float))      # (no lids of their own)
    lc = full(k['body'] * .86 if not k['patch'] else hexc('9A4A30')); lc = mix(lc, lc * .62, ss(38, 27, np.degrees(np.arctan2(e @ u, e @ g))))
    for i, v in ((HORNS, hc), (JAW, jc), (TONGUE, full(PINK) * (1 - .15 * ss(.012, .004, hx))[:, None]), (NOSE, nc), (BALL, bc), (LID, lc), (HAIR, mix(full(k['brush']), full(k['brush'] * .7 + hexc('D9A56E') * .3), ss(.02, .22, hf + (n1 - .5) * .1) * .8) * (.86 + .28 * noise(np.stack([hx * 120, hf * 9, hz * 9], 1), 1))[:, None])): c = np.where((pt == i)[:, None], v, c)
    return to_image(name, r, c, base=k['body'], pad=6)

# ---------- the skeleton ----------
BONES = [('root', V(0, 0, 0), V(0, .3, 0), None), ('spine', V(0, -.40, 1.10), V(0, .12, 1.08), 'root'), ('hips', V(0, -.40, 1.10), V(0, -.80, 1.10), 'spine'), ('chest', V(0, .12, 1.08), J['neck'], 'spine'), ('neck', J['neck'], J['head'], 'chest'), ('head', J['head'], hp(V(0, .35, 0)), 'neck'),
         ('jaw', hp(HINGE), hp(V(0, .40, -.16)), 'head'), *[(f'tail{i+1}', TAIL[i], TAIL[i + 1] if i < 3 else TAIL[5], 'hips' if i == 0 else f'tail{i}') for i in range(4)]]
for sd, m in (('.L', A(1, 1, 1)), ('.R', A(-1, 1, 1))):
    BONES += [(a + sd, J[b] * m, J[c] * m, p if p in ('chest', 'hips') else p + sd) for a, b, c, p in (('uparm', 'sho', 'kne', 'chest'), ('fore', 'kne', 'fet', 'uparm'), ('hoof', 'fet', 'toe', 'fore'), ('thigh', 'hip', 'sti', 'hips'), ('shin', 'sti', 'hoc', 'thigh'), ('foot', 'hoc', 'hto', 'shin'))]
    BONES += [('horn' + sd, hp(HORN[0] * m), hp(HORN[3] * m), 'head'), ('ear' + sd, hp(EAR * m), hp((EAR + V(.20, -.03, -.02)) * m), 'head'), ('lid' + sd, hp(EYE * m), hp(EYE * m + gaze(m[0]) * .1), 'head')]

def bind(o, W):
    n = len(o.data.vertices); names = list(W); M = np.stack([np.broadcast_to(W[k], n) for k in names], 1)
    top = np.sort(M, 1)[:, -4][:, None] if M.shape[1] > 4 else 0; M = np.where(M >= top, M, 0); M[M < .02] = 0; M /= M.sum(1, keepdims=True)
    for i, k in enumerate(names):
        g = o.vertex_groups.new(name=k)
        for v in np.nonzero(M[:, i])[0]: g.add([int(v)], float(M[v, i]), 'REPLACE')

def build(far=False, coats=('rust',), size=None):
    size = size or (256 if far else 1024); f = skin_sdf(); jf, nf = jaw_sdf(), nose_sdf()
    o = sculpt_focus('Skin', f, (-.50, -1.80, -.04), (.50, 1.36, 1.72), .013, 950 if far else 4700, hp(V(0, .20, 0)), .50, 1.25 if far else 1.6)
    P = verts_of(o); P[:, 2] = np.maximum(P[:, 2], 0); set_verts(o, P); W = f.weights(P, .035); bind(o, W); bits = [(o, SKIN)]
    def bit(b, part, bone, headspace=True):
        if headspace: set_verts(b, hp(verts_of(b)))
        bind(b, {bone: np.ones(len(b.data.vertices))}); bits.append((b, part))
    bit(sculpt_mesh('Jaw', jf, (-.2, -.60, -.26), (.2, .10, .0), .008, 60 if far else 360), JAW, 'jaw')
    if not far:
        bit(sculpt_mesh('Nose', nf, (-.2, -.68, -.16), (.2, -.36, .12), .007, 420), NOSE, 'head')
        tp = [V(0, .20, -.118), V(0, .32, -.112), V(0, .43, -.112), V(0, .50, -.122)]; t = tube('Tongue', smooth_path(tp, 6), [.040, .052, .054, .050, .042, .018], 8); q = verts_of(t); q[:, 2] = (q[:, 2] + .114) * .32 - .114; set_verts(t, q); bit(t, TONGUE, 'jaw')
    for s, sd in ((1, '.L'), (-1, '.R')):
        m = A(s, 1, 1); u = np.linspace(0, 6, 5 if far else 13); hpth = smooth_path(HORN, 73)[np.round(u * 12).astype(int)] * m
        bit(tube('Horn' + sd, hpth, np.interp(u, range(7), HORN_R) * (1.15 if far else 1), 4 if far else 9), HORNS, 'horn' + sd)
        bit(shell('Ball' + sd, EYE * m, ER, gaze(s), *((6, 2, 0, 100) if far else (16, 7, 0, 118))), BALL, 'head')
        if not far: bit(lid('Lid' + sd, s, 9, 5), LID, 'lid' + sd)
    for i, (a, b, c, w) in enumerate(LOCKS[:3] if far else LOCKS):
        bit(tube(f'Lock{i}', smooth_path([V(*a), V(*b), V(*c)], 3 if far else 6), np.array([.8, 1.1, .1] if far else [.75, 1., 1.05, .92, .62, .10]) * w, 3 if far else 6), HAIR, 'head')
    for b, p in bits: b.data.attributes.new('part', 'INT', 'FACE').data.foreach_set('value', [p] * len(b.data.polygons))
    bpy.ops.object.select_all(action='DESELECT'); [b.select_set(True) for b, _ in bits]; bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); o.name = o.data.name = 'CowFar' if far else 'Cow'
    activate(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT'); o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons))
    # one picture for the whole animal, with more room for the face
    unwrap(o, .012 if far else .0025); me = o.data; fp = np.empty(len(me.polygons), np.int32); me.attributes['part'].data.foreach_get('value', fp); lp = np.repeat(fp, [len(p.vertices) for p in me.polygons])
    if not far:
        big = {BALL: 2.6, NOSE: 1.7, LID: 1.4}; uv = me.uv_layers.active.data
        for p in me.polygons:
            k = big.get(fp[p.index], 1.5 if fp[p.index] == SKIN and hq(np.array([p.center]))[0][1] < -.0 and p.center.z > 1.0 and -p.center.y > 1.12 else 1)
            p.select = False
            if k != 1:
                for l in p.loop_indices: uv[l].uv = uv[l].uv * k
        activate(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=.003, rotate=True); bpy.ops.object.mode_set(mode='OBJECT'); print('shared pixels', overlap(o))
    ims = {c: paint(o, lp, f, c, size, f'cow_{c}' + ('_far' if far else ''), far) for c in coats}; im = ims[coats[0]]
    me.materials.clear(); me.materials.append(material('toy', img=im, rough=.6, coat=.1)); me.materials.append(material('eye', img=im, rough=.12, coat=.6))
    me.polygons.foreach_set('material_index', [1 if p in (BALL, NOSE) else 0 for p in fp]); me.attributes.remove(me.attributes['part'])
    arm = bpy.data.armatures.new('CowRig'); rig = bpy.data.objects.new('CowRig', arm); bpy.context.scene.collection.objects.link(rig); activate(rig); bpy.ops.object.mode_set(mode='EDIT')
    for n, a, b, p in BONES:
        e = arm.edit_bones.new(n); e.head = a; e.tail = b
        if p: e.parent = arm.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT'); o.parent = rig; o.modifiers.new('rig', 'ARMATURE').object = rig
    print('TRIS', o.name, tris(o)); return rig, o, ims

# ---------- poses. Turns in degrees about the world's axes: x + is nose down or a leg swung back, y roll, z yaw ----------
def reach(a, b, c, want, bend):
    f = lambda p: np.array([-p[1], p[2]]); A0, B0, C0, W = f(a), f(b), f(c), f(want); ang = lambda v: math.atan2(v[1], v[0]); l1, l2 = np.linalg.norm(B0 - A0), np.linalg.norm(C0 - B0); d = W - A0; L = min(np.linalg.norm(d), (l1 + l2) * .998)
    k = math.acos(np.clip((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1)); up = ang(d) - bend * k; el = A0 + l1 * np.array([math.cos(up), math.sin(up)]); t = lambda x: math.degrees((x + math.pi) % (2 * math.pi) - math.pi)
    return -t(up - ang(B0 - A0)), -t(ang(W - el) - ang(C0 - B0))

SD = ('.L', '.R'); F, H = ('uparm', 'fore', 'hoof'), ('thigh', 'shin', 'foot')
def turns(name, t=0.):
    """What each bone turns, where the body stands, for a pose (or a moment t, 0..1, of a moving one)."""
    p = {b[0]: [0, 0, 0] for b in BONES}; loc = A(0, 0, 0)
    def leg(s, names, angs, yaw=0, roll=0, body=0):
        prev = body
        for i, (n, a) in enumerate(zip(names, angs)): p[n + s] = [a - prev, roll if i == 0 else 0, yaw if i == 0 else 0]; prev = a
    def plant(s, names, move=V(0, 0, 0), body=0, about=None, foot=0):
        """Keep a hoof on the ground, `move` from where it stands, while the body has turned."""
        R = rotx(body); top = lambda q: (J[q] - about) @ R.T + about + loc if about is not None else J[q] + loc
        if names is F: a, b = reach(top('sho'), top('sho') + J['kne'] - J['sho'], top('sho') + J['fet'] - J['sho'], J['fet'] + move, -1); leg(s, F, (a, b, foot), body=body)
        else:
            w = J['hto'] + move + (J['hoc'] - J['hto']) @ rotx(foot).T; h = top('hip'); a, b = reach(h, h + J['sti'] - J['hip'], h + J['hoc'] - J['hip'], w, -1); leg(s, H, (a, b, foot), body=body)
    def tail(x, z=(0, 0, 0, 0)):
        for i in range(4): p[f'tail{i+1}'] = [x[i], 0, z[i]]
    def ears(x, y, z):
        for s, k in zip(SD, (1, -1)): p['ear' + s] = [x, y * k, z * k]
    def lids(a, b=None):
        p['lid.L'], p['lid.R'] = [-a, 0, 0], [-(a if b is None else b), 0, 0]        # + opens
    if name == 'stand': tail((0, 4, 3, 0), (0, 5, 6, 0)); p['jaw'] = [1, 0, 5]; p['head'] = [4, 0, 0]; lids(-6, 2); ears(0, 14, 0); plant('.L', F, V(0, .10, 0)); plant('.R', F, V(0, -.06, 0)); plant('.L', H, V(0, -.10, 0)); plant('.R', H, V(0, .10, 0))
    elif name == 'graze':
        loc = A(0, 0, -.02); p['chest'] = [11, 0, 0]; p['neck'] = [62, 0, 4]; p['head'] = [-24, 0, 6]; p['jaw'] = [10, 0, 6]; lids(-26); ears(0, 22, 14); tail((0, 6, 8, 6), (14, 16, 12, 0)); ab = J['chest']
        plant('.L', F, V(.04, .20, 0), 11, ab); plant('.R', F, V(0, -.02, 0), 11, ab); plant('.L', H, V(0, -.06, 0)); plant('.R', H, V(0, .12, 0))
    elif name == 'alarm':
        p['chest'] = [-5, 0, 0]; p['neck'] = [-26, 0, 0]; p['head'] = [2, 0, -10]; p['jaw'] = [15, 0, 0]; lids(30); ears(0, -20, 26); tail((62, 22, -34, -30), (0, 6, 10, 0)); ab = J['chest']
        plant('.L', F, V(0, .12, 0), -5, ab); plant('.R', F, V(0, .02, 0), -5, ab); plant('.L', H, V(0, -.16, 0)); plant('.R', H, V(0, .04, 0))
    elif name == 'toss':
        loc = A(0, 0, -.05); p['chest'] = [9, 0, 0]; p['neck'] = [36, 0, 12]; p['head'] = [8, 30, 10]; p['jaw'] = [6, 0, 0]; lids(12, 30); ears(0, 10, -20); tail((40, 28, -10, -40), (30, 30, 24, 0)); ab = J['chest']
        plant('.L', F, V(0, .20, 0), 9, ab); leg('.R', F, (-34, 62, 96), body=9); plant('.L', H, V(0, -.22, 0)); plant('.R', H, V(0, .06, 0))
    elif name in ('gallop', 'gallop_stretch', 'gallop_gather'):
        t = {'gallop_stretch': 0., 'gallop_gather': .5}.get(name, t); c, s_ = math.cos(2 * math.pi * t), math.sin(2 * math.pi * t)     # c: 1 stretched, -1 gathered
        loc = A(0, 0, .02 + .08 * c * c - .06 * abs(s_)); p['spine'] = [6 * s_, 0, 0]; p['hips'] = [8.5 * c - 3.5, 0, 0]; p['chest'] = [6 * -c, 0, 0]; b = p['spine'][0]
        p['neck'] = [13 * c + 6 * s_, 0, 0]; p['head'] = [-24 * c * .6 - 10, 4 * s_, 0]; p['jaw'] = [15 + 7 * s_, 0, 0]; lids(20, 28); ears(0, 6, -26 - 8 * c); tail((86 + 10 * s_, 6 + 12 * c, -20 + 14 * s_, -16 + 16 * c), (6 * s_, 8, -8, 0))
        for s, q in zip(SD, (0, .09)):
            k = math.cos(2 * math.pi * (t + q)); w = math.sin(2 * math.pi * (t + q))                                                 # fore legs reach at 1, fold back under at -1; lifted while they come forward
            lift = max(0, -w); leg(s, F, (-4 - 56 * k, 2 - 42 * k + 74 * lift + 18 * max(0, -k), 12 - 34 * k + 96 * lift + 34 * max(0, -k)), body=b + p['chest'][0])
            k = math.cos(2 * math.pi * (t + q + .03)); w = math.sin(2 * math.pi * (t + q + .03)); lift = max(0, w)
            leg(s, H, (4 + 42 * k, 8 + 52 * k + 34 * lift, 2 + 44 * k - 10 * lift + 22 * max(0, k)), body=b + p['hips'][0])
    return p, loc

SOLE = {b + sd: [q * A(m, 1, 1) for q in pts] for sd, m in zip(SD, (1, -1)) for b, pts in (('hoof', (V(.175, .60, 0), V(.175, .40, 0))), ('foot', (V(.185, -.65, 0), V(.185, -.85, 0))))}
def pose(rig, name, t=0.):
    p, loc = turns(name, t)
    for b in rig.pose.bones:
        x, y, z = p[b.name]
        if b.name.startswith('lid'):                                                                     # about the line through the eye's corners
            m = 1 if b.name.endswith('L') else -1; d = gaze(m) @ HR.T; ax = np.cross(gaze(m), A(0, 0, 1)) @ HR.T; R = Matrix.Rotation(math.radians(-x), 3, Vector(ax))
        else: R = Matrix((rotz(z) @ roty(y) @ rotx(x)).tolist())
        M = b.bone.matrix_local.to_3x3(); b.rotation_mode = 'QUATERNION'; q = (M.inverted() @ R @ M).to_quaternion(); q0 = b.rotation_quaternion.copy(); b.rotation_quaternion = q if q.dot(q0) >= 0 else -q; b.location = M.inverted() @ Vector(loc) if b.name == 'root' else (0, 0, 0)
    bpy.context.view_layer.update()
    if name.startswith('gallop'):                                                                         # no hoof goes into the ground
        low = min((rig.pose.bones[b].matrix @ rig.data.bones[b].matrix_local.inverted() @ Vector(q)).z for b, pts in SOLE.items() for q in pts); r = rig.pose.bones['root']
        if low < 0: r.location = r.bone.matrix_local.to_3x3().inverted() @ (Vector(loc) + Vector((0, 0, -low))); bpy.context.view_layer.update()
POSES = ('stand', 'graze', 'alarm', 'gallop_stretch', 'gallop_gather', 'toss')

CALF = dict(size=.56, head=1.34, horn=.16, foot=1.15)
def calf(rig):
    """The same animal, small: a big head on a small body, stubs for horns. (In the game: the same bone scales.)"""
    rig.scale = (CALF['size'],) * 3
    for b in rig.pose.bones: b.scale = (CALF.get(b.name.split('.')[0], 1.),) * 3 if b.name.split('.')[0] in ('head', 'horn', 'hoof') else (1, 1, 1)
    bpy.context.view_layer.update()
