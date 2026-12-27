class_name TigerGround
extends RefCounted
## Where the tiger can stand, on the host: spots 15 cm apart on whatever is solid and level on the Rides (planks, a roof, the top
## of its cage, a pile of bales), found by feeling the still copies (Deck) from above, a few spots a step, and again when something has moved.
## Spots that join are a part; from part to part it leaps. So any shape of truck and trailer works, and nobody marks anything.

const APART := 0.15
const SPOTS_A_STEP := 5
const FROM_EDGE := 0.2              ## it keeps that far from where it goes down
const LAYERS := 5                   ## one over the other, at most
const LEVEL := 0.92                 ## how upright a surface must be
const STEP_UP := 0.2                ## that is still walking
const FAR := 1000.0                 ## between the Rides, in the way finder
const LOOKS_EVERY := 60             ## steps between two looks at whether something has moved

var places: PackedVector3Array = [] ## the spots, seen from their Ride
var rides: Array[Ride] = []         ## and which
var parts: PackedInt32Array = []
var is_ready := false

var _tiger: Tiger
var _ways := AStar3D.new()
var _edges: Array[PackedInt32Array] = []    ## by part: the spots at its rim
var _leaps: Dictionary[Vector2i, Vector2i] = {}     ## (part, part): the two spots nearest to each other
var _pairs: Array[Vector2i] = []            ## still to look at
var _seen := 0                              ## what the last look was made of
var _steps := 0
var _ray := PhysicsRayQueryParameters3D.new()
var _room := PhysicsShapeQueryParameters3D.new()
# --- Being made ---
var _cells: Array[Vector3] = []             ## x, z, number of the Ride
var _next := 0
var _new_places: PackedVector3Array = []
var _new_rides: Array[Ride] = []
var _at_cell: Dictionary[Vector3i, PackedInt32Array] = {}
var _new_ways: AStar3D


func _init(tiger: Tiger) -> void:
	_tiger = tiger
	var round_it := CapsuleShape3D.new()
	round_it.radius = 0.24
	round_it.height = 0.85
	_room.shape = round_it
	_room.collision_mask = Layers.DECK | Layers.THINGS
	_ray.collision_mask = Layers.DECK | Layers.THINGS


## While it is out, or about to be.
func step() -> void:
	_steps += 1
	if _new_ways != null:
		_look()
	elif not _pairs.is_empty():
		_measure(_pairs.pop_back() as Vector2i)
	elif _steps % LOOKS_EVERY == 1 and _what_there_is() != _seen:
		_begin()


func finish() -> void:
	while not is_ready or _new_ways != null or not _pairs.is_empty():
		_steps = 0
		step()


## The spot nearest to a place, or -1 if none is within that distance.
func nearest(ride: Ride, to: Vector3, within: float) -> int:
	if ride == null or _ways.get_point_count() == 0:
		return -1
	var found := _ways.get_closest_point(to + Vector3(FAR * ride.number, 0.0, 0.0))
	return found if rides[found] == ride and places[found].distance_to(to) < within else -1


## How far a place is from the nearest spot.
func off(ride: Ride, to: Vector3) -> float:
	var spot := nearest(ride, to, INF)
	return places[spot].distance_to(to) if spot >= 0 else INF


func way(from: int, to: int) -> PackedVector3Array:
	var out := _ways.get_point_path(from, to)
	for i in out.size():
		out[i].x -= FAR * rides[from].number
	return out


## Where to leap from and to, to get from one part to another: the first leap of the fewest. (-1, -1): it can't.
func leap(from: int, to: int) -> Vector2i:
	var reached: Dictionary[int, int] = {from: from}
	var line: Array[int] = [from]
	while not line.is_empty():
		var here := line.pop_front() as int
		if here == to:
			while reached[here] != from:
				here = reached[here]
			return _leaps[Vector2i(from, here)]
		for pair: Vector2i in _leaps:
			if pair.x == here and not reached.has(pair.y):
				reached[pair.y] = here
				line.append(pair.y)
	return Vector2i(-1, -1)


func in_world(spot: int) -> Vector3:
	return rides[spot].global_transform * places[spot]


## How many of eight ways lead on from there, a good step long, not counting those towards somebody.
func ways_out(ride: Ride, at: Vector3, from_him: Vector3) -> int:
	var out := 0
	for i in 8:
		var way_out := Vector3(sin(i * PI / 4.0), 0.0, cos(i * PI / 4.0))
		if way_out.dot((from_him - at).normalized()) < 0.35 and nearest(ride, at + way_out * 0.75, 0.3) >= 0:
			out += 1
	return out


# --- Feeling for it ----------------------------------------------------------------------------------------------------------------------------------

func _what_there_is() -> int:
	var cage := _tiger.cage
	var of: Array = [cage.ride, (cage.in_frame().origin / 0.12).round(), cage.door_open, (cage.in_frame().basis.get_euler() / 0.1).round()]
	for ride: Ride in Ride.all:
		of.append(ride.number)
		of.append(ride.is_tipped())
		for door: RideDoor in ride.doors:
			of.append(door.disabled)
			of.append((door.position / 0.1).round())
	for thing: Thing in Thing.all:              # (bales piled up before it: a wall, or a step up)
		if thing.ride != null and thing.held_by == null and not thing.def.is_small():
			of.append((thing.in_frame().origin / 0.12).round())
	return hash(of)


func _begin() -> void:
	_seen = _what_there_is()
	_cells.clear()
	_next = 0
	_new_places = PackedVector3Array()
	_new_rides = []
	_at_cell.clear()
	_new_ways = AStar3D.new()
	for ride: Ride in Ride.all:
		if ride.is_tipped():
			continue
		var outline := ride.deck.outline
		for ix in range(1, floori(outline.size.x / APART)):
			for iz in range(1, floori(outline.size.z / APART)):
				_cells.append(Vector3(ix, iz, ride.number))


func _look() -> void:
	var space := _tiger.get_world_3d().direct_space_state
	for i in SPOTS_A_STEP:
		if _next >= _cells.size():
			_done()
			return
		var cell := _cells[_next]
		_next += 1
		var ride := Ride.numbered(int(cell.z))
		if ride != null:
			_feel(space, ride, Vector3i(int(cell.x), int(cell.y), ride.number))


func _feel(space: PhysicsDirectSpaceState3D, ride: Ride, cell: Vector3i) -> void:
	var outline := ride.deck.outline
	var up_there := Deck.origin_of(ride)
	var spare := Vector2(fmod(outline.size.x, APART), fmod(outline.size.z, APART)) * 0.5
	var from := Vector3(outline.position.x + spare.x + cell.x * APART, outline.end.y + 2.0, outline.position.z + spare.y + cell.y * APART)
	for layer in LAYERS:
		_ray.from = from + up_there
		_ray.to = Vector3(from.x, outline.position.y, from.z) + up_there
		var hit := space.intersect_ray(_ray)
		if hit.is_empty():
			return
		var at := (hit["position"] as Vector3) - up_there
		from.y = at.y - 0.12
		if (hit["normal"] as Vector3).y < LEVEL or at.y < outline.position.y + 0.4:
			continue
		_room.transform = Transform3D(Basis.IDENTITY, at + up_there + Vector3(0.0, 0.56, 0.0))
		if not space.intersect_shape(_room, 1).is_empty():
			continue
		if not _is_edge(space, at + up_there):
			_add(ride, cell, at)


func _is_edge(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
	for way_out: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_ray.from = at + way_out * FROM_EDGE + Vector3.UP * 0.4
		_ray.to = _ray.from + Vector3.DOWN * 0.7
		if space.intersect_ray(_ray).is_empty():
			return true
	return false


func _add(ride: Ride, cell: Vector3i, at: Vector3) -> void:
	var spot := _new_places.size()
	_new_places.append(at)
	_new_rides.append(ride)
	_new_ways.add_point(spot, at + Vector3(FAR * ride.number, 0.0, 0.0))
	for beside: Vector3i in [Vector3i(-1, 0, 0), Vector3i(0, -1, 0), Vector3i(-1, -1, 0), Vector3i(-1, 1, 0)]:
		for other: int in _at_cell.get(cell + beside, PackedInt32Array()):
			if absf(_new_places[other].y - at.y) < STEP_UP:
				_new_ways.connect_points(spot, other)
	var here: PackedInt32Array = _at_cell.get(cell, PackedInt32Array())
	here.append(spot)
	_at_cell[cell] = here


## Sorts the spots into parts, and lists the pairs of parts that a leap may join.
func _done() -> void:
	places = _new_places
	rides = _new_rides
	_ways = _new_ways
	_new_ways = null
	parts = PackedInt32Array()
	parts.resize(places.size())
	parts.fill(-1)
	_edges.clear()
	_leaps.clear()
	_pairs.clear()
	for spot in places.size():
		if parts[spot] < 0:
			_fill(spot, _edges.size())
	for a in _edges.size():
		for b in range(a + 1, _edges.size()):
			if _edges[a].size() > 0 and _edges[b].size() > 0:
				_pairs.append(Vector2i(a, b))
	is_ready = true


func _fill(first: int, part: int) -> void:
	var rim := PackedInt32Array()
	var line := PackedInt32Array([first])
	parts[first] = part
	while not line.is_empty():
		var spot := line[-1]
		line.remove_at(line.size() - 1)
		var beside := _ways.get_point_connections(spot)
		if beside.size() < 8:
			rim.append(spot)
		for other: int in beside:
			if parts[other] < 0:
				parts[other] = part
				line.append(other)
	_edges.append(rim)


func _measure(pair: Vector2i) -> void:
	var best := INF
	var spots := Vector2i(-1, -1)
	var to_a := rides[_edges[pair.x][0]].global_transform.affine_inverse() * rides[_edges[pair.y][0]].global_transform
	var tuning := Tiger.TUNING
	var far := PackedVector3Array()
	for b: int in _edges[pair.y]:
		far.append(to_a * places[b])
	for a: int in _edges[pair.x]:
		var here := places[a]
		for i in far.size():
			var off := far[i] - here
			var over := Vector2(off.x, off.z).length_squared()
			if over < best:
				best = over
				spots = Vector2i(a, _edges[pair.y][i])
	if spots.x < 0 or best > tuning.leap_far * tuning.leap_far:
		return
	var rises := (to_a * places[spots.y]).y - places[spots.x].y
	if rises < tuning.leap_up and rises > -tuning.leap_down:
		_leaps[pair] = spots
	if -rises < tuning.leap_up and -rises > -tuning.leap_down:
		_leaps[Vector2i(pair.y, pair.x)] = Vector2i(spots.y, spots.x)
