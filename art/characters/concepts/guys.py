"""The six guys. Each function returns a list of parts: (name, shape, mesh size, look). 'skin' looks take the player's colour.
The guy faces -y, is about 1 to 1.8 units tall and stands on z = 0."""
from sdf import *
INK = ('#2B1D2E', .3, .4, .02)          # eyes, mouths: warm near-black
WHITE = ('#F6F0E4', .5, .1, .1)
def xf(f, o, M): o = v(*o); return lambda P: f((P - o) @ M.T)
def join_at(a, b, S, k, reach):
    "blend b into a only near S, so a hanging arm never webs to the body"
    S = v(*S)
    def f(P):
        kk = np.maximum(k * np.clip(1.25 - np.linalg.norm(P - S, axis=1) / reach, 0, 1), .014); x, y = a(P), b(P)
        h = np.maximum(kk - np.abs(x - y), 0) / kk; return np.minimum(x, y) - h * h * kk * .25
    return f
def hand(W, d, n, t, r=.05, fingers=3, curl=20, s=1.0, spread=9):
    "W wrist, d finger direction, n the way the palm faces, t the thumb side"
    d, n = unit(d), v(*n); n = unit(n - d * (n @ d)); t = v(*t); t = unit(t - d * (t @ d) - n * (t @ n)); W = v(*W)
    M = np.stack([t, n, d]); a = np.radians(curl); F_ = []
    palm = ellipsoid(W + d * .055 * s, (.054 * s, .038 * s, .058 * s), M)
    for i in range(fingers):
        o = i - (fingers - 1) / 2; g = np.radians(spread) * o; dd = d * np.cos(g) + t * np.sin(g); L = (1 - .1 * abs(o)) * s
        root = W + (d * .07 + t * o * .036) * s; p1 = root + (dd * np.cos(a * .6) + n * np.sin(a * .6)) * .05 * L; p2 = p1 + (dd * np.cos(1.7 * a) + n * np.sin(1.7 * a)) * .05 * L
        F_.append(tube([root, p1, p2], [.024 * s, .0245 * s, .0235 * s], 16))
    th = tube([W + (d * .02 + t * .02) * s, W + (d * .052 + t * .066 + n * .01) * s, W + (d * .098 + t * .08 + n * .026) * s], [.026 * s, .025 * s, .0235 * s], 16)
    return union(union(tube([W - d * .04, W + d * .03 * s], [r, r], 0), palm, k=.03), union(*F_, k=.006), th, k=.018)
def bare_foot(L=.17, w=.062, h=.06, toes=True):
    "local: ankle at the origin, sole at z = -h, toes to -y. One smooth paddle with a big toe hinted at"
    f = union(ellipsoid((0, -L * .42, -h * .5), (w * 1.02, L * .6, h * .78)), ellipsoid((0, .008, -h * .35), (w * .82, .056, h * .95)), k=.06)
    return inter(f, above(-h), k=.022)
def boot(L=.19, w=.072, h=.07, toe=1.0):
    return inter(union(ellipsoid((0, -L * .5, -h * .35), (w * 1.05, L * .5, h * .95 * toe)), ellipsoid((0, 0, 0), (w * .95, .078, h * 1.3)), k=.07), above(-h), k=.015)
def outline(f, a, b, t=.01, k=.012): return inter(grow(f, t), slab(a, b), k=k)
def disc_eye(body, x, z, rx, rz, th=.012, tilt=0):
    p, n = front(body, x, z); M = frame(n); M = rot('y', tilt) @ M if tilt else M
    return ellipsoid(p, (rx, th, rz), M)
def line_on(f, xz, r, n=18, out=0):
    return tube([front(f, x, z)[0] + v(0, -out, 0) for x, z in spline(xz, 14)], r, n)
def mirror(p): return (-p[0], p[1], p[2])

class Limbs:
    "Joints for a pose. Arms: shoulder, elbow, wrist, finger dir, palm normal, thumb dir. Legs: hip, knee, ankle, foot matrix"
    def __init__(s, **k): s.__dict__.update(k)
def legs(hip, foot, r, knee=None, spread=0, toe=12):
    "a standing pair. hip, foot: (x, y, z) of the +x side"
    out = []
    for sg in (1, -1):
        h = (sg * hip[0], hip[1], hip[2]); a = (sg * foot[0], foot[1], foot[2]); k = [(p + q) / 2 for p, q in zip(h, a)]; k[1] -= .012
        out.append((h, tuple(k), a, rot('z', sg * toe)))
    return out
def sit_legs(hip, r, thigh, shin, gap, drop=8, toe=10):
    out = []
    for sg in (1, -1):
        h = (sg * hip[0], hip[1], hip[2]); k = (sg * (hip[0] + gap), hip[1] - thigh, hip[2] + .015); a = (sg * (hip[0] + gap * 1.15), hip[1] - thigh - .03 - .02 * sg, hip[2] - shin)
        out.append((h, k, a, rot('z', sg * toe) @ rot('x', drop)))
    return out
def leg_tube(l, r, r2=None):
    h, k, a, _ = l; r2 = r2 or r; bent = abs(k[1] - h[1]) > .08
    if not bent: return tube([h, k, a], [r, (r + r2) / 2, r2], 12)
    h, k, a = map(np.array, (h, k, a)); q1 = k + (h - k) * .28; q2 = k + (a - k) * .28; m = (q1 + q2) / 2 * .55 + k * .45
    return tube([h, q1, m, q2, a], [r, r, (r + r2) / 2 * 1.02, r2, r2], 26)
def arm_tube(a, r, r2=None): return tube([a[0], a[1], a[2]], [r, ((r2 or r) + r) / 2, r2 or r], 18)
def hang(body, z, ang=90, inset=.03, reach=.12, drop=.46, fwd=.05, d=(-.02, -.12, -1), sides=(1, -1)):
    "relaxed arms at the sides, one clean arc each"
    out = []
    for sg in sides:
        S = body.at(z, sg * ang) - v(sg * inset, 0, 0)
        E = S + v(sg * reach, .015, -drop * .5); W = S + v(sg * (reach + .02), -fwd, -drop)
        out.append((S, E, W, v(sg * d[0], d[1], d[2]), v(-sg, .3, 0), v(-sg * .25, -1, 0)))
    return out
def assemble(body, A, L, ar, lr, hands, feet, extra=(), k_arm=.09, k_leg=.07, ar2=None, lr2=None):
    "one smooth skin from body, arms and legs"
    f = body
    for g, k in extra: f = union(f, g, k=k)
    lg = union(*[union(leg_tube(l, lr, lr2), xf(feet, l[2], l[3]), k=.035) if feet else leg_tube(l, lr, lr2) for l in L]); f = union(f, lg, k=k_leg)
    for a in A:
        g = union(arm_tube(a, ar, ar2), hand(a[2], *a[3:6], r=ar2 or ar, **hands), k=.02) if hands else arm_tube(a, ar, ar2)
        f = join_at(f, g, a[0], k_arm, .2)
    return f

# --------------------------------------------------------------------------------------------------------------- A
def tash(pose='stand'):
    "Tall thin bean. The moustache is the whole face; the bucket hat hides the eyes. Socks and sandals."
    lift = 0; b = Body([(.33, 0), (.42, .165), (.62, .245), (.9, .225), (1.25, .19), (1.55, .186), (1.76, .13), (1.82, 0)], 1, .93, [(.33, 0), (.65, -.035), (1.1, .012), (1.5, -.01), (1.8, -.03)])
    ar, lr = .035, .05
    if pose == 'sit':
        L = sit_legs((.1, -.02, .41), lr, .32, .34, .07); A = []
        for sg in (1, -1):
            S = b.at(1.14, sg * 90) - v(sg * .03, 0, 0); A.append((S, S + v(sg * .23, -.06, -.27), v(sg * .19, -.35, .535), v(-sg * .15, -1, -.25), v(0, .1, -1), v(-sg, 0, 0)))
    elif pose == 'carry':
        L = legs((.1, 0, .44), (.115, 0, .075), lr); A = carry_arms(b, 1.14, .2, .86, -.42, .13)
    else: L = legs((.1, 0, .44), (.115, 0, .075), lr); A = hang(b, 1.16, reach=.14, drop=.52)
    p, n = front(b, 0, 1.42); skin = assemble(b, A, L, ar, lr, dict(s=1.0, curl=16), None, extra=[(ellipsoid(p + n * .02, (.05, .052, .042)), .012)])
    parts = [('skin', skin, .0075, 'skin')]
    # moustache: two fat drops from under the nose, hanging past the jaw
    T = []
    for sg in (1, -1):
        pts = [(0, 1.345), (.075, 1.35), (.15, 1.315), (.21, 1.25), (.235, 1.17)]; rad = [.044, .07, .066, .043, .012]
        c = []
        for (x, z), r in zip(pts, rad):
            p, n = front(b, sg * min(x * .93, .168), z); c.append(p + n * r * .45 + v(sg * max(x * .93 - .168, 0), 0, 0))
        T.append(tube(c, rad, 80))
    parts.append(('tash', union(*T, k=.02), .005, ('#4A2A22', .45, .25, .05)))
    # bucket hat, pulled down
    c = (0, float(b.yc(1.6)) , 0); M = None
    hat = lathe([(0, 1.89), (.1, 1.887), (.165, 1.86), (.193, 1.795), (.212, 1.64), (.222, 1.595)], .017, c, 1, .95)
    brim = lathe([(.219, 1.602), (.27, 1.55), (.335, 1.505)], .016, c, 1, .97)
    cream = ('#E9DCBC', .7, 0, .05)
    parts.append(('hat', union(hat, brim, k=.02), .006, cream))
    parts.append(('hatband', lathe([(.2205, 1.612), (.2125, 1.665)], .0165, c, 1, .952, n=0), .005, ('#C2563A', .65, 0, .05)))
    for i, l in enumerate(L): parts += sock_sandal(l, lr, i, '#3E3A5C' if 0 else '#F4EFE6', '#C2563A')
    return parts
def sock_sandal(l, lr, i, sock, stripe):
    ft = bare_foot(.18, .066, .062, False); T = leg_tube(l, lr); a = v(*l[2]); up = unit(v(*l[1]) - a); full = union(T, xf(ft, l[2], l[3]), k=.035)
    def seg(p, q): return lambda P: np.maximum(((P - a) @ up) - q, p - ((P - a) @ up))
    s = shell(full, seg(-1, .15), .011, .012); O = []
    O.append((f'sock{i}', s, .005, (sock, .75, 0, .1)))
    O.append((f'stripe{i}', union(shell(T, seg(.097, .112), .0145, .006), shell(T, seg(.124, .139), .0145, .006)), .004, (stripe, .75, 0, .05)))
    sole = lambda P: smax(np.minimum(np.linalg.norm(np.maximum(np.abs(P[:, 1:2] + .055) - .062, 0), axis=1) * 0 + np.sqrt((P[:, 0]) ** 2 + np.maximum(np.abs(P[:, 1] + .058) - .068, 0) ** 2) - .078, 9), np.abs(P[:, 2] + .068) - .017, .014)
    strap = lambda c0, c1: shell(grow(ft, .011), lambda P: np.maximum(P[:, 1] - c1, c0 - P[:, 1]), .013, .008)
    heel = shell(grow(ft, .011), lambda P: np.maximum(np.maximum(-.045 - P[:, 1], np.abs(P[:, 2] + .012) - .014), -9), .012, .008)
    O.append((f'sandal{i}', xf(union(sole, inter(union(strap(-.142, -.098), strap(-.06, -.022), heel), above(-.07), k=.004), k=.008), l[2], l[3]), .0045, ('#6B4632', .55, .1, .03)))
    return O
def carry_arms(b, z, xh, zh, yh, ex, ang=90):
    "both hands under a box in front"
    A = []
    for sg in (1, -1):
        S = b.at(z, sg * ang) - v(sg * .03, 0, 0); W = v(sg * xh, yh + .06, zh - .03)
        E = (S + W) / 2 + v(sg * ex, .08, -.1); A.append((S, E, W, v(-sg * .35, -1, .05), v(-sg * .5, 0, 1), v(sg * .8, -.2, .6)))
    return A

# --------------------------------------------------------------------------------------------------------------- B
def loud(pose='stand'):
    "Short fat pear, nearly all mouth: it takes up half his face and flaps when he talks. Undershirt, dad cap."
    b = Body([(.2, 0), (.27, .27), (.48, .39), (.75, .345), (1.0, .295), (1.27, .25), (1.42, .16), (1.475, 0)], 1, .9, [(.2, 0), (.5, -.04), (.8, 0), (1.475, .01)])
    ar, lr = .044, .068
    ym = float(b.at(.92, 0)[1]); mouth = inter(ellipsoid((0, ym, .885), (.225, .17, .17)), above(.888), k=.05)
    if pose == 'sit':
        L = sit_legs((.17, -.05, .33), lr, .3, .23, .03); A = []
        for sg in (1, -1):
            S = b.at(.72, sg * 92) - v(sg * .03, 0, 0); A.append((S, S + v(sg * .13, .06, -.2), v(sg * .47, -.02, .27), v(sg * .3, -1, -.2), v(0, 0, -1), v(-sg, 0, 0)))
    elif pose == 'carry': L = legs((.17, 0, .33), (.18, 0, .065), lr); A = carry_arms(b, .72, .26, .62, -.5, .16)
    else: L = legs((.17, 0, .33), (.18, 0, .065), lr); A = hang(b, .72, 92, reach=.15, drop=.36)
    f = cut(b, mouth, .02)
    skin = assemble(f, A, L, ar, lr, dict(s=1.1, curl=18), bare_foot(.17, .075, .065), k_arm=.06)
    parts = [('skin', skin, .0065, 'skin')]
    parts.append(('mouth', cut(inter(grow(mouth, .012), grow(b, -.022), k=.006), grow(mouth, -.012), .004), .0045, ('#5E1A2B', .5, .1, .03)))
    parts.append(('tongue', inter(ellipsoid((.01, ym + .1, .905), (.12, .085, .048)), grow(mouth, -.004), k=.01), .005, ('#F0808A', .35, .3, .1)))
    for sg in (1, -1): parts.append((f'eye{sg}', disc_eye(b, sg * .16, 1.135, .021, .029), .004, INK))
    arms = union(*[ball(a[0] + v(0, 0, .0), .115) for a in A])
    neck = union(ellipsoid((0, -.3, .845), (.205, .4, .145)), ellipsoid((0, .3, .82), (.2, .4, .11)))
    vest = lambda P: smax(smax(slab(.3, .85)(P), -neck(P), .012), -arms(P), .012)
    parts.append(('vest', shell(union(b, union(*[leg_tube(l, lr) for l in L]), k=.07), vest, .016, .014), .006, ('#F7F2E6', .75, 0, .12)))
    parts += dadcap(b, 1.245, '#2F5D8C', '#2F5D8C', '#F7F2E6')
    return parts
# --------------------------------------------------------------------------------------------------------------- C
def peanut(pose='stand'):
    "Peanut with a pinched middle. One heavy eyelid shared by both eyes. Bum bag in the pinch."
    b = Body([(.22, 0), (.28, .19), (.42, .29), (.58, .235), (.7, .178), (.84, .222), (1.05, .28), (1.3, .272), (1.45, .2), (1.53, 0)], 1, .92, [(.22, 0), (.42, -.02), (.73, .02), (1.1, -.02), (1.55, -.01)])
    ar, lr = .038, .058
    if pose == 'sit':
        L = sit_legs((.13, -.04, .33), lr, .29, .25, .03); A = []
        for sg in (1, -1):
            S = b.at(.9, sg * 90) - v(sg * .03, 0, 0); A.append((S, S + v(sg * .2, -.02, -.24), v(sg * .15, -.33, .44), v(-sg * .2, -1, -.2), v(0, .1, -1), v(-sg, 0, 0)))
    elif pose == 'carry': L = legs((.13, 0, .34), (.14, 0, .065), lr); A = carry_arms(b, .9, .2, .74, -.44, .15)
    else: L = legs((.13, 0, .34), (.14, 0, .065), lr); A = hang(b, .9, 90, reach=.13, drop=.44)
    # the lid: one fat fold across the whole face, cut straight along the bottom
    lz = 1.17; sm = lambda t: (lambda q: q * q * (3 - 2 * q))(np.clip(t, 0, 1)); lid = inter(lambda P: b(P) - .03 * sm(1.15 - (P[:, 2] - lz) / .1) * sm((.245 - np.abs(P[:, 0])) / .07) * (P[:, 1] < 0), above(lz), k=.016)
    skin = assemble(b, A, L, ar, lr, dict(s=1.0, curl=18), bare_foot(.17, .068, .063), extra=[(lid, .004)])
    parts = [('skin', skin, .0065, 'skin')]
    for sg in (1, -1): parts.append((f'eye{sg}', disc_eye(b, sg * .09, lz - .008, .034, .042, .012), .004, INK))
    parts.append(('mouth', line_on(b, [(-.045, 1.03), (0, 1.036), (.05, 1.026)], .0085), .0035, INK))
    parts += bumbag(b, .705, '#F0703A') + cowboy((.03, -.01, 1.505), .72)
    return parts
def cowboy(o, k, col='#9A5733'):
    "a cowboy hat, several sizes too small"
    M = rot('y', 9) @ rot('x', -5); up = lambda P: P - np.column_stack([P[:, 0] * 0, P[:, 0] * 0, 2.6 * P[:, 0] ** 2 - .8 * P[:, 1] ** 2]).astype(F)
    brim = lambda P: smax(np.abs(up(P)[:, 2]) - .013, (np.sqrt((P[:, 0] / .235) ** 2 + (P[:, 1] / .29) ** 2) - 1) * .235, .02) * .8
    crown = cut(inter(union(ellipsoid((0, 0, .06), (.135, .165, .19)), k=0), lambda P: -P[:, 2] - .01, k=.01), ellipsoid((0, -.01, .285), (.04, .17, .085)), .05)
    sc = lambda f: (lambda P: f((P - v(*o)) @ M.T / k) * k)
    band = shell(crown, slab(.028, .062), .008, .006)
    return [('chat', sc(union(brim, crown, k=.035)), .004, (col, .7, 0, .05)), ('chatband', sc(band), .0035, ('#F3E3BE', .5, .1, .02))]
def bumbag(b, z, col):
    tilt = lambda P: np.abs(P[:, 2] - (z + P[:, 1] * -.12)) - .024
    y = float(b.at(z, 0)[1]); o = []
    o.append(('strap', shell(b, tilt, .014, .008), .005, ('#33304A', .6, .05, .02)))
    bag = union(box((0, y - .05, z - .012), (.15, .062, .078), .05), k=0); o.append(('bag', bag, .005, (col, .5, .15, .05)))
    o.append(('zip', inter(grow(bag, .005), lambda P: np.abs(P[:, 2] - z - .022) - .008, lambda P: P[:, 1] - y + .03, k=.004), .0035, ('#33304A', .5, .1, .02)))
    o.append(('pull', box((.085, y - .119, z - .006), (.011, .007, .026), .006), .003, ('#F2C94C', .35, .3, 0)))
    return o

# --------------------------------------------------------------------------------------------------------------- D
def combover(pose='stand'):
    "Pear with a comb-over that lifts off like a lid in the wind. Cargo shorts pulled up too high."
    b = Body([(.27, 0), (.35, .21), (.56, .32), (.85, .275), (1.15, .222), (1.42, .2), (1.57, .125), (1.62, 0)], 1, .93, [(.27, 0), (.6, -.05), (1.0, .02), (1.62, -.02)])
    ar, lr = .037, .056
    if pose == 'sit': L = sit_legs((.14, -.04, .4), lr, .32, .31, .03); A = [(S := b.at(1.0, sg * 90) - v(sg * .03, 0, 0), S + v(sg * .13, -.03, -.27), v(sg * .17, -.34, .515), v(-sg * .2, -1, -.2), v(0, .1, -1), v(-sg, 0, 0)) for sg in (1, -1)]
    elif pose == 'carry': L = legs((.14, 0, .4), (.145, 0, .065), lr); A = carry_arms(b, 1.0, .22, .8, -.46, .15)
    else: L = legs((.14, 0, .4), (.145, 0, .065), lr); A = hang(b, 1.0, 90, reach=.14, drop=.5)
    p, n = front(b, 0, 1.235); N = ellipsoid(p + n * .012, (.05, .05, .04))
    skin = assemble(b, A, L, ar, lr, dict(s=1.0, curl=18), bare_foot(.18, .068, .063), extra=[(N, .015)])
    parts = [('skin', skin, .007, 'skin')]
    for sg in (1, -1): parts.append((f'eye{sg}', disc_eye(b, sg * .062, 1.3, .017, .023), .004, INK))
    parts.append(('mouth', line_on(b, [(-.05, 1.145), (0, 1.152), (.05, 1.145)], .008), .0035, INK))
    H_ = ('#5B3322', .42, .3, .04); T = []
    # strands start at a low parting on his left and go right over the dome
    for i, y in enumerate((-.78, -.4, 0, .4, .78)):
        pts = []
        for u in np.linspace(0, 1, 9):
            a = np.radians(12 + u * (146 - 9 * abs(i - 1.5))); dr = unit((np.cos(a), y * (.25 + .75 * np.sin(a)) - .1, np.sin(a))); pts.append(ray(b, (0, -.015, 1.41), dr) + dr * .008)
        T.append(tube(pts, [.024, .03, .033, .034, .034, .032, .029, .023, .009], 26))
    rim = shell(b, ellipsoid((0, .2, 1.325), (.42, .235, .155)), .026, .05)
    parts.append(('hair', union(union(*T, k=.008), rim, k=.012), .005, H_))
    parts += shorts(b, L, lr, .66, '#B9A06A', pockets=True, leg=.075, belt='#5B3A2A')
    return parts
def ray(f, o, d):
    "from inside f, walk out along d to the surface"
    t = 0; o = np.asarray(o, F); d = np.asarray(d, F)
    for _ in range(80): t -= float(f((o + d * t)[None])[0]) * .8
    return o + d * t
def dadcap(b, z, crown, bill, badge=None):
    yc = float(b.yc(z)); R = float(b.at(z, 90)[0]); c = (0, yc, 0); o = []; M = rot('x', -6); H = b.z1 - z + .06
    pc = (0, yc, z); dome = lambda P: smax(ellipsoid((0, 0, 0), (R + .03, R * .92 + .035, H))(P), -P[:, 2], .02)
    o.append(('cap', xf(dome, pc, M), .006, (crown, .7, 0, .05)))
    o.append(('button', xf(ellipsoid((0, 0, H), (.022, .022, .012)), pc, M), .004, (bill, .7, 0, .05)))
    if badge:
        q, n = front(dome, 0, H * .42); o.append(('badge', xf(ellipsoid(q, (.075, .012, .05), frame(n)), pc, M), .004, (badge, .7, 0, .05)))
    sheet = lambda P: np.abs(P[:, 2] - .012 + 1.7 * P[:, 0] ** 2 + .12 * (P[:, 1] + R)) - .012
    plan = lambda P: (np.sqrt((P[:, 0] / (R * .95)) ** 2 + ((P[:, 1] + R * .62) / (R * 1.12)) ** 2) - 1) * R
    o.append(('bill', xf(inter(sheet, plan, lambda P: P[:, 1] + R * .45, k=.014), pc, M), .005, (bill, .65, .05, .05)))
    return o
def shorts(b, L, lr, top, col, pockets=False, leg=.06, flare=.03, belt=None):
    seat = shell(b, below(top), .017, .012); T = []
    for i, l in enumerate(L):
        h, k, a = (np.array(q, float) for q in l[:3]); bent = abs(k[1] - h[1]) > .08
        e = k + (a - k) * .02 if bent else a + (h - a) * .36; d = unit(e - h); T.append(inter(tube([h, e + d * .05], [lr + flare + .012, lr + flare + .014], 0), plane(e, d), k=.014))
    f = union(seat, union(*T), k=.05); o = [('shorts', cut(f, ellipsoid((0, 0, -9), (.1, .1, .1))), .0065, (col, .72, 0, .05))]
    o.append(('waist', shell(b, slab(top - .034, top + .004), .023, .01), .005, (belt or col, .7, 0, .05)))
    if pockets:
        for sg, l in zip((1, -1), L):
            h, k, a = (np.array(q, float) for q in l[:3]); bent = abs(k[1] - h[1]) > .08; m = h + (k - h) * (.62 if bent else .62); M = rot('x', 80) if bent else None
            x = sg * (abs(m[0]) + lr + flare + .008)
            o.append((f'pocket{sg}', union(box((x, m[1], m[2]), (.018, .052, .055), .014, M), box((x + sg * .006, m[1], m[2] + .04) if not bent else (x + sg * .006, m[1] + .04, m[2]), (.018, .058, .02), .01, M)), .004, (col, .72, 0, .05)))
    return o

# --------------------------------------------------------------------------------------------------------------- E
def ears(pose='stand'):
    "Egg on tiny legs with ears like open taxi doors and a tiny face. Tucked-in polo."
    b = Body([(.17, 0), (.24, .22), (.45, .335), (.7, .325), (.95, .25), (1.1, .16), (1.16, 0)], 1, .92, [(.17, 0), (.45, -.02), (1.16, 0)])
    ar, lr = .036, .05
    if pose == 'sit': L = sit_legs((.13, -.08, .28), lr, .27, .19, .03); A = [(S := b.at(.56, sg * 94) - v(sg * .03, 0, 0), S + v(sg * .13, .03, -.13), v(sg * .42, -.05, .25), v(sg * .2, -1, -.2), v(0, 0, -1), v(-sg, 0, 0)) for sg in (1, -1)]
    elif pose == 'carry': L = legs((.13, 0, .27), (.135, 0, .06), lr); A = carry_arms(b, .56, .22, .46, -.5, .14)
    else: L = legs((.13, 0, .27), (.135, 0, .06), lr); A = hang(b, .56, 92, reach=.12, drop=.27)
    E_ = []; I = []
    for sg in (1, -1):
        c = b.at(.86, sg * 86); n = unit((sg * .3, -1, .05)); M = frame(n); c = c + v(sg * .055, 0, .012)
        e = union(ellipsoid(c + v(0, 0, .025), (.088, .032, .088), M), ellipsoid(c + v(-sg * .012, 0, -.065), (.05, .03, .05), M), k=.06)
        dish = union(ellipsoid(c + n * .034 + v(sg * .004, 0, .024), (.052, .026, .054), M), ellipsoid(c + n * .034 + v(-sg * .012, 0, -.03), (.026, .022, .04), M), k=.03)
        E_.append(cut(e, dish, .016))
    skin = assemble(b, A, L, ar, lr, dict(s=1.0, curl=18), None, extra=[(e, .035) for e in E_])
    parts = [('skin', skin, .007, 'skin')]
    for sg in (1, -1): parts.append((f'eye{sg}', disc_eye(b, sg * .048, .885, .017, .023), .0035, INK))
    parts.append(('mouth', line_on(b, [(-.026, .815), (0, .818), (.028, .811)], .0075), .003, INK))
    parts += polo(b, A, ar, .43, .7, '#F3E9D2', '#2F6E73')
    parts += shorts(b, L, lr, .43, '#7A5A48', leg=.05, flare=.028, belt='#3A2A2C')
    for i, l in enumerate(L):
        parts.append((f'shoe{i}', xf(boot(.17, .066, .06), l[2], l[3]), .005, ('#F4EFE6', .5, .15, .05)))
    return parts
def polo(b, A, ar, lo, hi, col, trim, sleeve=.45):
    o = []; tz = lambda P: P[:, 2] + P[:, 1] * -.16                      # neckline dips at the front
    f = shell(b, lambda P: np.maximum(lo - P[:, 2], tz(P) - hi), .019, .014); S = []; C = []
    for a in A:
        s, e, w = a[:3]; m = spline([s, e, w], 21); i = int(20 * sleeve); p, d = m[i], unit(m[i + 1] - m[i - 1])
        t = tube([s, e, w], [ar + .034, ar + .03, ar + .03], 18); S.append((inter(t, plane(p, d), k=.014), s))
        C.append(inter(grow(t, .009), plane(p + d * .005, d), plane(p - d * .024, -d), k=.012))
    for g, s in S: f = join_at(f, g, s, .08, .2)
    o.append(('polo', f, .006, (col, .7, 0, .1))); o.append(('cuffs', union(*C), .0038, (trim, .7, 0, .05)))
    col_r = lambda P: np.maximum(np.maximum(hi - .04 - .75 * np.maximum(.125 - np.abs(P[:, 0]), 0) * (P[:, 1] < 0) - tz(P), tz(P) - hi - .012), .9 * (.028 + (hi + .012 - tz(P)) * .75 - np.abs(P[:, 0])) * (P[:, 1] < 0) - 9 * (P[:, 1] >= 0))
    o.append(('collar', shell(b, col_r, .034, .012), .005, (trim, .7, 0, .05)))
    for z in (hi - .1, hi - .155):
        p, n = front(f, 0, z); o.append((f'btn{z:.2f}', ellipsoid(p, (.012, .006, .012), frame(n)), .003, (trim, .4, .2, 0)))
    return o

# --------------------------------------------------------------------------------------------------------------- F
def tooth(pose='stand'):
    "Long loaf on very short legs. One big tooth. A leather jacket so new the tag is still on."
    b = Body([(.13, 0), (.19, .19), (.4, .265), (.8, .255), (1.2, .25), (1.45, .2), (1.55, 0)], 1.04, .86, [(.13, 0), (.45, -.03), (.9, .01), (1.55, -.02)], sq=2.5)
    ar, lr = .04, .064
    if pose == 'sit': L = sit_legs((.13, -.05, .25), lr, .24, .16, .02); A = [(S := b.at(.86, sg * 90) - v(sg * .03, 0, 0), S + v(sg * .18, -.02, -.24), v(sg * .15, -.32, .4), v(-sg * .2, -1, -.2), v(0, .1, -1), v(-sg, 0, 0)) for sg in (1, -1)]
    elif pose == 'carry': L = legs((.13, 0, .25), (.135, 0, .065), lr); A = carry_arms(b, .86, .22, .66, -.44, .16)
    else: L = legs((.13, 0, .25), (.135, 0, .065), lr); A = hang(b, .86, 90, reach=.12, drop=.42)
    skin = assemble(b, A, L, ar, lr, dict(s=1.05, curl=18), bare_foot(.17, .07, .063)); parts = [('skin', skin, .0075, 'skin')]
    for sg in (1, -1): parts.append((f'eye{sg}', disc_eye(b, sg * .125, 1.255, .019, .026), .004, INK))
    parts.append(('mouth', line_on(b, [(-.1, 1.105), (-.03, 1.118), (.04, 1.118), (.1, 1.108)], .0095), .0035, INK))
    p, n = front(b, .035, 1.075); parts.append(('tooth', box(p + v(0, -.012, 0), (.036, .02, .048), .017, frame(n)), .004, ('#FFF8E6', .25, .5, .15)))
    parts += jacket(b, A, ar, .36, .93)
    return parts
def jacket(b, A, ar, lo, hi):
    L_ = ('#3B2430', .32, .45, .02); o = []
    gap = lambda P: np.where(P[:, 1] < 0, (.045 + np.maximum(P[:, 2] - lo, 0) * .16) - np.abs(P[:, 0]), -1)
    reg = lambda P: smax(np.maximum(lo - P[:, 2], P[:, 2] - hi - .1 * P[:, 1]), gap(P), .02); f = shell(b, reg, .034, .024)
    for a in A:
        s, e, w = a[:3]; m = spline([s, e, w], 21); p, d = m[18], unit(m[19] - m[17]); t = tube([s, e, w], [ar + .04, ar + .03, ar + .026], 18)
        f = join_at(f, inter(t, plane(p, d), k=.016), s, .08, .2)
        o.append((f'cuff{s[0]:.1f}', inter(tube([s, e, w], [ar + .046, ar + .036, ar + .032], 18), plane(p + d * .004, d), plane(p - d * .03, -d), k=.008), .005, L_))
    o.append(('jacket', f, .0065, L_)); o.append(('hem', shell(b, lambda P: np.maximum(slab(lo - .004, lo + .05)(P), gap(P)), .042, .014), .005, L_))
    z_ = lambda P: P[:, 2] - .1 * P[:, 1]; col = lambda P: np.maximum(np.maximum(hi - .05 - z_(P), z_(P) - hi - .03), gap(P) - .012)
    o.append(('collar', shell(b, col, .054, .018), .005, L_))
    jf = union(f, k=0); o.append(('zip', union(*[tube([front(jf, sg * (.052 + (z - lo) * .16 + .012), z)[0] for z in np.linspace(lo + .012, hi - .07, 9)], .0085, 24) for sg in (1, -1)]), .0035, ('#E3C36A', .3, .3, 0, .6)))
    # price tag on the cuff of his left arm
    w = A[0][2]; e = A[0][1]; d = unit(w - e); p = w - d * .03 + v(ar + .024, -.02, 0)
    o.append(('string', tube([p, p + v(.035, -.01, .005), p + v(.05, -.018, -.05)], .0055, 10), .003, ('#F6F0E4', .6, 0, 0)))
    M = rot('y', -14) @ rot('z', -28); c = p + v(.06, -.02, -.12)
    tag = cut(box(c, (.052, .007, .075), .006, M), tube([c + v(-.012, -.1, .055), c + v(-.012, .1, .055)], .008, 0), .003); o.append(('tag', tag, .0035, ('#FFFFFF', .6, 0, .05))); o.append(('price', box(c - M[1] * .0 + v(0, 0, -.018), (.034, .0085, .011), .004, M), .003, ('#E4472F', .6, 0, .02)))
    return o

GUYS = dict(A=('tash', tash, '#F2B32C'), B=('loud', loud, '#E4472F'), C=('peanut', peanut, '#2FA7A0'), D=('combover', combover, '#5583DB'), E=('ears', ears, '#F27C8E'), F=('tooth', tooth, '#6DAA4F'))
