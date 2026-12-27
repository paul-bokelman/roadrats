# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm", "librosa", "matplotlib"]
# ///
"""Looks at the sound of a film from the game: how loud it is each second, in three bands, and a picture beside it.

    uv run audio/music/film_check.py docs/pictures/music/game_radio.mp4 ...
"""
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
import soundfile

import dsp


def main():
    for film in map(pathlib.Path, sys.argv[1:]):
        with tempfile.TemporaryDirectory() as folder:
            wav = f"{folder}/a.wav"
            subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(film), "-ar", str(dsp.SR), wav], check=True)
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-lavfi", "showspectrumpic=s=1200x400:legend=1:stop=8000:gain=4", str(film.with_name(film.stem + "_sound.png"))], check=True)
            x, _ = soundfile.read(wav, always_2d=True)
        print(f"{film.stem}: {dsp.loudness(x):.1f} LUFS, peak {dsp.true_peak(x):.1f} dBTP")
        print(" s   all  <200  200-900  1k-4k  left-right")
        for s in range(len(x) // dsp.SR):
            y = x[s * dsp.SR:(s + 1) * dsp.SR]
            m = y.mean(axis=1)
            level = lambda v: 20 * np.log10(np.sqrt(np.mean(v ** 2)) + 1e-6)
            bands = [level(dsp.band(m, *b)) for b in ((20, 200), (200, 900), (1000, 4000))]
            print(f"{s:2d} {level(m):6.1f} " + " ".join(f"{b:7.1f}" for b in bands) + f" {level(y[:, 0]) - level(y[:, 1]):6.1f}")


main()
