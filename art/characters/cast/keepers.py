"""What the keepers at the stops wear: the guy's clothes in other cuts and colours, and a few things of their own. No player can pick them.
Parts as in shapes.py. The names begin like the players' clothes that bend the same way (rig.py)."""
import numpy as np
from shapes import guys, sdf, unit, v, askew

CREAM, GOLD, OIL = '#EFE3CC', ('#F2C94C', .3, .35, 0), ('#2E2A3A', .6, .1, 0)

def parts(g):
    b, A, L, lr, ar = g.flesh, g.A, g.L, g.lr, g.ar; yc = lambda z: float(b.yc(z)); cloth = lambda c: (c, .7, 0, .06); o = []
    tz = lambda P: P[:, 2] - .16 * P[:, 1]; front = lambda P: P[:, 1] - b.yc(P[:, 2])
    def shirt(node, col, trim, trousers, belt, lo=.47, waist=.49, leg=.05, collar=True):
        for n, f, r, l in guys.polo(b, A, ar, lo, .80, col, trim):
            if n == 'polo': f = sdf.inter(f, lambda P: tz(P) - .782, k=.006)
            if n == 'collar': f = sdf.grow(f, .006) if collar else sdf.shell(b, lambda P: np.maximum(.752 - tz(P), tz(P) - .808), .032, .014)
            if n.startswith('btn') and not collar: continue
            o.append((node, 'polo' if n == 'polo' else 'polo_' + n, f, r, l))
        for n, f, r, l in guys.shorts(b, L, lr, waist, trousers, leg=leg, flare=.028, belt=belt):
            if n == 'waist': f = sdf.grow(f, .007)
            o.append((node, 'shorts' if n == 'shorts' else 'shorts_' + n, f, r, l))
        side = lambda P: np.min([np.linalg.norm(P - (a[0] + v(0, 0, -.11)), axis=1) - .27 for a in A], axis=0)
        o.append((node, 'polo_side', guys.shell(b, lambda P: np.maximum(side(P), tz(P) - .79), .013, .007), .007, cloth(col)))
    def on(node, name, region, out, look, r=.006, k=.008): o.append((node, name, guys.shell(b, region, out, k), r, look))
    def spots(node, places, out, look, name='shorts_patch', lobes=0):          # (x, height, how wide): flat patches on his front
        def f(P):
            q = [np.linalg.norm((P - v(x, float(guys.front(b, x, z)[0][1]), z)) * v(1, .6, 1 + .25 * (i % 2) * (not lobes)), axis=1) - w * (1 + (.30 * np.cos(lobes * np.arctan2(P[:, 2] - z, P[:, 0] - x) + 40 * x) if lobes else 0)) for i, (x, z, w) in enumerate(places)]; return np.min(q, axis=0)
        on(node, name, f, out, look, .0045, .004)

    # the gas station: a peaked cap, a grubby shirt with his name on it
    c = (0, yc(1.3), 0); shirt('Top_attendant', '#9DB4B8', '#A8402F', '#4C5468', '#3A2A2C')
    p, n = guys.front(b, .15, .625); M = sdf.rot('y', -10) @ sdf.frame(n); p = p + n * .022          # (sewn on crooked, and the name stitched by himself)
    o.append(('Top_attendant', 'shorts_name', sdf.ellipsoid(p, (.062, .012, .036), M), .004, cloth('#A8402F'))); o.append(('Top_attendant', 'shorts_name2', sdf.ellipsoid(p + n * .004, (.051, .012, .026), M), .0035, cloth('#F7F2E6')))
    o.append(('Top_attendant', 'shorts_name3', sdf.tube([p + n * .0125 + M[0] * x + M[2] * z for x, z in ((-.038, -.004), (-.029, .011), (-.020, -.008), (-.011, .009), (-.002, -.007), (.008, .010), (.017, -.006), (.027, .007), (.038, .013))], .0062, 0), .003, OIL))
    spots('Top_attendant', [(-.13, .60, .040), (-.19, .575, .026), (.03, .545, .030)], .026, cloth('#7E8F8F'))
    crown = sdf.lathe([(0, 1.545), (.17, 1.54), (.300, 1.475), (.305, 1.455), (.262, 1.325)], .015, c, 1, .95)
    o.append(('Hat_attendant', 'hat', crown, .006, cloth('#5E7C86'))); o.append(('Hat_attendant', 'hat_band', sdf.lathe([(.264, 1.345), (.264, 1.262)], .016, c, 1, .95), .005, cloth('#A8402F')))
    o += [('Hat_attendant', 'hat_bill', sdf.grow(f, .002), r, ('#2E2A3A', .35, .3, 0)) for q, f, r, l in guys.dadcap(b, 1.262, CREAM, CREAM) if q == 'bill']
    y = yc(1.3) - .305 * .95; o.append(('Hat_attendant', 'hat_badge', sdf.ellipsoid((0, y + .012, 1.405), (.050, .022, .042), sdf.rot('x', 25)), .004, GOLD))

    # the scrapyard: overalls full of oil, and a welding mask pushed up
    blue = '#46688A'; shirt('Top_overalls', '#C9BDA4', '#B3A58A', blue, blue, lo=.53, waist=.56, collar=False)
    bib = lambda P: sdf.smax(sdf.smax(np.abs(P[:, 0]) - .165 - .2 * (.70 - P[:, 2]), sdf.slab(.50, .715)(P), .02), front(P), .01)
    on('Top_overalls', 'shorts_bib', bib, .030, cloth(blue), k=.012)
    strap = lambda P: np.maximum(np.maximum(np.abs(np.abs(P[:, 0]) - .135 + .5 * np.maximum(P[:, 2] - .7, 0)) - .026, .52 - P[:, 2]), tz(P) - .765)
    on('Top_overalls', 'shorts_strap', lambda P: np.maximum(strap(P), np.where(front(P) < 0, .67 - P[:, 2], -1)), .036, cloth('#3A5673'))
    on('Top_overalls', 'shorts_pocket', lambda P: np.maximum(np.maximum(np.abs(P[:, 0]) - .075, sdf.slab(.575, .665)(P)), front(P)), .036, cloth('#3A5673'), .005)
    for sg in (1, -1):
        p, n = guys.front(b, sg * .135, .69); o.append(('Top_overalls', f'shorts_button{sg}', sdf.ellipsoid(p + n * .040, (.019, .010, .019), sdf.frame(n)), .0035, GOLD))
    spots('Top_overalls', [(.12, .545, .036), (.16, .52, .024), (-.13, .635, .026), (-.10, .50, .034)], .0375, OIL)
    M = sdf.rot('x', -34); at = v(0, yc(1.4) - .125, 1.475); inner = sdf.ellipsoid((0, .05, 0), (.235, .150, .225))
    shield = sdf.inter(sdf.cut(sdf.grow(inner, .016), inner, .006), lambda P: P[:, 1] - .045, k=.01)
    o.append(('Hat_mask', 'hat', guys.xf(shield, at, M), .006, ('#59606E', .4, .25, .02)))
    o.append(('Hat_mask', 'hat_frame', guys.xf(sdf.box((0, -.100, .030), (.135, .026, .066), .014), at, M), .0045, ('#3B3F4C', .4, .25, .02))); o.append(('Hat_mask', 'hat_window', guys.xf(sdf.box((0, -.118, .030), (.106, .014, .040), .008), at, M), .004, ('#7FD1B9', .2, .6, 0)))
    o.append(('Hat_mask', 'hat_band', sdf.lathe([(.262, 1.315), (.268, 1.262)], .013, c, 1, .95), .005, cloth('#2E2A3A')))
    for sg in (1, -1): o.append(('Hat_mask', f'hat_knob{sg}', sdf.ellipsoid((sg * .262, yc(1.3) - .01, 1.31), (.026, .036, .036)), .0045, ('#E07A3A', .4, .2, 0)))

    # the diner: a paper hat and an apron
    shirt('Top_apron', '#E58F8C', '#F7F2E6', '#5B4A5E', '#5B4A5E'); white = cloth('#F7F2E6')
    apron = lambda P: sdf.smin(sdf.smax(sdf.smax(np.abs(P[:, 0]) - .135, sdf.slab(.55, .725)(P), .02), front(P), .01), sdf.smax(sdf.slab(.285, .60)(P), front(P) + .03 + .3 * np.maximum(.42 - P[:, 2], 0), .03), .03)
    on('Top_apron', 'shorts_apron', apron, .036, white, k=.012); on('Top_apron', 'shorts_tie', lambda P: np.abs(P[:, 2] - .585) - .020, .042, cloth('#4FA7A0'), .005)
    spots('Top_apron', [(.08, .50, .026), (.115, .475, .015), (-.09, .665, .018)], .0425, cloth('#C8402F'))
    c2 = (0, yc(1.42), 0); loaf = lambda P: (np.sqrt((P[:, 0] / .92) ** 2 + ((P[:, 1] - c2[1]) / 1.22) ** 2) - .200)
    fold = lambda P: (np.abs(P[:, 0]) - .165 + .62 * (P[:, 2] - 1.42)) * .85          # (two sides that meet in a ridge from front to back)
    top = lambda P: P[:, 2] - 1.635 + 1.1 * (P[:, 1] - c2[1]) ** 2
    o.append(('Hat_paper', 'hat', sdf.inter(loaf, fold, top, lambda P: 1.39 - P[:, 2], k=.014), .006, white))
    cuff = lambda grow, a, z: sdf.lathe([(.198 + grow, a), (.202 + grow, z)], .009, c2, .92, 1.22)
    o.append(('Hat_paper', 'hat_band', cuff(0, 1.385, 1.475), .005, white)); o.append(('Hat_paper', 'hat_band2', cuff(.007, 1.412, 1.440), .0045, cloth('#4FA7A0')))

    # the shady stall: a loud shirt and a gold chain (with the players' sunglasses)
    shirt('Top_loud', '#E8652F', '#F4C542', '#4A6A5A', '#3A2A2C', lo=.44)
    ring = [(x, z, w) for x, z, w in ((-.19, .635, .048), (.17, .575, .052), (-.06, .535, .046), (-.29, .545, .044), (.30, .655, .044), (.02, .625, .030))]
    spots('Top_loud', ring, .0265, cloth('#FBEBA8'), 'shorts_patch_flowers', 5); spots('Top_loud', [(x, z, w * .3) for x, z, w in ring], .031, cloth('#B3265E'), 'shorts_patch2')
    line = lambda t: b.at(.79 - .155 * (.5 + .5 * np.cos(np.radians(t))) ** 1.6 + .02 * (np.cos(np.radians(t)) < 0), t); ch = []
    for t in np.linspace(-180, 180, 41): q = np.asarray(line(t), float); d = unit(v(q[0], q[1] - yc(q[2]), 0)); ch.append(q + d * .046)
    o.append(('Top_loud', 'polo_collar_chain', sdf.tube(ch, .0125, 0), .0045, GOLD)); q = ch[20]; o.append(('Top_loud', 'polo_collar_coin', sdf.ellipsoid(q + v(0, -.008, -.036), (.036, .013, .036)), .004, GOLD))

    # the buyer: a pale suit, a wide hat, a moustache
    suit = ('#EFE3CC', .7, 0, .05)
    for n, f, r, l in guys.jacket(b, A, ar, .37, .80):
        if n in ('zip', 'string', 'tag', 'price'): continue
        o.append(('Top_suit', 'jacket' if n == 'jacket' else 'jacket_' + n, f, r, suit if n in ('jacket', 'hem') else cloth('#DCCBAA')))
    side = lambda P: np.min([np.linalg.norm(P - (a[0] + v(0, 0, -.11)), axis=1) - .27 for a in A], axis=0)
    on('Top_suit', 'jacket_side', lambda P: np.maximum(side(P), tz(P) - .79), .027, suit, .007, .007)
    on('Top_suit', 'shorts_shirt', lambda P: np.maximum(np.maximum(np.abs(P[:, 0]) - .17, front(P)), np.maximum(.36 - P[:, 2], P[:, 2] - .16 * P[:, 1] - .80)), .014, cloth('#5C2F4B'))
    for n, f, r, l in guys.shorts(b, L, lr, .43, CREAM, leg=.05, flare=.028, belt='#8A5A3A'): o.append(('Top_suit', 'shorts' if n == 'shorts' else 'shorts_' + n, f, r, suit if n == 'shorts' else l))
    p, n = guys.front(b, .19, .69); o.append(('Top_suit', 'shorts_flower', sdf.union(*[sdf.ball(p + n * .044 + v(.022 * np.cos(t), 0, .022 * np.sin(t)), .017) for t in np.arange(5) * 1.2566], k=.008), .004, cloth('#D8452F')))
    M = sdf.rot('x', -5); at = v(0, yc(1.3), 1.30); sag = lambda P: P[:, 2] - .55 * P[:, 0] ** 2 + .22 * P[:, 1] ** 2
    brim = lambda P: sdf.smax(np.abs(sag(P)) - .015, (np.sqrt((P[:, 0] / .43) ** 2 + (P[:, 1] / .44) ** 2) - 1) * .43, .02) * .85
    crown = sdf.cut(sdf.inter(lambda P: (np.sqrt((P[:, 0] / (.262 - .16 * np.maximum(P[:, 2], 0))) ** 2 + (P[:, 1] / (.262 - .10 * np.maximum(P[:, 2], 0))) ** 2) - 1) * .22, lambda P: -.01 - P[:, 2], lambda P: P[:, 2] - .305, k=.04), sdf.ellipsoid((0, 0, .335), (.042, .22, .065)), .04)
    o.append(('Hat_wide', 'hat', guys.xf(sdf.union(brim, crown, k=.03), at, M), .0065, suit)); o.append(('Hat_wide', 'hat_band', guys.xf(sdf.shell(crown, sdf.slab(.030, .085), .010, .006), at, M), .005, cloth('#5C2F4B')))
    half = lambda s: [np.asarray(guys.front(b, s * x, z)[0], float) + v(s * x * .1, -.018, 0) for x, z in ((.008, 1.078), (.07, 1.082 + s * .004), (.14, 1.058 + s * .009), (.195, 1.005 + s * .016), (.205, .955 + s * .022))]          # (one side has given up)
    o.append(('Extra_moustache', 'tash', sdf.union(*[sdf.tube(half(s), [.020, .031, .030, .021, .009], 20) for s in (1, -1)], k=.012), .0045, ('#F7F2E6', .6, .05, .1)))
    hung = {'Hat_attendant': sdf.rot('y', 8) @ sdf.rot('x', -3), 'Hat_paper': sdf.rot('y', -4) @ sdf.rot('x', 5), 'Hat_wide': sdf.rot('y', 5)}     # (no hat sits straight)
    hung['Hat_mask'] = sdf.rot('y', -7) @ sdf.rot('z', 5)
    o = [(node, n, askew(f, (0, yc(1.3), 1.30), hung[node]) if node in hung else f, r, l) for node, n, f, r, l in o]
    # nor is a collar, a belt or a bib ever straight
    collar = {'Top_attendant': sdf.rot('z', 9) @ sdf.rot('y', -2), 'Top_loud': sdf.rot('z', -12) @ sdf.rot('y', 2.5)}
    belt = {'Top_attendant': (.49, 3.5), 'Top_loud': (.49, -4), 'Top_suit': (.43, 3), 'Top_overalls': (.56, -3)}
    def bent(node, n, f):
        if n == 'polo_collar' and node in collar: return askew(f, (0, yc(.8), .80), collar[node])
        if n == 'shorts_waist' and node in belt: return askew(f, (0, yc(belt[node][0]), belt[node][0] - .015), sdf.rot('y', belt[node][1]))
        if node == 'Top_overalls' and n.startswith(('shorts_bib', 'shorts_button', 'shorts_pocket')): return askew(f, (0, yc(.6), .6), sdf.rot('y', 4.5))
        return f
    return [(node, n, bent(node, n, f), r, l) for node, n, f, r, l in o]
