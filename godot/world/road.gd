class_name Road
extends RefCounted
## One run's road, the same on every machine for the same seed. Everything about it is asked in metres along it, or for a
## place in the world. RoadBuilder makes it: Road.make(seed).

const STEP := 2.0                         ## metres between two samples
const OVER_LAND := 0.09                   ## its middle lies this far over the ground beside it
const HALF_WIDTH := 3.5
const CELL := 64.0

var seed_: int
var tries := 1                            ## how many layouts were thrown away, and this one
var stretches: Array[RoadStretch] = []
var stops: Array[RoadSlot] = []           ## start, stop_1 to stop_4, buyer
var events: Array[RoadSlot] = []          ## stampede, dust_devil, ravine: in the order they come
var gashes: Array[Gash] = []

## The samples.
var points := PackedVector3Array()
var headings := PackedFloat32Array()      ## radians: 0 looks along -Z, growing to the left
var kinds := PackedByteArray()
var paved := PackedByteArray()
var walls_left := PackedFloat32Array()    ## how high the rock stands beside it
var walls_right := PackedFloat32Array()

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
