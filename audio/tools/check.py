"""Doubts every finished sound: check.py [group...]. Draws a sheet per group (level, spectrogram, numbers) into
src/sheets/ and lists what looks wrong. Exit code 1 if anything does. Reads what the game will read: the .ogg files.
What a sound's name promises (length, where the middle of its spectrum lies) is on its recipe (`kind=`), else in KIND, else
its group's. Beds must be dark and without a steady tone; no loop but an event's may be constant in 1 to 4 kHz; a single sound must not be one bare tone (docs/SOUND.md)."""
import glob, os, re, sys
import numpy as np, soundfile as sf
from scipy import signal
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from dsp import SR, HERE, loud, level, alike, bp
from listen import bands, centroid, tones
from build import ALL, OUT
SHEETS = os.path.join(HERE, "..", "src", "sheets")
# id: (shortest, longest seconds, lowest, highest middle of the spectrum in Hz): what its name promises. Others: by group
KIND = {"tin_creak": (.5, 4, 200, 2600), "spanner_chime": (.5, 4.5, 900, 5000), "bottle_open": (.4, 1.2, 1500, 7500), "step_small": (.02, .2, 600, 5000), "hiccup": (.12, .45, 200, 1800), "burp": (.25, 1.8, 100, 1200), "gulp": (.1, 1.4, 90, 700), "pill_swallow": (.2, .8, 90, 1500), "pill_float_on": (1.5, 5, 100, 1500), "truck_crash": (.6, 4, 60, 2500), 
        "metal_tick": (.02, .3, 900, 4500), "thunder_far": (5, 14, 30, 300), "bridge_groan": (1.5, 5, 50, 700), "engine_start": (1.5, 7, 60, 1500),
        "engine_fail": (1, 7, 60, 1500), "engine_stop": (1, 6, 40, 1200), "hero_delivered": (4, 11, 50, 500), "wind_gust": (3, 6, 40, 900), "glass_break": (.2, 2.5, 1200, 6500), "horn": (.8, 3, 250, 1800), "bird_hawk": (1, 4, 1200, 4500),
        "bird_raven": (.4, 4, 600, 3500), "truck_door_open": (.05, 1.4, 100, 3500), "cattle_moo": (.6, 4, 100, 1500)}
ONE_NOTE = ("horn_tap", "metal_tick", "gulp", "pill_swallow", "spanner_chime")            # made from one tone: their takes are alike on purpose
BEDS = re.compile(r"engine_(idle|low|mid|high|coast)|tyres_(road|dirt|sand|soft)|wind_(flats|canyon|ledge|ride)|air_\w+")   # heard all drive long, under the voices
NOTES = ("horn", "horn_tap", "pump_ding", "spanner_chime", "metal_tick", "till", "wire_hum", "float_hover")   # a note is what they are
def voice_share(x):
    """dB of the whole that lies in 300 Hz to 3 kHz, where the voices are."""
    f, p = signal.welch(x, SR, nperseg=min(8192, len(x))); return float(10 * np.log10(p[(f >= 300) & (f < 3000)].sum() / (p.sum() + 1e-20) + 1e-9))
def one_tone(x):
    """The share of a sound's energy that lies within 4% of its strongest frequency: near 1 it is a beep."""
    f, p = signal.welch(x, SR, nperseg=min(4096, len(x))); k = int(np.argmax(p)); return float(p[(f > f[k] * .96) & (f < f[k] * 1.04)].sum() / (p.sum() + 1e-20))
MEANT = ("horn", "tyres_skid", "dust_devil", "stampede", "water_pour", "pump_fire", "pump_run", "float_hover")   # loops that are an event: they may fill 1 to 4 kHz while they last
def constant_mid(x, lufs):
    """Of a loop's 1 to 4 kHz, where a voice is understood: the share of the time it stays within 12 dB of its loudest, and
    about how loud it is there (dBFS). Knocks with air between them pass; a wash does not."""
    y = bp(x, 1000, 4000, 4); e = level(y, .05, .01); return float((e > np.percentile(e, 99) - 12).mean()), float(lufs + 10 * np.log10((y ** 2).sum() / ((x ** 2).sum() + 1e-20) + 1e-12))
GROUP = {"pills": (.4, 4.5, 80, 1500), "truck": (.05, 2.5, 40, 3500), "trailer": (.08, 3, 60, 4500), "road": (.1, 5, 50, 4500), "people": (.05, 3, 50, 2500), "things": (.04, 1.6, 60, 5000),
         "hands": (.03, .9, 60, 2500), "world": (.5, 40, 30, 3000), "stops": (.03, 2, 60, 6000), "hero": (.3, 9, 40, 5500), "ui": (.02, .5, 60, 4500), "parts": (.08, 4, 50, 4500), "cargo": (.05, 4, 50, 5000)}
def seam(x):
    """How much a loop's join stands out: the step from last to first against its own steps, and the level and
    spectrum just before against just after, against how much they change anywhere else in it."""
    y = np.concatenate([x[-SR // 2:], x[:SR // 2]]); m = SR // 2; step = abs(y[m] - y[m - 1]) / (np.percentile(np.abs(np.diff(x)), 99.5) + 1e-9)
    w = int(.08 * SR); f = lambda a: 10 * np.log10(np.abs(np.fft.rfft(a * np.hanning(w)))[4:400].reshape(-1, 12).__pow__(2).mean(1) + 1e-12)
    d = lambda z, k: np.abs(f(z[k - w:k]) - f(z[k:k + w])).mean(); usual = [d(x, k) for k in np.linspace(w, len(x) - w, 60).astype(int)]
    return step, d(y, m) / np.percentile(usual, 95)
if __name__ == "__main__":
    os.makedirs(SHEETS, exist_ok=True); bad = 0; total = 0; heard = {}
    for group in dict.fromkeys(s["group"] for s in ALL.values()):
        if sys.argv[1:] and group not in sys.argv[1:]: continue
        rows = [(n, f) for n, s in ALL.items() if s["group"] == group for f in sorted(glob.glob(f"{OUT}/{group}/{n}*.ogg")) if re.fullmatch(re.escape(n) + r"(_\d+)?", os.path.basename(f)[:-4])]
        cols = 6; fig, axes = plt.subplots(2 * -(-len(rows) // cols), cols, figsize=(24, 3.1 * -(-len(rows) // cols)), height_ratios=[1, 2] * -(-len(rows) // cols), squeeze=False)
        for a in axes.flat: a.axis("off")
        for i, (name, path) in enumerate(rows):
            s = ALL[name]; x, sr = sf.read(path); said = []; total += 1; sec = len(x) / SR; lo, hi, fl, fh = s.get("kind") or KIND.get(name, GROUP.get(group, (.03, 40, 30, 8000)))
            twin = [os.path.basename(q)[:-4] for q in heard.get(name, {}) if alike(x, heard[name][q]) > .6] if not s['loop'] and name not in ONE_NOTE else []; heard.setdefault(name, {})[path] = x
            if twin: said.append('the same as ' + twin[0])
            wide = x.ndim > 1; x = x[:, 0] if wide else x
            if wide != bool(s.get("wide")) or sr != SR: said.append("not mono 44.1k" if wide else "should be stereo")
            pk = 20 * np.log10(np.abs(x).max() + 1e-9); l = loud(x, s["loop"]); c = centroid(x); b = bands(x)
            if pk > -.5: said.append(f"clips ({pk:.1f})")
            if abs(x.mean()) > .004: said.append("DC offset")
            if abs(l - s["lufs"]) > (1.5 if s["loop"] else 2.5): said.append(f"loudness {l:.0f}, wanted {s['lufs']}")
            if s["loop"]:
                st, sp = seam(x); lv = level(x, .4, .1)[4:-4]
                if st > 2.5 or sp > 1.35: said.append(f"seam (step {st:.1f}, change {sp:.2f})")
                if sec < 1.2: said.append("loop too short")
                cm, cl = constant_mid(x, s["lufs"])
                if cm > .6 and cl > -44 and name not in MEANT: said.append(f"constant in 1 to 4 kHz ({cm:.0%} of the time, about {cl:.0f} dBFS there)")
                if BEDS.fullmatch(name):
                    v = voice_share(x); t = [(f, d) for f, d in tones(x) if f > 150 and d > 10]
                    if v > -5: said.append(f"a bed in the voices' band ({v:.0f} dB of it in 300 Hz to 3 kHz)")
                    if t: said.append("a steady tone at " + ", ".join(f"{f} Hz (+{d})" for f, d in t[:3]))
            else:
                e = level(x, .01, .002); first = np.argmax(e > e.max() - 30) * .002
                if first > .07 and name not in ("wind_gust", "thunder_far", "photo") and group not in ("hero", "pills"): said.append(f"starts late ({first*1000:.0f} ms)")
                if e[-3:].max() > e.max() - 28: said.append(f"cut off at the end ({e[-3:].max()-e.max():.0f})")
                if not lo <= sec <= hi: said.append(f"length {sec:.2f} s")
                fl_ = np.percentile(e, 8) - e.max()
                if fl_ > -9 and sec > .6 and name != "horn_tap": said.append(f"noisy or never still ({fl_:.0f})")
                if sec > .12 and name not in NOTES and group not in ("hero", "pills") and one_tone(x) > .8: said.append(f"one bare tone: a beep ({one_tone(x):.2f} of it)")
            if not fl <= c <= fh: said.append(f"middle at {c:.0f} Hz")
            r, k = divmod(i, cols); a, q = axes[2 * r, k], axes[2 * r + 1, k]; a.axis("on"); q.axis("on")
            lv = level(x, .02, .004); a.plot(np.arange(len(lv)) * .004, lv, lw=.8, c="crimson" if said else "teal"); a.set_ylim(-75, 0); a.set_xlim(0, sec); a.tick_params(labelsize=5)
            a.set_title(f"{os.path.basename(path)[:-4]}  {l:.0f} LUFS pk {pk:.0f} mid {c:.0f} Hz", fontsize=7, color="crimson" if said else "black", pad=2)
            np_ = 1024 if sec > .3 else 256; f, t, z = signal.spectrogram(x, SR, nperseg=np_, noverlap=np_ - max(32, len(x) // 700) if len(x) // 700 < np_ else 0); d = 10 * np.log10(z + 1e-14)
            q.pcolormesh(t, f, d, vmin=d.max() - 70, vmax=d.max(), cmap="magma", shading="auto", rasterized=True); q.set_yscale("log"); q.set_ylim(45, 14000); q.tick_params(labelsize=5)
            if said: bad += 1; print(f"{group}/{os.path.basename(path)[:-4]}: " + "; ".join(said))
        fig.tight_layout(pad=.4); fig.savefig(f"{SHEETS}/{group}.png", dpi=62); plt.close(fig)
    missing = [n for n, s in ALL.items() if not glob.glob(f"{OUT}/{s['group']}/{n}*.ogg")]
    print(f"{total} files, {bad} with something to look at", "missing: " + ", ".join(missing) if missing else ""); sys.exit(bool(bad or missing))
