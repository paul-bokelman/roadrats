class_name SceneryPlan
extends RefCounted
## What stands where beside the road, from the road's own dice. Few things, and each kind where it belongs: rock walls on
## the cliffs, now and then a stack of rocks or a cactus, poles along the flats, a wreck, a skull.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const Kind := RoadStretch.Kind
const CELL := 128.0
const WALLS: Array[StringName] = [&"wall_a", &"wall_b", &"wall_c", &"wall_d"]
const WALL_HEIGHT := 13.5                 ## of a wall piece, about
const FEET: Array[Vector3] = [Vector3(-7.4, 0.0, 5.2), Vector3(-3.7, 0.0, 5.5), Vector3(0.0, 0.0, 5.6), Vector3(3.7, 0.0, 5.5), Vector3(7.4, 0.0, 5.2),
		Vector3(-7.4, 0.0, 0.0), Vector3(7.4, 0.0, 0.0)]                 ## of a wall piece: under its front and its ends
const STACKS: Array[StringName] = [&"stack_a", &"stack_b", &"stack_c"]
const BOULDERS: Array[StringName] = [&"boulder_a", &"boulder_b", &"boulder_c"]
const GIANTS: Dictionary[StringName, float] = {&"butte_a": 90.0, &"butte_b": 67.0, &"mesa_a": 240.0, &"mesa_b": 172.0}   ## how far their foot reaches
const POLES_APART := 46.0
const POLES_OUT := 12.5
const MOST_EMPTY := 680.0                 ## metres of road with nothing to look at: 34 s at 20 m/s
const ARMS: Array[Vector3] = [Vector3(-1.0, 7.64, 0.14), Vector3(0.0, 8.38, 0.0), Vector3(1.0, 7.64, 0.14)]


class Placed:
	var kind: StringName
	var place: Transform3D


## A cliff between two legs of the climb: seen from the lower one.
class Fall:
	var beside: Transform3D                                ## the lower road there: X to its right
	var side: float                                        ## of that road
	var foot: Vector2                                      ## metres out, height
	var top: Vector2


var land: Land
var road: Road
var cells: Dictionary[Vector2i, Array] = {}                ## what is Placed, by CELL
var wires: Dictionary[Vector2i, Array] = {}                ## pairs of points, by CELL
var walls: Array[Placed] = []                               ## the rock that stands on the ground (not what lines a cut)
var falls: Array[Fall] = []
var giants: Array[Placed] = []                              ## buttes and mesas: always seen
var _dice := RandomNumberGenerator.new()


func _init(new_land: Land) -> void:
	land = new_land
	road = land.road
	_dice.seed = hash([road.seed_, "scenery"])
	_walls()
	_climb_walls()
	_bench_rocks()
	for gash: Gash in road.gashes:
		_rims(gash)
	_giants()
	_beside_the_road()
	_poles()
	_signs()
	_finds()
	_edges()
	_break_up()


# --- Rock walls ---

func _walls() -> void:
	for side: float in [-1.0, 1.0]:
		var i := 0
		while i < road.points.size():
			var wall := road.walls_right[i] if side > 0.0 else road.walls_left[i]
			if wall < 5.0:
				i += 3
				continue
			var here := _beside(i, side * T.canyon_width)
			var foot := land.wall_foot(here.x, here.z)
			var size := clampf(wall / T.canyon_height, 0.35, 1.0) * _dice.randf_range(1.0, 1.25)
			_wall_piece(i, side, foot + 3.2 * size, foot - 2.0, size)
			if wall > T.canyon_height * 0.6:
				_wall_piece(i + 2, side, foot + 12.5, foot + 7.5, size * 0.95)
			i += roundi(_dice.randf_range(9.0, 11.5) * size / Road.STEP)


func _wall_piece(i: int, side: float, out: float, foot: float, size: float) -> void:
	var at := _beside(i, side * out)
	var base := _beside(i, side * foot)
	at.y = land.height(base.x, base.z) - 0.6
	_wall(at, _facing_road(i, side) + _dice.randf_range(-0.2, 0.2), size)


## Between two legs of the climb the ground is a cliff: rock on it from foot to top, seen from the lower one.
func _climb_walls() -> void:
	const FIRST := 8.0
	const APART := 3.0
	var last: Dictionary[float, Vector3] = {-1.0: Vector3.INF, 1.0: Vector3.INF}
	for i in range(0, road.points.size(), 3):
		if road.kinds[i] != Kind.CLIMB or road.walls_left[i] + road.walls_right[i] > 3.0:
			continue
		for side: float in [-1.0, 1.0]:
			var heights := PackedFloat32Array()
			for k in 14:
				heights.append(_on_land(i, side * (FIRST + k * APART)).y)
			var steepest := 0
			for k in 13:
				if heights[k + 1] - heights[k] > heights[steepest + 1] - heights[steepest]:
					steepest = k
			if heights[steepest + 1] - heights[steepest] < 1.3:
				continue
			var foot := steepest
			while foot > 0 and heights[foot] - heights[foot - 1] > 0.8:
				foot -= 1
			var top := steepest + 1
			while top < 13 and heights[top + 1] - heights[top] > 0.8:
				top += 1
			var tall := heights[top] - heights[foot]
			if tall < 5.0:
				continue
			var fall := Fall.new()
			fall.beside = road.at(i * Road.STEP)
			fall.side = side
			fall.foot = Vector2(FIRST + foot * APART, heights[foot])
			fall.top = Vector2(FIRST + top * APART, heights[top])
			falls.append(fall)
			# (its front stands where the ground begins to rise, so that no sand shows under it)
			var size := clampf((tall + 1.6) / WALL_HEIGHT, 0.4, 1.35)
			var at := _beside(i, side * (fall.foot.x + 1.0 + 5.0 * size))
			at.y = heights[foot] - 1.2
			if at.distance_to(last[side]) < 8.0 * size:
				continue
			var turn := _facing_road(i, side) + _dice.randf_range(-0.2, 0.2)
			for attempt in 4:
				if _wall(at, turn, size):
					last[side] = at
					break
				at += (at - road.points[i]).normalized() * Vector3(1.2, 0.0, 1.2)


## Rock along the cliffs in the open land, shoulder to shoulder.
func _bench_rocks() -> void:
	const GRID := 4.0
	const LOOK := 3                            ## first a look at every third place each way
	var seen: Dictionary[Vector2i, bool] = {}
	var stand: Dictionary[Vector2i, bool] = {}
	var reach := ceili(T.bench_rocks / GRID)
	for i in range(0, road.points.size(), 60):
		var middle := Vector2i(roundi(road.points[i].x / GRID / LOOK), roundi(road.points[i].z / GRID / LOOK))
		for x in range(middle.x - reach / LOOK, middle.x + reach / LOOK + 1):
			for z in range(middle.y - reach / LOOK, middle.y + reach / LOOK + 1):
				if seen.has(Vector2i(x, z)):
					continue
				seen[Vector2i(x, z)] = true
				if land.is_near_edge(x * GRID * LOOK, z * GRID * LOOK):
					_rock_edge(Vector2i(x, z) * LOOK, stand)


## One stretch of cliff, a few places each way.
func _rock_edge(middle: Vector2i, stand: Dictionary[Vector2i, bool]) -> void:
	const GRID := 4.0
	for x in range(middle.x - 1, middle.x + 2):
		for z in range(middle.y - 1, middle.y + 2):
			var at := Vector3(x * GRID, 0.0, z * GRID)
			var down := land.bench_edge(at.x, at.z)
			if down.length() < 3.0:
				continue
			var size := clampf(down.length() / WALL_HEIGHT, 0.35, 1.3) * _dice.randf_range(0.95, 1.3)
			if _is_taken(stand, Vector2i(x, z), floori(8.2 * size / GRID)) or road.distance(at) < T.bench_from + 18.0 \
					or road.gashes.any(func(gash: Gash) -> bool: return gash.outside(Vector2(at.x, at.z)) < 12.0):
				continue
			var way := Vector3(down.x, 0.0, down.y).normalized()
			var foot := at + way * (5.4 * size + 1.5)
			at.y = land.height(foot.x, foot.z) - _dice.randf_range(0.5, 2.0) * size
			_standing_wall(at, atan2(down.x, down.y) + _dice.randf_range(-0.2, 0.2), size)
			stand[Vector2i(x, z)] = true
			if _dice.randf() < 0.16:
				_on_ground(_one_of(BOULDERS), at + way * _dice.randf_range(9.0, 16.0), _dice.randf_range(0.8, 1.6), 12.0)


static func _is_taken(stand: Dictionary[Vector2i, bool], here: Vector2i, apart: int) -> bool:
	for x in range(-apart, apart + 1):
		for z in range(-apart, apart + 1):
			if stand.has(here + Vector2i(x, z)) and x * x + z * z <= apart * apart:
				return true
	return false


## A cut's edges, two rows of rock down from the rim.
func _rims(gash: Gash) -> void:
	for side: float in [-1.0, 1.0]:
		for i in range(1, gash.points.size() - 1):
			if gash.halves[i] < 7.0:
				continue
			var along := (gash.points[i + 1] - gash.points[i - 1]).normalized()
			var out := Vector2(-along.y, along.x) * side
			var edge := gash.points[i] + out * (gash.halves[i] + 9.0)
			var rim := land.height(edge.x, edge.y)
			var size := _dice.randf_range(1.12, 1.35)
			for row in 3:
				var at := gash.points[i] + out * (gash.halves[i] + 2.4 - row * 2.6)
				var place := Vector3(at.x, rim - (row + 1) * WALL_HEIGHT * size + _dice.randf_range(-1.6, -0.4), at.y)
				if row > 0 or road.distance(place) > 5.0 + 9.0 * size or road.distance(place) > 5.6 + 5.6 * size:
					_put(_one_of(WALLS), place, atan2(-out.x, -out.y) + _dice.randf_range(-0.2, 0.2), size)


# --- Far off ---

func _giants() -> void:
	for attempt in 420:
		var kind := _one_of(GIANTS.keys())
		var size := _dice.randf_range(0.8, 1.35)
		var foot := GIANTS[kind] * size
		var at: Vector3
		if attempt % 2 == 0:                       # some in sight of the road, some anywhere
			var out := foot + _dice.randf_range(150.0, 750.0)
			at = _beside(_dice.randi_range(0, road.points.size() - 1), out * (1.0 if _dice.randf() < 0.5 else -1.0))
		else:
			at = Vector3(_dice.randf_range(-5600.0, 5600.0), 0.0, _dice.randf_range(-5600.0, 5600.0))
		if giants.any(func(other: Placed) -> bool: return Vector2(other.place.origin.x - at.x, other.place.origin.z - at.z).length() < foot + 480.0):
			continue
		if maxf(absf(at.x), absf(at.z)) > 5700.0 or road.distance(at) < foot + 130.0 or road.gashes.any(func(gash: Gash) -> bool:
				return gash.outside(Vector2(at.x, at.z)) < foot + 20.0):
			continue
		var low := land.height(at.x, at.z)
		for turn in 6:
			low = minf(low, land.height(at.x + cos(turn * TAU / 6.0) * foot * 0.8, at.z + sin(turn * TAU / 6.0) * foot * 0.8))
		at.y = low - 3.0
		giants.append(_thing(kind, at, _dice.randf() * TAU, size))


# --- Beside the road ---

func _beside_the_road() -> void:
	for i in range(0, road.points.size(), 5):
		var kind := road.kinds[i]
		var open := kind in [Kind.FLATS, Kind.HILLS, Kind.RAVINE, Kind.SLOT]
		if _dice.randf() < {Kind.FLATS: 0.045, Kind.HILLS: 0.075, Kind.RAVINE: 0.05}.get(kind, 0.0):
			_rocks(i)
		if open and _dice.randf() < 0.032:
			_growing(i, &"cactus_a", &"cactus_b", _dice.randi_range(1, 3), 11.0, 70.0)
		var bushy := smoothstep(0.35, 0.9, sin(i * 0.011) + 0.6 * sin(i * 0.031 + 2.0))
		if _dice.randf() < 0.22 * bushy and open or _dice.randf() < 0.012:
			_growing(i, &"bush_a", &"bush_b", _dice.randi_range(2, 5), 7.5, 45.0)


func _rocks(i: int) -> void:
	var out := (18.0 + 100.0 * pow(_dice.randf(), 1.5)) * (1.0 if _dice.randf() < 0.5 else -1.0)
	var middle := _beside(i, out)
	if _dice.randf() < 0.7:
		_on_ground(_one_of(STACKS), middle, _dice.randf_range(0.7, 1.5), 9.0)
	for one in _dice.randi_range(1, 3):
		var turn := _dice.randf() * TAU
		_on_ground(_one_of(BOULDERS), middle + Vector3(cos(turn), 0.0, sin(turn)) * _dice.randf_range(6.0, 13.0), _dice.randf_range(0.6, 1.3), 9.0)


## A few plants close together, with empty sand round them.
func _growing(i: int, kind: StringName, other: StringName, count: int, nearest: float, farthest: float) -> void:
	var middle := _beside(i, lerpf(nearest, farthest, pow(_dice.randf(), 1.6)) * (1.0 if _dice.randf() < 0.5 else -1.0))
	for one in count:
		var turn := _dice.randf() * TAU
		_on_ground(kind if _dice.randf() < 0.6 else other, middle + Vector3(cos(turn), 0.0, sin(turn)) * _dice.randf_range(1.5, 6.0) * minf(one, 1.0),
				_dice.randf_range(0.75, 1.25), 7.0)


## Puts something on the ground and says so, if the place is free: off the road, the stops, the cuts, and where the herd crosses.
func _on_ground(kind: StringName, at: Vector3, size: float, off_road: float) -> bool:
	var metres := road.nearest(at)
	var on := road.at(metres).origin
	var away := Vector2(on.x - at.x, on.z - at.z).length()
	if away < off_road or land.is_on_pad(at.x, at.z) or kind not in SceneryModels.NOT_SOLID and _is_by_a_stop(at):
		return false
	for event: RoadSlot in road.events:
		if event.id != &"ravine" and kind not in [&"bush_a", &"bush_b"] and metres > event.from - 40.0 and metres < event.to + 40.0:
			return false
	for gash: Gash in road.gashes:
		if gash.outside(Vector2(at.x, at.z)) < 8.0:
			return false
	at.y = land.height(at.x, at.z)
	var least := at.y
	if kind in STACKS or kind in BOULDERS:
		for turn in 4:
			least = minf(least, land.height(at.x + cos(turn * PI * 0.5) * 2.6 * size, at.z + sin(turn * PI * 0.5) * 2.6 * size))
		if at.y - least > 1.4 * size:              # (too steep for it)
			return false
	at.y = least - (0.22 if kind in SceneryModels.NOT_SOLID else 0.08) * size
	_put(kind, at, _dice.randf() * TAU, size)
	return true


## Room for truck and trailer to turn round on both sides of the road, and to pull in before a stop and out after it.
func _is_by_a_stop(at: Vector3) -> bool:
	for stop: RoadSlot in road.stops:
		var there := stop.place.affine_inverse() * at
		if absf(there.x) < 34.0 and there.z > -26.0 and there.z < 40.0 or absf(there.x) < 66.0 and there.z > -4.0 and there.z < 20.0:
			return true
	return false


func _poles() -> void:
	var last := PackedVector3Array()
	var last_at := -999.0
	var metres := 30.0
	while metres < road.length:
		var i := roundi(metres / Road.STEP)
		var at := _on_land(i, -POLES_OUT)
		if road.kinds[i] in [Kind.FLATS, Kind.SLOT] and not _is_by_a_stop(at):
			var thing := _put(&"pole", at - Vector3(0.0, 0.3, 0.0), road.headings[i] + _dice.randf_range(-0.03, 0.03), 1.0)
			thing.place.basis = thing.place.basis * Basis(Vector3.BACK, _dice.randf_range(-0.035, 0.035))
			var ends := PackedVector3Array()
			for arm: Vector3 in ARMS:
				ends.append(thing.place * arm)
			if metres - last_at < POLES_APART * 3.2:
				for k in ends.size():
					_list(wires, at).append(PackedVector3Array([last[k], ends[k]]))
			last = ends
			last_at = metres
		metres += POLES_APART


## A warning before the canyon's bends and before the climb.
func _signs() -> void:
	for stretch: RoadStretch in road.stretches:
		if stretch.kind in [Kind.CANYON, Kind.CLIMB]:
			var i := clampi(roundi((stretch.from - 30.0) / Road.STEP), 0, road.points.size() - 1)
			var later := mini(i + 70, road.points.size() - 1)
			var turns_left := wrapf(road.headings[later] - road.headings[i], -PI, PI) > 0.0
			_put(&"sign_left" if turns_left else &"sign_right", _on_land(i, 6.6), road.headings[i], 1.0)


## A few things to notice on the way.
func _finds() -> void:
	for kind: StringName in [&"wreck", &"wreck", &"skull", &"skull", &"skull"]:
		for attempt in 30:
			var i := _dice.randi_range(200, road.points.size() - 200)
			if road.kinds[i] in [Kind.FLATS, Kind.HILLS]:
				_on_ground(kind, _beside(i, _dice.randf_range(9.0, 17.0) * (1.0 if _dice.randf() < 0.7 else -1.0)), 1.0, 8.0)
				break


## Along the dirt road, now and then: one post or one stone, on the outside of the bend where there is one.
func _edges() -> void:
	var metres := 40.0
	while metres < road.length - 40.0:
		var i := roundi(metres / Road.STEP)
		metres += _dice.randf_range(70.0, 150.0)
		var bend := wrapf(road.headings[mini(i + 12, road.points.size() - 1)] - road.headings[i], -PI, PI)
		var side := signf(bend) if absf(bend) > 0.12 else (1.0 if _dice.randf() < 0.5 else -1.0)
		var at := _on_land(i, side * _dice.randf_range(5.0, 5.5))
		var turn := _dice.randf() * TAU
		var is_post := _dice.randf() < 0.55
		if road.paved[i] == 1 or _is_by_a_stop(at) or road.distance(at) < 4.9:
			continue
		if is_post:
			var post := _put(&"edge_post", at + Vector3.DOWN * 0.1, road.headings[i], 1.0)
			post.place.basis = post.place.basis * Basis(Vector3.BACK, _dice.randf_range(-0.12, 0.12))
		else:
			_on_ground(&"boulder_b", at + (at - road.points[i]).normalized() * 0.6, _dice.randf_range(0.3, 0.45), 4.5)


## Where nothing would be seen beside the road for more than about half a minute, a stack of rock in the middle of it.
func _break_up() -> void:
	var seen := ScenerySights.along(self)
	for k in range(1, seen.size()):
		if seen[k] - seen[k - 1] > MOST_EMPTY:
			_stack_between(seen[k - 1], seen[k])


## (not where the herd crosses: so the middle first, then to either side of it)
func _stack_between(from: float, to: float) -> void:
	for share: float in [0.5, 0.4, 0.6, 0.3, 0.7]:
		for out: float in [30.0, -30.0, 50.0, -50.0]:
			if _on_ground(_one_of(STACKS), _beside(roundi(lerpf(from, to, share) / Road.STEP), out), 1.3, 9.0):
				return


# --- Placing ---

func _beside(i: int, right: float) -> Vector3:
	i = clampi(i, 0, road.points.size() - 1)
	return road.points[i] + Vector3(cos(road.headings[i]), 0.0, -sin(road.headings[i])) * right


func _on_land(i: int, right: float) -> Vector3:
	var at := _beside(i, right)
	return Vector3(at.x, land.height(at.x, at.z), at.z)


## The turn that points a piece's front (+Z) at the road from its right (1) or left (-1) side.
func _facing_road(i: int, side: float) -> float:
	return road.headings[clampi(i, 0, road.points.size() - 1)] - side * PI * 0.5


func _one_of(list: Array[StringName]) -> StringName:
	return list[_dice.randi_range(0, list.size() - 1)]


## The lowest ground under the front and the ends of a wall piece.
func _lowest(at: Vector3, turn: float, size: float) -> float:
	var across := Basis(Vector3.UP, turn).scaled(Vector3.ONE * size)
	var low := INF
	for foot: Vector3 in FEET:
		var place := at + across * foot
		low = minf(low, land.height(place.x, place.z))
	return low


## A wall piece, unless a corner of it would stand on the road.
func _wall(at: Vector3, turn: float, size: float) -> bool:
	if road.distance(at) < 5.0 + 9.0 * size:
		var across := Basis(Vector3.UP, turn).scaled(Vector3.ONE * size)
		for corner: Vector3 in [Vector3(-7.4, 0.0, 5.2), Vector3(0.0, 0.0, 5.6), Vector3(7.4, 0.0, 5.2), Vector3(-7.4, 0.0, -5.2), Vector3(7.4, 0.0, -5.2)]:
			if road.distance(at + across * corner) < 5.6:
				return false
	_standing_wall(at, turn, size)
	return true


## A wall piece with its foot in the ground all along its front: where the ground falls away under it, it grows down to it.
func _standing_wall(at: Vector3, turn: float, size: float) -> void:
	var behind := at - Basis(Vector3.UP, turn).z * 7.0 * size
	var top := minf(at.y + WALL_HEIGHT * size, maxf(land.height(at.x, at.z), land.height(behind.x, behind.z)) + 1.0 + 1.6 * size)
	at.y = minf(at.y, _lowest(at, turn, size) - 0.4)
	if top - at.y < WALL_HEIGHT * size * 0.42:     # (no cliff there to stand before)
		return
	var thing := _put(_one_of(WALLS), at, turn, size)
	thing.place.basis.y = Vector3.UP * minf((top - at.y) / WALL_HEIGHT, size * 1.8)
	walls.append(thing)


func _put(kind: StringName, at: Vector3, turn: float, size: float) -> Placed:
	var thing := _thing(kind, at, turn, size)
	_list(cells, at).append(thing)
	return thing


func _thing(kind: StringName, at: Vector3, turn: float, size: float) -> Placed:
	var thing := Placed.new()
	thing.kind = kind
	thing.place = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	return thing


func _list(lists: Dictionary[Vector2i, Array], at: Vector3) -> Array:
	var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	if not lists.has(cell):
		lists[cell] = []
	return lists[cell]
