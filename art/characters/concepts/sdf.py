"""Small SDF modeller: a shape is a function P(N,3) -> signed distance. mesh() turns one into clean vertices, quads and normals."""
import numpy as np
F = np.float32
def v(*a): return np.array(a, dtype=F)
def unit(a): a = np.asarray(a, dtype=F); return a / max(np.linalg.norm(a), 1e-9)

# ---- combining
def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25
def smax(a, b, k): return -smin(-a, -b, k)
def union(*fs, k=0):
    def f(P):
        d = fs[0](P)
        for g in fs[1:]: d = smin(d, g(P), k) if k else np.minimum(d, g(P))
        return d
    return f
def inter(*fs, k=.012):
    def f(P):
        d = fs[0](P)
        for g in fs[1:]: d = smax(d, g(P), k)
        return d
    return f
def cut(a, b, k=.012): return lambda P: smax(a(P), -b(P), k)
def grow(a, t): return lambda P: a(P) - t
def shell(body, region, t, k=.014): return inter(grow(body, t), region, k=k)

# ---- primitives
def ellipsoid(c, r, M=None):
    c = v(*c); r = v(*r)
    def f(P):
        q = P - c
        if M is not None: q = q @ M.T
        a = np.linalg.norm(q / r, axis=1); b = np.linalg.norm(q / (r * r), axis=1)
        return a * (a - 1) / np.maximum(b, 1e-6)
    return f
def ball(c, r): c = v(*c); return lambda P: np.linalg.norm(P - c, axis=1) - r
def box(c, h, r, M=None):
    c = v(*c); h = v(*h) - r
    def f(P):
        q = P - c
        if M is not None: q = q @ M.T
        q = np.abs(q) - h
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
    return f
def plane(p, n):
    "negative behind the plane, positive on the side n points to"
    p = v(*p); n = unit(n); return lambda P: (P - p) @ n
def above(z): return lambda P: z - P[:, 2]      # keeps z > given
def below(z): return lambda P: P[:, 2] - z      # keeps z < given
def slab(a, b): return lambda P: np.maximum(a - P[:, 2], P[:, 2] - b)

def spline(pts, n=24):
    "Catmull-Rom through points (any dimension)"
    p = np.asarray(pts, dtype=float)
    if len(p) == 2: t = np.linspace(0, 1, n)[:, None]; return (p[0] * (1 - t) + p[1] * t).astype(F)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); s = len(p) - 3; out = []
    for u in np.linspace(0, s, n):
        i = min(int(u), s - 1); t = u - i; a, b, c, d = p[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out, dtype=F)
def tube(pts, rad, n=24, flat=None):
    "round tube through points; rad is one number or one per point"
    pts = np.asarray(pts, dtype=float); rad = np.broadcast_to(np.asarray(rad, dtype=float), (len(pts),))
    c = spline(np.column_stack([pts, rad]), n) if n else np.column_stack([pts, rad]).astype(F)
    lo = c[:, :3].min(0) - c[:, 3].max(); hi = c[:, :3].max(0) + c[:, 3].max(); m = .22
    def f(P):
        o = np.maximum(np.maximum(lo - P, P - hi), 0); bd = np.linalg.norm(o, axis=1)
        d = bd + .02; idx = np.nonzero(bd < m)[0]
        if len(idx):
            Q = P[idx]; best = np.full(len(idx), 9, F)
            for a, b in zip(c[:-1], c[1:]):
                ba = b[:3] - a[:3]; q = Q - a[:3]
                t = np.clip(q @ ba / max(ba @ ba, 1e-12), 0, 1)
                best = np.minimum(best, np.linalg.norm(q - t[:, None] * ba, axis=1) - (a[3] + t * (b[3] - a[3])))
            d[idx] = best
        return d
    return f
def lathe(pts, th, c=(0, 0, 0), sx=1, sy=1, M=None, n=60, solid=False):
    "sheet of thickness th swept round z along a (radius, z) line"
    q = spline(pts, n) if n else np.asarray(pts, F); c = v(*c); thh = np.broadcast_to(np.asarray(th, dtype=float), (len(pts),))
    tt = np.interp(np.linspace(0, 1, len(q)), np.linspace(0, 1, len(pts)), thh)
    def f(P):
        p = P - c
        if M is not None: p = p @ M.T
        r = np.sqrt((p[:, 0] / sx) ** 2 + (p[:, 1] / sy) ** 2); S = np.column_stack([r, p[:, 2]]).astype(F)
        best = np.full(len(P), 9, F)
        for a, b, ta, tb in zip(q[:-1], q[1:], tt[:-1], tt[1:]):
            ba = b - a; w = S - a; t = np.clip(w @ ba / max(ba @ ba, 1e-12), 0, 1)
            best = np.minimum(best, np.linalg.norm(w - t[:, None] * ba, axis=1) - (ta + t * (tb - ta)))
        return best
    return f
def rot(ax, deg):
    "matrix for primitives' M (world to local)"
    a = np.radians(deg); c, s = np.cos(a), np.sin(a)
    R = {'x': [[1, 0, 0], [0, c, -s], [0, s, c]], 'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]], 'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[ax]
    return np.array(R, dtype=F).T
def frame(n, up=(0, 0, 1)):
    "rows: right, normal, up; so local y runs along n"
    n = unit(n); r = unit(np.cross(n, up)); return np.stack([r, n, np.cross(r, n)]).astype(F)

class Cubic:
    "not-a-knot cubic through points, straight beyond the ends"
    def __init__(s, x, y):
        s.x = np.asarray(x, float); s.y = np.asarray(y, float); n = len(x); h = np.diff(s.x)
        A = np.zeros((n, n)); b = np.zeros(n)
        for i in range(1, n - 1):
            A[i, i - 1:i + 2] = h[i - 1], 2 * (h[i - 1] + h[i]), h[i]
            b[i] = 6 * ((s.y[i + 1] - s.y[i]) / h[i] - (s.y[i] - s.y[i - 1]) / h[i - 1])
        A[0, :3] = h[1], -(h[0] + h[1]), h[0]; A[-1, -3:] = h[-1], -(h[-2] + h[-1]), h[-2]
        if n == 3: A[0], A[-1] = np.eye(n)[0], np.eye(n)[-1]
        s.m = np.linalg.solve(A, b); s.h = h
    def __call__(s, q):
        q = np.asarray(q, float); c = np.clip(q, s.x[0], s.x[-1]); i = np.clip(np.searchsorted(s.x, c) - 1, 0, len(s.h) - 1)
        h = s.h[i]; a = (s.x[i + 1] - c) / h; b = (c - s.x[i]) / h
        y = a * s.y[i] + b * s.y[i + 1] + ((a ** 3 - a) * s.m[i] + (b ** 3 - b) * s.m[i + 1]) * h * h / 6
        d = (s.y[i + 1] - s.y[i]) / h + (-(3 * a * a - 1) * s.m[i] + (3 * b * b - 1) * s.m[i + 1]) * h / 6
        return y + d * (q - c), d

class Body:
    """Smooth turned shape. prof: [(z, radius)...] whose first and last radius are 0. sx, sy: width and depth.
    bend: [(z, y)...] moves the middle line forward (minus y) or back. sq > 2 makes the cross-section squarer."""
    def __init__(s, prof, sx=1, sy=1, bend=None, sq=2):
        z, r = zip(*prof); s.R2 = Cubic(z, np.square(r)); s.sx, s.sy, s.sq = sx, sy, sq; s.z0, s.z1 = z[0], z[-1]
        s.b = Cubic(*zip(*bend)) if bend else None
    def yc(s, z): return s.b(np.clip(z, s.z0, s.z1))[0] if s.b else np.zeros_like(np.asarray(z, float))
    def __call__(s, P):
        x = P[:, 0].astype(float) / s.sx; y = (P[:, 1] - s.yc(P[:, 2])) / s.sy; R2, dR = s.R2(P[:, 2])
        if s.sq == 2: r2 = x * x + y * y; gx, gy = 2 * x, 2 * y
        else:
            q = s.sq; r = (np.abs(x) ** q + np.abs(y) ** q + 1e-12) ** (1 / q); r2 = r * r
            gx = 2 * r * (np.abs(x) / r) ** (q - 1); gy = 2 * r * (np.abs(y) / r) ** (q - 1)
        f = r2 - R2; g = np.sqrt((gx / s.sx) ** 2 + (gy / s.sy) ** 2 + dR ** 2) / 2 + 1e-5
        return (f / (g + np.sqrt(np.maximum(g * g - f, 0)))).astype(F)
    def at(s, z, ang):
        "point on the surface; ang 0 = front, 90 = the +x side"
        R = np.sqrt(max(s.R2(z)[0], 0)); a = np.radians(ang); c, n = -np.cos(a), np.sin(a)
        k = 1 if s.sq == 2 else (abs(c) ** s.sq + abs(n) ** s.sq) ** (-1 / s.sq)
        return v(R * k * n * s.sx, float(s.yc(z)) + R * k * c * s.sy, z)

def front(f, x, z, y0=-1.2, out=0):
    "march from the front to where shape f starts"
    p = np.array([[x, y0, z]], F)
    for _ in range(90):
        d = float(f(p)[0])
        if d < 1e-4: break
        p[0, 1] += d * .8
    n = grad(f, p, .004)[0]; n = unit(n); return p[0] + n * out, n

def grad(f, P, e):
    k = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F); g = np.zeros_like(P)
    for s in k: g += s * f(P + s * e)[:, None]
    return g / (4 * e)

def _eval(f, P, n=400000): return np.concatenate([np.asarray(f(P[i:i + n]), F) for i in range(0, len(P), n)])
def mesh(f, res, lo=(-1.3, -1.3, -.1), hi=(1.3, 1.3, 2.3)):
    ax = [np.arange(a, b, .035, F) for a, b in zip(lo, hi)]
    G = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3); d = _eval(f, G); near = G[d < .05]
    lo = near.min(0) - .045; hi = near.max(0) + .045; S = 4
    n = (np.ceil((hi - lo) / (res * S)).astype(int) + 1)
    ax = [lo[i] + (np.arange(n[i]) + .5) * res * S - res / 2 for i in range(3)]
    C = _eval(f, np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3).astype(F)).reshape(n)
    V = C.repeat(S, 0).repeat(S, 1).repeat(S, 2); I = np.nonzero(np.abs(V) < res * S * 2.6)
    P = np.column_stack([lo[i] + I[i] * res for i in range(3)]).astype(F); V[I] = _eval(f, P)
    neg = V < 0; m = np.array(V.shape) - 1
    cnt = sum(neg[a:m[0] + a, b:m[1] + b, c:m[2] + c].astype(np.int8) for a in (0, 1) for b in (0, 1) for c in (0, 1))
    cell = np.nonzero((cnt > 0) & (cnt < 8)); idx = np.full(m, -1, np.int64); idx[cell] = np.arange(len(cell[0]))
    acc = np.zeros((len(cell[0]), 3)); w = np.zeros(len(cell[0])); cc = np.stack(cell, 1)
    for a in range(3):
        o = [i for i in range(3) if i != a]
        for u in (0, 1):
            for t in (0, 1):
                A = cc.copy(); A[:, o[0]] += u; A[:, o[1]] += t; B = A.copy(); B[:, a] += 1
                va, vb = V[tuple(A.T)], V[tuple(B.T)]; x = (va < 0) != (vb < 0)
                s = va[x] / (va[x] - vb[x]); q = A[x].astype(float); q[:, a] += s; acc[x] += q; w[x] += 1
    X = (lo + acc / w[:, None] * res).astype(F); Q = []
    for a in range(3):
        o = [(a + 1) % 3, (a + 2) % 3]; s0 = [slice(None)] * 3; s1 = [slice(None)] * 3; s0[a] = slice(0, -1); s1[a] = slice(1, None)
        A, B = neg[tuple(s0)], neg[tuple(s1)]; E = np.stack(np.nonzero(A != B), 1); E = E[(E[:, o[0]] > 0) & (E[:, o[1]] > 0) & (E[:, o[0]] < m[o[0]]) & (E[:, o[1]] < m[o[1]])]
        c = []
        for u, t in ((1, 1), (0, 1), (0, 0), (1, 0)):
            q = E.copy(); q[:, o[0]] -= u; q[:, o[1]] -= t; c.append(idx[tuple(q.T)])
        q = np.stack(c, 1); fl = ~A[tuple(E.T)]; q[fl] = q[fl][:, ::-1]; Q.append(q)
    Q = np.concatenate(Q); Q = Q[(Q >= 0).all(1)]
    for _ in range(4):
        g = grad(f, X, res * .35); s = _eval(f, X)[:, None] / np.maximum((g * g).sum(1, keepdims=True), .15)
        X = X - g * np.clip(s, -res * .6, res * .6)
    g = grad(f, X, res * .6); return X, Q, g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)
