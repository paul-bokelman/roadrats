"""What he has round his wrists, so that from his own eyes a hand parts from its arm: a sweatband on his right, a cheap watch on
his left. Made ring by ring on his skin as it really is there, not from a shape: nothing is meshed again when this file changes.
Places are the hand's own (hand.py): metres back from the wrist, and round the arm from the hand's right over its back."""
import numpy as np

CREAM, RED, STRAP, GOLD, FACE = (236, 224, 198), (198, 62, 46), (118, 74, 50), (224, 166, 58), (248, 243, 230)
# a ring: (metres back from the wrist, metres off the skin, colour). Two rings close together make a hard edge of colour.
BAND = dict(fine=[(.005, .0005, CREAM), (.0065, .008, CREAM), (.010, .0115, CREAM), (.0185, .012, CREAM), (.019, .012, RED), (.0235, .012, RED), (.024, .012, CREAM), (.0265, .012, CREAM),
                  (.027, .012, RED), (.0315, .012, RED), (.032, .012, CREAM), (.041, .0115, CREAM), (.0445, .008, CREAM), (.046, .0005, CREAM)],
            far=[(.005, .0005, CREAM), (.009, .011, CREAM), (.021, .012, RED), (.030, .012, RED), (.042, .011, CREAM), (.046, .0005, CREAM)])
STRAP_ = dict(fine=[(.015, .0005, STRAP), (.016, .007, STRAP), (.0185, .009, STRAP), (.0335, .009, STRAP), (.036, .007, STRAP), (.037, .0005, STRAP)],
              far=[(.015, .0005, STRAP), (.017, .009, STRAP), (.035, .009, STRAP), (.037, .0005, STRAP)])
WATCH = (.026, .0195, .009)          # where on the strap (back from the wrist), its radius, how high it stands

def skin_at(skin, h, z, sides):
    "how far his skin is from the middle of his arm there, all the way round; and the ways out"
    phi = np.arange(sides) * 2 * np.pi / sides; D = np.column_stack([np.cos(phi), np.sin(phi), np.zeros(sides)]); lo = np.full(sides, .02); hi = np.full(sides, .1)
    for _ in range(18):
        mid = (lo + hi) / 2; inside = skin(h['to'](D * mid[:, None] + (0, 0, z)).astype(np.float32)) < 0; lo = np.where(inside, mid, lo); hi = np.where(inside, hi, mid)
    return (lo + hi) / 2, D

def band(skin, h, rings, sides):
    "points, normals, colours, triangles, in the hand's own places"
    P, N, C, T = [], [], [], []
    for z, lift, colour in rings:
        r, D = skin_at(skin, h, z, sides); P.append(D * (r + lift)[:, None] + (0, 0, z)); N.append(D); C.append(np.outer(1 - .16 * np.clip(-D[:, 1], 0, 1), colour))       # (grubbier underneath)
    for i in range(len(rings) - 1):
        for j in range(sides): q = (j + 1) % sides; o = i * sides; T += [(o + j, o + q, o + sides + q), (o + j, o + sides + q, o + sides + j)]
    return np.concatenate(P), np.concatenate(N), np.concatenate(C), np.array(T)

def watch(skin, h, sides, strap=.009):
    "a round case on the back of his wrist, with a pale face and nothing on it"
    z, R, H = WATCH; r, D = skin_at(skin, h, z, 4); c = np.array((0, r[1] + strap - .004, z)); phi = np.arange(sides) * 2 * np.pi / sides; out = np.column_stack([np.cos(phi), np.zeros(sides), np.sin(phi)]); up = np.array((0, 1., 0))
    P = [c + out * R, c + out * R + up * (H + .004 - .003), c + out * R * .86 + up * (H + .004), c + out * R * .7 + up * (H + .004), (c + up * (H + .004))[None]]
    N = [out, out, (out + up) / np.sqrt(2), np.tile(up, (sides, 1)), up[None]]; C = [np.tile(GOLD, (sides, 1))] * 3 + [np.tile(FACE, (sides, 1)), np.array(FACE, float)[None]]; T = []
    for i in range(3):
        for j in range(sides): q = (j + 1) % sides; o = i * sides; T += [(o + j, o + q, o + sides + q), (o + j, o + sides + q, o + sides + j)]
    T += [(3 * sides + j, 3 * sides + (j + 1) % sides, 4 * sides) for j in range(sides)]
    return np.concatenate(P), np.concatenate(N), np.concatenate(C).astype(float), np.array(T)

SEAT, ELASTIC, CRACK = (232, 222, 200), (66, 100, 152), (66, 40, 54)
def briefs(trunk, yc, sides=10, low=.283, top=.41, sag=.052):
    """his underpants, where his shirt has ridden up at the back: only the back half of them is made, and they have slipped
    (points, normals, colours, triangles, in his own places)"""
    phi = np.radians(np.linspace(98, 262, sides + 1)); D = np.column_stack([np.sin(phi), -np.cos(phi), np.zeros(len(phi))]); back = np.clip(-np.cos(phi), 0, 1) ** 1.5; zt = top - sag * back
    def at(z, lift):
        c = np.column_stack([np.zeros(len(phi)), np.asarray(yc(z), float) * np.ones(len(phi)), z * np.ones(len(phi))]); lo = np.full(len(phi), .05); hi = np.full(len(phi), .5)
        for _ in range(18):
            mid = (lo + hi) / 2; inside = trunk((c + D * mid[:, None]).astype(np.float32)) < 0; lo = np.where(inside, mid, lo); hi = np.where(inside, hi, mid)
        return c + D * (lo + lift)[:, None]
    rings = [(np.full(len(phi), low), .0005, SEAT), (np.full(len(phi), low + .017), .007, SEAT), (zt - .026, .008, SEAT), (zt - .0255, .0088, ELASTIC), (zt, .0088, ELASTIC), (zt + .003, .0005, ELASTIC)]
    P = [at(z, lift) for z, lift, _ in rings]; N = [D] * len(rings); C = [np.outer(1 - .25 * (i < 2) * np.ones(len(phi)), c) for i, (_, _, c) in enumerate(rings)]; T = []; n = len(phi)
    for i in range(len(rings) - 1):
        for j in range(n - 1): o = i * n; T += [(o + j, o + j + 1, o + n + j + 1), (o + j, o + n + j + 1, o + n + j)]
    # and what shows above them
    m = n // 2; a = at(zt - .004, .0035)[m]; b = at(zt + .04, .003)[m]; s = np.array((.007, 0, 0)); o = len(rings) * n
    P.append(np.array([a - s, a + s, b + s * .25 + (.004, 0, 0), b - s * .25 + (.004, 0, 0)])); N.append(np.tile(D[m], (4, 1))); C.append(np.tile(np.array(CRACK, float), (4, 1))); T += [(o, o + 1, o + 2), (o, o + 2, o + 3)]
    P, N, C, T = np.concatenate(P).astype(np.float32), np.concatenate(N), np.concatenate(C).astype(float), np.array(T)
    f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); flip = (f * N[T[:, 0]]).sum(1) < 0; T[flip] = T[flip][:, ::-1]
    return P, N, C, T

def worn(skin, hands, fine):
    "everything on both wrists, in his own places: [(points, normals, colours, triangles)], the left hand's first"
    o = []
    for h, things in zip(hands, ([band(skin, hands[0], STRAP_['fine' if fine else 'far'], 28 if fine else 8), watch(skin, hands[0], 20 if fine else 8)], [band(skin, hands[1], BAND['fine' if fine else 'far'], 28 if fine else 8)])):
        for P, N, C, T in things:
            P = h['to'](P); N = N @ h['R']; f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
            o.append((P, N, C, T if (f * N[T[:, 0]]).sum() > 0 else T[:, ::-1]))
    return o
