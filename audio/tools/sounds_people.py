"""Bodies: breath by how much strength is left, steps by what is underfoot, hands on wood and iron, a fall off the truck
(groups people, hands). Recipes as in build.py, which reads this file."""
from recipe import *
CALM = "R17_51"                                    # a man breathing, steadily
SPENT = "R15_33"                                   # a man out of breath
PANIC = "R15_49"                                   # a man breathing far too fast
def breaths(pat, *at, top=4500, gate=16): return [bp(x, 160, top) for x in takes(pat, *at, tail=.18, pre=.03, gate=gate)]
def shake(x, hz, depth, seed):
    """Arms and chest shaking: the breath trembles."""
    t = np.arange(len(x)) / SR; return x * (1 - depth * (.5 + .5 * np.sin(2 * np.pi * hz * t * (1 + .15 * np.sin(2 * np.pi * 1.3 * t + seed)) + seed)))

def whisper(x, keep=.3, seed=0):
    """The voice taken out of a breath: its shape over time and its mouth stay, its note goes (a little of it is kept)."""
    n = 1024; w = dict(fs=SR, nperseg=n, noverlap=n * 3 // 4); X = signal.stft(np.pad(x, n), **w)[2]
    m = ndimage.uniform_filter1d(np.abs(X), 14, axis=0); y = signal.istft(m * np.exp(2j * np.pi * rng(seed).uniform(size=X.shape)), **w)[1][n:n + len(x)]
    y = np.pad(y, (0, len(x) - len(y))); return y / (np.sqrt((y ** 2).mean()) + 1e-12) * np.sqrt((x ** 2).mean()) * (1 - keep) + x * keep

EASY = "R15_52"                                    # a man breathing in and out
@sound("people", -37, kind=(.8, 2.8, 200, 3000))
def breath_easy():                                 # in and out, barely there: real breaths in, real breaths out, never the same two together
    into = breaths(EASY, (1.74, 2.58), (5.13, 5.92), (8.36, 9.34), top=2600, gate=12); out = breaths(EASY, (2.81, 3.61), (6.13, 6.99), top=2600, gate=12)
    return [mix((peak(fade(pitch(into[i], r), .08, .15)), 0, -4), (peak(fade(pitch(out[j], r * q), .08, .3)), len(into[i]) / SR / r + .12 + .04 * k, 0)) for k, (i, j, r, q) in enumerate(((0, 0, 1., 1.), (1, 1, 1., 1.), (2, 0, .95, 1.), (0, 1, 1.05, .97), (1, 0, .97, 1.06)))]
@sound("people", -28, kind=(.4, 2, 250, 3500))
def breath_hard(): return [fade(x, .03, .2) for x in breaths(SPENT, (1.27, 2.0), (2.25, 3.4), (4.9, 5.85), (6.05, 7.12), (7.54, 8.5), (3.55, 4.0))]         # working: open-mouthed, quicker
@sound("people", -24, kind=(.3, 1.3, 250, 3500))
def breath_ragged():                               # nearly spent: one snatched breath that shakes. Short, so that they can come fast: how fast is the meter
    out = [shake(whisper(x, .3, i), 10.5 + i, .5, i) for i, x in enumerate(breaths(PANIC, (4.6, 5.2), (6.2, 6.92), (8.0, 8.9), (9.8, 10.45), top=4000, gate=20))]
    for i, (a, b) in enumerate(((2.25, 2.85), (6.05, 6.65))):
        x = pitch(breaths(SPENT, (a, b))[0], 1.1); k = int(len(x) * .55); x[k:k + int(.04 * SR)] *= .2; out.append(shake(x, 12 + i, .6, 5 + i))      # a catch in it
    return [fade(x, .02, .15) for x in out]
@sound("people", -21, kind=(.15, .7, 300, 4500))
def breath_gasp():                                 # spent: one sharp breath in as the hands open. (A breath out, backwards: it swells and is cut off)
    out = []
    for i, (a, b) in enumerate(((2.27, 2.83), (3.56, 3.93), (6.06, 6.64))):
        x = raw(SPENT)[int(a * SR):int(b * SR)][::-1]; r = (1.15, 1.3, 1.22)[i]; x = np.interp(np.cumsum(r * np.linspace(.85, 1.2, int(len(x) / r))), np.arange(len(x)), x, right=0)[-int(.38 * SR):]
        n = len(x); x = bp(x, 250, 6500) * np.linspace(.25, 1, n) ** 1.5; out.append(mix(fade(peak(x), .03, .012), (thump(170, 95, .05), n / SR - .014, -10)))
    return out
@sound("people", -27, kind=(.4, 2, 150, 3500))
def breath_relief(): return [fade(lp(x, 4200), .04, .5) for x in takes("R15_42", (13.28, 14.2), (16.98, 17.85), (25.15, 26.0), tail=.25, pre=.03, gate=16)]  # strength back: a long breath out

# ---------------------------------------------------------------- feet
@sound("people", -32)
def step_sand(): return [mix(peak(lp(short(x, .3, .2), 2200)), (thump(92 + 3 * i, 60, .1), .005, -9)) for i, x in enumerate(ev("R19_19", 3, 4, 5, 6, 7, 8, tail=.06))]     # it gives under the foot
@sound("people", -30, kind=(.05, .5, 300, 5000))
def step_rock():                                   # loose stones turning under a boot, and the rock under them
    s = ev("R10_08", 1, 2, 3, 6, 7, 11, tail=.06, gate=22, more=.1); k = ev("R26_22", 1, 3, 5, 7, 8, 9, tail=.05)
    return [mix(peak(bp(short(x, .22, .12), 180, 6500)), (peak(hp(short(pitch(k[i], 1.5), .03, .02), 1200)), .004, -13), (thump(125, 80, .06), 0, -9)) for i, x in enumerate(s)]
@sound("people", -31)
def step_tar():                                    # hard and dead: a heel, and the sole's scuff
    h = ev("R10_43", 3, 7, 8, 13, 6, tail=.05); s = ev("R11_22", 2, 4, 7, 9, 10, tail=.04)
    return [mix(peak(bp(short(x, .13, .08), 110, 1700)), (thump(150, 100, .05), 0, -7), (peak(hp(short(s[i], .07, .05), 1500)), .01, -17)) for i, x in enumerate(h)]
@sound("people", -16, kind=(.5, 2.2, 60, 1500))
def fall_tumble():                                 # off the truck at speed: the body hits, rolls, lies still. Short, dry, dull
    g = ev("R09_79", 0, tail=.1, gate=14)[0]; scuff = ev("R11_22", 3, 8, 13, 4, tail=.06)
    roll = lambda i: [(peak(lp(pitch(scuff[(i + j) % 4], .8), 2200)), .3 + .21 * j + .03 * i, -9 - 3 * j) for j in range(3)]
    a = lp(g, 3000); b = mix(peak(lp(end(ev("Body_falls_on_dirt", 2, most=.5)[0]), 3000)), *roll(0)); c = mix(peak(lp(end(ev("G24_02", 2, most=.45)[0]), 3000)), *roll(1))
    return body([a, b, c], 70, 36, .26, -2)

# ---------------------------------------------------------------- hands
def palm(i, sec=.06): return peak(lp(short(ev("R17_26", (0, 1, 3, 6, 7)[i % 5])[0], sec, sec * .7), 2600))          # skin and a sleeve
@sound("hands", -30, kind=(.04, .4, 150, 2500))
def grip_wood():                                   # a hand closes on a plank rail: the slap of it and the plank's small voice
    w = ev("R19_09", 5, 9, 15, 7, 20); return [mix(palm(i), (peak(lp(short(pitch(x, .9 + .04 * i), .14, .09), 1500)), .004, -4)) for i, x in enumerate(w)]
@sound("hands", -30, kind=(.04, .5, 200, 4000))
def grip_iron():                                   # on iron: duller in the hand, and the iron answers a little
    m = ev("R15_07", 2, 6, 9, 11) + ev("R27_37", 14); return [mix(palm(i + 2), (peak(bp(short(pitch(x, 1.25 + .05 * i), .2, .15), 300, 5000)), .004, -9), (thump(140, 95, .05), 0, -10)) for i, x in enumerate(m)]
@sound("hands", -26, kind=(.1, .7, 300, 5000))
def grip_slip():                                   # fingers going: skin squeaks along it, and scrabbles
    q = ev("G27_05", 5, 7, 8, 10, tail=.04, gate=20, more=.05); c = ev("R26_10", 4, 8, 11)
    return [mix((peak(bp(pitch(q[i], 1.5 + .1 * i), 500, 7000)), 0, -3), (peak(bp(pitch(q[i + 1], 1.8), 500, 7000)), .09, -6), (peak(lp(short(pitch(c[i], 1.4), .16, .1), 4500)), .05, 0), (palm(i, .04), .2, -8)) for i in range(3)]
