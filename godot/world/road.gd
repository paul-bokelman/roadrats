class_name Road
extends RefCounted
## One run's road, the same on every machine for the same seed. Everything about it is asked in metres along it, or for a
## place in the world. RoadBuilder makes it: Road.make(seed).

const STEP := 2.0                         ## metres between two samples
const OVER_LAND := 0.09                   ## its middle lies this far over the ground beside it
const HALF_WIDTH := 3.5
const CELL := 64.0
const T: WorldTuning = preload("res://world/world_tuning.tres")

var seed_: int
var tries := 1                            ## how many layouts were thrown away, and this one
var stretches: Array[RoadStretch] = []
var stops: Array[RoadSlot] = []           ## start, stop_1 to stop_3, buyer
var events: Array[RoadSlot] = []          ## stampede, dust_devil, ravine: in the order they come
var gashes: Array[Gash] = []
var tracks: Array[PackedVector2Array] = []               ## wheel tracks off the road, on the map: to each find (in their order), then round each washout that is right across the road. They show in the ground, and nothing stands on them
var squeezes := PackedVector3Array()     ## where a fin of rock comes to the road: x metres, y the side (0 both, -1 left, 1 right), z its nose's distance from the middle
var _finds: Array[RoadSlot] = []
var _troubles: Array[RoadTrouble] = []

## The samples.
var points := PackedVector3Array()
var headings := PackedFloat32Array()      ## radians: 0 looks along -Z, growing to the left
var kinds := PackedByteArray()
var paved := PackedByteArray()
var walls_left := PackedFloat32Array()    ## how high the rock stands beside it
var walls_right := PackedFloat32Array()
## The valley round it: how far from the centre line its side begins, and how high that side is (below zero: a drop).
var room_left := PackedFloat32Array()
var room_right := PackedFloat32Array()
var rim_left := PackedFloat32Array()
var rim_right := PackedFloat32Array()

var length: float:
	get: return (points.size() - 1) * STEP

var _cells: Dictionary[Vector2i, PackedInt32Array] = {}


static func make(new_seed: int) -> Road:
	return RoadBuilder.new().build(new_seed)


## The road at so many metres: on the centre line, -Z ahead along the slope, X to the right.
func at(metres: float) -> Transform3D:
	var exact := clampf(metres / STEP, 0.0, points.size() - 1.001)
	var i := int(exact)
	var here := points[i].lerp(points[i + 1], exact - i)
	var ahead := points[mini(i + 2, points.size() - 1)] - points[maxi(i - 1, 0)]
	return Transform3D(Basis.looking_at(ahead), here)


## How far along the road the nearest part of it is.
func nearest(position: Vector3) -> float:
	var place := Vector2(position.x, position.z)
	var middle := Vector2i((place / CELL).floor())
	var best := -1
	var least := INF
	for ring in range(0, 100):
		if best >= 0 and least < pow((ring - 1) * CELL, 2.0):
			break
		for cell: Vector2i in _ring(middle, ring):
			for i: int in _cells.get(cell, PackedInt32Array()):
				var away := Vector2(points[i].x, points[i].z).distance_squared_to(place)
				if away < least:
					least = away
					best = i
	if best < 0:
		return 0.0
	var ahead := Vector2(-sin(headings[best]), -cos(headings[best]))
	return clampf(best * STEP + clampf((place - Vector2(points[best].x, points[best].z)).dot(ahead), -STEP, STEP), 0.0, length)


## How far a place is from the road's centre line, on the map.
func distance(position: Vector3) -> float:
	var on := at(nearest(position)).origin
	return Vector2(on.x - position.x, on.z - position.z).length()


func stretch_at(metres: float) -> RoadStretch:
	for one: RoadStretch in stretches:
		if metres < one.from + one.length:
			return one
	return stretches[-1]


func kind_at(metres: float) -> RoadStretch.Kind:
	return kinds[clampi(roundi(metres / STEP), 0, kinds.size() - 1)] as RoadStretch.Kind


## A stop or an event by its id.
func slot(id: StringName) -> RoadSlot:
	for one: RoadSlot in stops:
		if one.id == id:
			return one
	for one: RoadSlot in events:
		if one.id == id:
			return one
	return null


## The next stop from here on (the buyer at the end).
func next_stop(metres: float) -> RoadSlot:
	for one: RoadSlot in stops:
		if one.metres > metres:
			return one
	return stops[-1]


## Places to find beside the road, in the order they come: `place` is the middle of 14 x 14 m of flat ground, +Z towards
## the road; `kind` is &"wreck", &"shack" or &"camp". A track leads to each.
func finds() -> Array[RoadSlot]:
	return _finds


## What the ground does to the truck, in the order it comes.
func troubles() -> Array[RoadTrouble]:
	return _troubles


func trouble_at(metres: float) -> RoadTrouble:
	for one: RoadTrouble in _troubles:
		if metres < one.from:
			return null
		if metres <= one.to:
			return one
	return null


## How much higher (or lower) the road's own surface is at a place on it than a smooth road would be. across: minus = left.
func rough(metres: float, across: float) -> float:
	var t := trouble_at(metres)
	if t == null:
		return 0.0
	var u := metres - t.from
	var ends := smoothstep(0.0, 6.0, minf(u, t.to - metres))
	var edge := 1.0 - smoothstep(4.0, 5.2, absf(across))
	match t.kind:
		&"washboard":
			# (waves 1.9 m long: a spring is jolted when it is pressed in at about 2.5 m/s, which these do from 9 m/s at
			# their worst and from 13 m/s at their mildest)
			return T.trouble_washboard * (0.75 + 0.25 * t.hard) * sin(u * TAU / 1.9 + 0.5 * sin(across * 0.9 + t.phase)) * ends * edge
		&"ruts":
			# two deep grooves that wander under the wheels, with holes in them: a hole's far side is a step up
			var deep := T.trouble_ruts * (0.5 + 0.5 * t.hard) * ends * edge
			var wander := 0.35 * sin(u * TAU / 23.0 + t.phase)
			var out := 0.0
			for rut: float in [-1.0, 1.0]:
				var off := (across - rut - wander) / 0.45
				var every := 9.0 + 2.5 * rut
				var along := fposmod(u + t.phase * 3.0 + rut * 2.0, every)
				var hole := smoothstep(0.0, 0.5, along) * (1.0 - smoothstep(1.3, 1.6, along))
				out -= (deep + T.trouble_hole * (0.6 + 0.4 * t.hard) * hole * ends) * exp(-off * off)
			return out
		&"rocks":
			return 0.035 * sin(u * 3.1 + across * 2.3) * sin(u * 1.7 - across * 3.7 + t.phase) * ends * edge
		&"loose_climb":
			var gully := maxf(sin(across * 2.4 + 1.3 * sin(u * 0.21 + t.phase)) - 0.6, 0.0) / 0.4
			return (0.03 * sin(u * 3.1 + across * 2.3) * sin(u * 1.7 - across * 3.7) - 0.09 * t.hard * gully) * ends * edge
		&"sand":
			return _dune(t, u, across)
		&"washout":
			var d := absf(metres - t.at - 0.12 * across)
			return -T.trouble_ditch * (0.7 + 0.3 * t.hard) * (1.0 - smoothstep(t.gap * 0.5 - 0.3, t.gap * 0.5 + 0.2, d)) * _ditch_reach(t, across)
	return 0.0


## The same for the ground beside the road, which is coarser: only what is broad.
func swell(metres: float, across: float) -> float:
	var t := trouble_at(metres)
	if t == null:
		return 0.0
	if t.kind == &"sand":
		return _dune(t, metres - t.from, across)
	if t.kind == &"washout":
		var half := maxf(t.gap, 3.0) * 0.5 + 1.0
		var d := absf(metres - t.at - 0.12 * across)
		return -1.2 * T.trouble_ditch * (1.0 - smoothstep(half - 1.0, half + 1.2, d)) * _ditch_reach(t, across)
	return 0.0


## How deep a wheel sinks in there: 0 firm to 1 axle-deep.
func soft(metres: float, across: float) -> float:
	var t := trouble_at(metres)
	if t == null or t.kind != &"sand":
		return 0.0
	var share := sin(PI * (metres - t.from) / (t.to - t.from))
	return (0.45 + 0.55 * t.hard) * share * share * (1.0 - smoothstep(9.0, 16.0, absf(across)))


func _dune(t: RoadTrouble, u: float, across: float) -> float:
	var share := sin(PI * u / (t.to - t.from))
	return T.trouble_dune * (0.6 + 0.4 * t.hard) * share * share * (0.75 + 0.25 * sin(u * TAU / 9.0 + across * 0.25 + t.phase)) \
			* (1.0 - smoothstep(9.0, 16.0, absf(across)))


static func _ditch_reach(t: RoadTrouble, across: float) -> float:
	return smoothstep(t.across.x - 1.5, t.across.x, across) * (1.0 - smoothstep(t.across.y, t.across.y + 1.5, across))


## The road has a hole here, for the bridge.
func is_over_ravine(metres: float) -> bool:
	var ravine := slot(&"ravine")
	return absf(metres - ravine.metres) < ravine.size.y * 0.5


## The samples inside a piece of the map, every `every`th.
func samples_in(area: Rect2, every: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var low := Vector2i((area.position / CELL).floor())
	var high := Vector2i((area.end / CELL).floor())
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			for i: int in _cells.get(Vector2i(x, y), PackedInt32Array()):
				if i % every == 0:
					out.append(i)
	out.sort()
	return out


## Called once, when every sample is there.
func close() -> void:
	for i in points.size():
		var cell := Vector2i((Vector2(points[i].x, points[i].z) / CELL).floor())
		if not _cells.has(cell):
			_cells[cell] = PackedInt32Array()
		_cells[cell].append(i)


## The same number on every machine whose road is the same, to the centimetre.
func fingerprint() -> int:
	var sum := PackedInt32Array()
	for i in range(0, points.size(), 25):
		var rounded := (points[i] * 10.0).round()
		sum.append_array([int(rounded.x), int(rounded.y), int(rounded.z)])
	return hash(sum)


static func _ring(middle: Vector2i, ring: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(-ring, ring + 1):
		for y in ([-ring, ring] if absi(x) < ring and ring > 0 else range(-ring, ring + 1)):
			out.append(middle + Vector2i(x, y))
	return out
