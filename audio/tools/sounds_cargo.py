"""The statue and its ropes (group cargo), and stone as a thing (stone_soft, stone_hard). Recipes as in build.py, which reads this file."""
from recipe import *
STONE = "R26_22"                                   # things hit on a stone wall until it breaks
BRICK = "G26_04"                                   # bricks falling
STICK = "R04_32"                                   # dry sticks snapped: the brightest crack there is
SHELL = "R21_39"                                   # nut shells cracked: the small ticks of something giving
CREAK = "Boat_creaking_CS"                         # rope and timber working: a creak made of ticks
def stone(*which, rate=1., top=4000, sec=.3): return [peak(short(lp(pitch(x, rate), top), sec, sec * .6)) for x in ev(STONE, *which, tail=.2)]
def deck(i): return peak(lp(ev("R28_55", (0, 1, 5, 6)[i % 4])[0], 500))                       # the trailer's planks answer
def ticks(sec, seed, start=28., slows=.86, top=-4):
    """Something giving way inside the stone: quick dry ticks, further apart and quieter."""
    s = [peak(hp(short(x, .035, .025), 1800)) for x in ev(SHELL, 17, 18, 25, 26, 27, 36, 37, 38, gate=24, tail=.02)]; r = rng(seed); at = .012; gap = 1 / start; g = top; p = []
    while at < sec: p.append((pitch(s[r.integers(len(s))], r.uniform(.8, 1.5)), at, g + r.uniform(-4, 0))); at += gap * r.uniform(.6, 1.4); gap /= slows; g -= 1.6
    return mix(*p)
def snap(i, rate=1.):
    """One sharp bright snap: a dry stick's break above, the stone's own knock under it."""
    c = ev(STICK, (0, 1, 3, 0)[i % 4], tail=.03, gate=24)[0]; k = int(np.argmax(np.abs(c))); c = c[max(0, k - 60):k + int(.07 * SR)] * np.exp(-np.arange(len(c[max(0, k - 60):k + int(.07 * SR)])) / SR * 38)
    s = stone((1, 3, 7, 9)[i % 4], rate=1.25 * rate, top=9000, sec=.09)[0]
    return mix((peak(hp(pitch(c, 1.3 * rate * (1 + .07 * i)), 900)), 0, 0), (hp(s, 500), .001, -4), (thump(210 * rate, 95, .05), 0, -7))

@sound("cargo", -21, kind=(.1, .6, 60, 1400))
def marble_knock():                                # in slack ropes it rocks, and comes down on the deck: heavy, dull, no ring
    out = []
    for i, k in enumerate((1, 2, 3, 5, 7, 8, 15)):
        s = stone(k, rate=.62 + .03 * (i % 3), top=1900, sec=.2)[0]
        out.append(mix(s, (thump(72 + 3 * i, 40, .22), .002, -1), (deck(i), .004, -6), (peak(hp(stone(k, rate=1.1, top=6000, sec=.03)[0], 1500)), 0, -17)))
    return out
@sound("cargo", -13, kind=(.6, 3, 50, 1500))
def marble_fall():                                 # the whole of it goes over: stone on planks or ground, and everything jumps
    w = ev("G24_10_", 3, 4, 5, most=.5); rub = ev(BRICK, 1, 5, 9, tail=.2); out = []
    for i in range(3):
        a = stone((16, 20, 24)[i], rate=.5, top=3000, sec=.5)[0]; b = stone((2, 9, 5)[i], rate=.66, top=2400, sec=.3)[0]
        out.append(end(mix(a, (thump(56 + 3 * i, 27, .6), 0, 1), (peak(lp(w[i], 1500)), .004, -5), (b, .27 + .04 * i, -7), (thump(70, 38, .3), .27 + .04 * i, -6),
                           (peak(lp(short(rub[i], 1.1, .7), 3500)), .1, -13), (peak(lp(ev("Rattling_chains", (2, 4, 8)[i])[0], 4500)), .16, -19))))
    return out
@sound("cargo", -14, kind=(.2, 1.2, 800, 9000))
def marble_crack():                                # the one bright thing: a snap, and the crack running on through the stone
    out = []
    for i in range(4):
        y = mix(snap(i), (ticks(.34 + .05 * i, 40 + i), .02, -10), (peak(lp(stone((3, 5, 8, 2)[i], rate=.8, top=1500, sec=.12)[0], 1500)), .004, -11))
        out.append(room(y, .22, -19, 5000, i))
    return out
@sound("cargo", -13, kind=(.5, 2.4, 150, 5000))
def marble_break():                                # a piece snaps off, lands in the sand, and its chips skitter after it
    chips = [peak(hp(short(x, .08, .05), 900)) for x in ev(BRICK, 3, 7, 12, 15, 16, 17, tail=.04)]; bag = ev("R28_56", 5, 8, 9); out = []
    for i in range(3):
        r = rng(70 + i); at = .27 + .03 * i; p = [(snap(i + 1, .86), 0, 0), (ticks(.2, 50 + i, 34, .8), .015, -9), (stone((7, 15, 1)[i], rate=.7, top=2000, sec=.16)[0], .003, -5),
             (thump(84 - 4 * i, 44, .24), at, -3), (peak(lp(short(bag[i], .4, .3), 900)), at, -4), (peak(lp(stone((8, 3, 9)[i], rate=.75, top=1400, sec=.12)[0], 1400)), at, -9)]
        t = at + .08
        for k in range(7): p.append((pitch(chips[r.integers(len(chips))], r.uniform(.9, 1.5)), t, -13 - 2.2 * k + r.uniform(-2, 2))); t += r.uniform(.05, .16)
        out.append(end(mix(*p)))
    return out
@sound("cargo", -26, loop=True)
def marble_scrape():                               # it walks across the planks: stone grinding on wood, and the grit under it
    w = raw("R18_47"); w = lp(steady(pitch(w[int(.3 * SR):int(8.6 * SR)], .7), .5), 1800); w /= np.sqrt((w ** 2).mean())
    g = raw("G43_08"); g = bp(steady(g[int(13 * SR):int(23 * SR)], .5), 120, 3200); g /= np.sqrt((g ** 2).mean())
    a = strewn(w, 9, 3, (.7, 1.6)); b = strewn(g, 9, 4, (.5, 1.2)); n = min(len(a), len(b)); y = unit_(a[:n] + b[:n] * db(-5))
    j = lp(rng(8).standard_normal(n), 11, 2); j = np.fft.irfft(np.fft.rfft(j) * (np.fft.rfftfreq(n, 1 / SR) > 1.5), n); j /= np.abs(j).max()        # it sticks and slips: it grinds a hand's width, and waits (and joins up with itself)
    tock = [mix(s_, (thump(80 + 5 * i, 45, .14), 0, -3)) for i, s_ in enumerate(stone(1, 3, 7, 15, rate=.62, top=1500, sec=.12))]      # its plinth's edge over the gaps between planks
    return bell(lp(y, 1300) * np.clip(j * 2.4 - .3, 0, 1) ** 2 * 2.5, 130, 4, .8) * slow(n, 5, 2, 3, 7, 11) + unit_(scatter(n / SR, tock, 1.7, 6, -9, 0, .08)[:n]) * .55
def unit_(x): return x / (np.sqrt((x ** 2).mean()) + 1e-12)
@sound("things", -26, kind=(.05, .5, 80, 2500))
def stone_soft(): return [mix(peak(lp(short(pitch(x, .8), .16, .1), 2600)), (thump(120, 70, .08), 0, -6)) for x in ev(BRICK, 3, 12, 16, 17, tail=.06)]
@sound("things", -19, kind=(.08, .7, 80, 3000))
def stone_hard(): return [mix(s, (thump(88 + 4 * i, 48, .18), 0, -5)) for i, s in enumerate(stone(2, 5, 9, 20, rate=.85, top=4500, sec=.28))]

# ---------------------------------------------------------------- rope
def fibres(a, b, rate=1.):
    """A stretch of rope working (seconds in the recording): cleaned of the water round the boat."""
    x = clean(raw(CREAK)[int(a * SR):int(b * SR)], noise_of(CREAK, 8.5, 10.2), 14); return bp(pitch(x, rate), 140, 5200)
def rub(k, rate=1., sec=.2): return peak(lp(short(pitch(ev("R26_10", k)[0], rate), sec, sec * .6), 5000))      # cloth, for a hand along the rope
@sound("cargo", -26, kind=(.25, 1.1, 500, 2500))
def rope_creak():                                  # under load it stretches, strand by strand: a narrow creak (600 Hz to 2 kHz) that rises
    out = []
    for i, (a, b, r) in enumerate(((1.3, 1.85, .8), (1.9, 2.6, .74), (2.65, 3.45, .86), (4.05, 4.6, .7), (4.65, 5.3, .8), (5.3, 5.98, .9), (2.2, 2.75, .66))):
        x = fibres(a, b, r * .9); x = np.interp(np.cumsum(np.linspace(.88, 1.22, int(len(x) / 1.05))), np.arange(len(x)), x, right=0)      # it climbs as it tightens: nothing else on the truck does
        x = bell(bp(x, 600, 2100, 3), 1100, 4, 1.2); n = len(x); out.append(peak(x * env(n, (0, 0), (.04, 1), (n / SR * .6, .8), (n / SR, 0))))
    return out
@sound("cargo", -24, kind=(.15, .8, 150, 3500))
def rope_slip():                                   # a hand's width through the knot at once, and the knot fetches up
    out = []
    for i, (a, k) in enumerate(((1.4, 5), (2.3, 9), (4.2, 15), (5.0, 7))):
        z = fibres(a, a + .5, 2.3 + .2 * i)[:int(.17 * SR)]; z = z * np.linspace(.5, 1, len(z)) ** 2
        out.append(mix((peak(fade(z, .005, .02)), 0, 0), (rub((6, 8, 4, 11)[i], 1.3, .17), 0, -7), (peak(lp(short(ev("R19_09", k)[0], .12, .08), 1300)), .17, -2), (thump(115, 70, .09), .17, -6)))
    return out
@sound("cargo", -20, kind=(.3, 1.2, 150, 3500))
def rope_off():                                    # it lets go: the last strands, the end through the air, its slap on the planks
    out = []; w = whoosh((2, 3, 8), 1.45, .16)
    for i in range(3):
        z = fibres((1.6, 2.9, 4.4)[i], (1.6, 2.9, 4.4)[i] + .3, 1.6)[:int(.1 * SR)]; hit = short(ev("R22_35", (1, 3, 9)[i])[0], .1, .07)
        out.append(mix((peak(fade(z, .003, .02)), 0, -6), (peak(lp(w[i], 5500)), .07, -2), (peak(hp(hit, 250)), .07 + .2, 0), (rub((5, 8, 4)[i], 1.5, .1), .07 + .2, -6), (thump(130, 80, .07), .27, -8)))
    return out
@sound("cargo", -24, kind=(.8, 2.6, 150, 3500))
def rope_tie():                                    # hand over hand until it is taut, a creak, the cinch
    out = []
    for i in range(3):
        p = [(rub((4, 5, 8, 11)[(i + j) % 4], 1.1 + .08 * j, .22), .3 * j + .02 * i * j, -5 + 1.5 * j) for j in range(3)]
        c = fibres((1.9, 4.05, 2.65)[i], (1.9, 4.05, 2.65)[i] + .55, .95); at = .92 + .04 * i
        out.append(end(mix(*p, (peak(fade(c, .03, .15)), at - .25, -3), (peak(lp(short(ev("R17_26", (0, 3, 6)[i])[0], .1, .06), 3000)), at + .32, -4), (thump(105, 65, .1), at + .32, -7))))
    return out
