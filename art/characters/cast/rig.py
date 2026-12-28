"""The guy as something that can move: his shapes with the arms held out, the skeleton that fits him, and which bones every
point follows. Concept space: he faces -y, z is up, his left is +x."""
import numpy as np, shapes, hand
from shapes import guys, sdf, unit, v

# heights of the joints in the trunk, bottom to top. The neck lies between the shoulders and the face: that is where he turns.
TRUNK = (.34, .47, .60, .75, .82)
NAMES = ('pelvis', 'spine', 'chest', 'neck', 'head')
# how far each piece of clothing lies off the skin (cuffs: less than nothing, so all of them goes with the arm)
THICK = (('vest', .016), ('polo_collar', .034), ('polo_cuffs', -.05), ('jacket_cuff', -.05), ('polo', .019), ('shorts_waist', .023), ('shorts', .017), ('jacket_collar', .054), ('jacket_hem', .042), ('jacket', .034), ('bag_strap', .014))

# clothes that his arms don't pull along
ON_TRUNK = ('vest', 'polo_collar', 'polo_side', 'shorts', 'jacket_collar', 'jacket_hem', 'jacket_side', 'bag_strap')

def S(a, b, x):
    "0 at a, 1 at b, smooth between (a may be the larger)"
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def seg(P, a, b):
    "distance to the segment, and how far along it (metres, may be outside)"
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d); t = (P - a) @ d / L
    return np.linalg.norm(P - a - np.clip(t, 0, L)[:, None] * d / L, axis=1), t

class Rig:
    def __init__(s):
        g = shapes.Guy(); s.guy = g; s.body, s.A, s.L, s.ar, s.lr, s.hands = g.flesh, g.A, g.L, g.ar, g.lr, g.hands
        s.bones = s._bones(); s.index = {n: i for i, (n, _, _) in enumerate(s.bones)}; s.head_from = (TRUNK[3] + TRUNK[4]) / 2

    def _bones(s):
        o = []; yc = lambda q: float(s.body.yc(q))
        for i, n in enumerate(NAMES): o.append((n, NAMES[i - 1] if i else None, v(0, yc(TRUNK[i]), TRUNK[i])))
        for a, h, sd in zip(s.A, s.hands, 'LR'):
            o += [('upper_' + sd, 'chest', a[0]), ('fore_' + sd, 'upper_' + sd, a[1]), ('hand_' + sd, 'fore_' + sd, a[2]),
                  *[q for n in hand.FINGERS for q in ((f'{n}_{sd}', 'hand_' + sd, h['to'](hand.digit(n, 'rest')[0])), (f'{n}_tip_{sd}', f'{n}_{sd}', h['to'](hand.digit(n, 'rest')[1])))],
                  ('palm_' + sd, 'hand_' + sd, h['palm'])]            # (holds nothing: it says where a held thing goes)
        for l, sd in zip(s.L, 'LR'): o += [('thigh_' + sd, 'pelvis', v(*l[0])), ('shin_' + sd, 'thigh_' + sd, v(*l[1])), ('foot_' + sd, 'shin_' + sd, v(*l[2]))]
        w, e = s.A[0][2], s.A[0][1]
        return o + [('hat', 'head', v(0, yc(1.30), 1.30)), ('eyes', 'head', v(0, yc(shapes.EYES), shapes.EYES)), ('jaw', 'head', v(0, yc(.86), .86)), ('tag', 'fore_L', w - unit(w - e) * .03 + v(s.ar + .024, -.02, 0))]

    # ---- which bones a point follows
    def trunk(s, P, W, share):
        z = TRUNK; up = [np.ones(len(P))]
        for i in range(1, 5):
            gap = min(z[i] - z[i - 1], (z[i + 1] - z[i]) if i < 4 else 9); h = max(gap * .55, .045); up.append(S(z[i] - h, z[i] + h, P[:, 2]))
        up.append(np.zeros(len(P)))
        for i, n in enumerate(NAMES): W[:, s.index[n]] += share * np.maximum(up[i] - up[i + 1], 0)
    def field(s, P, thick=0, arms=1):
        "skin and clothes alike, so they bend together. thick: how far this cloth lies off the skin; arms: how much of it goes with them"
        W = np.zeros((len(P), len(s.bones))); b = s.body(P).astype(float) - thick; left = np.ones(len(P)); I = s.index
        for i, sd in enumerate('LR'):
            sg = 1 - 2 * i; sh, el, wr = (np.asarray(q, float) for q in s.A[i][:3]); da, ta = seg(P, sh, el); db, tb = seg(P, el, wr); H = s.hands[i]; tip = wr + np.asarray(H['d'], float) * .1
            dh, th = seg(P, wr, tip); near = np.minimum(np.minimum(da, db), dh); lu = np.linalg.norm(el - sh)
            a = S(.0, .085, b) * S(s.ar + .15, s.ar + .07, near) * (P[:, 0] * sg > 0) * S(-.03, .05, ta) * arms
            a = np.maximum(a, S(.0, .02, b) * S(s.ar + .08, s.ar + .055, near) * (P[:, 0] * sg > 0) * S(.05, .12, ta) * arms)       # (his belly comes close to the lower half of his arm)
            e = S(-.11, .11, np.where(tb > .1, tb, (ta - lu + tb) / 2)); w = S(-.03, .03, th)
            W[:, I['hand_' + sd]] += a * w; W[:, I['upper_' + sd]] += a * (1 - e); W[:, I['fore_' + sd]] += a * e * (1 - w); left = left - a
        for i, sd in enumerate('LR'):
            sg = 1 - 2 * i; h, kn, an = (np.asarray(q, float) for q in s.L[i][:3]); _, t1 = seg(P, h, kn); L1 = np.linalg.norm(kn - h); _, t2 = seg(P, kn, an); L2 = np.linalg.norm(an - kn)
            a = S(-.005, .06, b) * S(h[2] + .05, h[2] - .05, P[:, 2]) * S(-.012, .012, P[:, 0] * sg) * left; g = min(.045, L2 * .4); e = S(-g, g, t2); f = S(-min(.03, L2 * .3), min(.03, L2 * .3), t2 - L2)
            W[:, I['thigh_' + sd]] += a * (1 - e); W[:, I['shin_' + sd]] += a * e * (1 - f); W[:, I['foot_' + sd]] += a * e * f; left = left - a
        left = np.maximum(left, 0); s.trunk(P, W, left); return W
    def only(s, P, bone): W = np.zeros((len(P), len(s.bones))); W[:, s.index[bone]] = 1; return W
    def blend(s, P, a, b, t): W = np.zeros((len(P), len(s.bones))); W[:, s.index[a]] = 1 - t; W[:, s.index[b]] += t; return W
    def weights(s, name, P):
        I = s.index; z = P[:, 2]
        if name.startswith('eye'): return s.only(P, 'eyes')
        if name.startswith('hat'): return s.only(P, 'hat')         # (he can take it off, or have it over his face)
        if name.startswith(('glasses', 'tash')): return s.only(P, 'head')
        if name.startswith('tag'): return s.only(P, 'tag')
        if name.startswith('teeth'): return s.only(P, 'head')
        if name in ('tongue', 'tooth_low'): return s.only(P, 'jaw')
        if name == 'mouth': return s.blend(P, 'head', 'jaw', S(1.0, .91, z))
        if name in ('bag', 'bag_zip', 'bag_pull'): c = np.array([[0, float(s.body.yc(shapes.BAG)), shapes.BAG]]); return np.repeat(s.field(c), len(P), 0)
        arms = 0 if name.startswith(ON_TRUNK) else S(.79, .67, z - .16 * P[:, 1]) if name in ('polo', 'jacket', 'skin') else 1       # (by the collar a shirt stays where it is)
        if name == 'skin':          # under the undershirt, round its armholes, he keeps still, or he would come through it
            arms = arms * np.maximum(S(.03, .07, s.body(P)), S(.105, .06, np.min([np.linalg.norm(P - q[0], axis=1) for q in s.A], axis=0)))
        W = s.field(P, next((t for n, t in THICK if name.startswith(n)), 0), arms)
        if name == 'skin':          # his jaw: all under the mouth, as far round as it goes
            j = S(.70, .85, z) * S(.915, .885, z) * S(.46, .33, np.abs(shapes.round_him(s.body, P))) * W[:, I['head']]; W[:, I['head']] -= j; W[:, I['jaw']] += j
        return W
