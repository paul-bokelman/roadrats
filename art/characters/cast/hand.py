"""His hand: a broad palm, three fat fingers and a thumb. Every finger is two round links that share a ball at the joint, and
nothing of them stretches: bent as far as you like it stays as round as it was, with no crease. (An open hand bent shut is a blob.)
Places are (right, up, back) in the right hand's own directions, metres from the wrist: the fingers point along -back, up is the
back of the hand, the thumb is on the left. The left hand is its mirror. The poses are here too: build.py writes them for the game."""
import numpy as np, sdf
from sdf import v, unit

FINGERS = ('index', 'middle', 'last', 'thumb')
#            knuckle               lengths        radii: knuckle, joint, end
LINKS = dict(index=((-.053, 0, -.086), (.050, .042), (.0322, .0304, .0282)),
             middle=((.0, .003, -.092), (.054, .045), (.0328, .0308, .0284)),
             last=((.052, -.001, -.083), (.045, .037), (.0306, .0288, .0268)),
             thumb=((-.050, -.014, -.026), (.056, .044), (.0336, .0314, .0292)))          # (fat at the knuckle; the ends are what touches things)
PALM_AT = (0, -.030, -.066)          # where his palm touches things (thick ones further out: FigureFingers.OUT)

def finger(bend, tip, spread=0): return dict(bend=bend, tip=tip, spread=spread)
def hand(i, m, l, first, second): return dict(index=i, middle=m, last=l, thumb=(first, second))
# degrees: how far each finger bends at the knuckle and at the joint, and how far it stands off to its own side.
# The thumb: where its two links point.
F = finger
POSES = dict(
    rest=hand(F(0, 0), F(0, 0), F(0, 0), (-.80, -.30, -.52), (-.62, -.22, -.75)),
    relaxed=hand(F(22, 30, 5), F(27, 34), F(33, 38, 5), (-.62, -.38, -.70), (-.25, -.42, -.87)),
    open=hand(F(2, 9, 15), F(-3, 10), F(5, 11, 16), (-.88, -.10, -.46), (-.70, -.05, -.71)),
    point=hand(F(3, 5, 0), F(92, 98), F(94, 98), (-.10, -.78, -.62), (.86, -.42, -.28)),
    pinch=hand(F(11, 69, -6), F(48, 56), F(60, 62, 4), (-0.09, -0.97, -0.24), (0.30, -0.03, -0.95)),
    bottle=hand(F(38, 60, 0), F(40, 60), F(44, 62, 0), (-.25, -.96, .08), (.35, -.92, -.12)),
    jar=hand(F(29, 36, 7), F(30, 36), F(32, 38, 7), (-.10, -.98, .14), (.12, -.99, -.06)),
    rail=hand(F(62, 84, 0), F(64, 84), F(68, 84, 0), (-.18, -.95, -.22), (.70, -.66, -.30)),
    flat=hand(F(-18, 4, 7), F(-20, 4), F(-17, 4, 8), (-.93, -.05, -.36), (-.80, .05, -.60)),
    fist=hand(F(92, 98, 0), F(93, 99), F(95, 98, 0), (-.42, -.58, -.70), (.48, -.76, -.44)),
    thumb_up=hand(F(92, 98, 0), F(93, 99), F(95, 98, 0), (-.97, .02, -.22), (-1, .08, .02)))

def digit(name, pose):
    "where a finger's three balls are"
    at, L, _ = LINKS[name]; at = np.array(at, float); p = POSES[pose][name] if isinstance(pose, str) else pose[name]
    if name == 'thumb': d1, d2 = (np.array(q, float) / np.linalg.norm(q) for q in p)
    else:
        s = np.radians(p['spread']) * {'index': -1, 'last': 1}.get(name, 0); a, b = np.radians(p['bend']), np.radians(p['bend'] + p['tip'])
        d1, d2 = (np.array((np.sin(s) * np.cos(q), -np.sin(q), -np.cos(s) * np.cos(q))) for q in (a, b))
        if name in ('index', 'last'): d1, d2 = (q / np.linalg.norm(q) for q in (d1, d2))
    return at, at + d1 * L[0], at + d1 * L[0] + d2 * L[1]

def cone(a, b, ra, rb):
    "a round cone: two balls and what is stretched round them"
    a, b = np.asarray(a, float), np.asarray(b, float); ba = b - a; l2 = ba @ ba; rr = ra - rb; a2 = l2 - rr * rr; il = 1 / l2
    def f(P):
        pa = P - a; y = pa @ ba; z = y - l2; x = pa * l2 - y[:, None] * ba; x2 = (x * x).sum(1); y2 = y * y * l2; z2 = z * z * l2; k = np.sign(rr) * rr * rr * x2
        mid = (np.sqrt(np.maximum(x2 * a2 * il, 0)) + y * rr) * il - ra
        return np.where(np.sign(z) * a2 * z2 > k, np.sqrt(x2 + z2) * il - rb, np.where(np.sign(y) * a2 * y2 < k, np.sqrt(x2 + y2) * il - ra, mid))
    return f

def palm(arm=.044):
    "with the end of the arm, a ball under the thumb and a knuckle for every finger"
    b = sdf.union(sdf.box((.002, 0, -.055), (.067, .0325, .047), .031), sdf.ellipsoid((.004, .013, -.048), (.064, .032, .057)), k=.035)
    b = sdf.union(b, cone((0, 0, .07), (0, 0, -.012), arm, .041), k=.035)
    heel = sdf.ellipsoid((-.037, -.017, -.036), (.034, .028, .040)); b = sdf.union(b, heel, sdf.ellipsoid((.036, -.015, -.034), (.027, .023, .035)), k=.022)
    kn = [sdf.ball(np.array(LINKS[n][0]) + np.array((0, .0055, .003)), LINKS[n][2][0] * 1.03) for n in FINGERS[:3]] + [sdf.ball(LINKS['thumb'][0], LINKS['thumb'][2][0])]
    for q in kn: b = sdf.union(b, q, k=.014)
    return b

def links(name, pose):
    a, m, e = digit(name, pose); r = LINKS[name][2]
    return cone(a, m, r[0], r[1]), cone(m, e, r[1] * .995, r[2])

def link_mesh(a, m, ra, rb, sides=14, rings=3, along=0):
    """one link for the game: points, normals, triangles. Open where it starts: the ball before it covers that at every bend.
    along: rings between its two ends, for what is painted on it"""
    a, m = np.asarray(a, float), np.asarray(m, float); L = np.linalg.norm(m - a); d = (m - a) / L; x = np.cross(d, (0, 1, 0) if abs(d[1]) < .8 else (1, 0, 0)); x /= np.linalg.norm(x); y = np.cross(d, x)
    t0 = np.arcsin((ra - rb) / L); u = np.arange(sides) * 2 * np.pi / sides; ring = np.cos(u)[:, None] * x + np.sin(u)[:, None] * y; P, N, T = [], [], []
    for c, r, t in [(a + (m - a) * j / (along + 1), ra + (rb - ra) * j / (along + 1), t0) for j in range(along + 1)] + [(m, rb, t0 + (np.pi / 2 - t0) * i / rings) for i in range(rings)]:
        n = ring * np.cos(t) + d * np.sin(t); P.append(c + n * r); N.append(n)
    P.append((m + d * rb)[None]); N.append(d[None]); k = len(P) - 2
    for i in range(k):
        for j in range(sides): q = (j + 1) % sides; o = i * sides; T += [(o + j, o + q, o + sides + q), (o + j, o + sides + q, o + sides + j)]
    T += [(k * sides + j, k * sides + (j + 1) % sides, (k + 1) * sides) for j in range(sides)]
    return np.concatenate(P), np.concatenate(N), np.array(T)

def nail_mesh(a, m, ra, rb, up, cols=2, rows=2, lift=.0017, wide=.74, start=.40):
    """a nail on the back of a finger's last link: a little plate that lies on it, from `start` of its length to over its end.
    Points, normals, triangles, and for each point 0 on the plate's edge or 1 inside it (a plate too coarse to have an inside: all 1)"""
    a, m = np.asarray(a, float), np.asarray(m, float); L = np.linalg.norm(m - a); d = (m - a) / L
    up = np.asarray(up, float); up = up - d * (up @ d); up /= np.linalg.norm(up); side = np.cross(d, up); s0, s1 = start * L, L + rb * .62; P, N, E, T = [], [], [], []
    for i in range(rows + 1):
        u = i / rows; s = s0 + (s1 - s0) * u; w = wide * (1 - .32 * (2 * u - 1) ** 4)
        for j in range(cols + 1):
            phi = w * (2 * j / cols - 1); rad = np.cos(phi) * up + np.sin(phi) * side; th = max(s - L, 0) / rb; n = np.cos(th) * rad + np.sin(th) * d
            e = float(0 < i < rows and 0 < j < cols) if min(rows, cols) > 2 else 1.0
            P.append(a + d * min(s, L) + n * (ra + (rb - ra) * min(s, L) / L + lift * (.2 + .8 * e))); N.append(n); E.append(e)
    for i in range(rows):
        for j in range(cols): o = i * (cols + 1) + j; T += [(o, o + 1, o + cols + 2), (o, o + cols + 2, o + cols + 1)]
    return np.array(P), np.array(N), np.array(T), np.array(E)

# ---- the poses for the game: how each link is turned against the one before, x y z w, in the right hand's directions
def arc(a, b):
    a, b = (np.array(q, float) / np.linalg.norm(q) for q in (a, b)); q = np.append(np.cross(a, b), 1 + a @ b); return q / np.linalg.norm(q)
def mul(a, b): return np.append(a[3] * b[:3] + b[3] * a[:3] + np.cross(a[:3], b[:3]), a[3] * b[3] - a[:3] @ b[:3])
def back(q): return q * (-1, -1, -1, 1)
def turns(pose):
    out = []
    for n in FINGERS:
        p = POSES[pose][n]
        if n == 'thumb': r = POSES['rest'][n]; one = arc(r[0], p[0]); out += [one, mul(back(one), arc(r[1], p[1]))]
        else:
            s = np.radians(p['spread']) * {'index': 1, 'last': -1}.get(n, 0) / 2; b, t = np.radians(p['bend']) / 2, np.radians(p['tip']) / 2
            out += [mul(np.array((0, np.sin(s), 0, np.cos(s))), np.array((-np.sin(b), 0, 0, np.cos(b)))), np.array((-np.sin(t), 0, 0, np.cos(t)))]
    return np.concatenate(out)
GAME = ('open', 'relaxed', 'point', 'pinch', 'jar', 'bottle', 'rail', 'flat', 'fist', 'thumb_up')       # in the order of HandPoses.Pose
def write_poses(path):
    rows = ', '.join('PackedFloat32Array(' + ', '.join(f'{x:.5g}' for x in turns(n)) + ')' for n in GAME)
    open(path, 'w').write('[gd_resource type="Resource" script_class="HandPoses" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://cast/hand_poses.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\nturns = Array[PackedFloat32Array]([' + rows + '])\n')
