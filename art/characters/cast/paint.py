"""What is painted on him, into the vertices: soft shades over each part's main colour (shapes.py). The brush strokes are the shader's.
His skin is painted in greys that lean a little warm or cool: the game multiplies them with the colour a player chose, so what
survives is light, dark and a lean towards red. Nothing here changes a shape: build.py meshes nothing again when only this file changes.
Colours are sRGB, 0 to 255, one row a vertex."""
import numpy as np, hand
from shapes import ramp, round_him, FLOOR, SLANT

SKIN = 230                          # his skin where nothing is painted on it: under white, so that nails and the top of his head can be lighter
WARM, COOL, DARK, PALE = (1.0, .78, .80), (.76, .80, .90), (.72, .70, .78), (1.11, 1.11, 1.11)
SHADE, DEEP, BURNT = (.80, .69, .88), (.58, .49, .70), (.80, .46, .48)          # what shade is on him: darker and towards plum, whatever colour he is

def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)
def blob(P, c, r):
    "1 at c, 0 from r on (one number, or one each way)"
    return ramp(1, .2, np.linalg.norm((P - np.asarray(c, float)) / np.asarray(r, float), axis=1))
def mix(C, to, t): return C + (np.asarray(to, float) - C) * np.clip(t, 0, 1)[:, None]
def times(C, by, t): return C * (1 + (np.asarray(by, float) - 1) * np.clip(t, 0, 1)[:, None])

def tan_line(g, X):
    "1 on the strip of his back that his shirt covered until it slipped to his left"
    was = g.vest(X + np.array((.05, 0, -.042), np.float32)); return ramp(.0, .12, X[:, 1] - g.body.yc(X[:, 2])) * ramp(.003, -.003, was) * ramp(.003, .009, g.vest(X)) * ramp(.99, .93, X[:, 2])

def skin(g, X, N):
    b, fl = g.body, g.flesh; z = X[:, 2]; u = round_him(b, X); on = ramp(.05, .02, fl(X)); C = np.full((len(X), 3), float(SKIN))       # (on: his trunk, not his limbs)
    C = times(C, PALE, ramp(.95, 1.42, z))                                                      # the sun on his head
    C = times(C, SHADE, .85 * ramp(.0, .8, N[:, 1]))                                            # his back, and the backs of his arms and legs
    C = times(C, SHADE, .3 * (.5 + .5 * np.sin(9 * X[:, 0] + 1.3) * np.sin(7 * z + .4) * np.cos(8 * X[:, 1])))      # and patches, as a brush leaves them
    C = times(C, DEEP, ramp(.3, -.6, N[:, 2]) * ramp(.74, .40, z) * on)                         # under his belly
    C = times(C, SHADE, .55 * ramp(.56, .14, z))                                                # and darker the lower he goes
    paper = g.paper(X); low = z - SLANT * u
    C = times(C, COOL, .72 * on * ramp(.16, .06, paper) * ramp(-.01, .02, paper) * ramp(FLOOR + .15, FLOOR + .03, low))     # he hasn't shaved: round the mouth's lower half, and his chin
    C = times(C, WARM, .95 * ramp(.034, .012, np.abs(paper)) * ramp(.04, .015, np.abs(fl(X))))  # lips
    C = times(C, WARM, on * np.exp(-((np.abs(u) - .43) / .07) ** 2 - ((z - 1.03) / .055) ** 2))  # cheeks
    zz = z - .07 * X[:, 0]; back = ramp(.0, .12, X[:, 1] - b.yc(z)) * on
    C = times(C, DARK, .7 * back * (np.exp(-((zz - .951) / .011) ** 2) + np.exp(-((zz - .878) / .013) ** 2)))      # between the rolls of his neck
    strip = tan_line(g, X)
    C = times(C, BURNT, back * ramp(.70, .78, z) * ramp(1.26, 1.04, zz) * (1 - strip))          # the back of his neck has had the sun all week
    for sg, zc, size in ((1, 1.11, .82), (-1, 1.05, .5)): C = times(C, WARM, .7 * blob(X, b.at(zc, sg * 88) + np.array((sg * .06 * size, -.01, 0)), .1 * size))       # ears
    for a in g.A:
        C = times(C, DARK, .5 * blob(X, a[0] + np.array((0, 0, -.08)), .12) * on)                # under his arms
        C = times(C, WARM, .75 * blob(X, a[1], .062))                                           # elbows
    for l in g.L: C = times(C, WARM, .8 * blob(X, np.array(l[1], float) + (0, -.05, 0), .07))    # knees
    C = times(C, DARK, .55 * ramp(.045, .0, z))                                                 # the dust he stands in
    for h in g.hands:
        L = (X - h['W']) @ h['R'].T; near = np.linalg.norm(L, axis=1) < .2                       # (right, up, back) from the wrist
        for n in hand.FINGERS: C = times(C, WARM, .9 * near * blob(L, np.array(hand.LINKS[n][0]) + (0, .022, .004), .03))      # knuckles
        C = times(C, WARM, .45 * near * ramp(.02, -.005, L[:, 2]))                               # his hands are redder than his arms
        C = times(C, PALE, .8 * near * ramp(-.004, -.026, L[:, 1]) * ramp(.03, -.02, L[:, 2]))   # his palm is paler
    C = mix(C, (255, 255, 255), .9 * strip)                                                     # but not where his shirt sat before it slipped: nothing darkens that
    return np.clip(C, 0, 255)

def finger(n, i, P, N, a, m):
    "one link (i: 0 the first), in the hand's own directions: a warm knuckle on its back and a pale underside"
    a, m = np.asarray(a, float), np.asarray(m, float); d = (m - a) / np.linalg.norm(m - a); t = (P - a) @ d / np.linalg.norm(m - a)
    up = np.array(NAIL_UP.get(n, (0, 1, 0)), float); up = up - d * (up @ d); top = N @ (up / np.linalg.norm(up)); C = np.full((len(P), 3), float(SKIN))
    C = times(C, WARM, np.full(len(P), .45)); C = times(C, WARM, .9 * ramp(.5, .05, t) * ramp(.1, .75, top)); C = times(C, PALE, .8 * ramp(-.25, -.75, top))
    return np.clip(C, 0, 255)

NAIL_UP = dict(thumb=(-.25, 1, .2))          # which way a finger's nail faces (the others: straight up from the back of the hand)
def nail(inside):
    "paler than he is, with a darker line round it (inside: 0 on its edge, 1 within)"
    return mix(np.full((len(inside), 3), SKIN * .74), (255, 252, 250), inside)

def bleached(C, N, much=.16, to=(250, 240, 220)):
    "any cloth: paler where the sun gets at it, darker underneath"
    return times(mix(C, to, much * ramp(.25, .95, N[:, 2])), (.8, .78, .84), ramp(-.2, -.8, N[:, 2]))

SAUCE = (((.115, -.38, .49), (.062, .3, .075)), ((.14, -.38, .40), (.032, .3, .036)))
WIPED = [((.20, .28, .50), (.05, .3, .11)), ((.26, .22, .43), (.04, .3, .08)), ((-.22, .27, .47), (.045, .3, .10))]
def fine(g, node, n, X):
    "0 to 1 a vertex, or None: where a part keeps more triangles than its shape needs, for what is painted there"
    if n not in ('vest', 'polo'): return None
    import tired
    edge = np.max([ramp(.14, .26, w) * ramp(.5, .38, w) for w in (tired.reach(g, X, k) for k in (1, 2, 3))], axis=0)       # where his shirt gets wet when he is tired, and stops being
    if n == 'polo': return .6 * edge
    return np.maximum(.6 * edge, .9 * np.maximum((np.max([blob(X, c, np.array(r) * 1.5) for c, r in SAUCE], axis=0) > 0) * (X[:, 1] < 0), (np.max([blob(X, c, np.array(r) * 1.3) for c, r in WIPED], axis=0) > 0) * (X[:, 1] > 0)))

def undershirt(g, X, N, C):
    z = X[:, 2]; front = ramp(.05, -.1, X[:, 1])
    C = mix(C, (236, 226, 198), .15 + .4 * ramp(.8, .32, z))                                         # dingier the lower it gets (but pale enough to be seen by moonlight)
    sweat = np.max([blob(X, a[0] + np.array((0, 0, -.17)), (.11, .2, .13)) for a in g.A] + [front * blob(X, (.02, -.3, .63), (.1, .3, .13)), (1 - front) * blob(X, (0, .3, .55), (.13, .3, .17))], axis=0)
    C = mix(C, (186, 176, 128), .7 * sweat)
    C = mix(C, (171, 84, 52), .85 * front * np.max([blob(X, c, r) for c, r in SAUCE], axis=0))    # yesterday's sauce
    C = mix(C, (128, 110, 96), .7 * (1 - front) * np.max([blob(X, c, r) for c, r in WIPED], axis=0))    # and where he wipes his hands
    return mix(C, (196, 188, 164), .6 * ramp(-.03, -.005, g.vest(X)))                           # its edges: stretched and grey

def cap(g, X, N, C, bill=False):
    z = X[:, 2] + .14 * X[:, 1] - .1 * X[:, 0]
    C = mix(C, (150, 172, 186), .7 * ramp(.1, .9, N[:, 2]) + .25 * ramp(1.33, 1.5, z))           # faded from the top down
    if bill: return times(C, (.7, .7, .78), ramp(-.1, -.6, N[:, 2]))
    return mix(C, (30, 54, 92), .75 * ramp(1.372, 1.33, z) * ramp(.5, .1, N[:, 2]))              # the band of old sweat round it

def sweaty(g, X, C, to=(190, 180, 140)):
    "any shirt: dark under the arms, dingy lower down"
    return mix(mix(C, to, .3 * ramp(.75, .4, X[:, 2])), to, .7 * np.max([blob(X, a[0] + np.array((0, 0, -.17)), (.11, .2, .13)) for a in g.A], axis=0))

def leather(g, X, N, C):
    "worn pale at the elbows and where the sun sits on it"
    return mix(C, (132, 92, 86), np.maximum(.7 * np.max([blob(X, a[1], .1) for a in g.A], axis=0), .28 * ramp(.35, .95, N[:, 2])))

def colours(g, node, n, X, N, look):
    if look is None: return skin(g, X, N)
    C = np.tile(rgb(look[0]), (len(X), 1)); node = node.removesuffix('_near')
    if n.startswith('eye') or n in ('glasses_lens', 'mouth', 'tongue'): return C
    if n == 'vest': return np.clip(undershirt(g, X, N, C), 0, 255)
    if node == 'Hat_cap' and n in ('hat_cap', 'hat_button', 'hat_bill'): return np.clip(cap(g, X, N, C, n == 'hat_bill'), 0, 255)
    if node == 'Hat_cap' and n == 'hat_badge': return np.tile(np.array((246, 234, 204.)), (len(X), 1))          # (cream: the one thing on his cap that the moon finds)
    if n.startswith(('teeth', 'tooth')): return mix(C, (206, 176, 112), .7 * ramp(.3, .9, np.abs(N[:, 2])))      # (yellow where they meet the gum)
    if n in ('polo', 'polo_side'): C = sweaty(g, X, C)
    if n.startswith('jacket') and not n.startswith('jacket_zip') and node == 'Top_jacket': C = leather(g, X, N, C)
    if n == 'shorts': C = mix(C, (196, 164, 124), .5 * ramp(.33, .2, X[:, 2]))                 # dust to the knee
    if node == 'Hat_bucket' and n == 'hat': C = mix(C, (176, 158, 118), .6 * ramp(.33, .4, np.hypot(X[:, 0], X[:, 1])) + .5 * ramp(1.37, 1.31, X[:, 2]) * ramp(.33, .28, np.hypot(X[:, 0], X[:, 1])))       # a grubby brim, a band of sweat
    return np.clip(bleached(C, N), 0, 255)
