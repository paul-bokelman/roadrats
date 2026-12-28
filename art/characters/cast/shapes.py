"""The guy and everything he can wear, as shapes. He is variant B of ../concepts/guys.py, with his mouth taken round his face so
that it reads as a wide mouth from every side; the clothes are the other concepts', cut to his body.
He is made by hand and it shows: nothing on him is the same on both sides. His skeleton is (rig.py keeps to `body`, the turned
shape it was fitted to); his flesh, `flesh`, is that with his lumps on it, and everything he wears is cut to the flesh.
A part is (node, name, shape, mesh size, look): the node is the mesh it ends up in, the name says which bones it follows.
The colours here are a part's main one; paint.py paints the rest into its vertices."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'concepts'))
import numpy as np, guys, sdf, hand
from guys import unit, v

EYES = 1.135                        # how high they are
BAG = .575                          # and the bum bag
OVER = dict(undershirt=.008, polo=.012, jacket=.03)      # how far out its strap lies over each top
ROUND = .31                         # his radius at the mouth
WRIST = .008                        # how much thicker his arm is there than its `ar`
WIDE, HIGH, FLOOR = .355, .178, .888 # the mouth: half its width along the skin, its height, its lower edge
SLANT, LOP = .035, .13              # it hangs to his right, and opens wider on his left
TEETH = ('#EFE2B8', .4, .2, .05)
INK, WHITE, PLUM = guys.INK, ('#F6F0E4', .5, .1, .1), '#33304A'

def round_him(b, P):
    "metres along his skin from the middle of his face; plus is his left"
    return np.arctan2(P[:, 0], -(P[:, 1] - b.yc(P[:, 2])) / b.sy) * ROUND

def ramp(a, b, x):
    "0 at a, 1 at b, smooth between (a may be the larger)"
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def askew(f, at, M):
    "the same shape turned about a point: nothing he wears sits straight"
    at = v(*at); return lambda P: f((P - at) @ M.T + at)

class Flesh:
    "the turned shape with his lumps on it. Places on it (at, yc) are still the turned shape's: his bones lie by those"
    def __init__(s, body, lumps, folds): s.body, s.lumps, s.folds = body, lumps, folds
    def __call__(s, P):
        d = s.body(P)
        for f, k in s.lumps: d = sdf.smin(d, f(P), k)
        return (d - s.folds(P)).astype(np.float32)
    def __getattr__(s, n): return getattr(s.__dict__['body'], n)

def foot(big, L=.2, w=.09, h=.065):
    "ankle at the origin, sole at z = -h, toes to -y: a broad flat paddle with one big toe that stands off (big: on which side)"
    f = sdf.union(sdf.ellipsoid((0, -L * .42, -h * .5), (w, L * .6, h * .8)), sdf.ellipsoid((0, .008, -h * .35), (w * .8, .06, h * .95)), k=.06)
    f = sdf.union(f, sdf.ellipsoid((big * w * .62, -L * .93, -h * .36), (.036, .044, .038)), k=.018)
    return sdf.inter(f, sdf.above(-h), k=.022)

class Guy:
    def __init__(s):
        b = s.body = guys.Body([(.2, 0), (.27, .27), (.48, .39), (.75, .345), (1.0, .295), (1.27, .25), (1.42, .16), (1.475, 0)], 1, .9, [(.2, 0), (.5, -.04), (.8, 0), (1.475, .01)])
        s.ar, s.lr = .044, .068; s.L = guys.legs((.17, 0, .33), (.18, 0, .065), s.lr); s.A = s._arms(); s.hands = [s._hand(*a[2:6]) for a in s.A]
        s.L = [l[:3] + (sdf.rot('z', sg * toe),) for l, sg, toe in zip(s.L, (1, -1), (27, 8))]         # (one foot turned well out)
        s.flesh = Flesh(b, s._lumps(), s._folds)

    def _lumps(s):
        "(shape, how softly it joins): a gut that hangs to his right, a hump on his left shoulder, a chin under the mouth"
        return [(sdf.ellipsoid((-.10, -.25, .385), (.22, .19, .175)), .09), (sdf.ellipsoid((.29, .03, .86), (.14, .16, .11)), .08),
                (sdf.ellipsoid((-.012, -.262, .805), (.185, .095, .07)), .045)]
    def _folds(s, P):
        "metres out: two rolls across the back of his neck, sloping"
        b = s.body; back = ramp(.0, .12, P[:, 1] - b.yc(P[:, 2])) * ramp(.27, .13, np.abs(P[:, 0] - .02)); z = P[:, 2] - .07 * P[:, 0]
        return back * (.030 * np.exp(-((z - .915) / .028) ** 2) + .022 * np.exp(-((z - .985) / .023) ** 2))
    def _ear(s, sg, z, size, dish):
        "like an open car door; the other one small, low and shut"
        c = s.body.at(z, sg * 88) + v(sg * .05 * size, .01, 0); n = unit((sg * .45, -1, .05)); M = sdf.frame(n)
        e = sdf.union(sdf.ellipsoid(c + v(0, 0, .02 * size), (.085 * size, .028, .085 * size), M), sdf.ellipsoid(c + v(-sg * .012, 0, -.06 * size), (.05 * size, .026, .05 * size), M), k=.05)
        if not dish: return e
        return sdf.cut(e, sdf.union(sdf.ellipsoid(c + n * .032 + v(sg * .004, 0, .022 * size), (.052 * size, .024, .054 * size), M), sdf.ellipsoid(c + n * .032 + v(-sg * .012, 0, -.03 * size), (.026 * size, .02, .04 * size), M), k=.03), .016)
    def paper(s, P):
        "the mouth on his skin as if it were paper: a wide arch, higher on his left, over a line that slants and sags a little at the ends"
        u = round_him(s.body, P); w = P[:, 2] - FLOOR - SLANT * u; high = HIGH * (1 + LOP * np.clip(u / WIDE, -1, 1))
        q = np.sqrt((u / WIDE) ** 2 + (w / high) ** 2) + 1e-6; g = np.sqrt((u / WIDE ** 2) ** 2 + (w / high ** 2) ** 2) + 1e-6
        return sdf.smax(q * (q - 1) / g, -w - .014 * (u / WIDE) ** 2, .045)
    def _limbs(s, f):
        "bandy little legs on big feet, arms that grow thicker to the hand"
        legs = []
        for l, sg in zip(s.L, (1, -1)):
            h, k, a = (np.array(q, float) for q in l[:3])
            legs.append(sdf.union(sdf.tube([h, k + v(sg * .018, -.012, .004), a], [s.lr + .003, s.lr + .006, s.lr - .012], 14), guys.xf(foot(-sg), l[2], l[3]), k=.03))
        f = sdf.union(f, sdf.union(*legs), k=.07)
        for a in s.A: f = guys.join_at(f, sdf.tube([a[0], a[1], a[2] - a[3] * .06], [s.ar - .002, s.ar + .001, s.ar + WRIST], 18), a[0], .06, .2)
        return f

    def _arms(s, z=.72, reach=.15, drop=.36, fwd=.05):
        "held out, so that nothing sticks together"
        up = np.linalg.norm((reach, .015, drop * .5)); lo = np.linalg.norm((.02, fwd + .015, drop * .5)); out = []
        for sg in (1, -1):
            Sh = s.body.at(z, sg * 92) - v(sg * .03, 0, 0); E = Sh + unit((sg * .74, .02, -.70)) * up; d = unit((sg * .70, -.12, -.72)); out.append((Sh, E, E + d * lo, d, v(-sg, 0, -1), v(0, -1, 0)))
        return out
    def _hand(s, W, d, n, t):
        "where hand.py's hand is on him; to: from its own places to his"
        n = unit(n - d * (n @ d)); t = unit(t - d * (t @ d) - n * (t @ n)); R = np.stack([-t, -n, -d]).astype(float); W = np.asarray(W, float)
        return dict(W=W, d=d, R=R, to=lambda p: W + np.asarray(p, float) @ R, palm=W + np.array(hand.PALM_AT) @ R)

    def parts(s): return s.him() + s.hats() + s.tops() + s.extras()

    def him(s):
        b, fl, flat = s.body, s.flesh, s.paper
        deep = lambda P: .15 - .08 * np.minimum((round_him(b, P) / WIDE) ** 2, 1)
        mouth = lambda P: sdf.smax(flat(P), -(b(P) + deep(P)), .05)
        lip = lambda P: sdf.smax(np.abs(flat(P)) - .018 - .009 * ramp(.03, -.01, P[:, 2] - FLOOR), np.abs(fl(P)) - .009, .02)       # (the lower one is fat)
        face = sdf.cut(sdf.union(fl, lip, s._ear(1, 1.10, .82, True), k=.055), mouth, .02); face = sdf.union(face, s._ear(-1, 1.045, .5, False), k=.03)
        skin = s._limbs(face); palm = hand.palm(s.ar + WRIST)
        for h in s.hands: skin = sdf.union(skin, lambda P, h=h: palm((P - h['W']) @ h['R'].T).astype(np.float32), k=.01)
        ym = float(b.at(.92, 0)[1]); inside = sdf.cut(sdf.inter(sdf.grow(mouth, .012), sdf.grow(b, -.022), k=.006), sdf.grow(mouth, -.012), .004)
        o = [('skin', 'skin', skin, .0065, None), ('Face', 'mouth', inside, .0045, ('#5E1A2B', .5, .1, .03)),
             ('Face', 'tongue', sdf.inter(sdf.ellipsoid((.025, ym + .092, .905), (.165, .102, .05)), sdf.grow(mouth, -.004), k=.01), .005, ('#F0808A', .35, .3, .1))]
        for sg in (1, -1): o.append(('Face', f'eye{sg}', sdf.inter(guys.disc_eye(b, sg * .16, EYES, .021, .029), sdf.below(EYES + .010), k=.005), .0035, INK))   # (flat on top: nothing impresses him)
        # two big front teeth that don't agree, and one that stands up alone from his lower jaw
        top = lambda x: FLOOR + SLANT * x + HIGH * (1 + LOP * x / WIDE) * np.sqrt(1 - (x / WIDE) ** 2)
        for i, (x, half, turn) in enumerate(((.048, (.037, .014, .043), -5), (-.04, (.029, .013, .033), 9))):
            p, n = guys.front(b, x, top(x) - half[2] * .55); o.append(('Face', f'teeth{i}', sdf.box(p - n * .016, half, .012, sdf.rot('y', turn) @ sdf.frame(n)), .004, TEETH))
        p, n = guys.front(b, -.155, FLOOR + .02); o.append(('Face', 'tooth_low', sdf.box(p - n * .02 + v(0, 0, -.022 + SLANT * -.155), (.025, .013, .034), .012, sdf.rot('y', -7) @ sdf.frame(n)), .004, TEETH))
        return o

    def hats(s):
        b = s.flesh; o = s.cap()
        c = (0, float(b.yc(1.3)), 0); up = lambda q: [(r * 1.27, 1.285 + (z - 1.602) * .95) for r, z in q]
        crown = sdf.lathe(up([(0, 1.87), (.1, 1.872), (.165, 1.85), (.193, 1.795), (.212, 1.64), (.222, 1.595)]), .017, c, 1, .95); brim = sdf.lathe(up([(.219, 1.602), (.26, 1.565), (.31, 1.53)]), .016, c, 1, .97)
        wave = lambda P: np.column_stack([P[:, 0], P[:, 1], P[:, 2] - ramp(.25, .40, np.hypot(P[:, 0], P[:, 1] - c[1])) * (.03 * np.sin(2 * np.arctan2(P[:, 1] - c[1], P[:, 0]) + .6) + .018 * np.sin(5 * np.arctan2(P[:, 1] - c[1], P[:, 0])))]).astype(np.float32)
        dent = lambda P: np.column_stack([P[:, 0], P[:, 1], P[:, 2] + .028 * np.exp(-((P[:, 0] - .07) ** 2 + (P[:, 1] - c[1] + .05) ** 2) / .0081)]).astype(np.float32)
        crown = (lambda f: lambda P: f(dent(P)))(crown); brim = (lambda f: lambda P: f(wave(P)))(brim)      # (sat on once; its brim has had enough)
        o.append(('Hat_bucket', 'hat', sdf.union(crown, brim, k=.02), .006, ('#E9DCBC', .7, 0, .05)))
        o.append(('Hat_bucket', 'hat_band', sdf.lathe(up([(.2175, 1.645), (.2105, 1.700)]), .0175, c, 1, .952, n=0), .005, ('#C2563A', .65, 0, .05)))
        for (n, f, r, l) in guys.cowboy((.03, -.01, 1.452), .72): o.append(('Hat_cowboy', 'hat' if n == 'chat' else 'hat_band', f if n == 'chat' else sdf.grow(f, .0035), r, l))
        tilt = sdf.rot('y', -7) @ sdf.rot('x', 4)
        def flop(P):                         # (one side of the brim has given up, and the crown took a knock)
            x, y = P[:, 0] - .03, P[:, 1] + .01; R, a = np.hypot(x, y), np.arctan2(y, x)
            return np.column_stack([P[:, 0] + .03 * np.exp(-((P[:, 2] - 1.56) / .05) ** 2), P[:, 1], P[:, 2] + ramp(.09, .19, R) * (.04 * np.sin(a - .6) + .018 * np.sin(3 * a + 1))]).astype(np.float32)
        worn = {'Hat_bucket': lambda f: askew(f, (0, c[1], 1.30), tilt), 'Hat_cowboy': lambda f: askew(lambda P: f(flop(P)), (.03, -.01, 1.40), sdf.rot('x', 7) @ sdf.rot('z', 20))}
        return [(node, n, worn[node](f) if node in worn else f, r, l) for node, n, f, r, l in o]

    def cap(s):
        "a dad cap a size too small, crumpled, pushed back and to one side, with a patch sewn on not quite straight"
        b = s.flesh; z = 1.31; yc = float(b.yc(z)); R = float(b.at(z, 90)[0]); H = b.z1 - z + .052; M = sdf.rot('y', 6) @ sdf.rot('x', -8); pc = (.012, yc + .004, z); blue = '#2F5D8C'
        crumple = lambda P: ramp(.01, .07, P[:, 2]) * (.011 * np.sin(31 * P[:, 0] + 1.3) * np.sin(27 * P[:, 1] + .4) + .008 * np.sin(17 * P[:, 2] + 22 * P[:, 0]))
        dome = lambda P: sdf.smax(sdf.ellipsoid((0, 0, 0), (R + .026, R * .92 + .03, H))(P) + crumple(P), -P[:, 2], .02)
        dome = sdf.cut(dome, sdf.ellipsoid((-.105, -.06, H + .02), (.085, .1, .05)), .05)                # (and a dent where somebody sat on it)
        o = [('Hat_cap', 'hat_cap', guys.xf(dome, pc, M), .006, (blue, .7, 0, .05)), ('Hat_cap', 'hat_button', guys.xf(sdf.ellipsoid((.01, 0, H - .004), (.024, .024, .013)), pc, M), .004, (blue, .7, 0, .05))]
        q, n = guys.front(dome, .012, H * .40); P = sdf.rot('y', -11) @ sdf.frame(n)
        o.append(('Hat_cap', 'hat_badge', guys.xf(sdf.box(q + n * .002, (.066, .011, .048), .012, P), pc, M), .004, ('#E2A93B', .7, 0, .05)))
        o.append(('Hat_cap', 'hat_badge_edge', guys.xf(sdf.box(q - n * .003, (.075, .011, .057), .014, P), pc, M), .004, ('#8A3B2A', .7, 0, .05)))
        o.append(('Hat_cap', 'hat_badge_sun', guys.xf(sdf.ellipsoid(q + n * .008 + v(.008, 0, -.004), (.026, .009, .024), P), pc, M), .0035, ('#C8402F', .7, 0, .05)))
        sheet = lambda P: np.abs(P[:, 2] - .010 + 1.7 * P[:, 0] ** 2 + .16 * (P[:, 1] + R) + .9 * P[:, 0] * (P[:, 1] + R)) - .012          # (one corner of the bill droops)
        plan = lambda P: (np.sqrt(((P[:, 0] - .01) / (R * .97)) ** 2 + ((P[:, 1] + R * .62) / (R * 1.0)) ** 2) - 1) * R
        return o + [('Hat_cap', 'hat_bill', guys.xf(sdf.inter(sheet, plan, lambda P: P[:, 1] + R * .45, k=.014), pc, M), .005, (blue, .65, .05, .05))]

    def tops(s):
        b, A, L, lr, ar = s.flesh, s.A, s.L, s.lr, s.ar; arms = sdf.union(*[sdf.ball(a[0], .115) for a in A])
        neck = sdf.union(sdf.ellipsoid((.035, -.3, .862), (.225, .4, .2)), sdf.ellipsoid((0, .3, .885), (.205, .4, .17)))        # (widest over the shirt's top: it opens all the way up. Stretched, and slipping to his left)
        hem = lambda P: .305 + .06 * np.exp(-((P[:, 0] + .1) / .19) ** 2) * ramp(.1, -.05, P[:, 1]) - .035 * P[:, 0] + .1 * np.exp(-((P[:, 0] - .03) / .2) ** 2) * ramp(.0, .13, P[:, 1])          # (it rides up over his gut, and further up his back)
        vest = lambda P: sdf.smax(sdf.smax(np.maximum(hem(P) - P[:, 2], P[:, 2] - .85), -neck(P), .03), -arms(P), .012)
        s.vest = vest                       # (build.py: his skin lies deeper under it)
        o = [('Top_undershirt', 'vest', sdf.shell(sdf.union(b, sdf.union(*[guys.leg_tube(l, lr) for l in L]), k=.07), vest, .016, .014), .006, ('#F7F2E6', .75, 0, .12))]
        for n, f, r, l in guys.polo(b, A, ar, .47, .80, '#F3E9D2', '#2F6E73'):
            if n == 'polo': f = sdf.inter(f, lambda P: P[:, 2] - .16 * P[:, 1] - .782, k=.006)        # (the shoulders stay under the collar)
            if n == 'collar': f = askew(sdf.grow(f, .006), (0, float(b.yc(.8)), .80), sdf.rot('z', -10) @ sdf.rot('y', 2))        # (done up in the dark)
            o.append(('Top_polo', 'polo' if n == 'polo' else 'polo_' + n, f, r, l))
        for n, f, r, l in guys.shorts(b, L, lr, .49, '#7A5A48', leg=.05, flare=.028, belt='#3A2A2C'):
            if n == 'waist': f = askew(sdf.grow(f, .007), (0, float(b.yc(.49)), .475), sdf.rot('y', -3.5))
            o.append(('Top_polo', 'shorts' if n == 'shorts' else 'shorts_' + n, f, r, l))
        o.append(('Top_polo', 'shorts_patch', guys.shell(b, lambda P: np.maximum(np.maximum(np.abs(P[:, 0] + .17 - .15 * (P[:, 2] - .36)) - .055, np.abs(P[:, 2] - .365 - .2 * (P[:, 0] + .17)) - .048), P[:, 1] - b.yc(P[:, 2])), .0275, .006), .005, ('#C9A24A', .7, 0, .05)))      # (sewn on by himself)
        ch = []
        for t in np.linspace(0, 1, 9):          # (from his belt round to the pocket at the back)
            z = .462 - .105 * np.sin(np.pi * t) ** .8 - .02 * t; q = np.asarray(b.at(z, -48 - 100 * t), float); d = unit(v(q[0], q[1] - float(b.yc(z)), 0)); ch.append(q + d * (.036 + .02 * np.sin(np.pi * t)))
        o.append(('Top_polo', 'shorts_chain', sdf.tube(ch, .0085, 0), .004, ('#C9CDD2', .3, .5, 0)))
        for n, f, r, l in guys.jacket(b, A, ar, .37, .80):
            o.append(('Top_jacket', {'jacket': 'jacket', 'string': 'tag_string', 'tag': 'tag', 'price': 'tag_price'}.get(n, 'jacket_' + n), f, r, l))
            if n == 'jacket': o.append(('Top_jacket', 'jacket_patch', sdf.inter(sdf.grow(f, .005), sdf.ellipsoid(A[1][1] + v(-.01, .035, .0), (.075, .06, .09)), k=.008), .005, ('#9A6A43', .7, 0, .05)))        # (new, and already mended at one elbow)
        # behind the sleeves the shirt goes on, or he would be open there when an arm moves
        side = lambda P: np.min([np.linalg.norm(P - (a[0] + v(0, 0, -.11)), axis=1) - .27 for a in A], axis=0)
        for top, col, out in (('polo', '#F3E9D2', .013), ('jacket', next(l for n, _, _, l in guys.jacket(b, A, ar, .37, .80) if n == 'jacket')[0], .027)):
            o.append(('Top_' + top, top + '_side', guys.shell(b, lambda P: np.maximum(side(P), P[:, 2] - .16 * P[:, 1] - .79), out, .007), .007, (col, .7, 0, .05)))
        return o

    def extras(s):
        b = s.flesh; o = []
        for top, out in OVER.items():                       # one for each top, as far out as that is thick
            for n, f, r, l in guys.bumbag(b, BAG, '#F0703A'):
                if n == 'strap': f = guys.shell(b, lambda P: np.abs(P[:, 2] - (BAG + P[:, 1] * -.12 + .09 * P[:, 0])) - .024, .014 + out, .009)        # (it hangs lower at his right)
                else: f = askew(lambda P, f=f, out=out: f(P + v(0, out, 0)), (0, float(b.at(BAG, 0)[1]), BAG), sdf.rot('y', -5))
                o.append(('Extra_bum_bag_on_' + top, {'strap': 'bag_strap', 'bag': 'bag'}.get(n, 'bag_' + n), f, r, l))
        rim, glass = [], []
        for sg in (1, -1):
            p, n = guys.front(b, sg * .125, EYES); M = sdf.frame(unit(n * v(.55, 1, .0))); p = p + n * .034
            glass.append(sdf.box(p, (.088, .012, .058), .012, M)); rim.append(sdf.cut(sdf.box(p, (.100, .016, .070), .016, M), sdf.box(p, (.080, .05, .050), .02, M), .006))
            q = [p + unit(v(-n[1], n[0], 0)) * sg * .094 + v(0, 0, .035)] + [b.at(EYES + .035, sg * a) + v(sg * np.sin(np.radians(a)), -np.cos(np.radians(a)), 0) * .016 for a in (72, 100)]; rim.append(sdf.tube(q, .012, 12))
        p, _ = guys.front(b, 0, EYES + .02); rim.append(sdf.tube([p + v(-.04, -.03, 0), p + v(0, -.036, .006), p + v(.04, -.03, 0)], .011, 10))
        at = (0, float(b.at(EYES, 0)[1]), EYES); bent = sdf.rot('y', -4)                                  # (sat on, too)
        return o + [('Extra_sunglasses', 'glasses', askew(sdf.union(*rim, k=.008), at, bent), .0045, ('#F2C94C', .3, .3, 0)), ('Extra_sunglasses', 'glasses_lens', askew(sdf.union(*glass), at, bent), .0045, INK)]
