"""Usage: blender -b -P build.py -- <job> [letters] [--draft]
jobs: hero (three-quarter view), turn (front, side, back), lineup, colours (four players), poses (sitting, carrying). Meshes are cached in .cache by the code that made them."""
import sys, os, hashlib, time; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H)
import numpy as np, guys, sdf, stage
a = sys.argv[sys.argv.index('--') + 1:]; DRAFT = '--draft' in a; a = [x for x in a if x != '--draft']; job = a[0]; who = a[1] if len(a) > 1 else 'ABCDEF'
R = os.path.join(H, 'renders', 'draft' if DRAFT else ''); os.makedirs(R, exist_ok=True); CA = os.path.join(H, '.cache'); os.makedirs(CA, exist_ok=True)
src = open(H + '/guys.py').read() + open(H + '/sdf.py').read()
def parts(L, pose='stand'):
    q = 1.7 if DRAFT else 1; fn = guys.GUYS[L][1]; key = hashlib.md5((src + L + pose + str(q)).encode()).hexdigest()[:16]; p = f'{CA}/{L}_{pose}_{key}.npz'
    if not os.path.exists(p):
        t = time.time(); d = {}; looks = []
        for i, (n, f, res, look) in enumerate(fn(pose)):
            try: X, Q, N = sdf.mesh(f, res * q)
            except ValueError as e: print('EMPTY PART', L, n, e); continue
            j = len(looks); d[f'x{j}'], d[f'q{j}'], d[f'n{j}'] = X, Q, N; looks.append((n, look))
        for old in os.listdir(CA):
            if old.startswith(f'{L}_{pose}_') and DRAFT: os.remove(f'{CA}/{old}')
        np.savez(p, looks=np.array(looks, dtype=object), **d); print('built', L, pose, round(time.time() - t, 1), 's')
    z = np.load(p, allow_pickle=True); return [(n, l, z[f'x{i}'], z[f'q{i}'], z[f'n{i}']) for i, (n, l) in enumerate(z['looks'])]
def put(L, pose='stand', loc=(0, 0, 0), turn=0, col=None):
    e = stage.empty(loc, turn)
    for n, l, X, Q, N in parts(L, pose):
        l = l if isinstance(l, str) else tuple(l); m = stage.mat(col or guys.GUYS[L][2]) if l == 'skin' else stage.mat(l[0], *map(float, l[1:])); stage.obj(L + n, X, Q, N, m, e)
    return e
top = dict(A=1.88, B=1.52, C=1.64, D=1.68, E=1.17, F=1.56); S = .5 if DRAFT else 1; sm = 40 if DRAFT else 160
PLAYERS = ['#F2B32C', '#E4472F', '#2FA7A0', '#5583DB']
WOOD, WOOD2 = ('#C98F55', .65, .05, .03), ('#A86F3E', .65, .05, .03)
def crate(name, c, h, e, holes=0):
    "a plain wooden crate: planks, corner posts. c centre, h half size"
    from sdf import box, union; x, y, z = c; a, b, d = h; n = max(2, round(d / .055)); P = []
    for i in range(n):
        zz = z - d + (i + .5) * 2 * d / n; P.append(box((x, y, zz), (a, b, d / n - .006), .008))
    X, Q, N = sdf.mesh(union(*P, box((x, y, z), (a - .012, b - .012, d - .01), .004)), .006); stage.obj(name, X, Q, N, stage.mat(*WOOD), e)
    X, Q, N = sdf.mesh(union(*[box((x + i * (a - .02), y + j * (b - .02), z), (.03, .03, d + .008), .009) for i in (-1, 1) for j in (-1, 1)]), .006); stage.obj(name + 'p', X, Q, N, stage.mat(*WOOD2), e)
SEAT = dict(A=.345, C=.235, F=.15); LOAD = dict(A=(.86, -.42), C=(.74, -.44), F=(.66, -.44))
if __name__ == '__main__':
    for L in who if job != 'lineup' else [0]:
        if job == 'hero':
            stage.reset(int(1600 * S), int(1800 * S), sm); put(L); h = top[L]; stage.shoot(f'{R}/{L}_hero.png', (0, 0, h * .49), 2.4 * h + .8, -32, 7)
        elif job == 'turn':
            stage.reset(int(2100 * S), int(1000 * S), sm); h = top[L]; w = .62 * h + .36
            for i, t in enumerate((0, 90, 180)): put(L, loc=((i - 1) * w, 0, 0), turn=t)
            stage.shoot(f'{R}/{L}_turn.png', (0, 0, h * .49), max(9.6 * h, 11.6 * w), 0, 4, 135)
        elif job == 'lineup':
            stage.reset(int(3200 * S), int(1400 * S), sm); x = 0; xs = []; wid = dict(A=.78, B=1.18, C=.98, D=.98, E=1.02, F=.95)
            for i, k in enumerate(who): x += wid[k] / 2 + (wid[who[i - 1]] / 2 if i else 0); xs.append(x)
            m = (xs[0] + xs[-1]) / 2
            for k, x in zip(who, xs): put(k, loc=(x - m, 0, 0), turn=-8 + (x - m) * -3)
            stage.shoot(f'{R}/lineup.png', (0, 0, .9), 15.6, 0, 6, 85)
        elif job == 'colours':
            stage.reset(int(2400 * S), int(1100 * S), sm); h = top[L]; w = .4 * h + .36
            for i, c in enumerate(PLAYERS): put(L, loc=((i - 1.5) * w, 0, 0), turn=(-22, -8, 10, 24)[i], col=c)
            stage.shoot(f'{R}/{L}_colours.png', (0, 0, h * .49), max(9.6 * h, 4.1 * w * 3.3) * .63, 0, 6, 85)
        elif job == 'poses':
            stage.reset(int(2100 * S), int(1200 * S), sm); h = top[L]; w = .42 * h + .3; up = .16; g = SEAT[L] + up
            e = put(L, 'sit', loc=(-w, 0, up), turn=-24); b = stage.empty((-w, 0, 0), -24); crate('seat', (0, .06, g / 2), (.36, .23, g / 2), b)
            e = put(L, 'carry', loc=(w, 0, 0), turn=-30); zh, yh = LOAD[L]; crate('load', (0, yh - .1, zh + .15), (.215, .15, .135), e)
            stage.shoot(f'{R}/{L}_poses.png', (0, 0, h * .5), max((2 * w + 1.15) / .42, h * 5.2), 0, 7, 85)
