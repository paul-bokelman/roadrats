# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm"]
# ///
"""Downloads, cuts, colours and levels the music in tracks.py into godot/audio/music/.

    uv run audio/music/prepare.py            # everything
    uv run audio/music/prepare.py rare_1     # only these
"""
import json
import re
import sys
import urllib.parse
import urllib.request

import numpy as np
from scipy.signal import resample_poly

import dsp
from tracks import TRACKS

UA = {"User-Agent": "Mozilla/5.0"}


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=180).read()


def source(t):
    """The downloaded file, kept in sources/ (not in git)."""
    dsp.SOURCES.mkdir(exist_ok=True)
    key = re.sub(r"[^A-Za-z0-9]+", "-", t.page.split("//")[1])[-90:].strip("-")
    if t.file.endswith(".flac"):
        key += "-" + t.file.rsplit("/", 1)[1][:-5]
    found = list(dsp.SOURCES.glob(key + ".*"))
    if found:
        return found[0]
    url = t.file
    if url.endswith("/?"):
        item = t.page.rsplit("/", 1)[1]
        files = json.loads(get(f"https://archive.org/metadata/{item}"))["files"]
        name = next(f["name"] for f in files if f["name"].lower().endswith(".mp3") and "_64kb" not in f["name"])
        url = url[:-1] + urllib.parse.quote(name)
    elif "/stream/" in url:   # the page knows the real address of its stream
        page = get(t.page).decode("utf8", "replace")
        url = json.loads(re.search(r"data-track-info='([^']*)'", page).group(1).replace("&quot;", '"'))["playbackUrl"]
    path = dsp.SOURCES / (key + (".flac" if url.endswith(".flac") else ".mp3"))
    path.write_bytes(get(url))
    return path


def prepare(t):
    x = dsp.read(source(t))
    x = x[int(t.start * dsp.SR): int(t.end * dsp.SR) if t.end else len(x)]
    if t.speaker == "open_air":
        x = dsp.band(x, 70, 9000, 1)
        x = dsp.level(dsp.room(dsp.fades(x, *t.fade), 3.2, 0.32), t.lufs, -3)
        x = dsp.fades(dsp.trim_end(x), 0.0, 3.0)
        sr = dsp.SR
    else:
        x = getattr(dsp, t.speaker)(x.mean(axis=1))
        if t.speaker == "jukebox":
            x = dsp.level(dsp.fades(x, *t.fade), t.lufs)
            sr = dsp.SR
        else:   # nothing above 5 kHz is left: half the rate, half the size
            x = dsp.level(dsp.fades(x, *t.fade), t.lufs)
            x = resample_poly(x, 1, 2)
            sr = dsp.SR // 2
    path = dsp.OUT / f"{t.id}.ogg"
    dsp.write(path, x, sr=sr)
    print(f"{t.id:8} {len(x) / sr:6.1f} s  {path.stat().st_size / 1024:6.0f} KB  {t.title}", flush=True)


if __name__ == "__main__":
    for t in TRACKS:
        if len(sys.argv) < 2 or t.id in sys.argv[1:] or t.group in sys.argv[1:]:
            prepare(t)
