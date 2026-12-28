class_name Valley
extends RefCounted
## Where the valley's sides are, anywhere on the map: how far outside its floor a place is, measured from every part of the
## road at once, and what the nearest side is: a wall so high, or a drop. Worked out once per road; reading it is quick and
## safe from any thread.

const CELL := 16.0
const PAST_WALL := 136.0                  ## a wall is known this far behind its foot
const PAST_DROP := 300.0                  ## the low land under a drop reaches this far
const NOWHERE := 1000.0
const TOP := 55.0                         ## how high the land stands where no road is near

var _from: Vector2
var _wide: int
var _tall: int
var _out: PackedFloat32Array              ## metres outside the valley's floor (below zero: on it)
var _low: PackedFloat32Array              ## 1 where the nearest side is a drop
var _rim: PackedFloat32Array              ## how high the nearest wall is
var _which: PackedInt32Array


func _init(road: Road) -> void:
	var bounds := Rect2(road.points[0].x, road.points[0].z, 0.0, 0.0)
	for i in range(0, road.points.size(), 8):
		bounds = bounds.expand(Vector2(road.points[i].x, road.points[i].z))
	bounds = bounds.grow(PAST_DROP + 320.0)
	_from = (bounds.position / CELL).floor() * CELL
	_wide = ceili(bounds.size.x / CELL) + 2
	_tall = ceili(bounds.size.y / CELL) + 2
	_out.resize(_wide * _tall)
	_out.fill(NOWHERE)
	_low.resize(_wide * _tall)
	_rim.resize(_wide * _tall)
	_rim.fill(TOP)
	_which.resize(_wide * _tall)
	_which.fill(-1)
	var drop_out := _out.duplicate()      # (measured from the sides that are drops; _out, at first, from the walls)
	var drop_which := _which.duplicate()
	for i in range(0, road.points.size(), 4):
		var point := road.points[i]
		var c := cos(road.headings[i])
		var s := sin(road.headings[i])
		var room_left := road.room_left[i]
		var room_right := road.room_right[i]
		var rim_left := road.rim_left[i]
		var rim_right := road.rim_right[i]
		var both_walls := rim_left > 0.0 and rim_right > 0.0
		var reach := maxf(room_left + (PAST_DROP if rim_left < 0.0 else PAST_WALL), room_right + (PAST_DROP if rim_right < 0.0 else PAST_WALL))
		var x0 := maxi(int((point.x - reach - _from.x) / CELL), 0)
		var x1 := mini(int((point.x + reach - _from.x) / CELL) + 1, _wide - 1)
		var z0 := maxi(int((point.z - reach - _from.y) / CELL), 0)
		var z1 := mini(int((point.z + reach - _from.y) / CELL) + 1, _tall - 1)
		for gz in range(z0, z1 + 1):
			var dz := _from.y + gz * CELL - point.z
			var row := gz * _wide
			for gx in range(x0, x1 + 1):
				var dx := _from.x + gx * CELL - point.x
				var away := sqrt(dx * dx + dz * dz)
				var right := dx * c - dz * s
				var at := row + gx
				var room := room_right if right > 0.0 else room_left
				var rim := rim_right if right > 0.0 else rim_left
				if both_walls:
					# (straight ahead of it and behind, neither side: no seam there)
					var lean := clampf(right / maxf(away, 0.01) * 3.0, -1.0, 1.0) * 0.5 + 0.5
					room = lerpf(room_left, room_right, lean)
					rim = lerpf(rim_left, rim_right, lean)
				away -= room
				if rim > 0.0:
					if away < _out[at] and away < PAST_WALL:
						_out[at] = away
						_which[at] = i
						_rim[at] = rim
				elif away < drop_out[at] and away < PAST_DROP:
					drop_out[at] = away
					drop_which[at] = i
	# The nearest side has a place. But a wall keeps its first sixty metres whatever drop is near: the low land never
	# opens into another part of the valley.
	for at in _out.size():
		if drop_out[at] < _out[at] and not (_out[at] < 62.0 and drop_out[at] > -6.0):
			_out[at] = drop_out[at]
			_which[at] = drop_which[at]
			_rim[at] = TOP
			_low[at] = 1.0
	# (from one part of the road's ground to the next there is no step)
	var is_wall := _low.duplicate()
	for pass_ in 4:
		if pass_ < 2:
			_rim = _evened(_rim)
		_low = _evened(_low)
	# (but a wall stays a wall for its first sixty metres, however near the low land is)
	for at in _low.size():
		if is_wall[at] == 0.0 and _out[at] < 110.0:
			_low[at] *= smoothstep(60.0, 110.0, _out[at])


func _evened(from: PackedFloat32Array) -> PackedFloat32Array:
	var out := from.duplicate()
	for y in range(1, _tall - 1):
		for x in range(1, _wide - 1):
			var at := y * _wide + x
			out[at] = from[at] * 0.25 + (from[at - 1] + from[at + 1] + from[at - _wide] + from[at + _wide]) * 0.125 \
					+ (from[at - _wide - 1] + from[at - _wide + 1] + from[at + _wide - 1] + from[at + _wide + 1]) * 0.0625
	return out


## 1 where the land is low, under a drop; 0 where it is the valley or a mesa.
func low(x: float, z: float) -> float:
	var on := on_map(x, z)
	var i := int(on.x)
	var j := int(on.y)
	var at := i + j * _wide
	return lerpf(lerpf(_low[at], _low[at + 1], on.x - i), lerpf(_low[at + _wide], _low[at + _wide + 1], on.x - i), on.y - j)


## Which sample of the road a square of the map belongs to (-1: none), and how many squares there are each way.
func which(x: int, y: int) -> int:
	return _which[x + y * _wide]


func squares() -> Vector2i:
	return Vector2i(_wide, _tall)


## Where on that map of squares a place is.
func on_map(x: float, z: float) -> Vector2:
	return Vector2(clampf((x - _from.x) / CELL, 0.0, _wide - 1.001), clampf((z - _from.y) / CELL, 0.0, _tall - 1.001))


## x: how far outside the valley's floor a place is (below zero: on it). y: how high the wall is there. z: which sample
## of the road the place belongs to (-1: none). w: 1 where the side is a drop and not a wall.
func read(x: float, z: float) -> Vector4:
	var u := clampf((x - _from.x) / CELL, 0.0, _wide - 1.001)
	var v := clampf((z - _from.y) / CELL, 0.0, _tall - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var at := i + j * _wide
	var a := (1.0 - u) * (1.0 - v)
	var b := u * (1.0 - v)
	var c := (1.0 - u) * v
	var d := u * v
	return Vector4(_out[at] * a + _out[at + 1] * b + _out[at + _wide] * c + _out[at + _wide + 1] * d,
			_rim[at] * a + _rim[at + 1] * b + _rim[at + _wide] * c + _rim[at + _wide + 1] * d,
			_which[at + (1 if u > 0.5 else 0) + (_wide if v > 0.5 else 0)],
			_low[at] * a + _low[at + 1] * b + _low[at + _wide] * c + _low[at + _wide + 1] * d)
