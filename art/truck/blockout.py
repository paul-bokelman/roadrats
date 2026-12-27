"""Box layouts, to choose one. blender -b -P blockout.py -- A,B,C [width] [views]"""
import sys, os, math, random; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy; from mathutils import Vector, Matrix; import stage; from stage import *
A = sys.argv[sys.argv.index('--')+1:]; W = int(A[1]) if len(A) > 1 else 720; ONLY = A[2].split(',') if len(A) > 2 else None
C = dict(body='#6fb9b2', cream='#f1e2c0', floor='#b9946f', dark='#4c4452', tyre='#3b3640', seat='#a4563c', wood='#a98f78', rust='#96604c', red='#c25a48', steel='#9a98a2', hay='#e2bb62', tarp='#d9cba4', old='#8fb3a8')
roofs = []; rnd = random.Random(3)
def b(x0, x1, y0, y1, z0, z1, c, roof=False):
    x0, x1 = min(x0, x1), max(x0, x1)
    o = obj('b', [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)], [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)], plain(c, C[c])); m = o.modifiers.new('b', 'BEVEL'); m.width = .02; m.segments = 2
    if roof: roofs.append(o)
    return o
def wheel(x, y, r, w=.32, c='cream'):
    for rr, ww, cc in ((r, w, 'tyre'), (r*.6, w+.03, c)):
        n = 28; vs = [(x+s*ww/2, y+rr*math.cos(2*math.pi*i/n), r+rr*math.sin(2*math.pi*i/n)) for s in (-1, 1) for i in range(n)]
        obj('w', vs, [tuple(range(n)), tuple(range(2*n-1, n-1, -1))]+[(i, n+i, n+(i+1) % n, (i+1) % n) for i in range(n)], plain(cc, C[cc]))
def cab():
    h = 1.0
    b(-h, h, -2.4, -1.0, .62, 1.62, 'body'); b(-h+.08, h-.08, -2.2, -1.04, 2.36, 2.5, 'cream', True); b(-.62, .62, -3.52, -2.3, .62, 1.58, 'body')
    for s in (1, -1):
        b(s*.86, s*.94, -2.24, -2.14, 1.6, 2.4, 'cream'); b(s*.86, s*.94, -1.3, -1.0, 1.6, 2.4, 'cream'); b(s*.45, s*.94, -1.08, -1.0, 1.6, 2.4, 'cream')
        b(s*.60, s*1.2, -3.45, -2.15, 1.05, 1.24, 'body'); b(s*.98, s*1.2, -2.2, -1.0, .5, .58, 'dark'); wheel(s*.98, -2.78, .5); wheel(s*.95, 2.0, .5, .5)
    b(-1.15, 1.15, -3.72, -3.6, .5, .72, 'cream'); b(-.45, .45, -3.5, 3.4, .68, .9, 'dark')
    b(-.85, .85, -1.55, -1.05, 1.0, 1.18, 'seat'); b(-.85, .85, -1.16, -1.05, 1.18, 1.6, 'seat')
def slats(s, y0, y1, z, H, n, h, posts, miss=()):
    gap = (H-n*h)/n
    for i in range(posts): y = y0+.06+(y1-y0-.12)*i/(posts-1); b(s*1.21, s*1.27, y-.05, y+.05, z-.1, z+H, 'rust')
    for i in range(n):
        if i in miss: b(s*1.17, s*1.21, y0+(y1-y0)*.34, y1, z+gap+i*(h+gap), z+gap+i*(h+gap)+h, 'wood')
        else: b(s*1.17, s*1.21, y0, y1, z+gap+i*(h+gap), z+gap+i*(h+gap)+h, 'old' if i == 2 and s > 0 else 'wood')
def bale(x, y, z, turn=False):
    a, c = (.5, .27) if not turn else (.27, .5); b(x-a, x+a, y-c, y+c, z, z+.42, 'hay')
def cans(x, y, z):
    for i in range(2): b(x-.10, x+.10, y+i*.26, y+.2+i*.26, z, z+.42, 'red')
def bed(H, n, h, z=1.1, y0=-.94, y1=3.66, front=1.55, posts=6):
    b(-1.24, 1.24, y0, y1, z-.08, z, 'floor')
    slats(1, y0, y1, z, H, n, h, posts, (3,)); slats(-1, y0, y1, z, H, n, h, posts)
    k = n+(1 if front > H+.1 else 0)
    for i in range(k):
        g = (H-n*h)/n; q = z+g+i*(h+g)
        if q+h > 1.62 and q < 2.3: b(-1.17, -.45, y0, y0+.05, q, q+h, 'wood'); b(.45, 1.17, y0, y0+.05, q, q+h, 'wood')
        else: b(-1.17, 1.17, y0, y0+.05, q, q+h, 'wood')
def trailer(y, L, z, front, axles, r=.4, w=1.15, box=True, rails=True):
    a = y+front; b(-w, w, a, a+L, z-.08, z, 'wood'); b(-.45, .45, a, a+L, z-.22, z-.08, 'rust'); b(-.06, .06, y, a+.2, .47, .59, 'rust')
    if box: b(-.33, .33, y+.42, y+.92, .56, .82, 'red')
    for s in (1, -1):
        if rails:
            for t in (0, .33, .66, 1): q = a+.06+(L-.12)*t; b(s*w, s*(w+.06), q-.04, q+.04, z-.1, z+.40, 'rust')
            b(s*(w-.04), s*w, a, a+L, z+.2, z+.36, 'wood')
        for q in axles: wheel(s*.95, a+q, r, .24, 'rust')
    tiger((0, a+L/2, z))
    return a
def layout(k):
    cab(); z = 1.1
    if k in 'AB':       # A open to the sky; B a faded tarp over the front half
        bed(1.28, 5, .19); y = 3.80
        bale(-.65, -.60, z, False); bale(-.65, -.60, z+.42); bale(-.88, .25, z, True); bale(.88, .2, z, True); bale(.88, 1.25, z, True); b(-1.1, -.62, 1.1, 1.6, z, z+.40, 'cream'); cans(1.02, 2.2, z)
        b(-1.15, 1.15, 3.66, 4.2, 1.02, 1.08, 'wood')
        trailer(y, 3.7, .92, 1.35, (1.55, 2.4))
        if k == 'B':
            for q in (-.9, .25, 1.4):
                n = 12; P = [(1.2*math.cos(math.pi*i/n), 2.35+.95*math.sin(math.pi*i/n)**.8 if 0 < i < n else 2.35) for i in range(n+1)]
                if q < 1.4: vs = [(x, yy, zz) for yy in (q, q+1.15) for x, zz in P]; o = obj('t', vs, [(i, i+1, n+2+i, n+1+i) for i in range(n)], plain('tarp', C['tarp']), True); o.modifiers.new('s', 'SOLIDIFY').thickness = .03; roofs.append(o)
        P = [('red', (.42, -1.32, 1.18), 0, 'drive', 'cap'), ('blue', (.86, .75, z+.44), -100, 'sit', 'cowboy'), ('green', (-.25, 2.5, z), 200, 'stand', 'bucket'), ('yellow', (.80, 5.7, .92), 90, 'stand', 'cap')]
    if k == 'C':        # high plank walls like a shack, and a four-wheeled wagon on a long drawbar
        bed(1.75, 7, .235, front=1.75); y = 3.80
        bale(-.65, -.60, z); bale(-.65, -.60, z+.42); bale(-.88, .25, z, True); bale(-.88, 1.3, z, True); cans(1.02, 1.6, z); b(.6, 1.1, .1, .6, z, z+.4, 'cream')
        trailer(y, 3.5, 1.0, 1.9, (.55, 2.95), .44, 1.15, False, False)
        P = [('red', (.42, -1.32, 1.18), 0, 'drive', 'cap'), ('blue', (-.86, .8, z+.44), 100, 'sit', 'cowboy'), ('green', (.25, 2.5, z), 170, 'stand', 'bucket'), ('yellow', (0, 4.6, .59), 180, 'balance', 'cap')]
    return P
for k in A[0].split(','):
    bpy.ops.wm.read_factory_settings(use_empty=True); roofs.clear(); world('noon', 24, rock=False); P = layout(k)
    crew = [guy(*p) for p in P]
    bpy.context.view_layer.update(); H = (W, int(W*.625)); f = lambda n: f'{D}/renders/blockout/{k}_{n}.jpg'; mid = (0, 2.4, 1.2)
    V = {'1front': ((9.0, -10.2, 4.2), mid, 38), '2back': ((-8.2, 13.4, 5.0), (0, 2.6, 1.2), 38), '3side': ((24, 2.55, 2.0), (0, 2.55, 1.5), 62), '5driver': ((.30, -1.12, 2.06), (0, 6.3, 1.5), 20), '6room': ((-.35, .1, 2.52), (0, 6.3, 1.4), 20)}
    for n, (a, t, l) in V.items():
        if ONLY and n[0] not in ONLY: continue
        for o in crew[0].children_recursive: o.hide_render = n[0] == '5' or o.name.startswith('Icosphere')
        shoot(f(n), a, t, l, H, .3 if n[0] in '56' else 0)
    if not ONLY or '4' in ONLY:
        for o in roofs: o.hide_render = True
        shoot(f('4above'), (0, 2.55, 30), (0, 2.55, 0), 60, H, 0, 90, ortho=14.2)
