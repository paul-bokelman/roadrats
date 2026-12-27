"""What slides about in the back. Every thing stands on its origin. build() returns {name: object}."""
import bpy, math, random
from mathutils import Vector, Matrix
from kit import *
import truck
from truck import board, nail
from trailer import straw
def hay():
    r = random.Random(2); o = box((0, 0, .21), (1.0, .52, .42), 'cloth_hay', 0); s = o.modifiers.new('s', 'SUBSURF'); s.subdivision_type = 'SIMPLE'; s.levels = 3; apply(o)
    for v in o.data.vertices:                                                          # pulled in by the string, bulging between
        x, y, z = v.co.x/.5, v.co.y/.26, (v.co.z-.21)/.21; c = max(abs(y), abs(z)); k = 1-.10*math.exp(-((abs(v.co.x)-.24)/.05)**2); e = 1-.07*max(0, abs(y*z)-.55)/.45-.05*max(0, abs(x)-.8)/.2*c
        v.co.y *= k*e; v.co.z = .21+(v.co.z-.21)*k*e; v.co.x *= 1-.05*max(0, c-.7)/.3; n = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1)))*.012; v.co += n; v.co.z = max(.0, v.co.z)
    paint(o); a = o.data.color_attributes['Col']
    rows = {}
    for i, d in enumerate(a.data): c = o.data.vertices[i].co; t = rows.setdefault((round(c.z/.052), round(c.y/.065)), r.uniform(.80, 1.08))*r.uniform(.95, 1.04); d.color = (t, t*.99, t*.95, 1)
    P = [o]
    for x in (-.24, .24): P.append(tube(smooth_path([(x, -.236, .02), (x, -.238, .40), (x, 0, .402), (x, .238, .40), (x, .236, .02)], 2), .011, 'cloth_rust', 5))
    for i in range(56):                                                                # ends sticking out
        s = r.choice((-1, 1)); f = r.random()
        p, d = (Vector((s*.49, r.uniform(-.2, .2), r.uniform(.05, .38))), Vector((s, r.uniform(-.7, .7), r.uniform(-.5, .7)))) if f < .5 else (Vector((r.uniform(-.44, .44), s*.23, r.uniform(.06, .38))), Vector((r.uniform(-1, 1), s*.7, r.uniform(-.4, .8)))) if f < .75 else (Vector((r.uniform(-.44, .44), r.uniform(-.2, .2), .40)), Vector((r.uniform(-1, 1), r.uniform(-1, 1), .5)))
        d.normalize(); P.append(tube([p-d*.03, p+d*r.uniform(.05, .11)], [.013, .007], 'cloth_hay' if i % 3 else 'cloth_hay_dark', 3))
    return P
def crate():
    P = []; a, b, h = .58, .46, .40
    for x in (-1, 1):
        for y in (-1, 1): P.append(box((x*(a/2-.03), y*(b/2-.03), h/2), (.05, .05, h), 'wood_old', .008))
    for i in range(3):
        z = .07+i*.13
        for y in (-1, 1): P.append(board((0, y*(b/2), z), (a, .026, .105), 'wood', tint=.9+.05*i, seg=1, bevel=.009))
        for x in (-1, 1): P.append(board((x*(a/2), 0, z), (.026, b+.02, .105), 'wood', tint=.95, seg=1, bevel=.009))
    P.append(box((0, 0, .03), (a-.03, b-.03, .03), 'wood_old', 0)); P += straw((0, 0, .27), .19, 26, random.Random(4), .2); P.append(box((0, 0, .25), (a-.07, b-.07, .02), 'cloth_hay', 0))
    for x, y in ((-.12, .02), (.05, -.07), (.14, .08), (-.02, .10)): P.append(lathe([(0, -.05), (.028, -.04), (.043, -.008), (.040, .02), (.024, .05), (0, .062)], 12, (x, y, .305), (.4, .2, 1), 'toy_cream'))
    P.append(words('EGGS', .13, 'toy_red', (0, -b/2-.013, .20), (1, 0, 0), (0, 0, 1), None, .003, seed=2)); return P
def cooler():
    P = [box((0, 0, .17), (.62, .40, .34), 'toy_red', .05, seg=3, taper=(1.04, 1.05)), box((0, 0, .375), (.68, .455, .09), 'toy_cream', .034, seg=3), box((0, 0, .305), (.650, .424, .035), 'toy_cream', .012)]
    for s in (1, -1): P.append(tube(smooth_path([(s*.325, -.10, .27), (s*.375, -.09, .22), (s*.375, .09, .22), (s*.325, .10, .27)], 2), .016, 'toy_cream', 6))
    P += [box((0, -.232, .33), (.09, .02, .07), 'chrome', .008), lathe([(.026, 0), (.026, .03), (0, .034)], 10, (.20, -.205, .07), (0, -1, 0), 'toy_cream')]; return P
def can():
    P = [box((0, 0, .20), (.17, .36, .40), 'paint_red', .032, seg=3)]
    for s in (1, -1):
        for a in (.62, -.62): P.append(box((s*.086, 0, .19), (.016, .30, .030), 'paint_red', .006, (a, 0, 0)))
    for x in (-.045, 0, .045): P.append(tube(smooth_path([(x, -.09, .395), (x, -.075, .455), (x, .055, .455), (x, .07, .395)], 2), .0125, 'paint_red', 6))
    P += [tube([(0, .115, .385), (0, .150, .435)], .034, 'steel', 10), lathe([(.042, 0), (.042, .03), (.03, .04), (0, .042)], 12, (0, .150, .433), (0, .57, .82), 'toy_mustard')]; return P
def coil():
    P = []
    for i in range(4): q = .145+.014*(i % 2); P.append(tube([(.026*(i-1.5), q*math.cos(t*math.pi/7)*.85, q*1.2*math.sin(t*math.pi/7)-.16) for t in range(14)], .022, 'cloth_rope', 5, True))
    P.append(tube([(-.06, .02, .02), (0, .03, .045), (.06, .02, .01), (.055, .03, -.10)], .018, 'cloth_rope', 5)); return P
def build():
    out = {}
    for n, f in (('hay_bale', hay), ('crate', crate), ('cooler', cooler), ('gas_can', can), ('rope_coil', coil)): out[n] = join(n, f(), (0, 0, 0), None, None)
    out['spare_wheel'] = truck.wheel('spare_wheel', (0, 0, 0), 1, None, r=.46, w=.27, rim='paint_odd', cap=None, wall=None); o = out['spare_wheel']; o.data.transform(Matrix.Rotation(-math.pi/2, 4, 'Y')); o.data.transform(Matrix.Translation((0, 0, .135))); return out
def straps(h=1.27):
    """Two straps over the cage, for pictures only: the game draws its own."""
    P = []
    for y in (-.30, .42):
        c = [(.86, 1.05), (.585, 1.0+h-.06), (.52, 1.0+h+.02), (0, 1.0+h+.03), (-.52, 1.0+h+.02), (-.585, 1.0+h-.06), (-.86, 1.05)]; P.append(tube([(x, y, z) for x, z in c], .040, 'cloth_rope', 6, flat=.25, up=(0, .001, 1))); P.append(box((.72, y, 1.68), (.05, .12, .15), 'steel', .012, (0, -.22, 0)))
    return join('straps', P)
