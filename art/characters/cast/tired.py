"""How he looks when he is tired, for there is no bar to say it: copies of some of his parts, `<Part>_1`, `_2`, `_3`, that the game
shows in place of the part (from a third, two thirds and nine tenths tired), and drops of sweat, `Sweat_1..3`, that add up.
- `Head_k`: his face goes red in blotches, then dark; drops stand on his brow, then run down his temples and off his chin.
- `Top_.._k`: his shirt is wet under the arms, down the chest and the back, further each time.
- `Face_2`, `Face_3`: his tongue comes out over his lip, then hangs over his chin.
- `Sweat_k`: drops on his forearms and the backs of his hands, which his own eyes see too.
Only paint and points that are moved: nothing is meshed again when this file changes, and every copy keeps its part's weights."""
import numpy as np
import guys, sdf
from guys import unit
from shapes import ramp
from paint import blob, times

HOT, SPENT, WET, TIDE, DROP = (1.0, .62, .62), (.80, .74, .82), (.64, .61, .60), (.80, .77, .72), (226, 240, 255)        # (wet cloth stays warm: grey, he is a rock when he lies down)
RED = ((.22, .55, .55), (.30, .50, .50), (.40, .38, .45))          # a stage: (how red all over, from where a blotch begins, how much redder it is)
REACH = (.75, 1.0, 1.25)                                           # how far the wet has spread
TONGUE = ((.045, .008), (.088, .085))                             # stages 2 and 3: how far out, how far it hangs
# drops on his head: ('front', across, height) or ('round', height, degrees from his front), how big, from which stage
BROW = [(('front', .07, 1.285), .012, 1), (('front', -.12, 1.25), .011, 1), (('front', .21, 1.235), .010, 1),
        (('front', -.03, 1.235), .013, 2), (('front', -.23, 1.215), .012, 2), (('front', .14, 1.31), .011, 2), (('round', 1.10, 72), .013, 2), (('round', 1.16, -70), .012, 2),
        (('round', 1.0, 80), .015, 3), (('round', 1.03, -78), .014, 3), (('front', 0.02, 1.30), .014, 3), (('round', .95, 168), .014, 3), (('round', 1.06, -160), .013, 3),
        (('front', -.09, .835), .014, 3), (('front', .13, .83), .012, 3), (('round', 1.22, 120), .012, 3)]
# drops on an arm: (how far from elbow to wrist, degrees round it), how big, from which stage
ARM = [((.35, 100), .009, 1), ((.7, 40), .010, 1), ((.55, 190), .009, 1),
       ((.2, 20), .011, 2), ((.85, 130), .010, 2), ((.5, 300), .011, 2), ((.9, 250), .009, 2),
       ((.3, 240), .012, 3), ((.62, 110), .012, 3), ((.78, 330), .011, 3), ((.45, 60), .011, 3), ((.15, 150), .010, 3)]
BACK_OF_HAND = [((.012, -.03), .008, 2), ((-.018, -.045), .009, 3), ((.02, -.06), .008, 3)]         # (to the hand's right, back from the wrist: negative is towards the fingers)

def face(g, X, C, k):
    x, y, z = X.T; base, start, more = RED[k - 1]; head = ramp(.80 - .06 * k, .95, z)
    n = .5 + .25 * (np.sin(31 * x + 1.3 + 2 * np.sin(13 * z)) * np.sin(27 * z + .4) + np.sin(29 * y + 2) * np.sin(17 * z + 9 * x))
    C = times(C, HOT, head * (base + more * ramp(start, start + .07, n)))
    return np.clip(times(C, SPENT, head * (0, .1, .25)[k - 1]), 0, 255)

def reach(g, X, k):
    "how wet his shirt is there: under his arms, down his chest, down his back (wet from about .3)"
    s = REACH[k - 1]; front = ramp(.05, -.1, X[:, 1])
    return np.max([blob(X, a[0] + np.array((0, 0, -.17)), np.array((.11, .2, .13)) * s) for a in g.A]
                  + [front * blob(X, (.02, -.3, .60), np.array((.11, .3, .14)) * s), (1 - front) * blob(X, (0, .3, .64), np.array((.13, .3, .16)) * s)], axis=0)

def wet(g, n, X, C, k):
    if not n.startswith(('vest', 'polo', 'jacket')) or n.startswith(('polo_btn', 'jacket_zip', 'jacket_patch')): return C
    w = reach(g, X, k)
    if not n.startswith('vest'): w = w * ramp(.49, .53, X[:, 2])              # (his trousers stay dry)
    C = times(C, TIDE, ramp(.16, .26, w) * ramp(.40, .30, w))                 # the line it leaves as it dries
    return np.clip(times(C, WET, (.6 if n.startswith('jacket') else 1) * ramp(.28, .36, w)), 0, 255)

def tongue(g, X, k, skin):
    ym = float(g.body.at(.92, 0)[1]); out, hangs = TONGUE[k - 2]; X = X.astype(np.float64).copy()
    w = ramp(ym + .11, ym, X[:, 1]); X[:, 1] -= out * w * (1 + .45 * w)        # its front comes out; the root stays where it is
    over = ramp(ym - .03, ym - .10, X[:, 1]); X[:, 2] -= hangs * over; X[:, 0] += .035 * over * (k == 3)       # past his lip it hangs, to one side
    for _ in range(4):                                                         # and lies on his lip and chin, not in them
        d = skin(X.astype(np.float32)); G = sdf.grad(skin, X.astype(np.float32), .003); G /= np.maximum(np.linalg.norm(G, axis=1, keepdims=True), 1e-6)
        X += G * (np.clip(.007 - d, 0, .03) * (over > 0))[:, None]
    return X.astype(np.float32)

def stages(g, where, n, X, C, skin):
    "[(stage, points, colours)]: the copies this part has"
    if where == 'Head': return [(k, X, face(g, X, C, k)) for k in (1, 2, 3)]
    if where.startswith('Top_') and not where.endswith('_near'): return [(k, X, wet(g, n, X, C, k)) for k in (1, 2, 3)]       # (his own eyes keep the dry one: three more fine shirts each would treble the file)
    if where == 'Face': return [(k, tongue(g, X, k, skin) if n == 'tongue' else X, C) for k in (2, 3)]
    return []

def drop(p, n, r):
    "a drop on his skin at p, which faces n: round below, a tail above where it ran"
    down = np.array((0, 0, -1.)); t = down - (down @ n) * n
    if np.linalg.norm(t) < .2: t = np.array((0, -1., 0)) + n[1] * n        # (on what lies flat, it ran forward)
    t = -unit(t); s = np.cross(n, t)          # (t: up the way it came)
    P = np.array([p + n * r * .62, p - t * r, p + s * r * .9 - t * r * .25, p + t * r * 2.1, p - s * r * .9 - t * r * .25]) - n * r * .12
    N = np.array([n] + [unit(unit(q - p) * .8 + n * .6) for q in P[1:]]); T = np.array([(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1)])
    f = np.cross(P[1] - P[0], P[2] - P[0]) @ n
    return P, N, T if f > 0 else T[:, ::-1]

def beads(g, skin):
    "[(mesh, material, points, normals, colours, triangles)]: his drops of sweat, in his own places"
    b, fl = g.body, g.flesh; made = {}
    def on(p, n):                    # onto his skin as it is, or nowhere (his mouth is open there)
        p = np.asarray(p, np.float32); n = unit(np.asarray(n, float))
        for _ in range(3): p = p - (n * float(skin(p[None])[0])).astype(np.float32)
        return (p, n) if abs(float(skin(p[None])[0])) < .003 else None
    def add(mesh, at, r):
        if at is None: return
        P, N, T = drop(np.asarray(at[0], float), at[1], r); q = made.setdefault(mesh, [[], [], [], 0]); q[0].append(P); q[1].append(N); q[2].append(T + q[3]); q[3] += len(P)
    for (kind, a, c), r, k in BROW:
        if kind == 'front': p, n = guys.front(fl, a, c)
        else: p = np.asarray(b.at(a, c), float); n = unit((p[0], p[1] - float(b.yc(a)), .15))
        for stage in range(k, 4): add(f'Head_{stage}', on(p, n), r * 1.5)            # (a head has all of its own: only one of them shows)
    for i, a in enumerate(g.A):
        E, W = np.asarray(a[1], float), np.asarray(a[2], float); d = unit(W - E); u = unit(np.cross(d, (0, 1., 0))); w = np.cross(d, u)
        for (t, deg), r, k in ARM:
            out = u * np.cos(np.radians(deg + 70 * i)) + w * np.sin(np.radians(deg + 70 * i)); q = E + (W - E) * (t + .04 * i); lo, hi = 0., .13
            for _ in range(16):
                mid = (lo + hi) / 2; lo, hi = (mid, hi) if skin((q + out * mid)[None].astype(np.float32))[0] < 0 else (lo, mid)
            add(f'Sweat_{k}', on(q + out * lo, out), r)
    for h in g.hands:
        for (x, z), r, k in BACK_OF_HAND:
            lo, hi = 0., .07
            for _ in range(16):
                mid = (lo + hi) / 2; lo, hi = (mid, hi) if skin(h['to'](np.array([[x, mid, z]])).astype(np.float32))[0] < 0 else (lo, mid)
            add(f'Sweat_{k}', on(h['to'](np.array([[x, lo, z]]))[0], np.array((0, 1., 0)) @ h['R']), r)
    return [(mesh, 'eye', np.concatenate(P), np.concatenate(N), np.tile(np.array(DROP, float), (o, 1)), np.concatenate(T)) for mesh, (P, N, T, o) in made.items()]
