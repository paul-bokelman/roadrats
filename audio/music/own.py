# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm"]
# ///
"""Turns songs of your own into radio tracks: uv run audio/music/own.py song.mp3 [more ...]"""
import re
import sys
from pathlib import Path

from scipy.signal import resample_poly

import dsp

for name in sys.argv[1:]:
    x = dsp.level(dsp.fades(dsp.dashboard(dsp.read(name).mean(axis=1)), 0.02, 1.0), -18)
    out = dsp.OUT / "own" / (re.sub(r"[^a-z0-9]+", "_", Path(name).stem.lower()).strip("_") + "_radio.ogg")
    dsp.write(out, resample_poly(x, 1, 2), sr=dsp.SR // 2)
    print(out)
