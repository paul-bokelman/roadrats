"""Makes every game sound from the raw recordings and from scratch: build.py [group or id ...] (nothing: all).
A sound is a function below: its group, how loud it plays (see docs/SOUND.md), and what it returns: one array or several
takes. Files: godot/audio/sounds/<group>/<id>.ogg or <id>_1.ogg, <id>_2.ogg..."""
import json, os, sys
from multiprocessing import Pool
import soundfile as sf
from recipe import *


# ---------------------------------------------------------------- truck
SIX = "R16_56"                                     # one old truck, sputtering, at idle, pulling and strained
POP = "R03_12"                                     # an antique that sputters and backfires
WEAK = np.array([1, .8, 1.1, .3, 1.05, .7])        # six cylinders, and the fourth is tired
rms = lambda x: np.sqrt((x ** 2).mean()) + 1e-12
def firing(n, hz, seed, lope=.3, miss=0.):
    """When each cylinder fires and how hard: (samples, strengths). lope: how much the tired one is felt; miss: stumbles a
    second, each a firing or two that doesn't come, and two hard ones after it."""
    r = rng(seed); at, amp = [], []; i = 0; t = 0.; skip = 0; kick = 0
    while t < n / SR:
        a = 1 + lope * (WEAK[i % 6] - 1) + r.normal(0, .07); drags = skip or kick
        if skip: a *= .12; skip -= 1; kick = 0 if skip else 2
        elif kick: a *= 1.35; kick -= 1
        elif r.random() < miss / hz: skip = int(r.integers(1, 3))
        at.append(int(t * SR)); amp.append(max(a, 0.)); i += 1; t += (1 + r.normal(0, .012) + (.08 if drags else 0)) / hz
    return np.array(at), np.array(amp)
def exhaust(n, at, amp, seed, dark=170):
    """Each firing as it comes out of the pipe: the weight the old recording has lost."""
    r = rng(seed); m = int(.09 * SR); y = np.zeros(n + m); t = np.arange(m) / SR
    p = np.sin(2 * np.pi * 62 * t) * np.exp(-t * 55) + .5 * np.sin(2 * np.pi * 118 * t) * np.exp(-t * 80) + .22 * np.sin(2 * np.pi * 203 * t) * np.exp(-t * 120)
    for k, a in zip(at, amp): y[k:k + m] += (p * r.uniform(.9, 1.1) + lp(r.standard_normal(m), 900, 1) * np.exp(-t * 180) * .5) * a
    return lp(y[:n], dark)
def engine(a, b, guide, hz, sec, weight, seed, top=6500, grit=1.2, lope=.3, miss=0., wheeze=None, drift=.025, tilt=0.):
    """The old recording held at one speed, the exhaust under it, and both working as hard as each cylinder does. Then the
    tape drifts and the whistles are taken out: it fires, it doesn't hum."""
    x, _ = straighten(clean(raw(SIX)[int(a * SR):int(b * SR)], raw(SIX)[int(.35 * SR):int(.6 * SR)] * .5, 8), guide, hz)
    x = shelf(lp(hp(steady(x), 45), top), 280, tilt); x /= rms(x); n = len(x); at, amp = firing(n, hz, seed, lope, miss); e = exhaust(n, at, amp, seed); e /= rms(e)
    x = x * (.3 + .7 * np.interp(np.arange(n), at, amp))
    if wheeze is not None:                         # the breath it draws for every firing, when it is asked for too much
        w = bp(np.resize(hiss(n / SR + .1, seed + 9, -3), n), 170, 450); g = np.zeros(n); g[at[at < n]] = amp[at < n]
        puff = signal.fftconvolve(g, np.hanning(int(SR / hz * 1.7)))[:n]; gasp = .1 + .9 * (.5 + .5 * np.sin(2 * np.pi * 4.3 * np.arange(n) / SR + 2 * slow(n, seed + 1, 1, 1, 2))) ** 2      # and it gasps, four times a second
        x = x + w / rms(w) * (.45 + puff / puff.max()) * gasp * db(wheeze) * slow(n, seed, 2.5, 1, 2, 3)
    return detone(wander(loop(drive((x + e * db(weight)) * .22, grit), sec, .6), drift, seed))
@sound("truck", -34, loop=True)
def engine_idle(): return engine(49, 54.2, [(0, 47), (5, 47)], 33, 6.6, 3, 1, 5000, lope=1., miss=.75)       # 660 a minute, and it lopes
@sound("truck", -32, loop=True)
def engine_low(): return engine(10.5, 18, [(0, 58), (6, 74), (7.5, 72)], 70, 5.6, 3, 2, lope=.6, miss=.25, tilt=-4)   # 1400
@sound("truck", -31.5, loop=True)
def engine_mid(): return engine(61, 74, [(0, 112), (8, 116), (13, 117)], 105, 8, 3, 3, lope=.4, wheeze=-12, tilt=-8)  # 2100
@sound("truck", -29, loop=True)
def engine_high(): return bell(engine(61, 74, [(0, 112), (8, 116), (13, 117)], 140, 7, 6, 4, 6000, 2.2, lope=.3, wheeze=2, tilt=-19), 240, 2)   # 2800: it wheezes
@sound("truck", -37, loop=True)
def engine_coast():                                # foot off: nothing pulls, the pipe burbles and pops as it likes
    x, _ = straighten(raw(SIX)[int(61 * SR):int(74 * SR)], [(0, 112), (8, 116), (13, 117)], 85); x = lp(steady(x), 700); n = len(x); r = rng(6)
    at = np.sort(r.integers(0, n - 1, int(n / SR * 6))); e = exhaust(n, at, r.uniform(.25, 1, len(at)) ** 2, 6, 260)
    return detone(wander(loop(x / rms(x) + e / rms(e) * .8, 7, .6), .03, 6), 120, 5)
def pops(*which, most=.3): return [peak(lp(x, 3800)) for x in ev(POP, *which, most=most, tail=.08)]
@sound("truck", -15, kind=(.25, 1.8, 60, 1800))
def engine_backfire():                             # off the throttle after pulling hard: the charge goes off in the pipe
    out = []; p = pops(5, 12, 20, 24, 3, 9, 16, most=.1)
    for i, after in enumerate(((), (.21, .34), (.17,), (.19, .3, .52))):
        r = rng(40 + i); n = int(.5 * SR); t = np.arange(n) / SR; crack = lp(r.standard_normal(n), 2600, 1) * np.exp(-t * 160) + lp(r.standard_normal(n), 420, 2) * np.exp(-t * 26) * 2.5
        pipe = ring([168 + 9 * i, 371 + 14 * i, 612, 930], [.22, .16, .1, .06], [0, -5, -9, -14], .5, i) * (1 - np.exp(-t * 400))
        parts = [(peak(crack), 0, -2), (peak(pipe), .004, -8), (p[i], .002, -9), (thump(88 + 6 * i, 38, .3), 0, 0), (thump(132, 96, .2), .012, -6)]
        for k, at in enumerate(after): parts += [(pitch(p[4 + (i + k) % 3], 1.15 + .1 * k), at + r.uniform(0, .03), -12 - 3 * k), (thump(120, 70, .08), at, -14)]
        out.append(room(mix(*parts), .45, -17, 1600, i))
    return out
def churn(which, rate=1.): return [pitch(x, rate) for x in ev("week_battery", *which, tail=.05)]
def catch(): x = raw(SIX)[int(9.05 * SR):int(12.6 * SR)]; return fade(hp(x, 40) * env(len(x), (0, 1), (.7, 1), (1.6, .6), (3.4, .28)), .01, .8)
def cranked(which, rates, last):
    y = np.zeros(0)
    for i, (w, r) in enumerate(zip(which, rates)): c = churn([w], r)[0]; y = mix(y, (c, max(0, len(y) / SR - .02), 0)) if len(y) else c
    return mix(peak(y), (last, len(y) / SR - .08, 0)) if last is not None else peak(y)
@sound("truck", -19)
def engine_start():
    c = peak(mix(catch(), (thump(75, 40, .5), .03, -14)))
    return [cranked(w, r, c * g) for w, r, g in (((0, 1, 2), (.92, .95, 1.02), 1), ((3, 5), (.9, .98), .95), ((8, 9, 10, 11), (.88, .9, .95, 1.03), 1))]
@sound("truck", -21)
def engine_fail(): return [cranked(w, r, None) for w, r in (((0, 1, 2, 3), (.95, .9, .82, .7)), ((5, 7, 8), (.92, .86, .74)), ((9, 10, 12, 13, 14), (.9, .92, .86, .78, .62)))]
@sound("truck", -30)
def engine_stop():                                 # runs down, shakes, is still
    x = clean(raw("G14_16")[int(38.2 * SR):int(42.6 * SR)], noise_of("G14_16", 2.0, 3.0), 14); x = lp(pitch(x, .8), 4000) * env(int(len(x) / .8) + 1, (0, 1), (2.2, .8), (3.6, .1), (5, 0))[:len(pitch(x, .8))]
    k = ev("R16_35", 1)[0]
    return [end(mix(peak(x[int(o * SR):]), (lp(peak(k), 1800), at, -14))) for o, at in ((.3, 1.7),)]
@sound("truck", -20, kind=(.6, 2.4, 60, 1800))
def engine_cough():                                # nearly dry: it spits three times, misses for a moment (the game holds the engine down there), and catches with a sputter
    out = []; p = pops(2, 6, 13, 18, 25, most=.22)
    for i, (gap, back) in enumerate(((.28, .5), (.36, .42), (.22, .6), (.4, .5))):
        r = rng(50 + i); n = int((.4 + gap + back + .12) * SR); t1 = np.cumsum(1 / np.linspace(30, 11, 8)); t1 = t1[t1 < .4]
        t2 = .4 + gap + np.cumsum(1 / np.linspace(15, 38, int(back * 26))); t2 = t2[t2 < n / SR - .1]          # dying, then catching
        amp = np.concatenate([np.linspace(1, .35, len(t1)), np.linspace(.5, 1.2, len(t2)) * r.uniform(.6, 1.1, len(t2))])
        e = exhaust(n, (np.concatenate([t1, t2]) * SR).astype(int), amp, 50 + i, 300); m = int((gap + .08) * SR)
        suck = bp(hiss(gap + .1, i), 180, 700)[:m] * np.linspace(0, 1, m) ** 2; suck[-400:] *= np.linspace(1, 0, 400)
        sputter = [(pitch(p[(i + j) % 5], .85 + .1 * j), .4 + gap + j * r.uniform(.09, .15), -10 - 2 * j) for j in range(2 + i % 2)]
        spit = [(peak(bell(bp(hiss(.1, 70 + i + j), 350, 1700), 760 - 40 * j, 7, 2) * np.exp(-np.arange(int(.1 * SR)) / SR * (34 + 6 * j))), t1[j * 2] if j * 2 < len(t1) else .3, -3 - 2 * j) for j in range(3)]   # it spits back through the carburettor: that is what tells it from the engine
        out.append(fade(mix((peak(e), 0, 0), *spit, (peak(suck), .34, -15), *sputter), .005, .2))
    return out
@sound("truck", -25)
def gear_shift(): return each(ev("gear_shift_lever", 3, 5, 9, 11, tail=.15), lambda x: mix(peak(lp(x, 5500)), (thump(95, 60, .12), .02, -9)))
@sound("truck", -22)
def gear_grind(): return each(ev("Gearshift_Grind", 10, 12, 19, most=.75), lambda x: short(lp(x, 5500), .8, .15))
@sound("truck", -26)
def handbrake_on():
    c = ev("G27_01", 2, tail=0)[0]; r = short(c, .9); return [mix(peak(lp(pitch(r, k), 6000)), (thump(110, 70, .1), .45 / k, -8)) for k in (1.6, 1.8)]
@sound("truck", -27)
def handbrake_off(): x = ev("R15_06", 2) + ev("MECHLock", 8); return [mix(peak(lp(pitch(s, .8), 3500)), (thump(90, 55, .12), .01, -4)) for s in x]
@sound("truck", -27)
def brake_squeal():
    out = []
    for p, a, b, r in (("G13_37", 9.15, 10.4, .9), ("R16_30", 3.5, 4.8, .62), ("R16_30", 5.2, 6.6, .7)): x = pitch(clean(cut(p, a, b), noise_of(p), 10), r); x = mix(x, (pitch(x, 1.31), .03, -6), (pitch(x, .77)[:len(x)], 0, -9)); out.append(fade(lp(hp(x, 250), 5500), .1, .3))   # a drum sings with more than one voice
    return out
HORN = "G37_03"                                    # one steady 1951 horn; a second one, a third higher, beside it
def horn_raw(a, b): x = pitch(raw(HORN)[int(a * SR):int(b * SR)], .84); x = mix(x, (pitch(x, 1.26), 0, -6))[:int((b - a) / .84 / 1.27 * SR)]; return lp(hp(x, 120), 5500)
@sound("truck", -18, loop=True)
def horn(): return loop(steady(horn_raw(5, 11), .4), 2, .4)
@sound("truck", -18)
def horn_tap():
    out = []
    for a, l in ((12, .22), (15, .38), (18, .7)): x = horn_raw(a, a + 2)[:int(l * SR)]; k = 1 - .12 * np.exp(-np.arange(len(x)) / SR * 45); x = np.interp(np.cumsum(k), np.arange(len(x)), x, right=0); out.append(fade(x, .012, .06))
    return out
@sound("truck", -21)
def truck_door_close(): return body([ev("R03_15", 5)[0], ev("R03_20", 19)[0], ev("G31_44", 1)[0]], 95, 50, .22, -5)
@sound("truck", -27)
def truck_door_open(): return each([ev("R03_15", 1)[0], ev("R03_20", 10, more=.35)[0], ev("G31_44", 3)[0]], lambda x: lp(x, 7000))
@sound("truck", -27)
def wood_creak(): return each(ev("R22_45", 9, 10, 13, 15, 17, 12, 22), lambda x: lp(x, 5000))
@sound("truck", -24)
def body_knock():                                  # a bump goes through the wooden body
    h = distinct(ev("R22_35", 0, 1, 2, 11, 12, 23, 25, 38)); return [mix(peak(lp(pitch(x, .72), 3200)), (thump(82, 48, .2), 0, -4)) for x in h]
@sound("truck", -25)
def load_slide(): return each([ev("R18_47", 0)[0]] + ev("R26_07", 2, 3, 11), lambda x: lp(end(x), 4500))
@sound("truck", -30, loop=True)
def water_pour(): x = steady(raw("R16_26")[int(13.3 * SR):int(15.4 * SR)], .5); return loop(lp(hp(x, 150), 6000), 1.5, .4)
@sound("truck", -30)
def metal_tick():                                  # hot metal cooling
    r = rng(5); out = []
    for i in range(7): f = r.uniform(1700, 3300); out.append(fade(ring([f, f * 1.51, f * 2.36, f * .47], [.05, .035, .02, .06], [0, -5, -11, -9], .14, i), .0005, .03))
    return out
@sound("truck", -13)
def truck_crash():
    m = ev("Car_crash_no_motor", 0, 1, tail=.4); l = ev("Large_hard_metal", 0, tail=.3)[0]; w = ev("R25_09", 7, 13)
    return [end(mix(peak(lp(a, 6500)), (peak(lp(b, 5000)), .03, -5), (thump(66, 30, .5), 0, 0))) for a, b in ((m[0], w[0]), (m[1], w[1]), (l, w[0]))]

@sound("truck", -23, kind=(.12, .7, 60, 1200))
def susp_thump():                                  # one wheel takes a hit: the leaf spring's thud, and a squeak or a clack out of its shackle
    sq = ev("R16_29", 1, 4, 6, 7, gate=0, most=.14); cl = ev("MECHClik", 3, 5, 7); m = ev("R16_35", 1)[0]; out = []
    for i in range(7):
        after = peak(lp(short(pitch(sq[i // 2], .8 + .1 * (i % 2)), .12, .08), 4500)) if i % 2 == 0 else peak(lp(short(pitch(cl[i // 2], .7), .08, .05), 3500))
        out.append(mix((thump(76 + 7 * i, 44 + 2 * i, .17), 0, 0), (peak(lp(short(pitch(m, .7 + .04 * i), .16, .1), 1100)), .003, -7), (after, .06 + .01 * (i % 3), -15 if i % 2 == 0 else -12)))
    return out
@sound("truck", -15, kind=(.6, 2.4, 50, 1500))
def susp_land():                                   # down after air: front, then rear, the springs bottom out, and everything aboard jumps
    w = ev("R25_09", 7, 13); spring = raw("G39_10"); rat = ev("R22_02", 4, 5, 11, 17, tail=.2); out = []
    for i in range(4):
        gap = .11 + .03 * i; sp = fade(lp(pitch(spring[int((18.5 + 1.7 * i) * SR):][:int(.5 * SR)], .7), 3000), .005, .3)
        out.append(end(mix((thump(62 + 2 * i, 30, .4), 0, 0), (thump(58 + 2 * i, 28, .45), gap, -1), (peak(lp(short(w[i % 2], .5, .3), 1400)), 0, -8), (peak(sp), gap, -12), (peak(lp(short(rat[i], .7, .5), 5000)), gap + .1, -10))))
    return out
def stickslip(sec, f0, f1, seed, res=(138, 252, 407)):
    """Something heavy rubbing in jerks: every slip rings what it is made of."""
    n = int(sec * SR); r = rng(seed); m = int(.05 * SR); y = np.zeros(n + m); t = 0.; tt = np.arange(m) / SR
    p = sum(np.sin(2 * np.pi * f * r.uniform(.95, 1.05) * tt) * np.exp(-tt * (55 + f * .25)) / (1 + i) for i, f in enumerate(res))
    while t < sec: y[int(t * SR):int(t * SR) + m] += p * r.uniform(.5, 1); t += (1 + abs(r.normal(0, .18))) / (f0 + (f1 - f0) * t / sec)
    return y[:n]
@sound("truck", -26, kind=(.4, 1.8, 60, 900))
def frame_groan():                                 # the steel frame twisting over uneven ground: it rubs in jerks, and sings a little above them
    out = []
    for i, (p, a, l, r) in enumerate((("R16_30", 3.6, .36, .32), ("R16_30", 5.0, .3, .36), ("R16_30", 4.2, .4, .3), ("R15_22", 1.7, .34, .36), ("R15_22", 2.8, .38, .33), ("R15_22", 8.0, .28, .36))):
        y = lp(hp(pitch(raw(p)[int(a * SR):int((a + l) * SR)], r), 45), 800, 3); n = len(y) / SR; up = i % 2 == 0
        g = lp(stickslip(n, 30 if up else 52, 52 if up else 26, 70 + i, (126 + 9 * i, 240 + 14 * i, 395)), 650)[:len(y)]
        out.append(room((peak(g) + peak(y) * db(-10)) * env(len(y), (0, 0), (.12, 1), (n - .4, .8), (n, 0)), .5, -15, 1200))
    return out
# ---------------------------------------------------------------- trailer
@sound("trailer", -22)
def hitch_clank():
    a = ev("R26_14", 1, 3, 12); b = ev("R16_35", 1); c = ev("R27_37", 5)
    return [mix(peak(lp(pitch(x, .75), 4500)), (thump(80, 45, .2), 0, -5)) for x in a + b + c]
@sound("trailer", -18)
def hitch_off(): k = ev("Hitting_chain", 5, 8); m = ev("R26_14", 1, 24); return [end(mix(peak(lp(pitch(m[i], .7), 4000)), (peak(lp(k[i], 6500)), .1, -9), (thump(75, 36, .35), 0, -2))) for i in range(2)]
@sound("trailer", -20)
def hitch_on(): m = ev("R26_14", 9)[0]; j = ev("R16_35", 1)[0]; return [mix(peak(lp(pitch(j, .8), 4000)), (peak(lp(m, 4500)), .13, -4), (thump(85, 45, .22), .13, -3))]
@sound("trailer", -38, loop=True, kind=(15, 40, 50, 1200))
def trailer_rattle():                              # it is heard for the whole drive: the box's low drum, a board that knocks, the hitch's clunk; never twice the same way, and air between
    sec = 24; low = ring_noise(sec, 31, -5, (45, -6), (95, 0), (210, -5), (480, -20), (1500, -40)); n = len(low); r = rng(17)
    board = [knock(pitch(x, .75), 700, .012, -14, .14) for x in ev("R22_35", 0, 2, 11, 12)]; hitch = [mix(knock(pitch(q, .55), 500, .012, -16, .25), (thump(70 + 5 * i, 44, .15), 0, -4)) for i, q in enumerate(ev("R26_14", 1, 3))]
    at = np.cumsum(r.uniform(.35, 1.5, 40)); at = at[at < sec - .5]; ht = np.cumsum(r.uniform(1.6, 4.2, 12)); ht = ht[ht < sec - .5]
    return low / rms(low) * .5 * slow(n, 6, 3, 1, 2, 3) + laid(sec, board, at, 18, -8, .08)[:n] * 1.6 + laid(sec, hitch, ht, 19, -5, .06)[:n] * 1.8
@sound("trailer", -26)
def trailer_creak(): return each(ev("G52_16", 5, 9) + ev("R22_45", 24, 28, 36), lambda x: lp(pitch(x, .8), 4500))
@sound("trailer", -31)
def chain_swing(): return each(ev("Rattling_chains", 2, 4, 8, 12, 9), lambda x: lp(pitch(x, .6), 5500))
# ---------------------------------------------------------------- road (loops are at 15 m/s; the game moves pitch and level with speed)
def knock(x, body=900, click=.02, bright=-8, sec=.2):
    """A knock that leaves the voices alone: its body under `body` Hz, its top only as a click `click` seconds long."""
    x = peak(short(x, sec, sec * .5)); a = max(0, int(np.argmax(np.abs(x))) - int(.002 * SR)); c = hp(x, 1800)[a:a + int(click * SR)]
    return mix(lp(x, body, 2), (peak(c * np.exp(-np.arange(len(c)) / SR / (click / 4))), a / SR, bright))
TICK = lambda *which: [peak(hp(short(x, .02, .012), 2500)) for x in ev("R27_41", *which, gate=0)]      # a nut, a buckle: one bright grain
def laid(sec, clips, times, seed, lo=-6, spread=.08, shake=.02):
    """Sounds at these seconds of a stretch that joins up with itself, never the same one twice running."""
    n = int(sec * SR); y = np.zeros(n); r = rng(seed); last = -1
    for at in times:
        i = int(r.integers(len(clips))); i = (i + 1) % len(clips) if i == last else i; last = i
        c = pitch(clips[i], 1 + r.uniform(-spread, spread)) * db(r.uniform(lo, 0)); k = int((at + r.normal(0, shake)) * SR) % n
        y[(k + np.arange(len(c))) % n] += c
    return y
def held(pat, a, b, top=7000, low=120, rate=1.): return lp(hp(steady(pitch(raw(pat)[int(a * SR):int(b * SR)], rate), .8), low), top)
@sound("road", -38, loop=True, kind=(8, 40, 40, 500))
def tyres_road():                                  # tar: a low hum of rubber, and a joint in the road now and then (front axle, back axle)
    x = ring_noise(12, 11, -5, (40, -6), (70, 0), (160, -2), (300, -10), (700, -22), (2500, -38), (8000, -50)); n = len(x); t = np.arange(n) / SR
    y = x * (1 + .12 * np.sin(2 * np.pi * 52 * t)) * slow(n, 2, 2, 1, 2, 3)
    return y + laid(12, [thump(74, 48, .12), thump(68, 44, .14)], [1.4, 1.63, 5.2, 5.43, 9.9, 10.13], 12, -3, .04, 0) * .22
def grit(seed, rate, sec=8): s = ev("R11_01", 3, 5, 7, 9, 11, 13, 15, gate=20, tail=.03); return scatter(sec, [peak(short(x, .09, .04)) for x in s], rate, seed, -18, 0, .3)
@sound("road", -35, loop=True, kind=(8, 40, 50, 900))
def tyres_dirt():                                  # packed dirt: a low rumble, grains under the tread, a stone against the floor now and then
    x = ring_noise(12, 12, -5, (40, -5), (80, 0), (200, -3), (420, -12), (1000, -24), (4000, -38)); n = len(x); g = lp(grit(3, 6, 12), 6000)
    ping = [peak(hp(short(pitch(q, 1.2), .12, .08), 500)) for q in ev("R15_07", 2, 6, 9)]
    return x * slow(n, 7, 2.5, 1, 2, 3, 5) + g / rms(g) * .1 * db(-11) + laid(12, ping, [2.9, 7.3, 10.6], 13, -6, .1, .3) * .1
@sound("road", -37, loop=True, kind=(8, 40, 50, 900))
def tyres_sand():                                  # firm sand: a soft low hush
    x = ring_noise(12, 13, -5, (40, -9), (100, -3), (250, 0), (500, -6), (1200, -15), (4000, -26), (9000, -38)); n = len(x)
    d = strewn(held("R23_18", .05, 9.4, 3000, 200, .8), 12, 25); return x * slow(n, 9, 2.5, 1, 2, 3) + d / rms(d) * .1 * db(-13) * slow(n, 5, 3, 1, 2)   # (grains really moving)
@sound("road", -34, loop=True, kind=(8, 40, 50, 1200))
def tyres_soft():                                  # soft sand: the tyres dig, and drag it along in slow surges
    x = ring_noise(12, 14, -5, (40, -3), (90, 0), (250, -3), (600, -9), (1500, -15), (5000, -25), (9000, -36)); n = len(x)
    d = strewn(held("R23_18", .05, 9.4, 4500, 150, .7), 12, 15); return x * slow(n, 3, 4.5, 1, 2, 3) + d / rms(d) * .1 * db(-9) * slow(n, 4, 4, 1, 2)
@sound("road", -29, loop=True, kind=(6, 30, 50, 1500))
def tyres_washboard():                             # corrugations: fourteen thuds a second, the body's boards knocking with them, one loose thing ticking
    sec = 8; r = rng(16); at = np.cumsum(r.normal(1 / 14, .008, 112)); at = at * sec / (at[-1] + 1 / 14)
    wood = [peak(lp(short(pitch(x, .7), .07, .04), 900)) for x in ev("R22_35", 0, 1, 2, 11)]
    y = laid(sec, [thump(84 + 6 * i, 50, .07) for i in range(4)], at, 17, -5, .05, 0) + laid(sec, wood, at[::2], 18, -8, .08, .004) * .5
    return (y + laid(sec, TICK(2, 5, 11, 15), at[1::5], 19, -8, .15, .01) * db(-17)) * slow(len(y), 6, 2.5, 1, 2, 3, 5)
@sound("road", -31, loop=True, kind=(6, 30, 50, 1500))
def tyres_rock():                                  # a rock field: the tyres drum low, and stones knock and pop out from under them one at a time
    sec = 10; x = ring_noise(sec, 20, -5, (40, -4), (80, 0), (200, -3), (450, -14), (1200, -30), (4000, -46)); n = len(x); r = rng(21)
    rock = [knock(q, 1000, .02, -8, .12) for q in ev("Falling_rock", 0, 1, 2, 5, 9, 12, 13, gate=0)]; nut = [peak(hp(short(q, .03, .02), 1500)) for q in ev("R21_39", 0, 5, 7, 9, 17, 18)]
    kn = [thump(f, 52, .12) for f in (78, 92, 104, 118)]
    return x * slow(n, 8, 3, 1, 2, 3) + (scatter(sec, rock, 2.6, 22, -12, 0, .2) * .55 + scatter(sec, nut, 1.2, 23, -14, -3, .25) * .2 + laid(sec, kn, np.sort(r.uniform(0, sec, 26)), 24, -9, .08, 0) * .8) * .42
@sound("road", -29, loop=True)
def tyres_planks():                                # the rickety bridge: every plank speaks
    h = [peak(short(lp(pitch(x, .62), 2200), .22, .12)) for x in ev("R22_35", 0, 1, 2, 3, 4, 9, 10, 12)]; r = rng(21); n = 6 * SR; y = np.zeros(n)
    for i in range(48):
        c = h[r.integers(len(h))] * db(r.uniform(-7, 0)); c = pitch(c, r.uniform(.9, 1.12)); k = int((i + r.normal(0, .1)) * n / 48)
        y[(k + np.arange(len(c))) % n] += c
        if i % 5 == 0: q = thump(70, 45, .16) * .5; y[(k + np.arange(len(q))) % n] += q
    c = scatter(6, [peak(lp(x, 3500)) for x in ev("G52_16", 5, 9, 12)], 1, 5, -16, -9); return y + c
@sound("road", -30, loop=True)
def tyres_skid(): x = raw("Car_skid_on_dirt")[int(1 * SR):int(5 * SR)]; return loop(lp(steady(x, .5), 5500), 2.6, .5)
@sound("road", -27)
def gravel_spit(): return each(ev("Falling_rock", 2, 10, 13), lambda x: short(hp(x, 200), .7, .2))
@sound("road", -24)
def bridge_groan():                                # a ship's timbers, larger
    x = raw("G27_11"); out = []
    for a, b in ((22.7, 25.4), (30.2, 32.9), (48.5, 51.2)):
        y = lp(hp(pitch(clean(x[int(a * SR):int(b * SR)], noise_of("G27_11", 5.8, 7.0), 12), .6), 45), 1500); n = len(y) / SR
        out.append(bell(y, 130, 5, .8) * env(len(y), (0, 0), (.25, 1), (n - 1.6, .8), (n, 0)))
    return out
# ---------------------------------------------------------------- parts: what is loose rattles, what comes off clangs, what goes back on clunks
@sound("parts", -30, loop=True, kind=(6, 30, 60, 1500))
def rattle_wheel():                                # a wheel working loose: once a turn the hub knocks, the lugs answer, one nut ticks. Then air
    hub = [mix(knock(pitch(x, .7), 420, .012, -16, .2), (thump(92 + 5 * i, 58, .12), 0, -3)) for i, x in enumerate(ev("R16_35", 1) + ev("R26_14", 1, 3))]
    lug = [knock(pitch(x, 1.05), 520, .015, -12, .12) for x in ev("R26_14", 3, 12, 1)]; turns = np.arange(20) * 8 / 20
    return laid(8, hub, turns, 31, -3, .04, .008) + laid(8, lug, turns + .12, 32, -6, .04, .012) * .6 + laid(8, TICK(2, 5, 11, 15), turns + .21, 33, -6, .1, .01) * db(-8)
@sound("parts", -30, loop=True, kind=(6, 30, 100, 2500))
def rattle_door():                                 # banging in its latch: tinny double knocks, and the window buzzes in its frame after each
    k = [knock(pitch(x, .85), 1100, .02, -8, .16) for x in ev("R15_07", 2, 6, 9, 11)]; r = rng(34); at = np.cumsum(r.uniform(.3, .9, 22)); at = at[at < 9.5]
    y = laid(10, k, at, 35, -6, .06) + laid(10, k, at + r.uniform(.07, .11, len(at)), 36, -10, .06); n = len(y)
    g = strewn(held("R27_43", .8, 30, 9000, 4200), 10, 37)[:n]; e = np.sqrt(ndimage.uniform_filter1d(y ** 2, int(.03 * SR), mode="wrap"))
    return y + g / rms(g) * e * db(-6)
@sound("parts", -30, loop=True, kind=(6, 30, 100, 2500))
def rattle_hood():                                 # sheet metal: it lifts, flutters four or five times and slaps down, then waits for the next bump
    s = [mix(knock(x, 1000, .02, -9, .14), (ring([172 + 9 * i, 258 + 7 * i, 395], [.16, .12, .08], [0, -4, -9], .2, i), 0, -7)) for i, x in enumerate(ev("Fender_flapping", 0, 3, 6, 8, 11, 23, tail=.05))]
    r = rng(38); at = []; t = .2
    while t < 11.2:
        m = int(r.integers(3, 6)); at += list(t + np.cumsum(r.uniform(.09, .14, m))); t = at[-1] + r.uniform(.7, 1.6)
    return laid(12, s, [a for a in at if a < 11.8], 39, -8, .08, .005)
@sound("parts", -30, loop=True, kind=(6, 30, 80, 2500))
def rattle_tailgate():                             # planks clapping against their posts in twos, and the chain's jingle now and then
    w = [mix(knock(pitch(x, .8), 800, .015, -12, .16), (thump(110 + 6 * i, 70, .09), 0, -8)) for i, x in enumerate(ev("R22_35", 0, 1, 2, 11, 12))]
    r = rng(39); at = np.cumsum(r.uniform(.28, .8, 26)); at = at[at < 10.6]; c = [peak(hp(short(pitch(q, .8), .07, .05), 4200)) for q in ev("Rattling_chains", 2, 4, 8, 12, 9)]
    return laid(11, w, at, 40, -6, .07) + laid(11, w, at + r.uniform(.06, .1, len(at)), 43, -9, .07) * .8 + scatter(11, c, .7, 40, -10, 0, .1) * db(-10)
@sound("parts", -30, loop=True, kind=(6, 30, 50, 1500))
def rattle_bumper():                               # heavy iron on its one bolt: a low clank, and it buzzes against the frame after each
    k = [mix(knock(pitch(q, .6), 650, .015, -12, .3), (thump(78 + 4 * i, 46, .16), 0, -4)) for i, q in enumerate(ev("R26_14", 1, 3, 12))]
    r = rng(41); at = np.cumsum(r.uniform(.35, 1., 20)); at = at[at < 9.6]; y = laid(10, k, at, 42, -6, .06); n = len(y); t = np.arange(n) / SR
    buzz = ring_noise(10, 44, -4, (60, -12), (110, 0), (240, -3), (500, -14), (1500, -34))[:n] * (.5 + .5 * np.sin(2 * np.pi * 37 * t)) ** 3
    return y + buzz / rms(buzz) * ndimage.uniform_filter1d(np.abs(y), int(.12 * SR), mode="wrap") * db(3)
def scrape(i, sec, rate=1.):
    """A stretch of metal sliding on something hard, about its loudest moment."""
    x = ev("Sliding_metal", i, gate=0)[0]; k = int(np.argmax(level(x, .1, .01)) * .01 * SR); return fade(pitch(x[max(0, k - int(sec * SR * rate / 2)):][:int(sec * SR * rate)], rate), .01, sec * .5)
@sound("parts", -14, kind=(.4, 2.4, 150, 4500))
def part_tear():                                   # the bolts shear, sheet metal shrieks for a quarter of a second, and it is off with a bang
    snap = ev("R04_32", 0, 1, 0, 1, most=.08); bang = [ev("R09_01", 1)[0], ev("Car_crash_no_motor", 0, tail=.3)[0], ev("Large_hard_metal", 0, tail=.3)[0], ev("R09_01", 1)[0]]
    sq = [short(pitch(x, r), .3, .12) for x, r in zip(ev("R16_30", 0, 1) + [scrape(0, .3, 1.4), scrape(6, .3, 1.2)], (1.1, .9, 1, 1))]
    return [end(mix((peak(hp(pitch(snap[i], (.7, .8, .62, .9)[i]), 500)), 0, -3), (peak(lp(sq[i], 7000)), .03, -5), (peak(lp(short(pitch(bang[i], (.9, 1, 1, .78)[i]), .8, .4), 5500)), .24 + .03 * i, 0), (thump(74 + 4 * i, 36, .3), .24 + .03 * i, -3))) for i in range(4)]
@sound("parts", -18, kind=(.5, 3, 200, 4500))
def part_clang():                                  # a door, the hood, the bumper: it hits the ground, tumbles, and scrapes to rest
    c = ev("G26_08", 0, 8, tail=.3) + ev("G26_08", 4, more=.8, tail=.3) + ev("G26_11a", 4, tail=.3) + ev("R15_08", 2, more=1.1, tail=.3)
    return [end(mix(peak(lp(pitch(x, (.8, .74, .86, .7, .78)[i]), 6500)), (thump(84 + 5 * i, 45, .2), 0, -6), (peak(lp(scrape(i + 1, .5, .8), 4500)), min(len(x) / SR / .8 - .25, 1.3), -13))) for i, x in enumerate(c)]
@sound("parts", -18, kind=(.4, 2.4, 100, 3500))
def part_wood():                                   # the tailgate: its planks clatter down, its chain after them
    w = ev("R26_06", 5, 8, 12, 13, 9, 15); ch = ev("Hitting_chain", 5, 7, 8); out = []
    for i in range(3):
        r = rng(44 + i); parts = [(peak(lp(pitch(w[(i + j) % 6], r.uniform(.8, 1.2)), 5000)), (0, r.uniform(.09, .16), r.uniform(.26, .38))[j], (0, -4, -8)[j]) for j in range(3)]
        out.append(end(mix(*parts, (thump(88, 48, .2), 0, -5), (peak(lp(ch[i], 6000)), .2, -12))))
    return out
@sound("parts", -15, kind=(.4, 2.4, 80, 3000))
def wheel_off():                                   # the studs snap, and the hub comes down on the ground with a crunch
    snap = ev("MECHClik", 7, 8, 9); rang = ev("R16_31", 0)[0]; rock = ev("Falling_rock", 2, 0, 1, most=.6); out = []
    for i in range(3):
        st = [(peak(hp(pitch(snap[(i + j) % 3], .8 + .12 * j), 400)), j * (.05 + .015 * i), -5 - j) for j in range(3)]
        out.append(end(mix(*st, (peak(lp(short(pitch(rang, .62 + .05 * i), .5, .3), 3500)), .16, -6), (thump(64 + 3 * i, 30, .42), .2 + .02 * i, 2), (peak(lp(rock[i], 3500)), .21 + .02 * i, -5))))
    return out
@sound("parts", -21, kind=(.12, .8, 50, 900))
def wheel_bounce():                                # one bounce of a heavy wheel: a big rubber ball's bounce an octave down, with the truck wheel's weight and the dirt under it
    b = ev("big_red_rubber", 2, 4, 7, 8, 15, tail=.08); d = ev("R11_22", 1, 3, 7, 9, 4, tail=.06)
    return [mix((peak(lp(short(pitch(x, .5 + .03 * i), .42, .28), 750, 3)), 0, 0), (thump(70 + 4 * i, 42, .18), 0, -3), (peak(hp(short(d[i], .12, .08), 700)), .01, -16)) for i, x in enumerate(b)]
@sound("parts", -33, loop=True, kind=(6, 30, 40, 1200))
def wheel_roll():                                  # rolling away over the dirt, wobbling: a low rumble that leans once a turn, and a pebble spat out now and then
    x = ring_noise(8, 45, -5, (40, -8), (90, 0), (220, -2), (500, -14), (1500, -34), (6000, -50)); n = len(x); t = np.arange(n) / SR
    wob = 1 + .6 * np.sin(2 * np.pi * 2.25 * t + .6 * np.sin(2 * np.pi * .375 * t)); peb = [peak(hp(short(q, .03, .02), 1200)) for q in ev("R21_39", 0, 5, 7, 9)]
    return x / rms(x) * wob * slow(n, 4, 1.5, 2, 3) + laid(8, [thump(66, 44, .12), thump(72, 46, .11)], np.arange(18) / 2.25, 46, -3, .03, .01)[:n] * 2.5 + scatter(8, peb, 1.3, 47, -10, 0, .2)[:n] * .6
@sound("parts", -24, loop=True, kind=(6, 30, 50, 2500))
def axle_drag():                                   # a wheel short: the hub ploughs the dirt, low, all the time; over a stone it grinds, short, and then air
    sec = 9; low = ring_noise(sec, 48, -5, (40, -6), (100, 0), (300, -4), (700, -16), (2000, -36)); n = len(low); r = rng(47)
    grind = [peak(lp(hp(scrape(i, d, .7), 150), 3500)) for i, d in ((0, .3), (2, .42), (3, .25), (4, .36), (6, .3), (7, .45))]
    at = np.cumsum(r.uniform(.6, 1.5, 12)); at = at[at < sec - .5]
    return low / rms(low) * slow(n, 5, 3, 2, 3, 5) + laid(sec, grind, at, 49, -6, .1)[:n] * 2.2
@sound("parts", -19, kind=(.3, 1.2, 80, 2500))
def part_fit():                                    # lifted into place, a heavy seated clunk, and its pin clicks home
    lift = ev("R15_07", 2, 6, 9, 11); cl = ev("R09_01", 1)[0]; pin = ev("MECHLock", 3, 5, 8, 12)
    return [mix((peak(lp(short(lift[i], .12, .08), 3500)), 0, -13), (peak(lp(short(pitch(cl, .74 + .05 * i), .35, .2), 2600)), .13, 0), (thump(82 + 5 * i, 44, .24), .13, -1), (peak(hp(short(pin[i], .12, .06), 600)), .36 + .03 * i, -8)) for i in range(4)]
@sound("parts", -19, kind=(.8, 2.6, 150, 3500))
def wheel_fit():                                   # onto its studs with a thunk and a ring, and three nuts spun on
    rang = ev("R16_31", 0)[0]; ck = [peak(lp(hp(short(x, .045, .03), 500), 5000)) for x in ev("MECHClik", 3, 5, 7, 8)]; out = []
    for i in range(3):
        r = rng(49 + i); nuts = [(pitch(ck[(i + j + k) % 4], 1.15 + .1 * j + r.uniform(-.04, .04)) * (1.6 if k == 4 else 1), .5 + j * (.36 + .02 * i) + k * .05 - k * k * .003, -19 + k) for j in range(3) for k in range(5)]
        out.append(mix((peak(lp(short(pitch(rang, .66 + .06 * i), .55, .35), 3500)), 0, -5), (thump(86 + 4 * i, 48, .24), 0, 0), *nuts))
    return out
# ---------------------------------------------------------------- people
@sound("people", -31)
def step_ground(): return each(distinct(ev("R11_22", 1, 2, 3, 4, 7, 8, 9, 10, tail=.08)), lambda x: lp(x, 6000))
@sound("people", -29)
def step_wood():                                   # the hollow bed of the truck
    s = ev("R10_09", 3, 4, 5, 8, 27, 31, 32, tail=.08); return [mix(peak(lp(x, 3500)), (thump(105 + 4 * i, 70, .12), 0, -7)) for i, x in enumerate(s)]
@sound("people", -31)
def step_floor(): return each(ev("R10_24", 0, 2, 3, 4, tail=.06), lambda x: lp(short(x, .3, .1), 6000))
@sound("people", -25)
def land(): s = ev("R11_22", 3, 8, 4); return [mix(peak(lp(x, 4500)), (thump(88, 50, .18), 0, -2)) for x in s]
@sound("people", -31)
def jump():                                        # he pushes off: a scuff and his clothes
    scuff = ev("R11_22", 9, 1, 7, 2, tail=.08); cloth = ev("R26_10", 5, 8, 4, 11)
    return [mix(peak(lp(short(pitch(x, .9), .16, .08), 4000)), (peak(lp(short(pitch(c, 1.15), .26, .16), 3800)), .02, -4)) for x, c in zip(scuff, cloth)]
@sound("people", -23)
def land_wood(): s = ev("R28_55", 0, 1, 5); return [mix(peak(lp(x, 2800)), (thump(92, 55, .18), 0, -4)) for x in s]
@sound("people", -16)
def fall_ground(): return body(each([*ev("G24_02", 2, most=.45), *ev("Body_falls_on_dirt", 1, 2, 3, most=.5)], lambda x: lp(end(x), 3200)), 72, 38, .24, -2)
@sound("people", -15)
def fall_wood(): return body(each([*ev("G24_10_", 3, 12, most=.5), *ev("G24_10a", 1, 2, 17, most=.55)], lambda x: lp(end(x), 3200)), 78, 42, .26, -3)
@sound("people", -22)
def grunt_effort(): return each([*ev("R19_16", 1, 5), *ev("R26_08", 3, 13), *ev("R15_34", 3)], lambda x: lp(short(end(x), .7, .15), 6000))
@sound("people", -19)
def grunt_hurt(): return each([*ev("R19_16", 0, 3), *ev("R15_29", 3, 4), *ev("R15_31", 3)], lambda x: lp(end(x), 6000))
@sound("people", -28)
def climb(): return each(ev("R26_10", 4, 5, 8, 11), lambda x: lp(short(x, .45, .2), 5500))
@sound("people", -20)
def drag_out():                                    # a friend pulled in over the edge
    a = ev("R19_16", 6)[0]; c = ev("R26_10", 22)[0]; return [mix(peak(lp(c, 5000)), (peak(lp(a, 5000)), .05, -2))]
def mumble(pat, rate, seed, dark, count=5, cross=False):
    """Somebody real, cut into syllables and put together again as nonsense, with his mouth half shut. cross: he shouts it."""
    x = raw(pat); x = x[int(22 * SR):] if len(x) > 40 * SR else x[int(12 * SR):]
    lv = ndimage.gaussian_filter1d(level(x, .03, .01), 2); lo, hi = np.percentile(lv, 60), np.percentile(lv, 99)
    dips = signal.argrelmin(lv, order=5)[0]; syl = [(a, b) for a, b in zip(dips, dips[1:]) if 11 <= b - a <= 30 and lv[a:b].max() > hi - 12 and lv[a:b].max() - max(lv[a], lv[b]) > 5]
    r = rng(seed); out = []
    for k in range(count):
        n = r.integers(3, 6) if cross else r.integers(3, 8); y = np.zeros(int(.02 * SR)); base = 1.
        for i in range(n):
            a, b = syl[r.integers(len(syl))]; s = x[int((a * .01 - .015) * SR):int((b * .01 + .015) * SR)]
            tune = rate * (1 + .07 * np.sin(i * 1.9 + k) + (.10 if i == n - 1 and k % 2 else -.07 if i == n - 1 else 0)); s = fade(peak(pitch(s, tune * (1.2 + .12 * np.sin(np.pi * (i + .5) / n)) if cross else tune), r.uniform(-1, 0) if cross else r.uniform(-4, 0)), .006 if cross else .012, .025)
            y = mix(y, (s, max(0, len(y) / SR - .022), 0))
            if i == n // 2 and n > 5: y = np.pad(y, (0, int(.09 * SR)))
        if cross: out.append(end(bell(lp(np.tanh(2.6 * peak(hp(y, 140))), dark * 1.7, 2), 1100, 5))); continue        # (a throat under strain)
        out.append(end(bell(lp(hp(y, 90), dark, 2), 420, 3)))
    return out
@sound("people", -22)
def keeper_gas(): return mumble("fatalimpress", .96, 1, 1500)      # very low and slow
@sound("people", -22)
def keeper_mechanic(): return mumble("garden_ids", 1.02, 2, 1700)
@sound("people", -22)
def keeper_diner(): return mumble("carrie_mlm", .97, 3, 2100)      # she
@sound("people", -22)
def keeper_stall(): return mumble("demeterchorus1", 1.13, 4, 2000)  # quick and shifty
@sound("people", -22)
def keeper_buyer(): return mumble("liberty_ehb", .88, 5, 1600)
@sound("people", -17)
def keeper_gas_angry(): return mumble("fatalimpress", .96, 11, 1500, 4, True)
@sound("people", -17)
def keeper_mechanic_angry(): return mumble("garden_ids", 1.02, 12, 1700, 4, True)
@sound("people", -17)
def keeper_diner_angry(): return mumble("carrie_mlm", .97, 13, 2100, 4, True)
@sound("people", -17)
def keeper_stall_angry(): return mumble("demeterchorus1", 1.13, 14, 2000, 4, True)
@sound("people", -17)
def keeper_buyer_angry(): return mumble("liberty_ehb", .88, 15, 1600, 4, True)
@sound("people", -21)
def broom_swing():                                 # the handle through the air, the bristles after it
    b = ev("R18_41", 10, 12, 16); return [mix(peak(lp(x, 4500)), (peak(hp(short(b[i], .3, .15), 1200)), .06, -8)) for i, x in enumerate(whoosh((2, 3, 8), 1.25))]
@sound("people", -21)
def broom_hit():                                   # the bristles' slap and the wood of it; the blow itself is Hands' punch
    out = []
    for i, x in enumerate(ev("R18_41", 8, 11, 13)):
        k = int(np.argmax(level(x, .01, .001)) * .001 * SR); slap = x[max(0, k - int(.004 * SR)):][:int(.16 * SR)]; slap = slap * np.exp(-np.arange(len(slap)) / SR * 22)
        out.append(mix((peak(hp(slap, 600)), 0, 0), (peak(lp(short(ev("R19_09", (5, 9, 15)[i])[0], .12, .07), 5000)), .003, -5)))
    return out

# ---------------------------------------------------------------- things
@sound("things", -26)
def wood_soft(): return each(ev("R19_09", 5, 9, 15, 7), lambda x: lp(short(x, .4, .15), 5000))
@sound("things", -18)
def wood_hard(): return body([*ev("R26_06", 5, 8, 12, 13), *ev("Wooden_barrel", 1)], 85, 48, .2, -7)
@sound("things", -26)
def metal_soft(): return each(ev("R15_07", 2, 6, 9, 11), lambda x: lp(short(x, .4, .2), 6000))
@sound("things", -18)
def metal_hard(): return body(each(ev("R27_37", 14, 22, 28), lambda x: lp(x, 6500)) + each(ev("R26_14", 3, 13), lambda x: lp(x, 6500)), 90, 55, .16, -10)
@sound("things", -17)
def wood_break():                                  # a crate bursts, and its slats come down
    s = ev("R26_23", 3, 10, 3); return [mix(peak(x), (peak(lp(short(pitch(s[i], (.9, .85, 1.1)[i]), 1.0, .4), 5000)), .22, -9), (thump(80, 45, .2), .004, -8)) for i, x in enumerate(each(ev("R26_23", 5, 11, 17, most=.7), lambda x: fade(x[max(0, int((np.argmax(level(x, .01, .002) > level(x, .01, .002).max() - 9) * .002 - .012) * SR)):])))]
@sound("things", -24)
def egg_break():                                   # a thin shell gives, and what was in it lands
    c = ev("R04_32", 0, 2, 1); w = ev("R15_28", 6, 10, 14); out = []
    for i in range(3):
        crack = hp(short(pitch(c[i], 1.7 + .15 * i), .07, .05), 700); wet = lp(short(pitch(w[i], .72), .22, .14), 2600); drip = lp(short(pitch(w[(i + 1) % 3], .95), .12, .08), 3500)
        out.append(mix((peak(crack), 0, -3), (peak(wet), .012, 0), (peak(drip), .16 + .04 * i, -13), (thump(120, 70, .06), .012, -9)))
    return out
@sound("things", -25)
def pill_scatter():                                # the jar is broken: they hop away over the floor
    hits = [peak(hp(short(x, .06, .04), 900)) for x in ev("R16_39", 3, 5, 6, 9, 18)]; out = []
    for i in range(3):
        r = rng(80 + i); parts = []
        for k in range(11):
            at, gap, g, h = r.uniform(0, .07), r.uniform(.10, .17), r.uniform(-7, 0), hits[r.integers(5)]; p = r.uniform(.95, 1.35)
            while gap > .02 and at < 1.1: parts.append((pitch(h, p * r.uniform(.97, 1.03)), at, g)); at += gap; gap *= .68; g -= 4.5
        out.append(room(mix(*parts), .3, -14, 6000))
    return out
@sound("things", -28)
def glass_clink(): return each(ev("R28_32", 1, 2, 10, 16), lambda x: lp(short(x, .5, .2), 9000))
@sound("things", -20)
def glass_break(): return [*ev("G26_09", 4, 7), *ev("R28_10", 3)]
@sound("things", -25)
def soft_hit(): return body(each(ev("R15_19", 3) + ev("R28_56", 5, 8, 9), lambda x: lp(short(x, .4, .15), 2200)), 80, 50, .14, -7)
@sound("things", -25)
def meat_slap():
    w = ev("R15_28", 4, 7, 12); s = ev("R15_14", 0, 1, 4); return [mix(peak(lp(pitch(s[i], .85), 3500)), (peak(lp(w[i], 5000)), .015, -8)) for i in range(3)]
@sound("things", -28)
def jerry_slosh(): return each(ev("G54_01", 7, 12, 10), lambda x: lp(pitch(short(x, .7, .3), .8), 1500))
@sound("things", -27)
def hay_drop(): c = ev("R18_06", 1, 3); s = ev("R28_56", 9, 11); return [mix(peak(lp(s[i], 1200)), (peak(lp(short(c[i], .5, .3), 6500)), 0, -7)) for i in range(2)]

# ---------------------------------------------------------------- hands
@sound("hands", -31)
def grab(): return each(ev("R17_26", 1, 3, 6, 13), lambda x: lp(short(x, .2, .1), 5000))
@sound("hands", -27)
def throw(): return [lp(x, 4500) for r in (1.35, 1.6) for x in whoosh((2, 3), r, .22)]
@sound("hands", -18)
def punch(): return body(each(ev("R15_03", 0) + ev("R15_14", 0, 1) + ev("R19_27", 0, 1), lambda x: lp(end(x), 4500)), 95, 50, .16, -3)
@sound("hands", -23)
def shove(): c = ev("R26_10", 6)[0]; return [mix(peak(lp(x, 2500)), (peak(lp(short(c, .3, .15), 4500)), 0, -7), (thump(90, 55, .14), 0, -6)) for x in ev("R17_40", 3, 14, 18)]

# ---------------------------------------------------------------- world
@sound("world", -28)
def wind_gust(): e = events(raw("Gusty_desert")); x = raw("Gusty_desert"); return [fade(lp(x[int(a * SR):int((a + 5) * SR)], 2600), 1.6, 2.2) for a in (1, 8, 15)]
@sound("world", -22, loop=True)
def dust_devil():                                  # a roaring column, and the sand it throws
    w = steady(lp(raw("Tornado")[int(3 * SR):int(27 * SR)], 3500), 4, .5); y = loop(w / np.sqrt((w ** 2).mean()), 16, 2); n = len(y)
    s = ring_noise((n + 1) / SR, 8, 0, (200, -30), (1500, -6), (4000, 0), (9000, -8))[:n]; return y + s * slow(len(s), 6, 3, 9, 17, 31) * 1.6
@sound("world", -20, loop=True)
def stampede():                                    # one horse on dirt, many times over and heavier, and the ground
    x = raw("R13_26")[int(6.1 * SR):int(17.9 * SR)]; parts = []; n = int(10.5 * SR)
    for i, r in enumerate((.56, .62, .68, .75, .6, .82)):
        y = steady(np.tile(pitch(x, r), 2), 1, .7); k = int(rng(i).uniform(0, 3) * SR); parts.append(y[k:k + n] / np.sqrt((y ** 2).mean()) * db(-3 * (r > .7)))
    y = bell(lp(sum(parts), 3000), 80, 5, .7); y /= np.sqrt((y ** 2).mean()); r = lp(hiss(n / SR, 4, -6), 80); r /= np.sqrt((r ** 2).mean()); return loop(y + r * .6 * slow(n, 3, 3, 2, 5), 8.5, 1.5)
@sound("world", -24)
def cattle_moo(): return each(ev("G12_16", 4, 6, 9, 10, gate=20), lambda x: lp(pitch(end(x), .9), 3500))
@sound("world", -30)
def thunder_far():
    x = raw("Thunder_long_distant"); y = raw("G46_04"); return [fade(lp(s, 600), .5, 2.5) for s in (x[int(.3 * SR):int(12 * SR)], y[int(11.3 * SR):int(22 * SR)], y[int(30 * SR):int(42 * SR)])]
@sound("world", -29)
def bird_hawk(): return [room(lp(x, 5000), 2.2, -7, 2500) for x in ev("R30_34", 1, 3)]
@sound("world", -31)
def bird_raven(): return [room(lp(x, 3800), 1.8, -7, 2200) for x in ev("Raven", 3, 6, 8)]
@sound("world", -40, loop=True)
def flies(): return bed("R27_36", 2, 38, 14, 5000, 1.5, 110)

# ---------------------------------------------------------------- stops
# ---- what a place is heard by from far off: each has a rhythm of its own
@sound("stops", -30, loop=True, kind=(8, 30, 80, 2500))
def awning_flap():                                 # canvas in the wind: it fills, snaps two or three times, and hangs
    snap = [mix(peak(bp(short(x, .22, .14), 220, 2800)), (thump(96 + 5 * i, 60, .1), .01, -7)) for i, x in enumerate(ev("R24_18", 5, 6, 9, 10, 11, 12, tail=.06))]
    fill = [peak(bp(short(x, .9, .5), 150, 1200)) * np.sin(np.linspace(0, np.pi, min(len(x), int(.9 * SR)))) for x in ev("R24_18", 1, 3, 8, tail=.1)]
    r = rng(71); at = []; gusts = []; t = .4
    while t < 12.5:
        gusts.append(t); m = int(r.integers(2, 5)); at += list(t + .45 + np.cumsum(r.uniform(.13, .3, m))); t = at[-1] + r.uniform(1.2, 2.6)
    return laid(14, snap, [a for a in at if a < 13.6], 72, -7, .1, .01) + laid(14, fill, gusts, 73, -4, .08) * db(-8)
@sound("stops", -30, loop=True, kind=(6, 30, 150, 2500))
def windpump():                                    # the wheel turns slowly: a dry squeak every turn, and the rod clanks down the pipe after it
    sq = [peak(bp(short(pitch(x, .68), .45, .25), 500, 2400)) for x in ev("R16_29", 1, 2, 3, 6, 9, tail=.06)]
    rod = [mix(peak(lp(short(x, .25, .15), 1500)), (thump(120 + 8 * i, 80, .1), 0, -6)) for i, x in enumerate(ev("WINDMILL", 1, 2, 5, 6, 8, tail=.06, gate=0))]
    turn = 2.3; turns = np.arange(4) * turn; n = int(4 * turn * SR); t = np.arange(n) / SR
    vanes = ring_noise(4 * turn, 74, -5, (50, -6), (110, 0), (260, -6), (600, -24), (2000, -44))[:n] * (.55 + .45 * np.sin(2 * np.pi * 3 / turn * t)) ** 2
    return laid(4 * turn, sq, turns + .3, 75, -3, .05, .03)[:n] + laid(4 * turn, rod, turns + 1.25, 76, -4, .05, .03)[:n] * .8 + vanes / rms(vanes) * .05
@sound("stops", -34, loop=True, kind=(8, 40, 60, 2500))
def camp_fire():                                   # embers: a low flutter of flame, and now and then a knot pops
    x = raw("R09_67"); low = loop(steady(lp(hp(x[int(1 * SR):int(27 * SR)], 60), 650, 3), 2, .7), 16, 1.5); n = len(low)
    pop = [peak(hp(short(q, .05, .035), 500)) for q in ev("R09_73", 0, 1, 2, 3, 4, 5, tail=.03, gate=0)] + [peak(hp(short(q, .04, .03), 900)) for q in ev("R04_32", 0, 1, 2, most=.05)]
    return bell(low, 140, 4, .8) / rms(low) + scatter(n / SR, pop, 1.1, 77, -16, 0, .25)[:n] * 2.2
@sound("stops", -24, kind=(.4, 2.2, 150, 3000))
def shack_door(): return each(ev("Old_shack_screen", 4, 7, 9, 12, most=1.3, tail=.15), lambda x: mix(peak(lp(end(x), 5500)), (thump(100, 62, .14), float(np.argmax(level(x, .01, .002))) * .002, -9)))   # a screen door let go by the wind: its spring whines, it bangs on its frame
def hum(sec, base, parts, seed, wob=.004):
    n = int(sec * SR); t = np.arange(n) / SR; k = round(base * sec) / sec; return sum(db(g) * np.sin(2 * np.pi * k * h * t + rng(seed + h).uniform(0, 6)) for h, g in parts)
@sound("stops", -41, loop=True)
def fridge_hum():
    y = hum(8, 60, ((1, -4), (2, 0), (3, -9), (4, -8), (6, -14), (8, -20)), 1); f = ring_noise(8, 5, -5, (60, 0), (400, 0), (1500, -8), (6000, -24)); return (y * .05 + f * .55) * slow(len(y), 6, .6, 2, 5)
@sound("stops", -43, loop=True)
def neon_buzz():                                   # a real mains buzz, thinned to a tube; now and then it blinks
    x = raw("G32_04"); y = loop(bp(steady(x[int(12 * SR):int(23.2 * SR)], 1), 180, 5000), 10, 1); g = np.ones(len(y))
    for at, l in ((2.31, .05), (2.42, .03), (7.05, .12), (7.24, .04)): g[int(at * SR):int((at + l) * SR)] = .15
    return y * ndimage.uniform_filter1d(g, 200)
@sound("stops", -30, loop=True)
def pump_run():                                    # an old electric pump, counting
    x = raw("exhaust_fan"); x = steady(lp(x[int(1 * SR):int(19 * SR)], 1800), 1); x /= np.sqrt((x ** 2).mean()); y = loop(x, 8, 1); n = len(y); t = np.arange(n) / SR; h = np.sin(2 * np.pi * round(118 * n / SR) / (n / SR) * t) * .5; c = np.zeros(n); k = [peak(short(s, .06, .03)) for s in ev("MECHClik", 8, 9)]
    for i in range(16): p = int(i * n / 16); s = k[i % 2] * 1.6; c[(p + np.arange(len(s))) % n] += s
    return y + h + c
@sound("stops", -22, kind=(.4, 2.5, 1500, 7000))
def counter_bell():                                # the bell on a counter, slapped: the striker's knock on the plate, and a small steel dome ringing
    out = []
    for i, f in enumerate((2390, 2460, 2350)):
        r = ring([f, f * 2.71, f * 5.15, f * 1.003, f * 8.2], [1.3, .7, .35, 1.1, .15], [0, 0, -4, -4, -8], 1.6, 30 + i)
        out.append(fade(mix((r, .004, 0), (thump(210, 120, .06), 0, -3), (tap((5, 9, 15)[i], 1.1, .06, 3000), .002, -4), (peak(hp(hiss(.012, i), 3000)) * np.linspace(1, 0, int(.012 * SR)), 0, -14)), .0005, .5))
    return out
@sound("stops", -24, loop=True, kind=(4, 40, 40, 1200))
def plane_engine():                                # the buyer's plane: the old six again, faster, and a propeller's blades beating the air
    x = engine(61, 74, [(0, 112), (8, 116), (13, 117)], 150, 7, 5, 9, 5000, 1.8, lope=.15, tilt=-12); n = len(x); t = np.arange(n) / SR
    return lp(np.tile(x, 2), 520, 3)[n:] * (1 + .5 * np.sin(2 * np.pi * round(41 * n / SR) / (n / SR) * t))
@sound("stops", -30)
def pump_ding(): return [fade(ring([2093, 4210, 5650, 1046], [.9, .4, .25, .5], [0, -9, -14, -18], 1.1, 2), .001, .2)]
@sound("stops", -25)
def nozzle(): return each(ev("MECHClik", 7, 8, 9), lambda x: mix(peak(lp(x, 6000)), (thump(120, 80, .08), 0, -10)))
@sound("stops", -33)
def sign_squeak(): return each(ev("Jail_door", 9, 7, 6), lambda x: lp(end(pitch(x, .9)), 4500))
@sound("stops", -31)
def tin_creak(): return each([*ev("R16_30", 4, most=1.5), *ev("Jail_door", 5, 11, most=1.2)], lambda x: room(lp(pitch(x, .62), 2600), .7, -12, 1800))   # a loose roof sheet in the wind
@sound("stops", -33)
def spanner_chime():                               # spanners on strings, touching now and then
    out = []; bars = (1180, 1390, 1610, 1905, 2240)
    for i in range(5):
        r = rng(80 + i); at = 0.; p = []
        for k in range(r.integers(2, 6)): f = bars[r.integers(5)]; p.append((ring([f, f * 2.76, f * 5.4], [.55, .22, .08], [0, -7, -15], 1.6, k), at, r.uniform(-9, 0))); at += r.uniform(.07, .45)
        out.append(room(lp(mix(*p), 7000), .8, -14, 3000))
    return out
@sound("stops", -26)
def coins(): return ev("R15_81", 1, 3)
@sound("stops", -30)
def money(): return each(ev("R17_54", 1, 3, 5), lambda x: hp(short(x, .6, .2), 250))
@sound("stops", -22)
def till():
    d = ev("R22_37", 1)[0]; c = ev("R15_81", 3)[0]; b = ring([1760, 3540, 4920], [.8, .35, .2], [0, -8, -13], .9, 4); return [mix((peak(lp(short(d, .8, .3), 5000)), .05, -3), (b, 0, -5), (peak(short(c, .5, .3)), .22, -9))]
@sound("stops", -24)
def wrench(): return each(ev("R15_06", 1, 3, 6), lambda x: lp(x, 6000)) + [short(ev("G27_01", 3)[0], .8, .1)]
@sound("stops", -24)
def bottle_open():                                 # the cap bends, the neck pops, it breathes out, the cap lands
    out = []
    for i, (k, c) in enumerate(((3, 1), (4, 2), (6, 10))):
        cap = short(ev("FOODDrnk", (6, 7, 13)[i])[0], .12, .05); pop = short(ev("R30_41", k)[0], .16, .1); fizz = hp(hiss(.7, 40 + i), 3000) * env(int(.7 * SR), (0, 0), (.012, 1), (.1, .4), (.7, 0)); tin = short(pitch(ev("R15_07", (2, 9, 11)[i])[0], 2.3), .18, .1)
        out.append(mix((peak(cap), 0, -4), (peak(lp(pitch(pop, 1.25), 5000)), .05, 0), (peak(fizz), .06, -11), (peak(hp(tin, 1500)), .42 + .05 * i, -17), (peak(hp(tin, 1800)), .53 + .06 * i, -23)))
    return out
def swallow(i, j=0): return peak(lp(pitch(start(raw("Commons_Swallowing")), (.86, .92, .8)[i] * (1, 1.07, .95)[j]), 5000))
@sound("stops", -26)
def gulp():                                        # a real swallow, two or three times
    return [mix(*[(swallow(i, j), (0, .36, .74)[j], -2 * j) for j in range(2 + i % 2)]) for i in range(3)]
@sound("stops", -19)
def burp():                                        # a real one, as three people
    x = start(raw("Commons_Burp")); out = []
    for r, sec, throat in ((.92, .62, 420), (.8, .75, 340), (1.08, .5, 520)):
        y = hp(pitch(x, r), 60)[:int(sec * SR)]; out.append(peak(bell(fade(y, .008, min(.25, sec * .4)), throat, 3, 1.2)))
    return out
@sound("stops", -21)
def hiccup():
    """A breath in that is cut off: a man's voice rising for a sixth of a second, the throat shutting on it, a wet click."""
    out = []
    for i, (p, a, b, r, back) in enumerate((("R15_46", 10.5, 10.8, .72, 0), ("R15_31", 8.08, 8.42, .66, 0), ("R15_24", .43, .8, .8, 1))):
        x = clean(cut(p, a, b), noise_of(p), 12); x = x[::-1] if back else x; x = np.interp(np.cumsum(r * np.linspace(.82, 1.22, int(len(x) / r))), np.arange(len(x)), x, right=0); n = int((.17 + .02 * i) * SR); x = x[-n:] if len(x) > n else x; m = len(x)
        air = bp(hiss(m / SR, i), 700, 3500)[:m] * np.linspace(.2, 1, m); x = fade(peak(lp(x, 4500)) * np.linspace(.45, 1, m) + peak(air) * .13, .015, .012); click = short(ev("R15_28", (4, 10, 12)[i])[0], .07, .05)
        out.append(mix(x, (thump(150, 85, .06), m / SR - .012, -7), (peak(lp(click, 4500)), m / SR + .035, -13)))
    return out
@sound("stops", -26)
def pill_rattle():                                 # a few pills in a small glass jar, shaken
    out = []; hits = [peak(hp(short(x, .06, .04), 900)) for x in ev("R16_39", 3, 5, 6, 9, 18)]
    for i, shakes in enumerate(((0, .13), (0, .12, .25), (0, .2))):
        r = rng(60 + i); parts = []
        for s0 in shakes:
            for k in range(6): f = r.uniform(3000, 4300); at = s0 + abs(r.normal(0, .028)); parts += [(pitch(hits[r.integers(5)], r.uniform(1, 1.4)), at, r.uniform(-9, 0)), (ring([f, f * 1.83], [.03, .02], [0, -6], .09, k), at, r.uniform(-14, -6))]
        out.append(room(mix(*parts), .25, -14, 6000))
    return out
@sound("stops", -26)
def pill_swallow():                                # it clicks on the teeth and goes down dry
    c = ev("R16_39", 3, 6, 18); return [mix((peak(hp(short(c[i], .05, .03), 1200)), 0, -12), (swallow(i, 1), .22 + .04 * i, 0), (peak(lp(short(ev("R15_28", (0, 4, 10)[i])[0], .08, .05), 3500)), .42 + .04 * i, -15)) for i in range(3)]
@sound("stops", -26)
def bite(): return each(ev("R15_28", 0, 4, 10, 12), lambda x: lp(short(x, .3, .1), 5500))

# ---------------------------------------------------------------- hero: a soft low thud, then a held note that arrives after it. A and E only
@sound("hero", -20)
def hero_start(): return hero((62, 34, .7), ((A2, .12, -8, dict(swell=.5)), (E3, .5, -9, dict(swell=.8)), (A3, 1.1, -13, dict(swell=1.))), 5.5)
@sound("hero", -21)
def hero_arrive(): return hero((66, 38, .6), ((E3, .1, -8, dict(swell=.6, bend=-.03)), (A3, .75, -9, dict(swell=.9))), 5)
@sound("hero", -17)
def hero_wrong(): return hero((58, 27, 1.1), ((A2 / 2, .03, -6, dict(swell=.12, bright=.5)), (A2, .05, -9, dict(swell=.2, bend=.06, bright=.5)), (E2 * 1.02, .1, -12, dict(swell=.6))), 3.6, -8)
@sound("hero", -18)
def hero_delivered(): return hero((62, 34, .8), ((A2, .1, -7, dict(swell=.4)), (E3, .45, -8, dict(swell=.6)), (A3, .95, -8, dict(swell=.7)), (E4, 1.6, -11, dict(swell=1.1, bend=-.02))), 8, -6)
@sound("hero", -20)
def hero_lost(): return hero((54, 27, 1.2), ((A2, .1, -7, dict(swell=.3, bend=.02)), (A2 / 2, .6, -7, dict(swell=1.))), 6.5, -6)
@sound("hero", -23)
def hero_ghost(): return hero(None, ((E4, .0, -8, dict(swell=1.1, bend=.03)), (A3, .3, -9, dict(swell=1.3))), 4, -3)
@sound("hero", -20)
def photo(): f = ev("G39_17", 4, 6, tail=.3); c = ev("MECHClik", 8, 9); return [mix((peak(lp(c[i], 7000)), 0, -4), (peak(lp(f[i], 8000)), .05, 0)) for i in range(2)]

# ---------------------------------------------------------------- pills: one short steel accent each, small cousins of the hero sounds. A and E only
def slide(points, sec, swell=.03, wob=0., deep=.0, bright=.4, top=3600):
    """One steel string whose note moves: points are (seconds, Hz). wob and deep: how fast and how far it trembles."""
    n = int(sec * SR); t = np.arange(n) / SR; f = np.exp(np.interp(t, [p[0] for p in points], [np.log(p[1]) for p in points])); f = np.exp(ndimage.gaussian_filter1d(np.log(f), .025 * SR, mode="nearest")) * (1 + deep * np.sin(2 * np.pi * wob * t))
    x = pluck(220., 6 * sec + 1, bright, .9988, 7); x = np.interp(np.cumsum(f / 220.), np.arange(len(x)), x, right=0)
    return lp(hp(x, 60), top) * env(n, (0, 0), (swell, 1), (sec * .45, .7), (sec, 0))
def accent(*parts, wet=-10, sec=1.6): return end(fade(room(mix(*parts), sec, wet, 2400, 3), .003, .5), 50, .3)
def ladder(notes, first, last, grow):
    at, y = 0., []
    for i, f in enumerate(notes): u = i / (len(notes) - 1); y.append((peak(slide([(0, f)], .5 + .25 * (1 - u if not grow else u), bright=.5)), at, (-9 * u if not grow else -9 * (1 - u)))); at += first + (last - first) * u
    return y
A4, E5 = 440., 659.26
@sound("pills", -22)
def pill_small_on(): return accent(*ladder((A2, E3, A3, E4, A4, E5), .15, .05, False), (thump(70, 45, .2), 0, -9))      # up the ladder, smaller and quicker
@sound("pills", -21)
def pill_small_off(): return accent(*ladder((E5, A4, E4, A3, E3, A2), .05, .15, True), (thump(64, 34, .45), .5, -3))    # and down again, with weight at the end
@sound("pills", -33)
def step_small(): return each(distinct(ev("R11_22", 1, 2, 4, 7, 9, 10, tail=.05)), lambda x: hp(lp(short(pitch(x, 1.9), .11, .05), 8000), 350))
@sound("pills", -23)
def pill_float_on():                               # the ground lets go
    air = bp(hiss(2.4, 5), 400, 2600) * env(int(2.4 * SR), (0, 0), (1.3, 1), (2.4, 0)); return accent((peak(slide([(0, E3), (.35, E3), (1.5, A3)], 2.4, .25, 5, .006)), 0, -3), (peak(slide([(0, A3), (.6, A3), (1.8, E4)], 2.3, .7, 5.5, .006)), .3, -6), (peak(air), 0, -17), wet=-6, sec=2.4)
@sound("pills", -40, loop=True)
def float_hover():                                 # hardly there: a thread of two notes and some air
    n = 12 * SR; t = np.arange(n) / SR; y = sum(np.sin(2 * np.pi * round(f * 12) / 12 * t + p) * slow(n, k, 3.5, 1, 2, 3 + k) * g for k, (f, p, g) in enumerate(((A3, 0, .5), (E4, 1, .7), (E4 * 1.0035, 2, .5), (A4, 3, .22))))
    a = ring_noise(12, 17, -3, (200, -20), (600, 0), (1400, -2), (5000, -16)); return y * .06 + a * slow(n, 9, 4, 1, 3) * .8
@sound("pills", -21)
def pill_float_off():                              # it lets go of him: the note sags, then the air rushes; the landing is fall_ground
    n = int(1.3 * SR); w = np.linspace(0, 1, n); h = hiss(1.3, 8); rush = (bp(h, 150, 600) * (1 - w) + bp(h, 500, 2200) * w) * env(n, (0, 0), (.25, .1), (1.2, 1), (1.3, 0)); return fade(mix((peak(slide([(0, E4), (.15, E4), (1.2, E3)], 1.35, .01, 7, .012)), 0, -2), (peak(rush), 0, -7)), .003, .08)
@sound("pills", -22)
def pill_strange_on():                             # a note played backwards that comes out wrong
    b = slide([(0, A3)], .7)[::-1]; return accent((peak(b), 0, -6), (peak(slide([(0, A3), (.5, A3 * 1.06), (1.0, A3 * .95), (1.8, A3)], 1.9, .01, 6.5, .06)), .66, 0), (peak(slide([(0, E4), (.6, E4 * .95), (1.8, E4 * 1.05)], 1.8, .05, 4.3, .07)), .7, -6), wet=-7, sec=2.)
@sound("pills", -23)
def pill_strange_off(): return accent((peak(slide([(0, A3 * 1.06), (.5, A3 * .97), (.9, A3)], 1.9, .05)) , 0, 0), (peak(slide([(0, E4 * .94), (.9, E4)], 1.9, .3)), .1, -7), wet=-8, sec=1.8)   # it comes back into tune
@sound("pills", -22)
def pill_legs_on():                                # a patter that runs away, and one bright string
    p = []; at = 0.; gap = .17
    for i in range(13): p.append((thump(150 + 6 * i, 85, .06), at, -12 + i * .6)); at += gap; gap = max(.045, gap * .84)
    return accent(*p, (peak(slide([(0, E3 * .94), (.12, E3)], .9, .004, bright=.6)), at, 0), (peak(slide([(0, A3)], .8, .004, bright=.6)), at + .07, -4), wet=-13)
@sound("pills", -22)
def pill_swapped_on(): return accent((peak(slide([(0, A3), (.3, A3), (.75, E4)], 1.6, .01)), 0, 0), (peak(slide([(0, E4), (.3, E4), (.75, A3)], 1.6, .01, bright=.25)), .02, -1), (thump(66, 40, .2), 0, -10))   # two notes change places
@sound("pills", -23)
def pill_swapped_off(): return accent((peak(slide([(0, E4), (.12, E4), (.4, A3)], 1.4, .01)), 0, -2), (peak(slide([(0, A3), (.12, A3), (.4, A2)], 1.5, .01, bright=.3)), .02, 0), (thump(66, 38, .25), .36, -6))          # and both drop back home

@sound("pills", -22)
def pill_places_on():                              # the air is sucked in, a pop, and somebody else stands there
    n = int(.42 * SR); t = np.arange(n) / n; suck = bp(hiss(.42, 71), 250, 1800) * t ** 3.5; suck[-300:] *= np.linspace(1, 0, 300); m = int(.07 * SR); u = np.arange(m) / SR; pop = np.sin(2 * np.pi * np.cumsum(210 + 520 * np.exp(-u * 70)) / SR) * np.exp(-u * 60)
    return accent((peak(suck), 0, -9), (peak(slide([(0, A2), (.40, E4)], .5, .01, bright=.3)), 0, -8), (peak(pop), .42, -2), (thump(75, 45, .16), .42, -8), (peak(slide([(0, E4 * 1.06), (.09, E4)], 1.2, .004, bright=.55)), .43, 0), (peak(slide([(0, A3)], 1.3, .004, bright=.4)), .45, -4))

# ---------------------------------------------------------------- the outfit and the photo (the rest of the interface: sounds_paper.py)
@sound("ui", -27)
def outfit_change(): return each(ev("R26_10", 3, 9, 13, 17), lambda x: lp(short(x, .3, .15), 5500))
@sound("ui", -25)
def photo_land():                                  # paper, and the board under it
    x = ev("R15_04", 0)[0]; return mix((peak(hp(short(x, .22, .14), 400)), 0, -3), (tap(9, .9, .1, 2800), .03, -1))

import sounds_cargo, sounds_people, sounds_land, sounds_paper    # (they add themselves to ALL)

# ----------------------------------------------------------------
def make(name):
    s = ALL[name]; NOW[0] = name; got = s["make"](); many = isinstance(got, (list, tuple)); got = got if many else [got]
    folder = os.path.join(OUT, s["group"]); os.makedirs(folder, exist_ok=True)
    for f in glob.glob(f"{folder}/{name}.ogg") + [f for f in glob.glob(f"{folder}/{name}_*.ogg") if re.fullmatch(re.escape(name) + r"_\d+", os.path.basename(f)[:-4])]: os.remove(f)
    for i, x in enumerate(got):
        x = np.nan_to_num(np.asarray(x, float))
        if not s["loop"]: x = end(start(x, .004, .02), 52, .06)
        x = to_level(x, s["lufs"], s["loop"])
        if s["wide"]: low = lp(np.tile(x, 2), 250, 1)[len(x):]; x = np.stack([x, low + np.roll(x - low, len(x) // 2)], 1)     # (the low end stays in the middle)
        sf.write(f"{folder}/{name}{f'_{i + 1}' if many else ''}.ogg", x.astype(np.float32), SR, format="OGG", subtype="VORBIS", compression_level=.45)
    return name, len(got), {k: sorted(v) for k, v in USED.items()}
def safe(name):
    try: return make(name)
    except Exception as e: return name, repr(e), {}
if __name__ == "__main__":
    want = [n for n, s in ALL.items() if not sys.argv[1:] or n in sys.argv[1:] or s["group"] in sys.argv[1:]]; used = {}
    with Pool(4) as p:
        for n, c, u in p.imap_unordered(safe, want, 1):
            if isinstance(c, str): print("FAILED", n, c)
            for k, v in u.items(): used.setdefault(k, set()).update(v)
    path = os.path.join(HERE, "..", "src", "used.json"); old = json.load(open(path)) if os.path.exists(path) else {}
    old = {k: [n for n in v if n not in want] for k, v in old.items()}
    for k, v in used.items(): old[k] = sorted(set(old.get(k, [])) | {n for n in v if n in want})
    json.dump({k: v for k, v in sorted(old.items()) if v}, open(path, "w"), indent=1)
    print(len(want), "sounds")
