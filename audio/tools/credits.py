"""Writes the list of recordings in CREDITS.md from what build.py used, and fails if a recording's licence is unknown."""
import json, os, re, sys
from build import ALL
from dsp import HERE
ROOT = os.path.join(HERE, ".."); used = json.load(open(f"{ROOT}/src/used.json")); index = {}
key = lambda t: re.sub(r"[^a-z0-9]", "", t.lower())
for line in open(f"{ROOT}/src/raw/usc_index.tsv"):
    item, name, sec, lic = line.rstrip("\n").split("\t")[:4]; index[key(os.path.splitext(name)[0].split("/")[-1])] = (item, name, lic)
rows, lost = [], []
for path, sounds in used.items():
    base = os.path.splitext(os.path.basename(path))[0]
    if base.startswith("spc280_"): rows.append((base, "https://archive.org/details/spc280_2610_librivox", "LibriVox volunteer", "Public domain", sounds)); continue
    if base == "Commons_Swallowing_gulp": rows.append(("Swallowing gulp.ogg", "https://commons.wikimedia.org/wiki/File:Swallowing_gulp.ogg", "gregoryweir", "Public domain", sounds)); continue
    if base == "Commons_Burp": rows.append(("Burp.ogg", "https://commons.wikimedia.org/wiki/File:Burp.ogg", "ezwa", "Public domain", sounds)); continue
    hits = [v for k, v in index.items() if key(base).endswith(k)]; hits.sort(key=lambda v: -len(v[1]))
    if not hits or "publicdomain/zero" not in hits[0][2]: lost.append(base); continue
    rows.append((hits[0][1].split("/")[-1], "https://archive.org/details/" + hits[0][0], "USC film sound archive", "CC0 1.0", sounds))
text = open(f"{ROOT}/CREDITS.md").read() if os.path.exists(f"{ROOT}/CREDITS.md") else ""
tail = text[text.index("## Music"):] if "## Music" in text else ""
out = """# Where the sounds come from
Every sound effect is CC0 or public domain, or made from scratch by `tools/build.py`: no credit is owed, we give it anyway. The [music](#music) is partly CC BY: that credit is owed, and the game shows it (Settings, Credits).
- **USC film sound archive** (Gold, Red and Sunset Editorial libraries), restored from the tapes by Craig Smith, on the Internet Archive: CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/).
- **LibriVox** short prose collection (`spc280_2610_librivox`): public domain. The keepers' mumbling is cut from its syllables.
- **Wikimedia Commons**: one burp and one swallow, public domain.
- `study/` is for listening only: its videos are git-ignored and nothing in the game is sampled from them.

`tools/credits.py` writes this table from what the build really used.

| Recording | Source | By | Licence | Used in |
|---|---|---|---|---|
""" + "\n".join(f"| {n} | {u} | {b} | {l} | {', '.join(s)} |" for n, u, b, l, s in sorted(rows)) + "\n\nMade from scratch, with no recording in them: " + ", ".join(sorted(set(ALL) - {n for v in used.values() for n in v})) + ".\n"
open(f"{ROOT}/CREDITS.md", "w").write(out + ("\n" + tail if tail else ""))
print(len(rows), "recordings credited"); lost and sys.exit("no licence found for: " + ", ".join(lost))
