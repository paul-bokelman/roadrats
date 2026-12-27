"""Three moments of the game, mixed from the finished files the way the game should mix them: scenes.py [name].
Writes docs/pictures/sound/<name>.wav and its picture. Nothing is made louder here than its own level says, unless noted."""
import sys, subprocess
import soundfile as sf
from dsp import *
from build import ALL, OUT
import pyloudnorm
from listen import bands, centroid
import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
DOCS = os.path.join(HERE, "..", "..", "docs", "pictures", "sound")
def file(name, take=None):
    g = ALL[name]["group"]; fs = sorted(glob.glob(f"{OUT}/{g}/{name}.ogg") or [f for f in glob.glob(f"{OUT}/{g}/{name}_*.ogg") if re.fullmatch(re.escape(name) + r"_\d+", os.path.basename(f)[:-4])]); return sf.read(fs[(take or 0) % len(fs)])[0]
class Scene:
    def __init__(s, sec): s.n = int(sec * SR); s.y = np.zeros((s.n, 2)); s.marks = []
    def place(s, x, at, gain=0, pan=0., wide=0.):
        """pan -1 to 1; wide: a few milliseconds between the ears, for things all round us."""
        k = int(at * SR); x = x[:s.n - k]; a = (pan + 1) * np.pi / 4; g = db(gain) * 2 ** .5; d = int(wide * SR); s.y[k:k + len(x), 0] += x * np.cos(a) * g; s.y[k:k + len(x), 1] += (lp(x, 250, 1) + np.roll(x - lp(x, 250, 1), d) if d else x) * np.sin(a) * g
    def hit(s, name, at, gain=0, pan=0., take=0, far=0, rate=1., mark=False):
        x = pitch(file(name, take), rate); x = lp(x, 9000 / (1 + far)) if far else x
        s.place(x, at, gain, pan); mark and s.marks.append((at, name))
    def bed(s, name, gains, rate=None, pan=0., wide=.011):
        """A loop under the whole scene; gains and rate are (seconds, value) points."""
        x = file(name); t = np.arange(s.n) / SR; r = np.interp(t, *zip(*rate)) if rate else np.ones(s.n); pos = np.cumsum(r) % (len(x) - 1); y = np.interp(pos, np.arange(len(x)), x)
        s.place(y * db(np.interp(t, *zip(*gains))), 0, 0, pan, wide)
    def engine(s, revs, load, gain=0):
        """The five loops crossfaded by revs (firing frequency in Hz) and load (0 coasting, 1 pulling)."""
        t = np.arange(s.n) / SR; hz = np.interp(t, *zip(*revs)); ld = np.interp(t, *zip(*load)); own = [33, 70, 105, 140]; names = ["engine_idle", "engine_low", "engine_mid", "engine_high"]; y = np.zeros(s.n); lg = np.log(np.maximum(hz, 20))
        for i, (h, nm) in enumerate(zip(own, names)):
            pts = [np.log(o) for o in own]; w = np.interp(lg, pts, np.eye(4)[i]); x = file(nm); pos = np.cumsum(hz / h) % (len(x) - 1); pull = 1. if i == 0 else db(-9 * (1 - ld)); y += np.interp(pos, np.arange(len(x)), x) * np.sqrt(w) * pull
        x = file("engine_coast"); pos = np.cumsum(hz / 85) % (len(x) - 1); y += np.interp(pos, np.arange(len(x)), x) * np.sqrt(np.clip(1 - ld, 0, 1)) * np.clip((hz - 45) / 25, 0, 1); y *= np.clip((hz - 12) / 14, 0, 1); s.place(y, 0, gain, 0, .007)
    def out(s, name):
        os.makedirs(DOCS, exist_ok=True); y = s.y; pk = np.abs(y).max(); over = pk > db(-1); y = np.where(np.abs(y) > .7, np.sign(y) * (.7 + .19 * np.tanh((np.abs(y) - .7) / .19)), y); sf.write(f"{DOCS}/{name}.wav", y.astype(np.float32), SR, subtype="PCM_16")
        m = y.mean(1); lv = level(m, .1, .02); b = bands(m); fl = np.percentile(lv, 20); l = pyloudnorm.Meter(SR).integrated_loudness(y); st = [round(float(l_), 1) for l_ in np.percentile(lv, [10, 50, 90])]
        print(f"{name}: {l:.1f} LUFS, peak {20*np.log10(pk):.1f}{' (softly limited)' if over else ''}, level quiet/middle/loud {st}, biggest over bed {lv.max()-np.median(lv):.0f} dB, sides {10*np.log10(((y[:,0]-y[:,1])**2).mean()/((y[:,0]+y[:,1])**2).mean()):.0f} dB, bands <80 80-250 250-1k 1-3k 3-8k >8k {[round(float(v)) for v in b]}")
        fig, (a, q) = plt.subplots(2, 1, figsize=(17, 6.6), height_ratios=[1, 2], sharex=True); t = np.arange(len(lv)) * .02; a.plot(t, lv, c="teal", lw=1); a.set_ylim(-60, 0); a.axhspan(-24, -16, color="orange", alpha=.18); a.text(.1, -19, "voices", fontsize=8); a.set_ylabel("dBFS"); a.set_title(f"{name}   {l:.0f} LUFS", loc="left")
        f, tt, z = signal.spectrogram(m, SR, nperseg=2048, noverlap=1024); d = 10 * np.log10(z + 1e-14); q.pcolormesh(tt, f, d, vmin=-110, vmax=-45, cmap="magma", rasterized=True); q.set_yscale("log"); q.set_ylim(40, 14000); q.set_ylabel("Hz"); q.set_xlabel("seconds")
        for i, (at, n) in enumerate(s.marks): a.text(at, -5 - 6 * (i % 4), n, fontsize=7); a.axvline(at, c="grey", lw=.4)
        fig.tight_layout(); fig.savefig(f"{DOCS}/{name}.png", dpi=75); plt.close(fig)
def road(s, revs, load, speed, seed, dirt=0, busy=1.):
    """The truck under way: engine, tyres, air, and the old wood talking on bumps."""
    s.engine(revs, load); g = [(t, 20 * np.log10(max(v, .3) / 15)) for t, v in speed]; r = [(t, .6 + .4 * v / 15) for t, v in speed]
    s.bed("tyres_dirt" if dirt else "tyres_road", [(t, max(x, -30)) for t, x in g], r); s.bed("wind_ride", [(t, max(1.5 * x - 4, -40)) for t, x in g], r, wide=.017); s.bed("trailer_rattle", [(t, max(x - 5, -40)) for t, x in g], r, .15); s.bed("wind_flats", [(0, 0), (1, 0)], wide=.023)
    rg = rng(seed); t = rg.uniform(.6, 2); i = 0; T = s.n / SR
    while t < T - 1:                                   # bumps come in twos and threes, then nothing for a while
        v = np.interp(t, *zip(*speed)) / 15
        for k in range(rg.integers(1, 4)):
            if v < .25 or t + k * .3 > T - 1: break
            at = t + k * rg.uniform(.16, .34); s.hit("body_knock", at, rg.uniform(-11, -3) * 1. + 20 * np.log10(v), rg.uniform(-.4, .4), rg.integers(9), rate=rg.uniform(.92, 1.08))
            if rg.random() < .35: s.hit("hitch_clank", at + .09, rg.uniform(-15, -8), .1, rg.integers(9), rate=rg.uniform(.92, 1.06))
        if rg.random() < .6: s.hit(("wood_creak", "trailer_creak", "chain_swing")[rg.integers(3)], t + rg.uniform(.3, .9), rg.uniform(-7, 0), rg.uniform(-.6, .6), rg.integers(9), rate=rg.uniform(.92, 1.08))
        t += rg.uniform(1.8, 5.5) / busy
def driving_calm():
    s = Scene(60); revs = [(0, 88), (12, 94), (19, 104), (24, 118), (24.7, 74), (31, 96), (40, 94), (43, 74), (51, 66), (60, 82)]; load = [(0, .5), (12, .6), (18, 1), (24, 1), (24.2, 0), (24.8, .1), (25.2, .9), (32, .6), (40, .5), (42, .1), (50, .1), (52, .6), (60, .6)]
    road(s, revs, load, [(0, 11), (8, 13), (20, 12), (24, 13.5), (34, 17.5), (41, 17), (47, 11), (54, 10), (60, 13)], 4); s.hit("gear_shift", 24.25, 0, -.1, 1)
    for a, g in ((0, -7), (5.0, -8), (10.1, -7), (28, -8), (33, -8), (46, -9), (51, -8)): s.place(file("tiger_breath"), a, g + 1, .1)
    s.hit("tiger_chuff", 16.2, 0, .12, 1, mark=True); s.hit("bird_hawk", 36.5, 2, -.7, 0, mark=True); s.hit("wind_gust", 40, -7, .4, 1); s.hit("tiger_step", 20.4, 0, .1, 0); s.hit("tiger_step", 21.1, 0, .15, 2); s.hit("glass_clink", 13.3, -4, .3, 1); s.hit("horn_tap", 55.2, -8, -.1, 1, mark=True); s.out("driving_calm")
def tiger_trouble():
    s = Scene(30); road(s, [(0, 92), (18, 98), (19.5, 80), (21, 58), (30, 66)], [(0, .6), (17, .7), (19, 0), (24, .1), (27, .6), (30, .7)], [(0, 15), (18, 15), (22, 9), (30, 9)], 9); h = s.hit
    h("tiger_step", 2, 2, .1, 0); h("tiger_step", 2.7, 2, .2, 1); h("tiger_growl", 3.4, -5, .15, 0, mark=True); h("tiger_step", 7.0, 3, 0, 2); h("cage_rattle", 7.4, -5, .1, 2, mark=True); h("tiger_growl", 8.8, -1, .15, 1); h("tiger_hiss", 12.6, -3, .15, 0, mark=True)
    h("cage_rattle", 13.6, -1, .1, 0); h("tiger_snarl", 14.7, -3, .15, 1, mark=True); h("cage_rattle", 15.8, 0, .1, 1); h("cage_slam", 17.6, -4, .1, 1, mark=True); h("trailer_creak", 18.1, 2, .1, 3); h("chain_swing", 18.0, 2, .2, 1); h("tiger_growl", 18.6, 0, .15, 4)   # then it holds its breath
    h("tiger_lunge", 22.0, 0, .1, 1, mark=True); h("cage_slam", 22.22, 0, .1, 2, mark=True); h("cage_rattle", 22.7, 0, .1, 3); h("brake_squeal", 22.6, 0, 0, 0); h("tiger_roar", 24.1, 0, .12, 0, mark=True); h("chain_swing", 23.4, 0, .2, 2); s.out("tiger_trouble")
def stop_arrival():
    s = Scene(30); s.engine([(0, 80), (2.5, 62), (5, 34), (8.6, 33), (8.62, 8), (30, 8)], [(0, .1), (4, 0), (30, 0)]); s.bed("tyres_dirt", [(0, -2), (3, -7), (5.2, -22), (5.8, -70), (30, -70)], [(0, 1), (5.5, .6), (30, .6)]); s.bed("trailer_rattle", [(0, -6), (5, -20), (6, -70), (30, -70)]); s.bed("wind_flats", [(0, 0), (8, 0), (14, 4), (30, 4)], wide=.023); h = s.hit
    h("brake_squeal", 3.9, 0, 0, 0, mark=True); h("trailer_creak", 5.5, 0, .2, 1); h("hitch_clank", 5.7, -4, .1, 0); h("handbrake_on", 6.9, 0, .1, 0); h("engine_stop", 8.6, 0, 0, 0, mark=True); h("hero_arrive", 10.9, -3, 0, 0, mark=True)
    r = rng(3); t = 12.9
    while t < 29: h("metal_tick", t, r.uniform(-6, 0), .05, r.integers(7), rate=r.uniform(.94, 1.06)); t += .55 + (t - 12.9) * .09 + r.uniform(0, .7)
    h("truck_door_open", 13.6, 0, -.4, 0); h("land", 14.5, -3, -.4, 0); h("truck_door_close", 15.4, 0, -.4, 0, mark=True)
    for i in range(12): h("step_ground", 16.5 + i * .56 + r.uniform(-.03, .03), r.uniform(-3, 0), -.35 + i * .065, i)
    h("sign_squeak", 18.7, 0, .7, 1, far=.6); h("bird_raven", 20.1, 0, -.7, 1, mark=True); h("shop_door", 23.2, 0, .4, 0); h("shop_bell", 23.35, 0, .4, 0, mark=True); s.bed("fridge_hum", [(0, -70), (23.4, -70), (25, 0), (30, 0)], pan=.3); s.bed("neon_buzz", [(0, -70), (21, -40), (24, -3), (30, -3)], pan=.55)
    for i in range(3): h("step_floor", 24.0 + i * .6, 0, .4, i)
    h("keeper_gas", 26.7, 0, .5, 1, mark=True); s.out("stop_arrival")
if __name__ == "__main__":
    for f in (driving_calm, tiger_trouble, stop_arrival): (not sys.argv[1:] or f.__name__ in sys.argv[1:]) and f()
