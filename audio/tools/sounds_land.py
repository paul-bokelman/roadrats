"""The land by the hour (air_*, wire_hum, owl, coyote_far), the clock's three hero sounds, and the pump going up (groups world,
hero, stops). Recipes as in build.py, which reads this file."""
from recipe import *
def low_air(sec, seed, deep=0.):
    """Dry air with nothing in it: felt more than heard, all of it under 250 Hz."""
    return ring_noise(sec, seed, -6, (40, -6 + deep), (80, 0), (180, -5), (400, -22), (1200, -44), (6000, -60))
def swells(n, seed, count, rise=(1.5, 3), hold=(2, 6), fall=(2.5, 4.5)):
    """A level that comes up out of nothing `count` times and goes again, and joins up with itself."""
    r = rng(seed); y = np.zeros(n)
    for c in (np.arange(count) + r.uniform(0, 1, count)) / count * n:
        a, h, f = (int(r.uniform(*k) * SR) for k in (rise, hold, fall)); e = np.concatenate([np.sin(np.linspace(0, np.pi / 2, a)) ** 2, np.ones(h), np.cos(np.linspace(0, np.pi / 2, f)) ** 2]) * r.uniform(.5, 1)
        k = (int(c) + np.arange(len(e))) % n; y[k] = np.maximum(y[k], e)
    return y
def unit(x): return x / (np.sqrt((x ** 2).mean()) + 1e-12)
def cicadas(sec, seed, count):
    """Heat that sings: a wall of insects far higher than a voice, rasping, in slow swells with nothing between them."""
    x = raw("R01_42")[int(3 * SR):int(36 * SR)]; n = int(sec * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for i, (rate, hz) in enumerate(((1.7, 118.), (2.05, 94.))):
        c = unit(strewn(bp(pitch(x, rate), 3800, 9500), sec, seed + i, (1.4, 3.))[:n]); rasp = 1 - .55 * (.5 + .5 * np.sin(2 * np.pi * hz * t + 3 * np.sin(2 * np.pi * .31 * t + i))) ** 2
        y += c * rasp * swells(n, seed + 10 * i, count - i) * db(-3 * i)
    return y
def far(x, sec=2.2, wet=-5, dark=2600, seed=1): return room(x, sec, wet, dark, seed, .06)      # a long way off, across open ground
def put(y, x, at, gain=0):
    k = (int(at * SR) + np.arange(len(x))) % len(y); y[k] += x * db(gain)

@sound("world", -41, loop=True, wide=True, kind=(20, 60, 150, 9000))
def air_midday():                                  # white heat: the cicadas' shimmer, and dry air under it
    return low_air(34, 3) * slow(34 * SR, 4, 2.5, 1, 2, 5) + cicadas(34, 5, 4) * .085
@sound("world", -43, loop=True, wide=True, kind=(20, 60, 100, 6000))
def air_golden(): return low_air(38, 6) * slow(38 * SR, 7, 2.5, 1, 3, 4) + cicadas(38, 8, 2) * .03       # the cicadas thin out. (Its birds are bird_evening: never in the same place twice)
@sound("world", -31, kind=(1, 7, 1200, 5500))
def bird_evening():                                # golden hour: a canyon wren's falling song, a meadowlark, far off
    wren = takes("R30_39", (1.96, 6.33), tail=.3, gate=24)[0]; lark = takes("R30_40", (2.66, 4.74), (10.88, 12.43), tail=.3, gate=24)
    return [far(lp(peak(x), 5500), 1.6, -7, 3200, i) for i, x in enumerate((wren, lark[0], lark[1]))]
def crickets(pat, a, b, sec, seed, rate=1., low=1700): return unit(strewn(bp(pitch(raw(pat)[int(a * SR):int(b * SR)], rate), low, 9000), sec, seed, (1.2, 2.6))[:int(sec * SR)])
@sound("world", -41, loop=True, wide=True, kind=(15, 60, 300, 6000))
def air_dusk():                                    # the crickets come in: one near, more behind him
    n = 26 * SR; return low_air(26, 9) * .8 + crickets("R01_26", .8, 22.8, 26, 1) * .05 * slow(n, 2, 2.5, 2, 3, 7) + crickets("R28_15", .3, 21, 26, 2, .88) * .028 * slow(n, 3, 4, 1, 3, 5)
@sound("world", -43, loop=True, wide=True, kind=(20, 60, 60, 4000))
def air_night():                                   # a wide quiet: the far crickets, and a great deal of nothing
    n = 32 * SR; return low_air(32, 11, 3) * slow(n, 12, 3, 1, 2, 3) + lp(crickets("R01_45", 4.9, 22, 32, 4, 1., 1800), 6000) * .02 * slow(n, 5, 4, 1, 2, 5)
@sound("world", -41, loop=True, kind=(15, 60, 120, 1500))
def wire_hum():                                    # wind in the telegraph wire: it finds one note of the wire, then another, and lets go
    sec = 26; n = sec * SR; f = np.fft.rfftfreq(n, 1 / SR); y = np.zeros(n); base = 61.3
    for i, (k, g) in enumerate(((4, -3), (5, 0), (6, -2), (7, -6), (9, -9), (11, -14))):
        X = np.fft.rfft(rng(40 + i).standard_normal(n)); tone = unit(np.fft.irfft(X / (1 + ((f - base * k * (1 + .002 * i)) / .7) ** 2), n))      # a note that wavers as the wind does
        y += tone * db(g) * swells(n, 60 + i, 3, (2, 4), (1, 4), (3, 6))
    air = ring_noise(sec, 9, -4, (100, -20), (300, 0), (700, -6), (2000, -24), (6000, -50)); return y * .1 + air * .12 * slow(n, 3, 3, 1, 2, 3)
@sound("world", -30, kind=(1.5, 6, 150, 1200))
def owl(): h = takes("R01_27", (2.6, 5.15), (6.6, 9.15), tail=.2, gate=14); return [far(peak(x), 2., -8, 1500, i) for i, x in enumerate((h[0], h[1], pitch(h[0], .93)))]
@sound("world", -31, kind=(2, 9, 250, 2200))
def coyote_far():                                  # a dog's howls, higher and thinner, a mile away
    return [far(peak(lp(pitch(x, 1.24 + .04 * i), 3200)), 2.8, -4, 2200, i) for i, x in enumerate(takes("G12_13", (11.0, 15.3), (1.62, 5.8), (18.7, 22.3), tail=.3, gate=14, low=250))]

# ---------------------------------------------------------------- the clock speaks (instead of a score): A and E only
@sound("hero", -22)
def hero_golden(): return hero(None, ((E3, .0, -9, dict(swell=1.)), (A3, .6, -8, dict(swell=1.2)), (E4, 1.4, -10, dict(swell=1.5, bend=-.02))), 6.5, -4)       # the light turns: it opens upwards
@sound("hero", -22)
def hero_dusk(): return hero(None, ((E4, .0, -10, dict(swell=1.2, bright=.25)), (A3, .9, -8, dict(swell=1.4, bright=.3)), (E3, 1.9, -9, dict(swell=1.6, bright=.25))), 7.5, -4, 2)   # and comes down again
@sound("hero", -19)
def hero_night(): return hero((54, 27, 1.2), ((E2, .1, -7, dict(swell=.5, bend=.02)), (A2 / 2, .8, -6, dict(swell=1.2)), (E2 / 2 * 1.005, 1.6, -11, dict(swell=1.6))), 8, -6, 3)       # dark: the buyer is gone

# ---------------------------------------------------------------- stops
@sound("stops", -11, kind=(2.5, 7, 40, 1500))
def pump_explode():                                # the pump goes up: a thud in the chest, the boom, and glass and tin coming down
    glass = ev("G26_09", 4, 7); tin = ev("R15_07", 2, 6, 9, 11); out = []
    for i, (pat, a, b) in enumerate((("R09_48", 1.1, 6.8), ("G33_18", 8.2, 11.6))):
        x = peak(fade(raw(pat)[int(a * SR):int(b * SR)], .002, 1.5)); n = len(x); t = np.arange(n) / SR
        boom = lp(x, 7000) * np.exp(-t * 2.6) + lp(x, 1400) * np.exp(-t * 1.1) * .9 + lp(x, 300) * np.exp(-t * .55) * 1.2          # the top dies first
        r = rng(90 + i); rain = [(peak(hp(glass[j % 2], 900)), .55 + .5 * j + r.uniform(0, .2), -15 - 3 * j) for j in range(2)] + [(peak(bp(pitch(tin[(i + j) % 4], r.uniform(.8, 1.2)), 300, 6000)), .8 + .45 * j + r.uniform(0, .25), -13 - 3 * j) for j in range(4)]
        out.append(end(mix(peak(boom), (thump(52, 24, .9), 0, 1), (peak(lp(hiss(.5, i), 500)) * env(int(.5 * SR), (0, 1), (.5, 0)), 0, -8), *rain), 48, .3))
    return out
@sound("stops", -30, loop=True, kind=(8, 40, 80, 3500))
def pump_fire():                                   # what burns afterwards: a low roar, and it crackles
    x = raw("R27_25"); return bell(loop(steady(lp(hp(x[int(3 * SR):int(40 * SR)], 50), 5500), 3, .7), 14, 1.5), 120, 4, .7)

# ---------------------------------------------------------------- the winds, darker: under the voices, with only a breath of hush left above them
def dark_bed(pat, a, b, sec, split, hush, top, xf=2., shape=lambda x: x):
    """A long loop of a recording: what lies under `split` Hz as it is, the rest `hush` dB down."""
    x = hp(raw(pat)[int(a * SR):int(b * SR)], 30); return loop(steady(shape(lp(x, split, 3) + db(hush) * bp(x, split, top)), 6, .6), sec, xf)
@sound("world", -40, loop=True, wide=True)
def wind_flats(): return dark_bed("Jim_Cook", 4, 70, 40, 320, -15, 2600)
@sound("world", -37, loop=True, wide=True)
def wind_canyon(): return dark_bed("G55_10", 4, 75, 36, 300, -12, 1500, shape=lambda x: bell(x, 145, -9, 3))            # (its howl stood out as one note)
@sound("world", -34, loop=True, wide=True)
def wind_ledge(): return dark_bed("Whistling_wind_good", 3, 55, 34, 300, -11, 2400)                    # the ravine: some of its whistle stays
@sound("world", -36, loop=True, wide=True)
def wind_ride():                                   # the air at 20 m/s round your ears: it buffets, low; it does not hiss
    n = 24 * SR; x = ring_noise(24, 31, -4, (40, -14), (80, -4), (140, 0), (260, -3), (450, -15), (1200, -32), (5000, -48))
    f = lp(rng(7).standard_normal(n + SR), 9, 2)[SR // 2:SR // 2 + n]; f /= np.abs(f).max(); f[-SR:] = f[-SR:] * np.linspace(1, 0, SR) + f[:SR][::-1] * 0 ; flutter = db(4 * f * np.minimum(1, np.minimum(np.arange(n), n - np.arange(n)) / SR))
    return x * flutter * slow(n, 3, 3.2, 1, 3, 7, 16)
