"""Cuts the study clips and measures each: study_clips.py [name...]. Pictures go to study/pictures, a table to stdout."""
import sys, os
import numpy as np, soundfile as sf
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from listen import load, level, bands, centroid, tones, picture, SR
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "study")
# name: (video, start, seconds, second in the clip where the event starts)
CLIPS = {
 "menu_start":(("peak_solo"),70,18,6.5), "horn_flat_calm":("peak_solo",163,12,5.6), "beach_quiet":("peak_solo",265,50,None),
 "nightfall":("peak_solo",375,30,None), "slip_fall_small":("peak_solo",523,10,3), "luggage_open":("peak_solo",864,14,6),
 "fall_hurt_1":("peak_solo",1054,14,5.6), "fall_hurt_2":("peak_solo",1091,12,4.7), "climb_scrapes":("peak_solo",1180,20,None),
 "low_booms_rain":("peak_solo",1880,28,5), "eat_trailmix":("peak_solo",1898,16,None), "campfire":("peak_solo",3030,30,None),
 "alpine_title":("peak_solo",3050,30,None), "storm_swell":("peak_solo",3140,50,None), "blizzard_start":("peak_solo",3380,50,None),
 "statue_revive":("peak_solo",4612,16,None), "caldera_title":("peak_solo",4676,20,7), "lava_bed":("peak_solo",4900,60,None),
 "kiln_quiet":("peak_solo",5900,40,None), "lava_rises":("peak_solo",6112,20,8), "stamina_out":("peak_solo",6165,20,None),
 "summit_title":("peak_solo",7322,24,8), "flare_helicopter":("peak_solo",7414,40,None), "score_page":("peak_solo",7505,40,None),
 "coconut_crack":("peak_coop",670,10,4.7), "fall_coop":("peak_coop",1163,12,5.8), "bursts_two":("peak_coop",2110,26,None),
 "burst_friend":("peak_coop",3308,12,5), "friend_falls":("peak_friends",106,30,None), "friend_far_voice":("peak_friends",478,18,None),
 "rv_engine":("rv_first",600,30,None), "dear_teaser":("dear_teaser",0,36,None),
}
os.makedirs(f"{HERE}/clips", exist_ok=True)
names = sys.argv[1:] or list(CLIPS)
for page in range(0, len(names), 8):
    part = names[page:page + 8]
    fig, axes = plt.subplots(8, 2, figsize=(22, 24), height_ratios=[1, 2.2] * 4)
    for a in axes.flat: a.axis("off")
    for i, name in enumerate(part):
        video, start, seconds, at = CLIPS[name]
        st = load(f"{HERE}/video/{video}.mkv", start, seconds, 2)
        sf.write(f"{HERE}/clips/{name}.flac", st, SR)
        x = st.mean(1); r, c = divmod(i, 2)
        a, b = axes[r * 2, c], axes[r * 2 + 1, c]; a.axis("on"); b.axis("on")
        picture(a, b, x, name)
        lv = level(x); side = (st[:, 0] - st[:, 1]) / 2
        width = 10 * np.log10((side ** 2).mean() / ((x ** 2).mean() + 1e-12) + 1e-9)
        line = f"{name:18s} bed(p10) {np.percentile(lv,10):.0f} med {np.median(lv):.0f} p95 {np.percentile(lv,95):.0f} max {lv.max():.0f} width {width:.0f}dB bands {bands(x)} cen {centroid(x):.0f}"
        if at is not None:
            k = int(at * 100); w = lv[max(0, k - 100):k + 300]; pk = max(0, k - 100) + int(w.argmax()); bed = np.median(lv[max(0, k - 300):max(1, k - 50)])
            up = pk
            while up > 0 and lv[up] > bed + 6: up -= 1
            dn = pk
            while dn < len(lv) - 1 and lv[dn] > bed + 6: dn += 1
            ev = x[int(up * .01 * SR):int(dn * .01 * SR)]
            line += f"\n    event at {pk/100:.2f}: +{lv[pk]-bed:.0f} dB over bed, attack {(pk-up)*10} ms, {(dn-up)/100:.2f}s long, bands {bands(ev)}, tones {tones(ev)}"
        print(line)
    fig.tight_layout(); fig.savefig(f"{HERE}/pictures/clips_{page//8+1}.png", dpi=60)
