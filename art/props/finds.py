"""What lies at a find or a stop and was not there before: food for the crew, half a plank, and junk that is only funny.
Every one stands or lies on its origin. Crooked on purpose: nothing here is square, straight or symmetrical."""
from base import *
import lib
PROPS = {}
def prop(f): PROPS[f.__name__] = f; return f
COLOURS.update({
    'paint_bean': '#d2452f', 'paint_bean_d': '#a83228', 'toy_sauce': '#e0702c', 'toy_bean': '#f2a252', 'toy_bread': '#f6dfb0', 'toy_toast': '#d99a55', 'toy_leaf': '#8fc93e', 'toy_ham': '#f28d94', 'toy_cheese': '#ffc233', 'toy_tomato': '#e23b2e', 'toy_olive': '#7d9a35',
    'toy_melon': '#63b548', 'toy_melon_in': '#ef4a55', 'toy_rind': '#e9f0b4', 'toy_melon_wet': '#f58f8a', 'toy_seed': '#3a2a36',
    'cloth_boot': '#a8643a', 'cloth_boot_d': '#7a4530', 'cloth_boot_in': '#e9c58d', 'rubber_sole': '#4a3a44', 'cloth_lace': '#f1e2bd',
    'chrome_cap': '#d8d2c6', 'steel_cap_d': '#8d8894', 'paint_cap': '#c8483b',
    'toy_flamingo': '#f76c9c', 'toy_flamingo_d': '#e04a80', 'toy_flamingo_l': '#ffa4c0', 'toy_beak': '#ffc233', 'steel_wire': '#6c6470',
    'paint_gold': '#f2b632', 'paint_gold_d': '#c98a22', 'paint_gold_l': '#ffd866', 'wood_base': '#6d4638', 'cloth_plate': '#f1e2bd',
    'paint_radio': '#d5483a', 'paint_radio_d': '#a83630', 'toy_radio_face': '#f3e4c2', 'toy_radio_dial': '#f2b632', 'steel_grille': '#5d5262', 'toy_crack': '#3b2b3c',
})

# ---------- tools ----------
def nail(p, axis, r=.011, mat='steel_dark'): return lathe([(r, -.002), (r*.9, r*.45), (0, r*.65)], 7, p, axis, mat)
def chip(t, p, d, w, h, seed, mat, right=None, lift=.0006, rough=.4, n=9):
    """A worn or stained place on whatever lies at p, looking along d."""
    d = Vector(d).normalized(); right = Vector(right) if right else d.orthogonal(); return decal(t, Vector(p)-d*.25, d, right, blob(w, h, seed, n, rough), mat, 1, lift)
def ball(c, r, mat, seg=10, n=6, s=(1, 1, 1), t=1.):
    pr = [(0, -r)]+[(r*math.sin(math.pi*i/n), -r*math.cos(math.pi*i/n)) for i in range(1, n)]+[(0, r)]
    o = lathe(pr, seg, (0, 0, 0), (0, 0, 1), mat, None, t); o.data.transform(Matrix.Translation(c) @ Matrix.Diagonal((*s, 1))); return o
def lean(objs, kx=0., ky=0., z0=0.):
    """Nothing stands straight: everything above z0 goes over by so much a metre."""
    for o in objs:
        if o:
            for v in o.data.vertices: v.co.x += kx*(v.co.z-z0); v.co.y += ky*(v.co.z-z0)
    return objs
def turn(objs, M): return [o for o in move(objs, M) if o]
def frill(c, rx, ry, mat, wave, seed, th=.005, seg=18, t=1.):
    """A floppy slice with a wavy rim: a leaf, a slice of ham."""
    r = random.Random(seed); ph = r.uniform(0, 6); vs = [Vector((0, 0, 0))]
    for f in (.55, 1.):
        for i in range(seg):
            a = 2*math.pi*i/seg; q = 1+.10*math.sin(a*3+ph); vs.append(Vector((rx*f*q*math.cos(a), ry*f*q*math.sin(a), (wave*math.sin(a*5+ph)+r.uniform(-.35, .35)*wave)*f*f)))
    fs = [(0, 1+i, 1+(i+1) % seg) for i in range(seg)]+[(1+i, 1+seg+i, 1+seg+(i+1) % seg, 1+(i+1) % seg) for i in range(seg)]
    o = mesh(vs, fs, mat); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = th; m.offset = 0; apply(o); fix(o); tint(o, lambda p, n: t*(.82+.25*min(1, (p.x*p.x/rx/rx+p.y*p.y/ry/ry))))
    o.data.transform(Matrix.Translation(c)); return o
def rest(o):
    """Down on to the ground."""
    lo = min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0, 0, -lo))); return lo
def prism(outline, z0, z1, mat):
    n = len(outline); vs = [(x, y, z0) for x, y in outline]+[(x, y, z1) for x, y in outline]
    return mesh(vs, [tuple(range(n))[::-1], tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)], mat)

# ---------- food ----------
@prop
def bean_can():
    """A fat tin of beans, 0.13 across, 0.15 high, its lid peeled back. One hand."""
    r, h = .060, .150; S, L, B = 0, 1, 2
    pr = [(0, 0, S), (r*.93, 0, S), (r*1.09, .005, S), (r*1.09, .015, S), (r, .020, L), (r*1.03, .075, L), (r, h-.020, S), (r*1.09, h-.015, S), (r*1.09, h-.004, S), (r*.95, h, S), (r*.92, h-.012, B), (r*.5, h-.006, B), (0, h-.003, B)]
    c = lathe([p[:2] for p in pr], 16, (0, 0, 0), (0, 0, 1), ['steel_bare', 'paint_bean', 'toy_sauce'], [p[2] for p in pr[:-1]]); kit.move_near(c, (r*.95, .02, .095), .07, (-.014, -.004, 0)); kit.move_near(c, (-r*.8, -.03, .04), .05, (.008, .004, 0))
    tint(c, lambda p, n: .84+.2*min(1, p.z/h)); P = [c]; rr = random.Random(4)
    for i in range(7): a = i*2.4; d = r*(.18+.5*rr.random()); P.append(ball((d*math.cos(a), d*math.sin(a), h-.004+rr.uniform(-.002, .003)), .012, 'toy_bean', 6, 4, (1.25, .85, .7), rr.uniform(.9, 1.08)))
    F = round_(r*1.018, .076, tilt=-7, lift=.0010); k = lambda b: .047*math.sqrt(max(0, 1-(b/.0375)**2))
    P.append(sheet([(b, -k(b)-.001, k(b)+.001) for b in (-.036, -.030, -.018, 0, .018, .030, .036)], F, 'cloth_label', 8))
    P += scrawl('BEANS', round_(r*1.018, .076, tilt=-7, lift=.0022), (-.043, -.017), .034, .0145, .0035, .0060, 'paint_bean_d', seed=6, wob=.07)
    t = bvh([c]); P.append(chip(t, (.040, -.047, .122), (-.64, .77, 0), .010, .020, 3, 'toy_sauce', (.77, .64, 0), .0012, .35)); P.append(chip(t, (-.05, -.036, .030), (.8, .6, 0), .010, .007, 5, 'steel_rust', (-.6, .8, 0), .0012, .4))
    lid = lathe([(0, 0), (r*.90, 0), (r*.92, .003), (0, .0045)], 14, (0, 0, 0), (0, 0, 1), 'steel_bare', None, 1.12)
    for v in lid.data.vertices: v.co.z += .9*max(0, -v.co.y)**2*6                       # curled where it was pulled
    lid.data.transform(Matrix.Translation((0, r*.86, h-.002)) @ Matrix.Rotation(R(-34), 4, 'X') @ Matrix.Rotation(R(9), 4, 'Y') @ Matrix.Translation((0, -r*.90, 0))); P.append(lid)
    lean(P, .10, -.04); o = part('bean_can', P, sharp=42); grip('grip_r', (.007, 0, .075), parent=o); grip('grip_l', (.007, 0, .075), parent=o); return o

@prop
def sandwich():
    """Far too big, and coming apart: 0.25 x 0.19 x 0.21 with its pick. One hand."""
    crust = lambda p, n: (.80, .56, .36) if abs(n.z) < .6 else 1.
    b0 = box((0, 0, .018), (.215, .168, .034), 'toy_bread', .015, (0, R(1.5), R(5)), seg=2, wob=.007); tint(b0, crust)
    ch = box((0, 0, .058), (.185, .185, .008), 'toy_cheese', .003, (0, 0, R(38)))
    for v in ch.data.vertices: v.co.z -= (max(0, abs(v.co.x)-.098)+max(0, abs(v.co.y)-.078))*.9
    P = [b0, frill((.012, -.006, .039), .128, .104, 'toy_leaf', .009, 2), frill((-.012, .004, .049), .120, .095, 'toy_ham', .005, 5, .007), ch]
    for i, (x, y, a) in enumerate(((.072, -.066, 8), (-.058, -.074, -6), (.0, .07, 4))): P += turn([lathe([(0, 0), (.046, 0), (.050, .006), (.046, .013), (0, .013)], 12, (0, 0, 0), (0, 0, 1), 'toy_tomato', None, 1.-.05*i)], Matrix.Translation((x, y, .061)) @ Matrix.Rotation(R(a), 4, 'X'))
    b1 = box((.010, -.006, .094), (.220, .172, .040), 'toy_bread', .018, (R(6), R(-5), R(-8)), seg=2, wob=.008); kit.move_near(b1, (.02, 0, .15), .15, (0, 0, .016)); tint(b1, crust); P.append(b1); t = bvh([b1])
    P += [chip(t, (x, y, .3), (0, 0, -1), a, b, i, 'toy_toast', (1, .3, 0), .0012, .35) for i, (x, y, a, b) in enumerate(((.03, .01, .060, .040), (-.06, -.04, .022, .016)))]
    P += [tube([(.030, .012, .085), (.052, -.002, .185)], .0038, 'wood_new', 5), ball((.050, -.001, .168), .019, 'toy_olive', 8, 5, (1, 1, 1.25)), ball((.0535, -.003, .191), .008, 'toy_tomato', 6, 4)]
    o = part('sandwich', P, sharp=48); rest(o); grip('grip_r', (0, 0, .058), parent=o); grip('grip_l', (0, 0, .058), parent=o); return o

def rind(o, cx=0., cz=0., ax=0):
    """Fat crooked stripes round its long axis, and a pale place where it lay."""
    def f(p, n):
        a = math.atan2(p.z-cz, p.y); s = math.sin(a*5+1.4*math.sin(p.x*14)+.5); k = max(0, min(1, (s-.05)/.5)); d = [1-k*(1-c) for c in (.40, .62, .50)]
        g = max(0, min(1, (-n.z-.62)/.3)); return [d[i]*(1-g)+g*c for i, c in enumerate((1.9, 1.32, 1.5))]
    return tint(o, f)
def melon_body(L=.37, r=.150, n=9, seg=20):
    pr = []
    for i in range(n+1): t = math.pi*i/n; pr.append((0 if i in (0, n) else r*math.sin(t)**.72*(1+.10*math.cos(t)), -L/2*math.cos(t)))
    return lathe(pr, seg, (0, 0, 0), (1, 0, 0), 'toy_melon')
@prop
def melon():
    """A watermelon, 0.37 long and fatter at one end. Two hands."""
    c = melon_body(); c.data.transform(Matrix.Translation((0, 0, .150))); kit.move_near(c, (.10, -.12, .26), .16, (.0, -.012, .012)); kit.move_near(c, (-.08, .10, .08), .14, (0, .012, -.006))
    for v in c.data.vertices: v.co.z = max(v.co.z, .004+.02*(v.co.x*v.co.x+v.co.y*v.co.y))       # it sits on a flat place
    rind(c, cz=.150); P = [c, tube(smooth_path([(.180, 0, .152), (.205, .004, .160), (.222, .012, .182), (.214, .020, .200)], 2), [.011, .008, .006, .005, .005, .004, .004], 'wood_dark', 6)]
    o = part('melon', P, sharp=60); rest(o); grip('grip_two_a', (.165, 0, .15), (0, 1, 0), o); grip('grip_two_b', (-.165, 0, .15), (0, 1, 0), o); return o

def chunk(r, at, tilt, yaw, seed, s=(1, 1, 1)):
    """A piece of it: red inside, a pale edge, the rind underneath."""
    n = 4; rr = random.Random(seed); pr = [(0, .14*r), (r*.5, .10*r), (r*.84, 0), (r, -.01*r)]+[(r*math.cos(math.pi/2*i/n), -r*.8*math.sin(math.pi/2*i/n)) for i in range(1, n)]+[(0, -r*.8)]
    c = lathe(pr, 11, (0, 0, 0), (0, 0, 1), ['toy_melon_in', 'toy_rind', 'toy_melon'], [0, 0, 1, 2, 2, 2, 2])
    for v in c.data.vertices: a = math.atan2(v.co.y, v.co.x); k = 1+.22*math.sin(a*2+seed)+.10*math.sin(a*5+seed*2); v.co.x *= k*s[0]; v.co.y *= k*s[1]; v.co.z *= s[2]
    tint(c, lambda p, n_: (.50, .68, .56) if n_.z < -.2 and math.sin(math.atan2(p.y, p.x)*4+seed) > .1 else 1.); P = [c]
    for i in range(5): a = rr.uniform(0, 6.28); d = r*rr.uniform(.2, .62); P.append(ball((d*math.cos(a)*s[0], d*math.sin(a)*s[1], .115*r*s[2]), .011, 'toy_seed', 5, 3, (1.3, .8, .5)))
    M = Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'X'); move(P, M); lo = min(v.co.z for v in c.data.vertices); return move(P, Matrix.Translation((at[0], at[1], -lo)))
@prop
def melon_splat():
    """What a thrown melon leaves: three pieces, bits and a wet place. About 0.7 across; only to look at."""
    w = blob(.30, .24, 5, 16, .45); P = [mesh([(0, 0, .004)]+[(a, b, .003) for a, b in w], [(0, 1+i, 1+(i+1) % 16) for i in range(16)], 'toy_melon_wet')]
    P += chunk(.135, (-.10, .05), R(24), R(20), 1, (1.15, .9, 1))+chunk(.105, (.16, -.06), R(-38), R(140), 2, (1, 1.2, .9))+chunk(.075, (.02, -.19), R(60), R(250), 3)
    rr = random.Random(9)
    for i in range(6): a = i*1.05+.4; d = rr.uniform(.12, .30); P.append(ball((d*math.cos(a), d*math.sin(a), .008), rr.uniform(.012, .024), 'toy_melon_in', 6, 3, (1.2, .9, .5), rr.uniform(.9, 1.1)))
    return part('melon_splat', P, sharp=55)

# ---------- wood ----------
@prop
def plank_half():
    """Half of the long plank after a truck went over it too fast: 1.4 x 0.45 x 0.07, along x, with a long splintered end at +x."""
    o = box((0, 0, .035), (1.46, .45, .070), 'wood', .014, (0, 0, R(.6)), seg=2, wob=.009)
    jag = [(.40, -.30), (.34, -.20), (.60, -.155), (.42, -.10), (.72, -.045), (.46, .00), (.66, .06), (.44, .105), (.55, .17), (.30, .21), (.33, .30)]
    cut(o, prism(jag+[(.95, .30), (.95, -.30)], -.1, .2, 'wood_split'))
    for v in o.data.vertices: v.co.z += .010*math.sin(v.co.x*2.2+.4)*(1 if v.co.z > .03 else .3)+.012*v.co.y*v.co.x      # warped
    P = [o]; t = bvh(P)
    P += [chip(t, (x, y, .2), (0, 0, -1), a, b, i, 'wood_dark', (1, .1, 0), .0010, .15) for i, (x, y, a, b) in enumerate(((-.42, .07, .060, .028), (.02, -.11, .040, .022), (-.15, .16, .026, .016)))]
    P += [chip(t, (x, y, .2), (0, 0, -1), a, b, i+4, 'wood_split', (1, .05, 0), .0010, .5) for i, (x, y, a, b) in enumerate(((-.60, -.20, .11, .016), (-.20, .205, .09, .013), (.16, -.208, .07, .012)))]
    P += [nail((x, y, .074), (0, 0, 1), .017) for x, y in ((-.63, .13), (-.61, -.12))]+[tube([(.12, .12, .04), (.12, .12, .100), (.135, .125, .120), (.170, .140, .128)], .009, 'steel_rust', 6), lathe([(.019, -.004), (.019, .004)], 7, (.172, .141, .129), (.9, .4, .3), 'steel_rust')]
    o = part('plank_half', P); grip('grip_two_a', (.05, 0, .035), (1, 0, 0), o); grip('grip_two_b', (-.45, 0, .035), (1, 0, 0), o); return o
