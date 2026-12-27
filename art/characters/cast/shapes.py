"""The guy and everything he can wear, as shapes. He is variant B of ../concepts/guys.py, with his mouth taken round his face so
that it reads as a wide mouth from every side; the clothes are the other concepts', cut to his body.
A part is (node, name, shape, mesh size, look): the node is the mesh it ends up in, the name says which bones it follows."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'concepts'))
import numpy as np, guys, sdf, hand
from guys import unit, v

EYES = 1.135                        # how high they are
BAG = .575                          # and the bum bag
OVER = dict(undershirt=.008, polo=.012, jacket=.03)      # how far out its strap lies over each top
ROUND = .31                         # his radius at the mouth
WIDE, HIGH, FLOOR = .335, .165, .888 # the mouth: half its width along the skin, its height, its lower edge
INK, WHITE, PLUM = guys.INK, ('#F6F0E4', .5, .1, .1), '#33304A'

def round_him(b, P):
    "metres along his skin from the middle of his face; plus is his left"
    return np.arctan2(P[:, 0], -(P[:, 1] - b.yc(P[:, 2])) / b.sy) * ROUND

class Guy:
    def __init__(s):
        b = s.body = guys.Body([(.2, 0), (.27, .27), (.48, .39), (.75, .345), (1.0, .295), (1.27, .25), (1.42, .16), (1.475, 0)], 1, .9, [(.2, 0), (.5, -.04), (.8, 0), (1.475, .01)])
        s.ar, s.lr = .044, .068; s.L = guys.legs((.17, 0, .33), (.18, 0, .065), s.lr); s.A = s._arms(); s.hands = [s._hand(*a[2:6]) for a in s.A]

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
        b = s.body
        def flat(P):                # the mouth on his skin as if it were paper: a wide arch over a line that sags a little at the ends
            u, w = round_him(b, P), P[:, 2] - FLOOR; q = np.sqrt((u / WIDE) ** 2 + (w / HIGH) ** 2) + 1e-6; g = np.sqrt((u / WIDE ** 2) ** 2 + (w / HIGH ** 2) ** 2) + 1e-6
            return sdf.smax(q * (q - 1) / g, -w - .014 * (u / WIDE) ** 2, .045)
        deep = lambda P: .15 - .08 * np.minimum((round_him(b, P) / WIDE) ** 2, 1)
        mouth = lambda P: sdf.smax(flat(P), -(b(P) + deep(P)), .05)
        lip = lambda P: sdf.smax(np.abs(flat(P)) - .017, np.abs(b(P)) - .009, .02)
        face = sdf.cut(sdf.union(b, lip, k=.055), mouth, .02)
        skin = guys.assemble(face, [(a[0], a[1], a[2] - a[3] * .06) + a[3:] for a in s.A], s.L, s.ar, s.lr, None, guys.bare_foot(.17, .075, .065), k_arm=.06); palm = hand.palm(s.ar)
        for h in s.hands: skin = sdf.union(skin, lambda P, h=h: palm((P - h['W']) @ h['R'].T).astype(np.float32), k=.01)
        ym = float(b.at(.92, 0)[1]); inside = sdf.cut(sdf.inter(sdf.grow(mouth, .012), sdf.grow(b, -.022), k=.006), sdf.grow(mouth, -.012), .004)
        o = [('skin', 'skin', skin, .0065, None), ('Face', 'mouth', inside, .0045, ('#5E1A2B', .5, .1, .03)),
             ('Face', 'tongue', sdf.inter(sdf.ellipsoid((.01, ym + .105, .905), (.14, .085, .046)), sdf.grow(mouth, -.004), k=.01), .005, ('#F0808A', .35, .3, .1))]
        for sg in (1, -1): o.append(('Face', f'eye{sg}', sdf.inter(guys.disc_eye(b, sg * .16, EYES, .021, .029), sdf.below(EYES + .010), k=.005), .0035, INK))   # (flat on top: nothing impresses him)
        return o

    def hats(s):
        b = s.body; o = [('Hat_cap', 'hat_' + n, f, r, l) for n, f, r, l in guys.dadcap(b, 1.245, '#2F5D8C', '#2F5D8C', '#F7F2E6')]
        c = (0, float(b.yc(1.3)), 0); up = lambda q: [(r * 1.27, 1.285 + (z - 1.602) * .95) for r, z in q]
        crown = sdf.lathe(up([(0, 1.89), (.1, 1.887), (.165, 1.86), (.193, 1.795), (.212, 1.64), (.222, 1.595)]), .017, c, 1, .95); brim = sdf.lathe(up([(.219, 1.602), (.26, 1.565), (.31, 1.53)]), .016, c, 1, .97)
        o.append(('Hat_bucket', 'hat', sdf.union(crown, brim, k=.02), .006, ('#E9DCBC', .7, 0, .05)))
        o.append(('Hat_bucket', 'hat_band', sdf.lathe(up([(.2175, 1.645), (.2105, 1.700)]), .0175, c, 1, .952, n=0), .005, ('#C2563A', .65, 0, .05)))
        for (n, f, r, l) in guys.cowboy((.03, -.01, 1.452), .72): o.append(('Hat_cowboy', 'hat' if n == 'chat' else 'hat_band', f if n == 'chat' else sdf.grow(f, .0035), r, l))
        return o

    def tops(s):
        b, A, L, lr, ar = s.body, s.A, s.L, s.lr, s.ar; arms = sdf.union(*[sdf.ball(a[0], .115) for a in A])
        neck = sdf.union(sdf.ellipsoid((0, -.3, .875), (.21, .4, .175)), sdf.ellipsoid((0, .3, .885), (.205, .4, .17)))        # (widest over the shirt's top: it opens all the way up)
        vest = lambda P: sdf.smax(sdf.smax(sdf.slab(.3, .85)(P), -neck(P), .03), -arms(P), .012)
        s.vest = vest                       # (build.py: his skin lies deeper under it)
        o = [('Top_undershirt', 'vest', sdf.shell(sdf.union(b, sdf.union(*[guys.leg_tube(l, lr) for l in L]), k=.07), vest, .016, .014), .006, ('#F7F2E6', .75, 0, .12))]
        for n, f, r, l in guys.polo(b, A, ar, .47, .80, '#F3E9D2', '#2F6E73'):
            if n == 'polo': f = sdf.inter(f, lambda P: P[:, 2] - .16 * P[:, 1] - .782, k=.006)        # (the shoulders stay under the collar)
            if n == 'collar': f = sdf.grow(f, .006)
            o.append(('Top_polo', 'polo' if n == 'polo' else 'polo_' + n, f, r, l))
        for n, f, r, l in guys.shorts(b, L, lr, .49, '#7A5A48', leg=.05, flare=.028, belt='#3A2A2C'):
            if n == 'waist': f = sdf.grow(f, .007)
            o.append(('Top_polo', 'shorts' if n == 'shorts' else 'shorts_' + n, f, r, l))
        for n, f, r, l in guys.jacket(b, A, ar, .37, .80): o.append(('Top_jacket', {'jacket': 'jacket', 'string': 'tag_string', 'tag': 'tag', 'price': 'tag_price'}.get(n, 'jacket_' + n), f, r, l))
        # behind the sleeves the shirt goes on, or he would be open there when an arm moves
        side = lambda P: np.min([np.linalg.norm(P - (a[0] + v(0, 0, -.11)), axis=1) - .27 for a in A], axis=0)
        for top, col, out in (('polo', '#F3E9D2', .013), ('jacket', next(l for n, _, _, l in guys.jacket(b, A, ar, .37, .80) if n == 'jacket')[0], .027)):
            o.append(('Top_' + top, top + '_side', guys.shell(b, lambda P: np.maximum(side(P), P[:, 2] - .16 * P[:, 1] - .79), out, .007), .007, (col, .7, 0, .05)))
        return o

    def extras(s):
        b = s.body; o = []
        for top, out in OVER.items():                       # one for each top, as far out as that is thick
            for n, f, r, l in guys.bumbag(b, BAG, '#F0703A'):
                if n == 'strap': f = guys.shell(b, lambda P: np.abs(P[:, 2] - (BAG + P[:, 1] * -.12)) - .024, .014 + out, .009)
                else: f = lambda P, f=f, out=out: f(P + v(0, out, 0))
                o.append(('Extra_bum_bag_on_' + top, {'strap': 'bag_strap', 'bag': 'bag'}.get(n, 'bag_' + n), f, r, l))
        rim, glass = [], []
        for sg in (1, -1):
            p, n = guys.front(b, sg * .125, EYES); M = sdf.frame(unit(n * v(.55, 1, .0))); p = p + n * .034
            glass.append(sdf.box(p, (.088, .012, .058), .012, M)); rim.append(sdf.cut(sdf.box(p, (.100, .016, .070), .016, M), sdf.box(p, (.080, .05, .050), .02, M), .006))
            q = [p + unit(v(-n[1], n[0], 0)) * sg * .094 + v(0, 0, .035)] + [b.at(EYES + .035, sg * a) + v(sg * np.sin(np.radians(a)), -np.cos(np.radians(a)), 0) * .016 for a in (72, 100)]; rim.append(sdf.tube(q, .012, 12))
        p, _ = guys.front(b, 0, EYES + .02); rim.append(sdf.tube([p + v(-.04, -.03, 0), p + v(0, -.036, .006), p + v(.04, -.03, 0)], .011, 10))
        return o + [('Extra_sunglasses', 'glasses', sdf.union(*rim, k=.008), .0045, ('#F2C94C', .3, .3, 0)), ('Extra_sunglasses', 'glasses_lens', sdf.union(*glass), .0045, INK)]
