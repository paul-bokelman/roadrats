class_name SetKit
extends RefCounted
## Shapes for places and things drawn by hand in code (sets/): chunky, soft-edged, a bit wonky, painted in flat tones.
## Everything goes into a few big meshes (solid, marks, glow), so a room full of things is a handful of draw calls.
##
##   k.at(Vector3(1, 0, 2), 90.0)             what follows is built around this spot
##   k.box(size, pos, "7d3f33", {"rot": Vector3(0, 0, 5), "of": SetKit.WOOD, "wear": 1.0, "round": 0.03})
##   k.mark(SetKit.STAIN, pos, normal, size, "4a2b22", 0.7)
##   k.solid(size, pos)                       something to bump into
##
## Options everywhere: "rot" (degrees), "of" (what it's made of), "wear" (0..1), "glow" (0..4: a light, not a thing).

enum {PLAIN, WOOD, WALLPAPER, CARPET, LINO, CONCRETE, TILES, BLOCKS, CORD, CHECK, BRICK, SHEET}
enum {STAIN, BLOT, RUNS, CRACK, SMOKE, RING, HOLE, BURN, CREEP, GHOST, MOULD, WIPE, TYRES, PUDDLE}

const SOLID := "solid"
const GLOW := "glow"
const MARKS := "marks"
const WIRE := "wire"

static var _face: Array = []  # a rounded box: [side, normal, which way u goes, which way v goes] per corner point
static var _face_idx := PackedInt32Array()
static var _block: Array = []
static var _block_flat := PackedInt32Array()
static var _block_soft := PackedInt32Array()
static var _mats := {}
static var _hex := {}
static var _letters := {}

var here := Transform3D.IDENTITY
var solid_to := SOLID  # (what is drawn with another material than the paint goes in a bucket of its own: see use())
var parted := Callable()  # (a point -> a name: what goes to solid_to is a mesh per name, "city_east"..., so what lies behind an eye is left out)
var glow_to := GLOW  # (things that flicker by themselves go in a bucket of their own: "glow_sign"...)
var wonk := 1.0
var rng := RandomNumberGenerator.new()
var solids: Array = []  # [size, Transform3D]
var cell := 0.0  # above 0: solid things go in a mesh per square of this many metres, so what a lamp or an eye can't see is left out
var _buckets := {}
var _layer := 0


class Bucket:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var i := PackedInt32Array()


func _init(seed_ := 5) -> void:
	rng.seed = seed_
	if _face.is_empty():
		_make_face()


func at(pos := Vector3.ZERO, turn := 0.0, tilt := Vector3.ZERO) -> SetKit:
	here = Transform3D(Basis.from_euler(tilt * PI / 180.0 + Vector3(0, deg_to_rad(turn), 0)), pos)
	return self


## Around the current spot (for parts of a thing that are turned themselves); run what builds them inside `what`.
func within(pos: Vector3, rot: Vector3, what: Callable) -> void:
	var was := here
	here = here * _x(pos, {"rot": rot})
	what.call()
	here = was


static func hex(c: Variant) -> Color:
	if c is Color:
		return c
	if not _hex.has(c):
		_hex[c] = Color(c)
	return _hex[c]


static func _x(pos: Vector3, o: Dictionary) -> Transform3D:
	var b := Basis.IDENTITY
	if o.has("rot"):
		b = Basis.from_euler((o["rot"] as Vector3) * PI / 180.0)
	return Transform3D(b, pos)


func _bucket(o: Dictionary, pos: Vector3) -> Bucket:
	var nm: String = glow_to if o.has("glow") else str(o.get("in", solid_to))
	if cell > 0.0 and nm == SOLID:
		var p := here * pos
		nm = "%s_%d_%d" % [nm, floori(p.x / cell) + 50, floori(p.z / cell) + 50]
	elif parted.is_valid() and nm == solid_to:
		nm = "%s_%s" % [nm, parted.call(here * pos)]
	return bucket(nm)


func bucket(nm: String) -> Bucket:
	if not _buckets.has(nm):
		_buckets[nm] = Bucket.new()
	return _buckets[nm]


static func _paint(c: Variant, o: Dictionary) -> Color:
	var p := hex(c)
	if o.has("glow"):
		p.a = clampf(float(o["glow"]) / 4.0, 0.0, 1.0)
	else:
		p.a = (int(o.get("of", PLAIN)) * 16 + roundi(clampf(float(o.get("wear", 0.5)), 0.0, 1.0) * 15.0)) / 255.0
	return p


## Quads between the rows of a grid already in the bucket.
static func _grid(k: Bucket, from: int, nu: int, nv: int, flip := false) -> void:
	for v in nv - 1:
		for u in nu - 1:
			var p := from + v * nu + u
			if flip:
				k.i.append_array(PackedInt32Array([p, p + nu, p + 1, p + 1, p + nu, p + nu + 1]))
			else:
				k.i.append_array(PackedInt32Array([p, p + 1, p + nu, p + 1, p + nu + 1, p + nu]))


## One triangle, turned the way its first corner's normal points.
static func _facing(k: Bucket, a: int, b: int, c: int) -> void:
	var out := (k.v[b] - k.v[a]).cross(k.v[c] - k.v[a]).dot(k.n[a] + k.n[b] + k.n[c]) > 0.0
	k.i.append_array(PackedInt32Array([a, c, b] if out else [a, b, c]))


# --- Shapes ------------------------------------------------------------------------------------------------------

static func _make_face() -> void:
	const STEP := [Vector2(-1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1)]  # [which side, how far round the edge]
	for axis in 3:
		var ua := 2 if axis == 0 else 0
		var va := 2 if axis == 1 else 1
		for s: float in [-1.0, 1.0]:
			var from := _face.size()
			for j in 4:
				for i in 4:
					var side := Vector3.ZERO
					side[axis] = s
					side[ua] = STEP[i].x
					side[va] = STEP[j].x
					var n := Vector3.ZERO
					n[axis] = s
					n[ua] = STEP[i].y
					n[va] = STEP[j].y
					_face.append([side, n.normalized(), ua, va, -1.0 if axis == 1 else 1.0])
			var e1 := Vector3.ZERO
			e1[ua] = 1.0
			var e2 := Vector3.ZERO
			e2[va] = 1.0
			var out := Vector3.ZERO
			out[axis] = s
			var flip := e1.cross(e2).dot(out) > 0.0
			for v in 3:
				for u in 3:
					var p := from + v * 4 + u
					_face_idx.append_array(PackedInt32Array([p, p + 4, p + 1, p + 1, p + 4, p + 5] if flip else [p, p + 1, p + 4, p + 1, p + 5, p + 4]))


func box(size: Vector3, pos: Vector3, c: Variant, o := {}) -> void:
	var k := _bucket(o, pos)
	var x := here * _x(pos, o)
	var least := minf(size.x, minf(size.y, size.z))
	var r: float = minf(float(o.get("round", minf(0.03, least * 0.3))), least * 0.499)
	var h := size * 0.5
	var inner := h - Vector3.ONE * r
	var w: float = float(o.get("wonk", wonk))
	var lean := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * w * 0.022
	var fat := rng.randf_range(-0.03, 0.04) * w + float(o.get("taper", 0.0))  # wider at the bottom (> 0) or the top
	var skew := rng.randf_range(-1, 1) * w * 0.02
	var col := _paint(c, o)
	var from := k.v.size()
	var wide := maxf(size.x, size.z)
	for f: Array in _face:
		var n: Vector3 = f[1]
		var p: Vector3 = (f[0] as Vector3) * inner + n * r
		k.a.append(Vector2(p[f[2]], p[f[3]]))
		k.b.append(Vector2(h[f[2]], h[f[3]] * float(f[4])))
		var t := p.y / size.y
		var q := 1.0 - t * fat
		p.x = p.x * q + p.y * lean.x
		p.z = p.z * q + p.y * lean.y
		p.y += p.x / wide * size.y * skew
		k.v.append(x * p)
		k.n.append((x.basis * n).normalized())
		k.c.append(col)
	for i in _face_idx:
		k.i.append(from + i)


## A box for what is far away or many: six flat faces (12 triangles), or with a soft edge of "soft" metres (44). No wobble.
## "face": only the one towards +z (2 triangles), for what lies on something. "top": how wide and deep its top is against its foot: Vector2(1, 0) is a ridged roof.
func block(size: Vector3, pos: Vector3, c: Variant, o := {}) -> void:
	if _block.is_empty():
		_make_block()
	var k := _bucket(o, pos)
	var x := here * _x(pos, o)
	var h := size * 0.5
	var r: float = minf(float(o.get("soft", 0.0)), minf(h.x, minf(h.y, h.z)) * 0.8)
	var top: Vector2 = o.get("top", Vector2.ONE)
	var col := _paint(c, o)
	var from := k.v.size()
	var face := bool(o.get("face", false))
	for f: Array in (_block.slice(20) if face else _block):
		var corner: Vector3 = f[0]
		var n: Vector3 = f[1]
		var p := corner * h - (corner - n) * r
		if p.y > 0.0:
			p.x *= top.x
			p.z *= top.y
		k.v.append(x * p)
		k.n.append((x.basis * n).normalized())
		k.c.append(col)
		k.a.append(Vector2(corner[f[2]] * h[f[2]], corner[f[3]] * h[f[3]]))
		k.b.append(Vector2(h[f[2]], -h[f[3]] if n.y != 0.0 else h[f[3]]))
	if face:
		k.i.append_array(PackedInt32Array([from, from + 2, from + 1, from + 1, from + 2, from + 3]))
		return
	for i in (_block_soft if r > 0.0 else _block_flat):
		k.i.append(from + i)


## The corners of a block: three each, one for every face they are on: [corner, normal, which way u goes, which way v goes].
static func _make_block() -> void:
	var b := Bucket.new()
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var ua := 2 if axis == 0 else 0
				var va := 2 if axis == 1 else 1
				var n := Vector3.ZERO
				n[axis] = s
				var corner := n
				corner[ua] = q.x
				corner[va] = q.y
				_block.append([corner, n, ua, va])
				b.v.append(corner * 2.0 + n)
				b.n.append(n)
	for f in 6:
		_facing(b, f * 4, f * 4 + 1, f * 4 + 2)
		_facing(b, f * 4 + 1, f * 4 + 3, f * 4 + 2)
	_block_flat = b.i.duplicate()
	for p in 24:  # an edge: two corners, each on the same two faces; a corner: its three points
		for q in range(p + 1, 24):
			if _block[p][1] != _block[q][1] or (_block[p][0] as Vector3).distance_to(_block[q][0]) != 2.0:
				continue
			for other in 24:
				if _block[other][0] == _block[p][0] and _block[other][1] != _block[p][1] and (_block[other][1] as Vector3).dot((_block[q][0] as Vector3) - _block[p][0]) == 0.0 and other > p:
					for far in 24:
						if _block[far][0] == _block[q][0] and _block[far][1] == _block[other][1]:
							_facing(b, p, q, other)
							_facing(b, q, far, other)
	for p in 8:
		for q in range(8, 16):
			for other in range(16, 24):
				if _block[p][0] == _block[q][0] and _block[p][0] == _block[other][0]:
					_facing(b, p, q, other)
	_block_soft = b.i


## Turned on a lathe: [radius, height] from bottom to top. Sharp corners stay corners, gentle ones are smooth.
func lathe(profile: Array, pos: Vector3, c: Variant, o := {}) -> void:
	var k := _bucket(o, pos)
	var x := here * _x(pos, o)
	var segs := int(o.get("segs", 14))
	var col := _paint(c, o)
	var squash: float = o.get("squash", 1.0)  # (z against x)
	var lean := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * wonk * float(o.get("wonk", 1.0)) * 0.02
	var low: float = (profile[0] as Vector2).y
	var high: float = (profile[-1] as Vector2).y
	var way := []
	for i in profile.size() - 1:
		var d: Vector2 = (profile[i + 1] - profile[i])
		way.append(Vector2(d.y, -d.x).normalized())
	for i in profile.size() - 1:
		var from := k.v.size()
		for e in 2:
			var p: Vector2 = profile[i + e]
			var n: Vector2 = way[i]
			var o_i := i - 1 if e == 0 else i + 1
			if o_i >= 0 and o_i < way.size() and n.dot(way[o_i]) > 0.62:
				n = (n + way[o_i]).normalized()
			for s in segs + 1:
				var t := TAU * s / segs
				var dir := Vector3(cos(t), 0, sin(t) * squash)
				var at_ := dir * p.x + Vector3(lean.x * (p.y - low), p.y, lean.y * (p.y - low))
				k.v.append(x * at_)
				k.n.append((x.basis * Vector3(dir.x * n.x, n.y, dir.z * n.x)).normalized())
				k.c.append(col)
				k.a.append(Vector2(t * 0.2, p.y - (low + high) * 0.5))
				k.b.append(Vector2(9.0, maxf((high - low) * 0.5, 0.01)))
		_grid(k, from, segs + 1, 2)


## A can, a drum, a leg: a cylinder with soft edges, standing on `pos`.
func can(r: float, h: float, pos: Vector3, c: Variant, o := {}) -> void:
	var b: float = minf(float(o.get("round", 0.02)), minf(r, h * 0.5) * 0.6)
	var top: float = o.get("top", r)
	lathe([Vector2(0, 0), Vector2(r - b, 0), Vector2(r - b * 0.3, b * 0.3), Vector2(r, b), Vector2(top, h - b), Vector2(top - b * 0.3, h - b * 0.3), Vector2(top - b, h), Vector2(0, h)], pos, c, o)


## A ball, or a pillow: `square` 1 round, 0.5 like a cushion, 0.3 nearly a box.
func ball(r: Vector3, pos: Vector3, c: Variant, o := {}) -> void:
	var k := _bucket(o, pos)
	var x := here * _x(pos, o)
	var nu := int(o.get("segs", 14)) + 1
	var nv := maxi(6, nu / 2 + 2)
	var e: float = o.get("square", 1.0)
	var lump: float = o.get("lump", 0.0)
	var seed_ := rng.randf() * 50.0
	var col := _paint(c, o)
	var from := k.v.size()
	var pw := func(v: float, q: float) -> float: return signf(v) * pow(absf(v), q)
	for j in nv:
		var b := PI * (float(j) / (nv - 1) - 0.5)
		for i in nu:
			var t := TAU * i / (nu - 1)
			var p := Vector3(cos(b) * cos(t), sin(b), cos(b) * sin(t))
			var s := Vector3(pw.call(cos(b), e) * pw.call(cos(t), e), pw.call(sin(b), e), pw.call(cos(b), e) * pw.call(sin(t), e))
			var n := Vector3(pw.call(p.x, 2.0 - e), pw.call(p.y, 2.0 - e), pw.call(p.z, 2.0 - e)) / r
			if n.length() < 0.0001:
				n = p
			var l := 1.0 + lump * sin(p.x * 3.1 + seed_) * sin(p.y * 4.0 + seed_ * 2.0 + p.z * 3.3)
			k.v.append(x * (s * r * l))
			k.n.append((x.basis * n).normalized())
			k.c.append(col)
			k.a.append(Vector2(s.x * r.x, s.y * r.y))
			k.b.append(Vector2(9.0, r.y))
	_grid(k, from, nu, nv)


## A pipe, a cable, a rail along these points (smoothed unless "stiff").
func tube(points: Array, r: float, c: Variant, o := {}) -> void:
	var k := _bucket(o, points[0])
	var x := here * _x(Vector3.ZERO, o)
	var line := []
	if o.get("stiff", false) or points.size() < 3:
		line = points
	else:
		for i in points.size() - 1:
			var p0: Vector3 = points[maxi(i - 1, 0)]
			var p3: Vector3 = points[mini(i + 2, points.size() - 1)]
			for s in 4:
				line.append((points[i] as Vector3).cubic_interpolate(points[i + 1], p0, p3, s / 4.0))
		line.append(points[-1])
	var segs := int(o.get("segs", 8))
	var col := _paint(c, o)
	var from := k.v.size()
	var side := Vector3.ZERO
	var rows := []  # [middle, radius, along, how much the normal points along]
	for i in line.size():
		var along: Vector3 = ((line[mini(i + 1, line.size() - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
		if i == 0:
			rows.append([line[0] - along * r * 0.7, r * 0.05, along, -1.0])
			rows.append([line[0] - along * r * 0.4, r * 0.72, along, -0.6])
		rows.append([line[i], r, along, 0.0])
		if i == line.size() - 1:
			rows.append([line[i] + along * r * 0.4, r * 0.72, along, 0.6])
			rows.append([line[i] + along * r * 0.7, r * 0.05, along, 1.0])
	for row: Array in rows:
		var d: Vector3 = row[2]
		side = (side - d * side.dot(d)) if side != Vector3.ZERO else d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP)
		side = side.normalized()
		var other := d.cross(side)
		for s in segs + 1:
			var t := TAU * s / segs
			var n := side * cos(t) + other * sin(t)
			k.v.append(x * ((row[0] as Vector3) + n * float(row[1])))
			k.n.append((x.basis * (n * (1.0 - absf(row[3])) + d * float(row[3]))).normalized())
			k.c.append(col)
			k.a.append(Vector2(t * r, 0))
			k.b.append(Vector2(9, 9))
	_grid(k, from, segs + 1, rows.size(), true)


## Cut out of a board: a flat outline (x right, y up) with soft edges, its back at z 0 and its face at z `deep`.
func cut(outline: Array, deep: float, pos: Vector3, c: Variant, o := {}) -> void:
	var k := _bucket(o, pos)
	var x := here * _x(pos, o)
	var pts := PackedVector2Array(outline)
	if not Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	var count := pts.size()
	var b: float = minf(float(o.get("round", 0.015)), deep * 0.6)
	var col := _paint(c, o)
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var mid := (lo + hi) * 0.5
	var half := (hi - lo) * 0.5
	var ways := []  # outwards at every edge
	for i in count:
		var d := pts[(i + 1) % count] - pts[i]
		ways.append(Vector2(-d.y, d.x).normalized())
	var ring := PackedVector2Array()  # the edge of the face, a bit further in
	for i in count:
		var a: Vector2 = ways[posmod(i - 1, count)]
		var e: Vector2 = ways[i]
		ring.append(pts[i] - (a + e) / maxf(1.0 + a.dot(e), 0.35) * b)
	var both: bool = o.get("both", false)
	for i in count:  # the sides, then the soft edge
		var j := (i + 1) % count
		var na: Vector2 = ways[i]
		var nb: Vector2 = ways[i]
		if (ways[posmod(i - 1, count)] as Vector2).dot(ways[i]) > 0.6:
			na = (ways[posmod(i - 1, count)] + ways[i]).normalized()
		if (ways[j] as Vector2).dot(ways[i]) > 0.6:
			nb = (ways[j] + ways[i]).normalized()
		var rows := [[pts, b if both else 0.0, 0.0], [pts, deep - b, 0.0], [pts, deep - b, 0.0], [ring, deep, 1.0]]
		if both:
			rows = [[ring, 0.0, -1.0], [pts, b, 0.0]] + rows
		var from := k.v.size()
		for row: Array in rows:
			for e in 2:
				var p: Vector2 = row[0][i if e == 0 else j]
				var n: Vector2 = na if e == 0 else nb
				k.v.append(x * Vector3(p.x, p.y, row[1]))
				k.n.append((x.basis * Vector3(n.x, n.y, row[2])).normalized())
				k.c.append(col)
				k.a.append(p - mid)
				k.b.append(Vector2(9, half.y))
		for r in range(0, rows.size() - 1):
			var p := from + r * 2
			_facing(k, p, p + 2, p + 1)
			_facing(k, p + 1, p + 2, p + 3)
	var tris := Geometry2D.triangulate_polygon(ring)
	if tris.is_empty():
		push_warning("SetKit.cut: too thin a shape for its soft edge at %s" % pos)
	for side in ([1.0, -1.0] if both else [1.0]):
		var from := k.v.size()
		for p in ring:
			k.v.append(x * Vector3(p.x, p.y, deep if side > 0.0 else 0.0))
			k.n.append((x.basis * Vector3(0, 0, side)).normalized())
			k.c.append(col)
			k.a.append(p - mid)
			k.b.append(half + Vector2.ONE * 0.001)
		for t in range(0, tris.size(), 3):
			_facing(k, from + tris[t], from + tris[t + 1], from + tris[t + 2])


## Cloth, paper, anything bent: `shape` gives the point for u, v (0..1). Seen from both sides.
func cloth(nu: int, nv: int, shape: Callable, c: Variant, o := {}) -> void:
	var k := _bucket(o, (o.get("pos", Vector3.ZERO) as Vector3) + (shape.call(0.5, 0.5) as Vector3))
	var x := here * _x(o.get("pos", Vector3.ZERO), o)
	var col := _paint(c, o)
	var back := _paint(o.get("back", c), o)
	var pts := PackedVector3Array()
	for j in nv:
		for i in nu:
			pts.append(shape.call(float(i) / (nu - 1), float(j) / (nv - 1)))
	var size := Vector2(pts[0].distance_to(pts[nu - 1]), pts[0].distance_to(pts[(nv - 1) * nu]))
	for side: float in [1.0, -1.0]:
		var from := k.v.size()
		for j in nv:
			for i in nu:
				var p := pts[j * nu + i]
				var du := pts[j * nu + mini(i + 1, nu - 1)] - pts[j * nu + maxi(i - 1, 0)]
				var dv := pts[mini(j + 1, nv - 1) * nu + i] - pts[maxi(j - 1, 0) * nu + i]
				var n := du.cross(dv).normalized() * side
				k.v.append(x * (p + n * 0.003))
				k.n.append((x.basis * n).normalized())
				k.c.append(col if side > 0.0 else back)
				k.a.append(Vector2((float(i) / (nu - 1) - 0.5) * size.x, (float(j) / (nv - 1) - 0.5) * size.y))
				k.b.append(size * 0.5)
		_grid(k, from, nu, nv, side > 0.0)


## Letters cut out of board, facing +z. `high`: how tall a capital is, about.
func letters(text: String, high: float, deep: float, pos: Vector3, c: Variant, o := {}) -> void:
	var key := "%s|%.3f|%.3f" % [text, high, deep]
	if not _letters.has(key):
		var m := TextMesh.new()
		m.text = text
		m.font = load("res://sets/kit/LilitaOne-Regular.ttf")
		m.font_size = 32
		m.pixel_size = high / 23.0
		m.depth = deep
		m.curve_step = 3.0
		_letters[key] = m.surface_get_arrays(0) if m.get_surface_count() > 0 else []
	var got: Array = _letters[key]
	if got.is_empty() or got[Mesh.ARRAY_VERTEX] == null:
		return
	var k := _bucket(o, pos)
	var x := here * _x(pos, o)
	var col := _paint(c, o.merged({"wear": 0.0}))
	var from := k.v.size()
	k.v.append_array(x * (got[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	for n: Vector3 in got[Mesh.ARRAY_NORMAL]:
		k.n.append((x.basis * n).normalized())
		k.c.append(col)
		k.a.append(Vector2.ZERO)
		k.b.append(Vector2(9, 9))
	for i: int in got[Mesh.ARRAY_INDEX]:
		k.i.append(from + i)


## Wire mesh, so wide and high, facing +z; `pos` is its middle. Seen from both sides, casts no shadow.
func wire(size: Vector2, pos: Vector3, c: Variant, o := {}) -> void:
	var k := bucket(WIRE)
	var x := here * _x(pos, o)
	var from := k.v.size()
	for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		k.v.append(x * Vector3(q.x * size.x, q.y * size.y, 0.0))
		k.n.append((x.basis * Vector3.BACK).normalized())
		k.c.append(hex(c))
		k.a.append(q * size)
		k.b.append(Vector2(9, 9))
	k.i.append_array(PackedInt32Array([from, from + 2, from + 1, from, from + 3, from + 2]))


## Something that happened to a surface. size: across and up. up: which way is up on it (for runs and wipes).
## only: just the half on this side of its middle, across and up (1 or -1; 0: both), for one that sits in a corner.
func mark(kind: int, pos: Vector3, out: Vector3, size: Vector2, c: Variant, strong := 0.8, turn := 0.0, only := Vector2.ZERO) -> void:
	var k := bucket(MARKS)
	var up := Vector3.UP if absf(out.y) < 0.9 else Vector3.BACK
	var side := up.cross(out).normalized()
	up = out.cross(side).normalized()
	side = side.rotated(out, deg_to_rad(turn))
	up = up.rotated(out, deg_to_rad(turn))
	_layer = (_layer + 1) % 5
	var mid := pos + out * (0.004 + _layer * 0.0006)
	var col := hex(c)
	col.a = strong
	var half := (size * 0.5).clamp(Vector2.ZERO, Vector2(9.9, 9.9))
	var info := Vector2(kind + half.x / 10.0, rng.randi_range(1, 40) + half.y / 10.0)
	var from := k.v.size()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		for i in 2:
			if only[i] != 0.0 and q[i] != only[i]:
				q[i] = 0.0
		k.v.append(here * (mid + side * q.x * half.x + up * q.y * half.y))
		k.n.append((here.basis * out).normalized())
		k.c.append(col)
		k.a.append(q)
		k.b.append(info)
	k.i.append_array(PackedInt32Array([from, from + 2, from + 1, from, from + 3, from + 2]))


func solid(size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	solids.append([size, here * _x(pos, {"rot": rot})])


## Takes out every triangle that turns its back on the whole of `eyes`: for a place that is only seen from there. Only in the
## meshes whose name begins with `of` (their material must draw one side only), and never paint of the kind `moves`.
func turn_away(eyes: AABB, of: String, moves := -1) -> void:
	var low := eyes.position
	var high := eyes.end
	for nm: String in _buckets:
		if not nm.begins_with(of):
			continue
		var k: Bucket = _buckets[nm]
		var v := k.v
		var from := k.i
		var kept := PackedInt32Array()
		kept.resize(from.size())
		var n := 0
		for t in range(0, from.size(), 3):
			var a := v[from[t]]
			var out := (v[from[t + 2]] - a).cross(v[from[t + 1]] - a)
			# the corner of the eyes' box that is furthest out in front of it
			if out.dot(Vector3(high.x if out.x > 0.0 else low.x, high.y if out.y > 0.0 else low.y, high.z if out.z > 0.0 else low.z) - a) > 0.0 or roundi(k.c[from[t]].a * 255.0) >> 4 == moves:
				kept[n] = from[t]
				kept[n + 1] = from[t + 1]
				kept[n + 2] = from[t + 2]
				n += 3
		kept.resize(n)
		k.i = kept


# --- Done ----------------------------------------------------------------------------------------------------------

## The meshes: {bucket: ArrayMesh}.
func bake() -> Dictionary:
	var out := {}
	for nm: String in _buckets:
		var k: Bucket = _buckets[nm]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = k.v
		arrays[Mesh.ARRAY_NORMAL] = k.n
		arrays[Mesh.ARRAY_COLOR] = k.c
		arrays[Mesh.ARRAY_TEX_UV] = k.a
		arrays[Mesh.ARRAY_TEX_UV2] = k.b
		arrays[Mesh.ARRAY_INDEX] = k.i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out[nm] = m
	return out


## What a bucket of your own is drawn with, before it is shown.
static func use(nm: String, m: ShaderMaterial) -> void:
	_mats[nm] = m


static func material(nm: String) -> ShaderMaterial:
	if nm.begins_with(SOLID):
		nm = SOLID
	if not _mats.has(nm):
		var m := ShaderMaterial.new()
		var kind := "glow" if nm.begins_with(GLOW) else "marks" if nm == MARKS else "wire" if nm == WIRE else "paint"
		m.shader = load("res://sets/kit/shaders/%s.gdshader" % kind)
		_mats[nm] = m
	return _mats[nm]


## One mesh over and over in one draw call, `most` times. Draw it white: each one gets its place and its colour from you
## (set_instance_transform, set_instance_color, visible_instance_count). Casts no shadow.
static func show_many(parent: Node3D, mesh: Mesh, most: int) -> MultiMeshInstance3D:
	var out := MultiMeshInstance3D.new()
	out.multimesh = MultiMesh.new()
	out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	out.multimesh.use_colors = true
	out.multimesh.mesh = mesh
	out.multimesh.instance_count = most
	out.multimesh.visible_instance_count = 0
	out.material_override = material(SOLID)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	return out


static func show(parent: Node3D, meshes: Dictionary) -> Dictionary:
	var out := {}
	for nm: String in meshes:
		var m := MeshInstance3D.new()
		m.name = nm.to_pascal_case()
		m.mesh = meshes[nm]
		m.material_override = material(nm)
		if not nm.begins_with(SOLID):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)
		out[nm] = m
	return out
