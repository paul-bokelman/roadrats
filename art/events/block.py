"""The two bridges in boxes, over the same ravine with the same rig: blender -b --factory-startup -P block.py -- A|B"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scene import *
K = ARGS[0]; reset(); world('noon', 16); ravine(); R = 14.0; wood, dark, rope = plain('w', '#b98a62', .9), plain('d', '#7a5548', .9), plain('ro', '#d9c08c', .9)
def bx(c, s, m, rot=(0, 0, 0)):
    o = obj('bx', [(x * s[0] / 2, y * s[1] / 2, z * s[2] / 2) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)], [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)], m); o.location = c; o.rotation_euler = [math.radians(a) for a in rot]; return o
def rod(a, b, w, m):
    a, b = Vector(a), Vector(b); o = bx((a + b) / 2, (w, w, (b - a).length), m); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (b - a).to_track_quat('Z', 'Y'); return o
rd = random.Random(2); sag = 1.7 if K == 'B' else 0.; dz = lambda y: -sag * (1 - (y / R) ** 2) if abs(y) < R else 0.
for i in range(int(2 * R / .34) + 1):
    y = -R + i * .34
    if i in (19, 33, 34, 52, 66): continue
    bx((rd.uniform(-.08, .08), y, dz(y) - .05), (3.5 + rd.uniform(-.15, .2), .28, .08), wood, (math.degrees(2 * sag * y / R ** 2), rd.uniform(-1, 1), rd.uniform(-2, 2)))
if K == 'A':
    for x in (-1.2, 1.2): bx((x, 0, -.25), (.3, 2 * R, .3), dark)
    for x in (-1.68, 1.68): bx((x, 0, .1), (.16, 2 * R, .16), dark)
    for y in (-9.3, -4.6, 0, 4.6, 9.3):
        deep = -52 if abs(y) < 6 else -30
        for s in (-1, 1): rod((s * 1.3, y, -.4), (s * (1.3 - deep * .085), y, deep), .3, dark)
        z = -.5
        while z > deep + 4:
            w = 1.3 - z * .085; w2 = 1.3 - (z - 6) * .085; rod((-w, y, z), (w, y, z), .2, dark); rod((-w, y, z), (w2, y, z - 6), .14, dark); z -= 6
else:
    for x in (-1.2, 1.2):
        for k in range(12): a, c = -R + k * 2 * R / 12, -R + (k + 1) * 2 * R / 12; rod((x, a, dz(a) - .16), (x, c, dz(c) - .16), .1, dark)
    for e in (-1, 1):
        for s in (-1, 1): bx((s * 1.95, e * (R + .6), 1.6), (.32, .32, 4.6), dark, (0, s * -2, 0))
        bx((0, e * (R + .6), 3.7), (4.9, .28, .28), dark, (0, 2 * e, 0)); 
        for s in (-1, 1): rod((s * 1.95, e * (R + .6), 3.7), (s * 2.3, e * (R + 5), 0), .08, rope)
    cz = lambda y: 3.7 - 3.9 * (1 - (y / R) ** 2)
    for s in (-1, 1):
        for k in range(20): a, c = -R + k * 2 * R / 20, -R + (k + 1) * 2 * R / 20; rod((s * 1.95, a, cz(a) + .3), (s * 1.95, c, cz(c) + .3), .1, rope); rod((s * 1.95, a, cz(a) + .3), (s * 1.75, a, dz(a) - .1), .05, rope); rod((s * 1.8, a, dz(a) + .9), (s * 1.8, c, dz(c) + .9), .05, rope)
sz = (900, 560)
shoot(f'{REN}/q_{K}1.jpg', (.42, R + 15, 1.98), (0, -4, .6), 24, sz)
r = rig(1.5, z=-sag * .85, tigers=False); shoot(f'{REN}/q_{K}2.jpg', (-31, 9, 2.6), (0, 0, -3.2), 26, sz); shoot(f'{REN}/q_{K}3.jpg', (1.25, 9.6, 2.35 - sag * .8), (3.0, 7.2, -9), 17, sz)
