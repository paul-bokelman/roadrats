"""The approved concepts (../concepts/guys.py), seen as something that can move: the same shapes with the arms held out, the
skeleton that fits each guy, and which bones every point follows. Concept space: he faces -y, z is up, his left is +x."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'concepts'))
import numpy as np, guys, sdf
from guys import unit, v, F

IDS = dict(A='gary', B='doug', C='neil', D='keith', E='pete', F='kevin')
# heights of the joints in the trunk, bottom to top. The neck lies between the shoulders and the face: that is where he turns.
TRUNK = dict(A=(.46, .72, 1.00, 1.25, 1.345), B=(.34, .47, .60, .75, .82), C=(.36, .58, .76, .96, 1.03),
             D=(.42, .64, .86, 1.07, 1.14), E=(.29, .40, .52, .705, .775), F=(.27, .47, .68, 1.0, 1.075))
NAMES = ('pelvis', 'spine', 'chest', 'neck', 'head')

def S(a, b, x):
    "0 at a, 1 at b, smooth between (a may be the larger)"
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def seg(P, a, b):
    "distance to the segment, and how far along it (metres, may be outside)"
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d); t = (P - a) @ d / L
    return np.linalg.norm(P - a - np.clip(t, 0, L)[:, None] * d / L, axis=1), t

class Rig:
    "calls the concept with the arms out and writes down what it was made of"
    def __init__(s, letter):
        s.k = letter; s.hands = []; s.extra = []; keep = {n: getattr(guys, n) for n in ('hang', 'assemble', 'hand')}
        def hang(body, z, ang=90, inset=.03, reach=.12, drop=.46, fwd=.05, d=None, sides=(1, -1)):
            up = np.linalg.norm((reach, .015, drop * .5)); lo = np.linalg.norm((.02, fwd + .015, drop * .5)); out = []
            for sg in sides:
                Sh = body.at(z, sg * ang) - v(sg * inset, 0, 0); E = Sh + unit((sg * .74, .02, -.70)) * up; dd = unit((sg * .70, -.12, -.72)); W = E + dd * lo
                out.append((Sh, E, W, dd, v(-sg, 0, -1), v(0, -1, 0)))
            return out
        def hand(W, d, n, t, r=.05, fingers=3, curl=20, s_=1.0, spread=9, **kw):
            sc = kw.get('s', s_); f = keep['hand'](W, d, n, t, r=r, fingers=fingers, curl=curl, s=sc, spread=spread)
            d, n = unit(d), v(*n); n = unit(n - d * (n @ d)); t = v(*t); t = unit(t - d * (t @ d) - n * (t @ n)); a = np.radians(curl)
            m = d * np.cos(a * .6) + n * np.sin(a * .6); W = v(*W); r0 = W + d * .062 * sc; r1 = W + d * .07 * sc + m * .05 * sc
            s.hands.append(dict(W=W, d=d, n=n, t=t, s=sc, f=(r0, r1), tip=r1 + unit(d * np.cos(1.7 * a) + n * np.sin(1.7 * a)) * .06 * sc, palm=W + (d * .07 + n * .036) * sc,
                                th=[W + (d * .02 + t * .02) * sc, W + (d * .052 + t * .066 + n * .01) * sc, W + (d * .098 + t * .08 + n * .026) * sc])); return f
        def assemble(body, A, L, ar, lr, hands, feet, extra=(), **kw):
            s.whole = body; s.A, s.L, s.ar, s.lr = A, L, ar, lr
            if letter == 'C': s.lid = extra[0][0]; extra = ()          # (the eyelid moves: it is a piece of its own)
            if letter == 'E': s.extra = [e for e, _ in extra]
            return keep['assemble'](body, A, L, ar, lr, hands, feet, extra=extra, **kw)
        class Seen(guys.Body):
            def __init__(b, *a, **k): super().__init__(*a, **k); s.body = b
        real = guys.Body; guys.hang, guys.hand, guys.assemble, guys.Body = hang, hand, assemble, Seen
        try: s.parts = guys.GUYS[letter][1]('stand')
        finally: guys.Body = real; [setattr(guys, n, f) for n, f in keep.items()]
        b = s.body
        if letter == 'C': s.parts.append(('lid', sdf.inter(s.lid, sdf.below(1.283), sdf.below(9), lambda P: -b(P) - .02, lambda P: P[:, 1], k=.004), .0055, 'skin'))
        s.bones = s._bones()
        s.index = {n: i for i, (n, _, _) in enumerate(s.bones)}
        s.head_from = (TRUNK[letter][3] + TRUNK[letter][4]) / 2

    def _bones(s):
        b, k = s.body, s.k; o = []; z = TRUNK[k]; yc = lambda q: float(b.yc(q))
        for i, n in enumerate(NAMES): o.append((n, NAMES[i - 1] if i else None, v(0, yc(z[i]), z[i])))
        for a, h, sd in zip(s.A, s.hands, 'LR'):
            o += [('upper_' + sd, 'chest', a[0]), ('fore_' + sd, 'upper_' + sd, a[1]), ('hand_' + sd, 'fore_' + sd, a[2]),
                  ('fingers_' + sd, 'hand_' + sd, h['f'][0]), ('tips_' + sd, 'fingers_' + sd, h['f'][1]), ('thumb_' + sd, 'hand_' + sd, h['th'][0]), ('thumb_tip_' + sd, 'thumb_' + sd, h['th'][1]),
                  ('palm_' + sd, 'hand_' + sd, h['palm'])]            # (holds nothing: it says where a held thing goes)
        for l, sd in zip(s.L, 'LR'): o += [('thigh_' + sd, 'pelvis', v(*l[0])), ('shin_' + sd, 'thigh_' + sd, v(*l[1])), ('foot_' + sd, 'shin_' + sd, v(*l[2]))]
        ez = dict(B=1.135, C=1.162, D=1.3, E=.885, F=1.255).get(k)
        if ez: o.append(('eyes', 'head', v(0, yc(ez), ez)))
        mz = dict(C=1.03, D=1.147, E=.815, F=1.113).get(k)
        if mz: o.append(('mouth', 'head', guys.front(b, 0, mz)[0]))
        if k == 'A': y = float(b.at(1.34, 0)[1]); o += [('tash_L', 'head', v(.02, y - .03, 1.345)), ('tash_R', 'head', v(-.02, y - .03, 1.345))]
        if k == 'B': o.append(('jaw', 'head', v(0, yc(.86), .86)))
        if k == 'C': o.append(('lid', 'head', v(0, yc(1.2), 1.2)))
        if k == 'D': o += [('hair', 'head', guys.ray(b, (0, -.015, 1.41), unit((np.cos(.26), -.05, np.sin(.26))))), ('hair_tip', 'hair', v(-.02, -.035, 1.635))]
        if k == 'E':
            for sg, sd in ((1, 'L'), (-1, 'R')): o.append(('ear_' + sd, 'head', b.at(.86, sg * 86)))
        if k == 'F': w, e = s.A[0][2], s.A[0][1]; o.append(('tag', 'fore_L', w - unit(w - e) * .03 + v(s.ar + .024, -.02, 0)))
        return o

    # ---- which bones a point follows
    def trunk(s, P, W, share):
        z = TRUNK[s.k]; up = [np.ones(len(P))]
        for i in range(1, 5):
            gap = min(z[i] - z[i - 1], (z[i + 1] - z[i]) if i < 4 else 9); h = max(gap * .55, .045); up.append(S(z[i] - h, z[i] + h, P[:, 2]))
        up.append(np.zeros(len(P)))
        for i, n in enumerate(NAMES): W[:, s.index[n]] += share * np.maximum(up[i] - up[i + 1], 0)
    def field(s, P, thick=0):
        "skin and clothes alike, so they bend together. thick: how far this cloth lies off the skin"
        W = np.zeros((len(P), len(s.bones))); b = s.body(P).astype(float) - thick; left = np.ones(len(P)); I = s.index; k = s.k
        for i, sd in enumerate('LR'):
            sg = 1 - 2 * i; sh, el, wr = (np.asarray(q, float) for q in s.A[i][:3]); da, ta = seg(P, sh, el); db, tb = seg(P, el, wr); H = s.hands[i]; tip = wr + H['d'] * .16
            dh, th = seg(P, wr, tip); near = np.minimum(np.minimum(da, db), dh); lu = np.linalg.norm(el - sh)
            a = S(.0, .085, b) * S(s.ar + .15, s.ar + .07, near) * (P[:, 0] * sg > 0) * S(-.03, .05, ta)
            if s.extra: a = a * S(.02, -.02, P[:, 2] - .72)
            e = S(-.11, .11, np.where(tb > .1, tb, (ta - lu + tb) / 2)); w = S(-.03, .03, th)
            hand = a * w; W[:, I['upper_' + sd]] += a * (1 - e); W[:, I['fore_' + sd]] += a * e * (1 - w); left = left - a
            q = (P - H['W']) / H['s']; along, side = q @ H['d'], q @ H['t']
            d1, u1 = seg(P, H['th'][0], H['th'][1]); d2, u2 = seg(P, H['th'][1], H['th'][2]); dt = np.minimum(d1, d2)
            df = np.min([seg(P, H['W'] + H['t'] * (c * .036 * H['s']) + H['d'] * .03 * H['s'], H['W'] + (H['d'] * .17 + H['t'] * c * .052 + H['n'] * .03) * H['s'])[0] for c in (-1, 0, 1)], axis=0)
            tw = S(-.004, .018, (df - dt) / H['s']) * S(.02, .05, side) * hand; tt = S(-.012, .012, u2)
            rest = hand - tw; fw = S(.045, .085, along) * rest; m = unit(H['f'][1] - H['f'][0]); ft = S(-.016, .016, (P - H['f'][1]) @ m)
            for n, x in (('hand_', rest - fw), ('thumb_', tw * (1 - tt)), ('thumb_tip_', tw * tt), ('fingers_', fw * (1 - ft)), ('tips_', fw * ft)): W[:, I[n + sd]] += x
        for i, sd in enumerate('LR'):
            sg = 1 - 2 * i; h, kn, an = (np.asarray(q, float) for q in s.L[i][:3]); _, t1 = seg(P, h, kn); L1 = np.linalg.norm(kn - h); _, t2 = seg(P, kn, an); L2 = np.linalg.norm(an - kn)
            a = S(-.005, .06, b) * S(h[2] + .05, h[2] - .05, P[:, 2]) * S(-.012, .012, P[:, 0] * sg) * left; g = min(.045, L2 * .4); e = S(-g, g, t2); f = S(-min(.03, L2 * .3), min(.03, L2 * .3), t2 - L2 + (.05 if k == 'A' else 0))
            W[:, I['thigh_' + sd]] += a * (1 - e); W[:, I['shin_' + sd]] += a * e * (1 - f); W[:, I['foot_' + sd]] += a * e * f; left = left - a
        for i, e in enumerate(s.extra):
            a = S(.0, .05, b) * (P[:, 0] * (1 - 2 * i) > 0) * S(.68, .74, P[:, 2]); W[:, I['ear_' + 'LR'[i]]] += a; left = left - a
        left = np.maximum(left, 0); s.trunk(P, W, left); return W
    def only(s, P, bone): W = np.zeros((len(P), len(s.bones))); W[:, s.index[bone]] = 1; return W
    def blend(s, P, a, b, t): W = np.zeros((len(P), len(s.bones))); W[:, s.index[a]] = 1 - t; W[:, s.index[b]] += t; return W
    def weights(s, name, P):
        k, I = s.k, s.index; x, y, z = P.T
        if name.startswith('eye'): return s.only(P, 'eyes')
        if name == 'mouth' and k != 'B': return s.only(P, 'mouth')
        if name in ('hat', 'hatband', 'cap', 'button', 'badge', 'bill', 'chat', 'chatband', 'tooth'): return s.only(P, 'head')
        if name == 'tash': return s.blend(P, 'tash_R', 'tash_L', S(-.05, .05, x))
        if name == 'lid': return s.blend(P, 'head', 'lid', S(1.285, 1.2, z))
        if name in ('tag', 'price', 'string'): return s.only(P, 'tag')
        if name.startswith(('sandal', 'shoe')): return s.only(P, 'foot_' + 'LR'[int(name[-1])])
        if name in ('bag', 'zip', 'pull') and k == 'C': c = P.mean(0, keepdims=True); c[0] = (0, float(s.body.yc(.705)), .705); return np.repeat(s.field(c), len(P), 0)
        if name == 'tongue': return s.only(P, 'jaw')
        if name == 'mouth': return s.blend(P, 'head', 'jaw', S(1.0, .91, z))
        if name == 'hair':
            # the strands leave the ring of hair at his left and lie over the dome to his right
            a = np.degrees(np.arctan2(z - 1.41, x)); a = np.where(a < -90, a + 360, a); strand = (a > 8) & (a < 172) & (z > 1.452); t = np.where(strand, S(12, 40, a), 0.) ; t = np.where(y > .07, t * S(1.475, 1.50, z), t)
            W = np.zeros((len(P), len(s.bones))); e = S(60, 115, a) * strand; W[:, I['head']] = 1 - t; W[:, I['hair']] = t * (1 - e); W[:, I['hair_tip']] = t * e; return W
        thick = dict(vest=.016, polo=.019, collar=.034 if k == 'E' else .054, jacket=.034, hem=.042, shorts=.017, waist=.023, cuffs=.03, zip=.034, strap=.014).get(name, .034 if name.startswith('cuff') else .01 if name.startswith(('sock', 'stripe')) else 0)
        W = s.field(P, thick)
        if k == 'B' and name == 'skin':
            yy = y - np.asarray(s.body.yc(z), float); j = S(.70, .85, z) * S(.915, .885, z) * S(.02, -.12, yy) * S(.285, .19, np.abs(x)); j = j * W[:, I['head']]; W[:, I['head']] -= j; W[:, I['jaw']] += j
        return W
