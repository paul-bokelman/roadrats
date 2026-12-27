"""The brush marks all the kit's materials share: godot/kit/materials/brush.png, seamless, four grey fields.
  R  big soft shapes with a dry brush dragged along u (where one tone stops and the next begins)
  G  the same again, unrelated
  B  wood grain along u
  A  cracks: bright on the line, dark away from it
R, G and B are spread evenly over 0-1, so a threshold of 0.3 covers 30% of the surface."""
import struct
import zlib
from pathlib import Path

import numpy as np

N = 512
rnd = np.random.default_rng(11)
OUT = Path(__file__).resolve().parents[2] / "godot/kit/materials/brush.png"


def noise(nu, nv):
    grid = rnd.random((nv, nu))
    u, v = np.meshgrid(np.arange(N) / N * nu, np.arange(N) / N * nv)
    i, j = u.astype(int), v.astype(int)
    f, g = u - i, v - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)

    def at(a, b):
        return grid[b % nv, a % nu]
    return (at(i, j) * (1 - f) + at(i + 1, j) * f) * (1 - g) + (at(i, j + 1) * (1 - f) + at(i + 1, j + 1) * f) * g


def even(field):
    return (np.argsort(np.argsort(field, axis=None)) / (N * N - 1)).reshape(N, N)


def dabs():
    return even(noise(4, 4) * 0.52 + noise(9, 8) * 0.30 + noise(19, 17) * 0.14 + noise(18, 90) * 0.13)


def grain():
    bend = noise(3, 5) * 26
    rows = (np.arange(N)[:, None] + bend).astype(int) % N
    return even(np.take_along_axis(noise(3, 44) * 0.7 + noise(5, 110) * 0.3, rows, axis=0))


def cracks():
    lines = np.abs(noise(5, 5) * 0.6 + noise(13, 13) * 0.28 + noise(31, 31) * 0.12 - 0.5)
    return np.clip(1 - lines / 0.05, 0, 1)


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


pixels = np.round(np.dstack([dabs(), dabs(), grain(), cracks()]) * 255).astype(np.uint8)
rows = np.concatenate([np.zeros((N, 1), np.uint8), pixels.reshape(N, N * 4)], axis=1)
OUT.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(rows.tobytes(), 9)) + chunk(b"IEND", b""))
print("KIT brush.png")
