"""The dust devil: stacked, offset rings of painted brush marks round a dark core, with a skirt on the ground. Everything turns; nothing is smoke.
Blender's axes, z up. Pivots lie on its axis, each part's at its own foot, so the game can lean and slide them one by one."""
from common import *
TALL = 13.0
# foot, height, radius at foot and at top, how solid (foot, top), times the picture goes round, turns a second, offset (side, back)
RINGS = [(0.0, 3.0, 1.55, .92, .85, 1.0, 1, .62, (.00, .00)), (1.9, 3.3, .90, 1.22, 1.0, 1.0, 1, .52, (.10, .05)), (4.0, 3.4, 1.08, 1.90, 1.0, .95, 1, .43, (.02, -.16)),
         (6.1, 3.4, 1.65, 2.75, .95, .85, 2, .35, (-.24, -.04)), (8.1, 3.3, 2.40, 3.75, .85, .55, 2, .28, (-.16, .26)), (9.9, 3.1, 3.30, 4.70, .60, .10, 3, .22, (.20, .32))]
C = {k: hexc(v) for k, v in dict(pale='FBE3BC', sand='EDBE8C', warm='D9966A', red='B96F55', plum='6B4354', deep='47303F').items()}

def picture(name, w, h, strokes, seed, colours, base, soft=.10, slope=.10, thick=(.018, .05), long=(.16, .55), cover=.9, holes=0):
    """Brush marks laid over each other, that meet themselves left-right and top-bottom. Alpha: painted and crisp, over a thin even wash."""
    r = np.random.default_rng(seed); u, v = np.meshgrid((np.arange(w) + .5) / w, (np.arange(h) + .5) / h); col = np.empty((h, w, 3)); col[:] = base[0]; al = np.full((h, w), base[1]); P = np.stack([np.cos(u * 6.283) * .16 * w / h, np.sin(u * 6.283) * .16 * w / h, v], -1).reshape(-1, 3)
    grain = noise(P * A(1, 1, 1) + 4, 60).reshape(h, w) - .5; wob = noise(np.stack([np.cos(u * 6.283), np.sin(u * 6.283), np.cos(v * 6.283) * .7], -1).reshape(-1, 3) + 7, 2.6).reshape(h, w) - .5
    for i in range(strokes):
        cu, cv, L, t = r.random(), r.random(), r.uniform(*long) / 2, r.uniform(*thick); c = colours[r.choice(len(colours), p=np.array([q[1] for q in colours]) / sum(q[1] for q in colours))][0]
        du = (u - cu + .5) % 1 - .5; dv = (v - cv - du * slope - wob * .035 + 1.5) % 1 - .5; e = np.clip(np.abs(du) / L, 0, 1); body = t * (1 - e ** 1.7) * np.where(du > 0, 1, 1 - .35 * e); q = ss(.004, -.004, np.abs(dv) - body + grain * .006) * (e < 1)
        erase = i % 6 == 5 and holes; k = q * (1 if not erase else holes); col = col * (1 - (q if not erase else 0 * q)[..., None]) + c * (q if not erase else 0 * q)[..., None]; al = np.where(erase, al * (1 - k), al * (1 - q) + cover * q)
    im = bpy.data.images.new(name, w, h, alpha=True); px = np.ones((h, w, 4), np.float32); px[..., :3] = np.clip(col * (1 + grain[..., None] * .035), 0, 1); px[..., 3] = al; im.alpha_mode = 'CHANNEL_PACKED'; im.pixels.foreach_set(px.ravel()); im.filepath_raw = f'{OUT}/tex/{name}.png'; im.file_format = 'PNG'; im.save(); return im
def pictures():
    return dict(bands=picture('dust_bands', 1024, 512, 46, 3, [(C['pale'], 3), (C['sand'], 5), (C['warm'], 4), (C['red'], 1.4), (C['plum'], .5)], (C['sand'], .42), slope=.40, thick=(.022, .070), long=(.45, .95), holes=.75),
                core=picture('dust_core', 512, 512, 26, 5, [(C['plum'], 5), (C['deep'], 4), (C['red'], 1.5)], (C['plum'], .85), slope=.5, thick=(.03, .08), long=(.5, .95), cover=.97),
                skirt=picture('dust_skirt', 1024, 256, 22, 8, [(C['pale'], 2), (C['sand'], 6), (C['warm'], 3)], (C['sand'], .26), slope=.20, thick=(.06, .16), long=(.35, .8), cover=.68, holes=.7))
def mat(name, im, plain=False):
    """For pictures. In the game: its own see-through material (README)."""
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N, L = nt.nodes.new, nt.links.new; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value = 1; b.inputs['Specular IOR Level'].default_value = 0
    t = N('ShaderNodeTexImage'); t.image = im; L(t.outputs[0], b.inputs['Base Color'])
    if plain: L(t.outputs[1], b.inputs['Alpha']); m.surface_render_method = 'BLENDED'; return m
    a = N('ShaderNodeVertexColor'); a.layer_name = 'Color'; k = N('ShaderNodeMath'); k.operation = 'MULTIPLY'; L(t.outputs[1], k.inputs[0]); L(a.outputs[1], k.inputs[1]); L(k.outputs[0], b.inputs['Alpha'])
    if name == 'dust_core':      # it melts away towards its outline
        w = N('ShaderNodeLayerWeight'); w.inputs[0].default_value = .5; f = N('ShaderNodeMapRange'); f.inputs[1].default_value = .95; f.inputs[2].default_value = .35; L(w.outputs[1], f.inputs[0]); e = N('ShaderNodeMath'); e.operation = 'MULTIPLY'; L(k.outputs[0], e.inputs[0]); L(f.outputs[0], e.inputs[1]); L(e.outputs[0], b.inputs['Alpha'])
    L(t.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .38; m.surface_render_method = 'BLENDED'; return m
def sweep(name, prof, seg, tile, material, wave=0., vscale=1., seed=1):
    """Turns a profile [(radius, height, alpha)] round z. u goes round `tile` times, v up in picture heights."""
    vs, fs, al, uv = [], [], [], []; run = 0
    for j, (q, z, a) in enumerate(prof):
        run += math.hypot(q - prof[j - 1][0], z - prof[j - 1][1]) if j else 0
        for k in range(seg + 1): t = 2 * math.pi * k / seg; w = 1 + wave * math.sin(3 * t + seed + z * .8) + wave * .6 * math.sin(5 * t + seed * 2 - z); vs.append((q * w * math.cos(t), q * w * math.sin(t), z)); al.append(a); uv.append((k / seg * tile, run * vscale))
    n = seg + 1; fs = [(j * n + k, j * n + k + 1, (j + 1) * n + k + 1, (j + 1) * n + k) for j in range(len(prof) - 1) for k in range(seg)]
    o = make_obj(name, vs, fs); me = o.data; me.materials.append(material); c = me.color_attributes.new('Color', 'FLOAT_COLOR', 'CORNER'); l = me.uv_layers.new(name='UVMap'); me.color_attributes.active_color = c
    for i, lo in enumerate(me.loops): c.data[i].color = (1, 1, 1, al[lo.vertex_index]); l.data[i].uv = uv[lo.vertex_index]
    return o
def build(plain=False):
    im = pictures(); M = {k: mat(f'dust_{k}', v, plain) for k, v in im.items()}; P = {}
    for i, (z, h, r0, r1, a0, a1, tile, sp, off) in enumerate(RINGS):
        prof = [(r0 + (r1 - r0) * t ** 1.3 + .10 * math.sin(t * 3.14), h * t, (a0 + (a1 - a0) * t) * min(1, t / .22, (1 - t) / .30)) for t in np.linspace(0, 1, 7)]
        o = sweep(f'ring_{i+1}', prof, 28, tile, M['bands'], .05, .28, i * 1.9); o.location = (*off, z); P[o.name] = o
    o = sweep('core', [(.95, 0, .7), (.62, 1.2, 1), (.60, 3.2, 1), (.82, 5.4, 1), (1.30, 7.8, .75), (2.0, 10.2, 0)], 16, 1, M['core'], .05, .12); P['core'] = o
    for i, (r, h, tile) in enumerate(((3.4, 1.05, 2), (4.9, .60, 2))):
        o = sweep(f'skirt_{i+1}', [(.9 + i * .6, .10, 0), (1.3 + i, h * .75, .8), (r * .62, h, 1), (r * .82, h * .70, .8), (r, .14, .35), (r * 1.12, .02, 0)], 28, tile, M['skirt'], .10, .20, i + 2.); P[o.name] = o
    # two ribbons that climb round the outside: the strokes the eye follows
    rad = lambda z: np.interp(z, (0, 2, 4.1, 6.2, 8.2, 10, 13), (1.55, 1.12, 1.35, 1.98, 2.85, 3.75, 5.0))
    for i, (z0, z1, turns, wide, ph) in enumerate(((.5, 9.8, 1.9, .85, 0.), (2.2, 11.6, 1.7, .65, 2.6))):
        n = 44; vs, al, uv = [], [], []
        for k in range(n + 1):
            t = k / n; a = ph + turns * 2 * math.pi * t; z = z0 + (z1 - z0) * t; w = wide * math.sin(math.pi * min(1, t * 1.02)) ** .6
            for s in (0, 1): zz = z + s * w; q = rad(zz) * (1.03 + .04 * s); vs.append((q * math.cos(a), q * math.sin(a), zz)); al.append(min(1, t / .12, (1 - t) / .35)); uv.append((t * turns * .8, .1 + s * .30))
        o = make_obj(f'ribbon_{i+1}', vs, [(2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1) for k in range(n)]); o.data.materials.append(M['bands']); c = o.data.color_attributes.new('Color', 'FLOAT_COLOR', 'CORNER'); l = o.data.uv_layers.new(name='UVMap'); o.data.color_attributes.active_color = c
        for j, lo in enumerate(o.data.loops): c.data[j].color = (1, 1, 1, al[lo.vertex_index]); l.data[j].uv = uv[lo.vertex_index]
        P[o.name] = o
    print('TRIS dust', sum(tris(o) for o in P.values()), {n: tris(o) for n, o in P.items()}); return P
SPIN = dict(core=.8, skirt_1=.34, skirt_2=.20, ribbon_1=.46, ribbon_2=.38, **{f'ring_{i+1}': r[7] for i, r in enumerate(RINGS)})
def sway(z, t):
    """How far the column stands off its foot at height z, at t seconds: nothing at the ground, most at the top."""
    k = (z / TALL) ** 1.5; return A(math.sin(t * 1.1 + z * .35) * 1.3 * k + 1.1 * k, math.cos(t * .8 + z * .30) * .95 * k)
def pose(P, t):
    """Reference for the game: turns a second from SPIN, the sway above."""
    for n, o in P.items():
        z = RINGS[int(n[-1]) - 1][0] if n.startswith('ring') else 0; off = RINGS[int(n[-1]) - 1][8] if n.startswith('ring') else (0, 0); a = t * SPIN[n] * 2 * math.pi
        if n.startswith('ring') or n.startswith('skirt'): s = sway(z + 1.5, t) if z else A(0, 0); o.location = (off[0] + s[0], off[1] + s[1], z); o.rotation_euler = (0, 0, a)
        else:       # tall parts bend: the game does it in the vertex shader, here on the mesh
            if 'rest' not in o: o['rest'] = verts_of(o).ravel().tolist()
            Q = np.array(o['rest']).reshape(-1, 3) @ rotz(math.degrees(a)).T; S = np.array([sway(z, t) for z in Q[:, 2]]); Q[:, :2] += S; set_verts(o, Q)
def orbit(i, t):
    """Where the i-th thing it carries is at t seconds, and its tumble."""
    z = (1.0, 2.3, 3.6, 5.2, 1.6, 6.9, 4.4, .7, 8.3)[i % 9] + .5 * math.sin(t * 1.3 + i * 2); q = np.interp(z, (0, 4, 8, 12), (2.4, 2.5, 3.6, 4.8)) + .3 * math.sin(i * 3.); a = i * 2.4 + t * 2 * math.pi * (.42 - z * .022); s = sway(z, t)
    return (q * math.cos(a) + s[0], q * math.sin(a) + s[1], z), (t * 3 + i, t * 2.2 + i * 2, a)
