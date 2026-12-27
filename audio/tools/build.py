"""Makes every game sound from the raw recordings and from scratch: build.py [group or id ...] (nothing: all).
A sound is a function below: its group, how loud it plays (see docs/SOUND.md), and what it returns: one array or several
takes. Files: godot/audio/sounds/<group>/<id>.ogg or <id>_1.ogg, <id>_2.ogg..."""
import inspect, json, os, sys
from multiprocessing import Pool
import soundfile as sf
from dsp import *
OUT = os.path.join(HERE, "..", "..", "godot", "audio", "sounds")
ALL = {}
def sound(group, lufs, loop=False, top=False):
    def wrap(f): ALL[f.__name__] = dict(group=group, lufs=lufs, loop=loop, make=f); return f
    return wrap
def ev(pat, *which, tail=.12, gate=18, low=40, most=None, more=0.):
    """The sounds of these numbers in a recording (survey.py shows the numbers)."""
    e = events(raw(pat)); return takes(pat, *[(e[i][0], min(e[i][1], e[i][0] + most) + more if most else e[i][1] + more) for i in which], tail=tail, gate=gate, low=low)
def body(xs, f=70, f1=38, sec=.25, gain=-3, at=.0):
    """Every take with weight under it."""
    hit = lambda x: float(np.argmax(level(x, .01, .002) > level(x, .01, .002).max() - 6)) * .002      # with the blow, not before it
    return [mix(peak(x), (thump(f * (1 + .06 * i), f1, sec), at + max(0, hit(x) - .006), gain)) for i, x in enumerate(xs)]
def each(xs, fn): return [fn(x) for x in xs]
def short(x, sec, out=.08): return fade(x[:int(sec * SR)], 0, out)
def scatter(sec, clips, per_second, seed, lo=-14, hi=0, spread=.12):
    """Small sounds strewn over a stretch that joins up with itself."""
    n = int(sec * SR); y = np.zeros(n); r = rng(seed)
    for _ in range(int(sec * per_second)):
        c = pitch(clips[r.integers(len(clips))], 1 + r.uniform(-spread, spread)) * db(r.uniform(lo, hi)); k = r.integers(n)
        idx = (k + np.arange(len(c))) % n; y[idx] += c
    return y
def strewn(x, sec, seed, piece=(.9, 2.1), xf=.12):
    """A long loop out of a short recording: pieces from anywhere in it, a little higher or lower, never two from the same spot running."""
    n, f = int(sec * SR), int(xf * SR); y = np.zeros(n); r = rng(seed); k = 0; last = -9 * SR
    while k < n:
        m = min(int(r.uniform(*piece) * SR), n - k); m = n - k if n - k - m < int(piece[0] * SR) else m
        while True:
            a = int(r.integers(0, len(x) - int((m + f) * 1.08) - 1))
            if abs(a - last) > .8 * SR: break
        last = a; c = pitch(x[a:a + int((m + f) * 1.08)], r.uniform(.94, 1.06))[:m + f]
        w = np.ones(len(c)); w[:f] = np.sin(np.linspace(0, np.pi / 2, f)); w[-f:] = np.cos(np.linspace(0, np.pi / 2, f))
        y[(k + np.arange(len(c))) % n] += c * w; k += m
    return y
def ring_noise(sec, seed, tilt, *shape):
    """Noise that joins up with itself, shaped by (Hz, dB) points."""
    n = int(sec * SR); X = np.fft.rfft(rng(seed).standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR); f[0] = f[1]
    g = (f / 1000) ** (tilt / 6.02) * db(np.interp(np.log(f), np.log([p[0] for p in shape]), [p[1] for p in shape]))
    g = g * np.clip(f / 38, 0, 1) ** 4                                       # nothing below hearing
    y = np.fft.irfft(X * g, n); return y / np.sqrt((y ** 2).mean()) * .1
def slow(n, seed, depth, *cycles):
    """A slow wave of level (dB) that joins up with itself."""
    t = np.arange(n) / n; r = rng(seed); y = sum(np.sin(2 * np.pi * (c * t + r.uniform())) for c in cycles) / len(cycles) ** .5
    return db(y * depth)

def whoosh(which, r, half=.2):
    """Cloth through the air, only the middle of the swing."""
    out = []
    for x in ev("R24_18", *which): k = int(np.argmax(level(bp(x, 200, 3000), .08, .005)) * .005 * SR); y = pitch(x[max(0, k - int(half * SR)):k + int(half * SR)], r); out.append(hp(y, 150) * np.sin(np.linspace(0, np.pi, len(y))) ** 1.3)
    return out

# ---------------------------------------------------------------- truck
SIX = "R16_56"                                     # one old truck, sputtering, at idle, pulling and strained
def exhaust(n, hz, seed, uneven=.3, dark=170):
    """Six cylinders firing, one of them weak: the weight the old recording has lost."""
    r = rng(seed); y = np.zeros(n); amp = np.array([1, .9, 1.05, .55, 1, .85]); t = np.arange(int(.09 * SR)) / SR
    p = np.sin(2 * np.pi * 62 * t) * np.exp(-t * 55) + .5 * np.sin(2 * np.pi * 118 * t) * np.exp(-t * 80); i = 0
    while True:
        k = int(i * SR / hz + r.normal(0, .006) * SR / hz)
        if k >= n: break
        k = max(0, k); q = p[:n - k]; y[k:k + len(q)] += q * (1 - uneven + uneven * amp[i % 6] + r.normal(0, .08)); i += 1
    return lp(y, dark)
def engine(a, b, guide, hz, sec, weight, seed, top=6500, grit=1.2):
    x, _ = straighten(clean(raw(SIX)[int(a * SR):int(b * SR)], raw(SIX)[int(.35 * SR):int(.6 * SR)] * .5, 8), guide, hz)
    x = lp(hp(steady(x), 45), top); x /= np.sqrt((x ** 2).mean()); e = exhaust(len(x), hz, seed); e /= np.sqrt((e ** 2).mean())
    return loop(drive((x + e * db(weight)) * .22, grit), sec, .6)
@sound("truck", -34, loop=True)
def engine_idle(): return engine(49, 54.2, [(0, 47), (5, 47)], 33, 5.4, 2, 1, 5000)      # 660 a minute
@sound("truck", -32, loop=True)
def engine_low(): return engine(10.5, 18, [(0, 58), (6, 74), (7.5, 72)], 70, 5.6, 0, 2)  # 1400
@sound("truck", -31.5, loop=True)
def engine_mid(): return engine(61, 74, [(0, 112), (8, 116), (13, 117)], 105, 8, -3, 3)  # 2100
@sound("truck", -29, loop=True)
def engine_high(): return bell(engine(61, 74, [(0, 112), (8, 116), (13, 117)], 140, 7, -4, 4, 7500, 2.2), 450, 3)   # 2800
@sound("truck", -37, loop=True)
def engine_coast():                                # foot off: the exhaust goes, the gears whine
    x, _ = straighten(raw(SIX)[int(61 * SR):int(74 * SR)], [(0, 112), (8, 116), (13, 117)], 85); x = lp(steady(x), 900)
    n = len(x); t = np.arange(n) / SR; w = np.sin(2 * np.pi * 340 * t + .4 * np.sin(2 * np.pi * 5.1 * t)) + .4 * np.sin(2 * np.pi * 680 * t)
    return loop(x / np.sqrt((x ** 2).mean()) + w * .10, 7, .6)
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
@sound("truck", -24)
def engine_cough():                                # out of gas
    s = clean(raw("G14_16")[int(38.6 * SR):int(43.6 * SR)], noise_of("G14_16", 2.0, 3.0), 14)
    out = []
    for i, (a, l) in enumerate(((.2, .9), (1.0, 1.1), (1.7, 1.3))):
        c = drive(peak(fade(pitch(s[int(a * SR):int((a + l) * SR)], .9 - .08 * i), .01, .25)), 2); out.append(mix(c, (exhaust(len(c) // 2, 17, i) * 3, .02, -8)))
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
    for p, a, b, r in (("G13_37", 9.15, 10.4, .9), ("R16_30", 3.5, 4.8, .62), ("R16_30", 5.2, 6.6, .7)): x = pitch(clean(cut(p, a, b), noise_of(p), 10), r); out.append(fade(lp(hp(x, 250), 5500), .1, .3))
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
def radiator_hiss(): x = lp(steady(raw("G39_23")[int(22 * SR):int(36 * SR)]), 4500); return loop(x * slow(len(x), 4, 1.5, 3, 7, 11), 6, .6)
@sound("truck", -20)
def radiator_burst():
    x = peak(lp(cut("G39_24", 4, 7), 7000)); return [mix((x[int(o * SR):] * env(len(x) - int(o * SR), (0, 0), (.015, 1), (.5, .45), (2 - o, 0)), .01, 0), (thump(90, 45, .3), 0, -13), (peak(lp(hiss(.3, 2), 500)) * env(int(.3 * SR), (0, 1), (.3, 0)), 0, -14)) for o in (0,)]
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

# ---------------------------------------------------------------- trailer
@sound("trailer", -22)
def hitch_clank():
    a = ev("R26_14", 1, 3, 12); b = ev("R16_35", 1); c = ev("R27_37", 5)
    return [mix(peak(lp(pitch(x, .75), 4500)), (thump(80, 45, .2), 0, -5)) for x in a + b + c]
@sound("trailer", -18)
def hitch_off(): k = ev("Hitting_chain", 5, 8); m = ev("R26_14", 1, 24); return [end(mix(peak(lp(pitch(m[i], .7), 4000)), (peak(lp(k[i], 6500)), .1, -9), (thump(75, 36, .35), 0, -2))) for i in range(2)]
@sound("trailer", -20)
def hitch_on(): m = ev("R26_14", 9)[0]; j = ev("R16_35", 1)[0]; return [mix(peak(lp(pitch(j, .8), 4000)), (peak(lp(m, 4500)), .13, -4), (thump(85, 45, .22), .13, -3))]
@sound("trailer", -38, loop=True)
def trailer_rattle():                              # it is heard for the whole drive: laid out anew, so that nobody learns it by heart
    return strewn(lp(steady(raw("R21_63")[int(3.9 * SR):int(12.7 * SR)], .8), 6500), 31, 17)
@sound("trailer", -26)
def trailer_creak(): return each(ev("G52_16", 5, 9) + ev("R22_45", 24, 28, 36), lambda x: lp(pitch(x, .8), 4500))
@sound("trailer", -31)
def chain_swing(): return each(ev("Rattling_chains", 2, 4, 8, 12, 9), lambda x: lp(pitch(x, .6), 5500))
# ---------------------------------------------------------------- road (loops are at 15 m/s; the game moves pitch and level with speed)
@sound("road", -38, loop=True)
def tyres_road():
    x = ring_noise(8, 11, -4, (40, -8), (90, 0), (180, -3), (700, 3), (1100, 1), (2500, -10), (8000, -24)); n = len(x); t = np.arange(n) / SR
    return x * (1 + .12 * np.sin(2 * np.pi * 52 * t)) * slow(n, 2, 1.2, 3, 5, 9)
def grit(seed, rate): s = ev("R11_01", 3, 5, 7, 9, 11, 13, 15, gate=20, tail=.03); return scatter(8, [peak(short(x, .09, .04)) for x in s], rate, seed, -18, 0, .3)
@sound("road", -35, loop=True)
def tyres_dirt():
    x = ring_noise(8, 12, -4.5, (40, -9), (110, -3), (300, 0), (900, 0), (2500, -5), (9000, -16)); n = len(x)
    g = grit(3, 34); return x * slow(n, 7, 2, 4, 7, 13, 22) + lp(g, 5500) * .1 / (np.sqrt((g ** 2).mean()) + 1e-9) * db(-5)
@sound("road", -37, loop=True)
def tyres_sand(): x = ring_noise(8, 13, -5, (40, -10), (150, -3), (400, 0), (1500, -3), (4000, -4), (9000, -14)); return x * slow(len(x), 9, 2.5, 3, 5, 11)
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
# ---------------------------------------------------------------- tiger
def big(x, r=.86, low=3): return bell(pitch(x, r), 95, low, .8)                           # a larger throat
@sound("tiger", -33, loop=True)
def tiger_breath():                                # a horse's slow breath in and out, in a larger chest
    x = clean(raw("R13_05"), noise_of("R13_05"), 12); r = .64; into, out = x[int(.28 * SR):int(1.28 * SR)], x[int(1.40 * SR):int(2.42 * SR)]
    into, out = (fade(bell(lp(hp(pitch(b, r), 55), t), 95, g, .8), .12, .3) for b, t, g in ((into, 2400, 1), (out, 1900, 5)))
    y = np.zeros(int(7.6 * SR))
    for at, b, gain, m in ((.1, into, -7, 1.), (1.75, out, 0, 1.), (4.0, into, -8, .96), (5.6, out, -2, .95)):
        b = pitch(b, m); k = int(at * SR); b = b[:len(y) - k]; y[k:k + len(b)] += fade(b, .02, .2) * db(gain)
    return y
@sound("tiger", -27)
def tiger_chuff():                                 # the soft fluttering snort of a calm one
    h = ev("Lion_growls_close_up", 1, 4, 6, 7); out = []
    for i, x in enumerate(h):
        x = lp(big(end(x), .9), 1800); t = np.arange(len(x)) / SR; out.append(fade(x * (.35 + .65 * np.clip(np.sin(2 * np.pi * (15 + i) * t), 0, 1)), .01, .1))
    return out
@sound("tiger", -20)
def tiger_growl(): return each(ev("G12_46", 1, 5, 6, 8, 12, 16, gate=22), lambda x: bell(lp(big(end(x), .84), 5500), 620, 6, .7))   # its throat, above the engine's rumble
@sound("tiger", -19)
def tiger_hiss(): return each(ev("G12_45", 3, 4, 5, 7, gate=22), lambda x: lp(big(end(x), .82), 7000))
@sound("tiger", -16)
def tiger_snarl(): return each(ev("Lion_growl_snarl", 4, 5, 6, 8, 10), lambda x: big(end(x), .88))
@sound("tiger", -12)
def tiger_roar():
    a = ev("Lion_growl_snarl", 2)[0]; b = ev("Two_lions", 4)[0]; c = ev("Short_lion_roars", 0)[0]; d = ev("Two_lions", 8)[0]
    low = big(ev("Deep_throated", 2, most=4)[0], 1.25, 4)
    return [end(mix(peak(big(x, r, 5)), (peak(lp(low[:int(len(x) / r)], 700)) * env(min(len(low), int(len(x) / r)), (0, 0), (.3, 1), (len(x) / r / SR * .7, 1), (len(x) / r / SR, 0)), 0, -5))) for x, r in ((a, .84), (b, .84), (c, .8), (d, .82))]
@sound("tiger", -13)
def tiger_lunge():                                 # all at once: the snarl that comes with the leap
    x = [ev("Lion_growl_snarl", 7)[0], ev("Lion_growl_snarl", 11)[0], ev("Lion_roars_snarls_1", 11)[0][int(.42 * SR):], ev("Lion_roars_snarls_1", 12)[0][int(.47 * SR):]]
    return [mix(peak(big(end(s), .87, 4)), (thump(72, 38, .35), .01, -6)) for s in x]
@sound("tiger", -27)
def tiger_eat():
    x = raw("Lion_eating"); return [fade(big(hp(x[int(a * SR):int(b * SR)], 60), .9), .04, .3) for a, b in ((4.0, 6.7), (11.5, 14.4), (20.0, 22.6), (24.0, 27.0))]
@sound("tiger", -27)
def tiger_step():                                  # a heavy soft paw on planks
    return [mix(peak(lp(short(pitch(x, .8), .25, .15), 700)), (thump(75, 50, .13), 0, -3), (peak(short(hp(c, 1500), .05, .03)), .02, -24)) for x, c in zip(ev("R28_55", 0, 1, 5, 6), ev("R22_35", 1, 3, 9, 10))]
@sound("tiger", -21)
def tiger_swipe():
    w = whoosh((2, 3, 8), 1.1); s = ev("Lion_growls_close_up", 0, 3)
    return [mix(peak(lp(x, 5000)), (peak(short(big(s[i % 2], .9), .5, .25)), .02, -5)) for i, x in enumerate(w)]

# ---------------------------------------------------------------- cage
@sound("cage", -24)
def cage_rattle():
    x = ev("Shaking_prison", 2)[0]; y = ev("Shaking_prison", 7, 9); return [fade(lp(s, 6000), .01, .15) for s in (x[:int(1.1 * SR)], x[int(1.2 * SR):int(2.5 * SR)], y[0], short(y[1], 1.3, .2))]
@sound("cage", -14)
def cage_slam():                                   # 250 kilos against the bars
    d = ev("R09_01", 1)[0]; m = ev("Metal_hits_against", 0, 1, 4, 5); r = ev("Shaking_prison", 7, 8, 2, 7); w = ev("G24_10_", 3, 4, 5, 6)
    return [end(mix(peak(lp(pitch(d, .85 + .05 * i), 4500)), (peak(lp(m[i], 5000)), .01, -9), (peak(lp(short(r[i], .6, .3), 5500)), .09, -13), (peak(lp(w[i], 1500)), 0, -7), (thump(64 + 3 * i, 34, .38), 0, -1))) for i in range(4)]
@sound("cage", -26)
def cage_bolt(): return each(ev("MECHLock", 3, 6, 8), lambda x: lp(pitch(x, .75), 6000))
@sound("cage", -23)
def cage_door(): x = ev("Jail_door", 5, 11); return [lp(end(x[0]), 5500), lp(end(short(x[1], 2.2, .3)), 5500)]
@sound("cage", -11)
def cage_burst():
    a = ev("R25_09", 4, 7); m = ev("Large_hard_metal", 0) + ev("Car_crash_no_motor", 1); w = ev("G26_12a", 2, 6); d = ev("R09_01", 1)[0]
    return [end(mix(peak(lp(pitch(m[i], .85), 5500)), (peak(lp(a[i], 5000)), .04, -3), (peak(w[i]), .1, -8), (peak(lp(d, 3000)), 0, -3), (thump(60, 28, .6), 0, 1))) for i in range(2)]
@sound("cage", -25, loop=True)
def cage_slide():
    x = raw("R26_07")[int(40.9 * SR):int(48.6 * SR)]; x = lp(steady(pitch(x, .8), .6, 1.), 3500); from check import seam
    return min((loop(x[int(o * SR):], sec, 1.) for o in (0, .4, .8, 1.3) for sec in (4.6, 5, 5.4, 5.8)), key=lambda y: seam(y)[1])
@sound("cage", -26)
def strap_on(): x = ev("G27_01", 3)[0]; return [fade(lp(pitch(x[int(a * SR):int((a + .9) * SR)], 1.25), 6500), .01, .08) for a in (.3, 3.2)]
@sound("cage", -25)
def strap_off(): b = ev("Hitting_chain", 7, 8); c = ev("R26_10", 7, 11); return [mix(peak(lp(short(c[i], .5, .2), 5000)), (peak(lp(b[i], 6500)), .1, -6)) for i in range(2)]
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
def bed(pat, a, b, sec, top, xf=2., low=30): return loop(steady(lp(hp(raw(pat)[int(a * SR):int(b * SR)], low), top), 6, .6), sec, xf)
@sound("world", -40, loop=True)
def wind_flats(): return bed("Jim_Cook", 4, 70, 40, 2600)
@sound("world", -37, loop=True)
def wind_canyon(): return bed("G55_10", 4, 75, 36, 1500)
@sound("world", -34, loop=True)
def wind_ledge(): return bed("Whistling_wind_good", 3, 55, 34, 2400)
@sound("world", -36, loop=True)
def wind_ride():                                   # the air at 20 m/s round your ears
    x = ring_noise(20, 31, -5, (40, -9), (120, -3), (350, 0), (900, -2), (2500, -9), (8000, -20)); return x * slow(len(x), 3, 3.2, 1, 3, 7, 16, 31)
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
@sound("world", -42, loop=True)
def insects_dusk(): return bed("R24_14", 2, 60, 24, 7000, 1.5, 900)
@sound("world", -40, loop=True)
def flies(): return bed("R27_36", 2, 38, 14, 5000, 1.5, 110)

# ---------------------------------------------------------------- stops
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
@sound("stops", -30)
def pump_ding(): return [fade(ring([2093, 4210, 5650, 1046], [.9, .4, .25, .5], [0, -9, -14, -18], 1.1, 2), .001, .2)]
@sound("stops", -25)
def nozzle(): return each(ev("MECHClik", 7, 8, 9), lambda x: mix(peak(lp(x, 6000)), (thump(120, 80, .08), 0, -10)))
@sound("stops", -26)
def shop_bell(): return each(ev("R04_62", 0, 4, 5, gate=22, tail=.3), lambda x: hp(end(x), 300))
@sound("stops", -26)
def shop_door(): return each(ev("Old_shack", 9, 11, 13), lambda x: lp(end(x), 6000))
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
def steel(f, sec, seed, swell=.35, bend=0., bright=.35, wob=5.2):
    """A slide guitar far away: plucked, its start hidden, trembling."""
    x = pluck(f, sec + .3, bright, .9985, seed) + .6 * pluck(f * 1.003, sec + .3, bright * .8, .9985, seed + 1)
    n = len(x); t = np.arange(n) / SR; r = 1 + bend * np.exp(-t * 3.5) + .0025 * np.sin(2 * np.pi * wob * t) * np.clip(t - .4, 0, 1); x = np.interp(np.cumsum(r), np.arange(n), x, right=0)
    x = x * env(n, (0, 0), (swell, 1), (sec * .5, .8), (sec, 0)) * (1 - .22 * np.clip(t - .2, 0, 1) * (1 + np.sin(2 * np.pi * wob * t)) / 2); return lp(hp(x, 60), 3200)
def hero(thud, notes, sec, wet=-7, seed=1):
    parts = [(thump(*thud), .02, 0), (lp(hiss(.25, seed), 260) * env(int(.25 * SR), (0, 0), (.02, 1), (.25, 0)), .02, -10)] if thud else []
    for f, at, g, kw in notes: parts.append((peak(steel(f, sec - at, int(f), **kw)), at, g))
    return end(fade(room(mix(*parts), 3.2, wet, 1900, seed), .01, 1.8), 50, .6)
A2, E2, E3, A3, E4 = 110., 82.41, 164.81, 220., 329.63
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

# ---------------------------------------------------------------- the interface: painted planks, never a beep
def tap(k, r, sec, top):
    x = pitch(ev("R19_09", k)[0], r); a = max(0, int((np.argmax(level(x, .004, .001)) * .001 - .003) * SR)); x = x[a:a + int(2.2 * sec * SR)]; return peak(fade(lp(x, top) * np.exp(-np.arange(len(x)) / SR * 3 / sec), .0005, sec * .4))
@sound("ui", -38)
def ui_hover(): return [hp(tap(k, r, .035, 4200), 250) for k, r in ((7, 1.5), (15, 1.6), (20, 1.5))]       # a fingernail on paint
@sound("ui", -28)
def ui_click(): return [mix(tap(k, 1.35, .08, 4500), (thump(190, 130, .04), 0, -8)) for k in (5, 9, 15)]
@sound("ui", -29)
def ui_back(): return [mix(tap(k, .95, .1, 2600), (thump(130, 85, .06), 0, -6)) for k in (15, 5)]
@sound("ui", -30)
def ui_open():                                     # a board swings in
    c = ev("R27_16", 2)[0]; return mix((peak(lp(short(pitch(c, 1.3), .16, .1), 3000)), 0, -10), (tap(5, 1.1, .1, 3500), .09, 0))
@sound("ui", -31)
def ui_close(): return mix(tap(9, .85, .12, 2400), (thump(105, 70, .08), 0, -5))
@sound("ui", -27)
def ui_deny(): return mix(tap(5, .7, .09, 1500), (tap(15, .62, .11, 1300), .13, -1))            # shut: it knocks twice and stays
@sound("ui", -27)
def outfit_change(): return each(ev("R26_10", 3, 9, 13, 17), lambda x: lp(short(x, .3, .15), 5500))
@sound("ui", -30)
def score_tick(): return [mix(tap(k, 1.15, .06, 3800), (thump(160, 120, .035), 0, -9)) for k in (5, 9, 15, 11)]
@sound("ui", -23)
def score_sum(): return mix(tap(5, .8, .16, 3000), (thump(95, 55, .14), 0, -3))
@sound("ui", -25)
def photo_land():                                  # paper, and the board under it
    x = ev("R15_04", 0)[0]; return mix((peak(hp(short(x, .22, .14), 400)), 0, -3), (tap(9, .9, .1, 2800), .03, -1))

# ----------------------------------------------------------------
def make(name):
    s = ALL[name]; NOW[0] = name; got = s["make"](); many = isinstance(got, (list, tuple)); got = got if many else [got]
    folder = os.path.join(OUT, s["group"]); os.makedirs(folder, exist_ok=True)
    for f in glob.glob(f"{folder}/{name}.ogg") + [f for f in glob.glob(f"{folder}/{name}_*.ogg") if re.fullmatch(re.escape(name) + r"_\d+", os.path.basename(f)[:-4])]: os.remove(f)
    for i, x in enumerate(got):
        x = np.nan_to_num(np.asarray(x, float))
        if not s["loop"]: x = end(start(x, .004, .02), 52, .06)
        x = to_level(x, s["lufs"], s["loop"])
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
