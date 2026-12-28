class_name SceneryPlan
extends RefCounted
## What stands where in the valley, from the road's own dice. Dense where a person is (the road's edge, bends, stops, finds,
## landmarks), open in the middle distance so that the big shapes read, and beyond the valley's sides buttes and mesas.
## A handful of landmarks stand where the road's views point: what a run is steered by and remembered for.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const S: SceneryTuning = preload("res://world/scenery_tuning.tres")
const Kind := RoadStretch.Kind
const CELL := 128.0
const WALLS: Array[StringName] = [&"wall_a", &"wall_b", &"wall_c", &"wall_d"]
const WALL_HEIGHT := 13.5                 ## of a wall piece, about
const FEET: Array[Vector3] = [Vector3(-7.4, 0.0, 5.2), Vector3(-3.7, 0.0, 5.5), Vector3(0.0, 0.0, 5.6), Vector3(3.7, 0.0, 5.5), Vector3(7.4, 0.0, 5.2),
		Vector3(-7.4, 0.0, 0.0), Vector3(7.4, 0.0, 0.0)]                 ## of a wall piece: under its front and its ends
const STACKS: Array[StringName] = [&"stack_a", &"stack_b", &"stack_c"]
const BOULDERS: Array[StringName] = [&"boulder_a", &"boulder_b", &"boulder_c", &"boulder_d"]
## How far their foot reaches from their middle.
const GIANTS: Dictionary[StringName, float] = {&"butte_a": 72.0, &"butte_b": 62.0, &"butte_c": 56.0, &"mesa_a": 165.0, &"mesa_b": 128.0, &"mesa_c": 130.0}
const BUTTES: Array[StringName] = [&"butte_a", &"butte_b", &"butte_c"]
## The landmarks, and how far each one's foot reaches. Each run stands a handful of them where the road looks.
const MARKS: Dictionary[StringName, float] = {&"mark_arch": 39.0, &"mark_twins": 64.0, &"mark_needle": 20.0, &"mark_balanced": 17.0,
		&"mark_skull": 23.0, &"mark_mushroom": 15.0, &"mark_choir": 27.0, &"mark_saguaro": 22.0, &"mark_tower": 9.0, &"mark_rat": 14.0,
		&"mark_tail": 15.0, &"mark_crane": 22.0, &"mark_bus": 20.0, &"mark_screen": 13.0, &"mark_ribs": 20.0, &"mark_pumpjack": 11.0,
		&"mark_derrick": 11.0}
const SIDE_ON: Array[StringName] = [&"mark_pumpjack", &"mark_tail", &"mark_ribs", &"mark_crane"]     ## long ones: their side to the road
## How much room the bigger pieces take (metres from their middle, at size 1). The rest: half a metre.
const REACH: Dictionary[StringName, float] = {&"boulder_a": 1.7, &"boulder_b": 1.1, &"boulder_c": 2.5, &"boulder_d": 2.2, &"slab_a": 3.0, &"slab_b": 2.4,
		&"talus_a": 4.6, &"talus_b": 6.8, &"stack_a": 3.6, &"stack_b": 4.6, &"stack_c": 2.8, &"spire_a": 9.6, &"spire_b": 7.0, &"spire_c": 7.8,
		&"hoodoo_a": 1.8, &"hoodoo_b": 1.5, &"hoodoo_c": 3.6, &"arch_a": 7.4, &"balanced_a": 1.9, &"joshua_a": 1.6, &"joshua_b": 1.2, &"dead_tree": 1.8,
		&"windmill": 3.6, &"water_tower": 3.0, &"billboard_a": 4.2, &"billboard_b": 3.4, &"wreck": 2.2, &"oil_drums": 1.0, &"tyres": 0.9,
		&"sign_left": 0.25, &"sign_right": 0.25, &"sign_bumps": 0.25, &"sign_ruts": 0.25, &"sign_rocks": 0.25, &"sign_steep": 0.25, &"sign_sand": 0.25,
		&"sign_washout": 0.25, &"sign_shot": 0.25, &"mile_post": 0.2, &"edge_post": 0.2, &"cairn": 0.4}     # (a post needs no more room than it is wide)
## How far a piece stands into the ground, at size 1. The rest: 6 cm.
const ON_GROUND := 0.06                   ## what has no height yet (NAN) stands this far into the ground, times its size
const SUNK: Dictionary[StringName, float] = {&"talus_a": 0.3, &"talus_b": 0.3, &"stack_a": 0.3, &"stack_b": 0.3, &"stack_c": 0.3, &"wreck": 0.12}
const ARMS: Array[Vector3] = [Vector3(-1.0, 7.64, 0.14), Vector3(0.0, 8.38, 0.0), Vector3(1.0, 7.64, 0.14)]     ## where a pole's wires hang
const SIGN_SIZE := 1.4                    ## a warning is read from a moving truck
const OUTCROP: Array[float] = [0.9, 1.45, 0.6, 0.9]         ## the sizes of an outcrop's pieces, in the order they stand
const OUTCROPS_APART := Vector2(40.0, 110.0)                ## metres of bare cliff between two outcrops
const MOST_EMPTY := 420.0                 ## metres of road with nothing big to look at: 28 s at 15 m/s

## What grows in a stretch of the valley: every run has its saguaro country, its joshua trees, its bare stone.
enum Flora { SAGUARO, JOSHUA, OCOTILLO, STONE }
const TALL: Dictionary[Flora, Array] = {
	Flora.SAGUARO: [&"saguaro_a", &"saguaro_b", &"saguaro_c", &"saguaro_a", &"saguaro_b", &"ocotillo"],
	Flora.JOSHUA: [&"joshua_a", &"joshua_b", &"joshua_a", &"joshua_b", &"dead_tree"],
	Flora.OCOTILLO: [&"ocotillo", &"ocotillo", &"dead_tree", &"saguaro_b", &"joshua_b"],
	Flora.STONE: [&"boulder_a", &"boulder_c", &"boulder_d", &"slab_a", &"hoodoo_b", &"dead_tree", &"stack_c"],
}
const LOW: Dictionary[Flora, Array] = {
	Flora.SAGUARO: [&"sage_a", &"sage_b", &"grass_a", &"grass_b", &"prickly_a", &"prickly_b", &"barrel_cactus", &"sage_c", &"saguaro_young", &"grass_b",
			&"sage_a", &"grass_a"],
	Flora.JOSHUA: [&"grass_a", &"grass_a", &"grass_b", &"grass_b", &"sage_b", &"yucca_b", &"yucca_a", &"sage_c", &"sage_a"],
	Flora.OCOTILLO: [&"yucca_a", &"yucca_b", &"sage_a", &"sage_c", &"grass_b", &"barrel_cactus", &"prickly_b", &"grass_a", &"sage_b", &"grass_b"],
	Flora.STONE: [&"grass_b", &"sage_b", &"barrel_cactus", &"grass_a", &"grass_b", &"yucca_b", &"sage_c", &"grass_a"],
}
const GROWS: Array[StringName] = [&"saguaro_a", &"saguaro_b", &"saguaro_c", &"saguaro_young", &"joshua_a", &"joshua_b", &"ocotillo", &"dead_tree",
		&"yucca_a", &"yucca_b", &"prickly_a", &"prickly_b", &"barrel_cactus", &"sage_a", &"sage_b", &"sage_c", &"grass_a", &"grass_b", &"tumbleweed"]
const SIGNS: Dictionary[StringName, StringName] = {&"washboard": &"sign_bumps", &"ruts": &"sign_ruts", &"rocks": &"sign_rocks",
		&"loose_climb": &"sign_steep", &"sand": &"sign_sand", &"washout": &"sign_washout"}
const TAKEN_CELL := 48.0
const TRACK_CELL := 4.0
const ROAD_CELL := 8.0


class Placed:
	var kind: StringName
	var place: Transform3D
	var tint := Color.WHITE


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
var giants: Array[Placed] = []                              ## buttes, mesas and landmarks: always seen
var marks: Array[Placed] = []                               ## the landmarks among them, in the order the road meets them
var sights := PackedFloat32Array()                          ## how far along the road each big thing stands (ScenerySights)
var _dice := RandomNumberGenerator.new()
var _floras := PackedInt32Array()
var _phase := 0.0
var _taken: Dictionary[Vector2i, PackedVector3Array] = {}  ## (x, reach, z) of what is big, by TAKEN_CELL
var _tracks: Dictionary[Vector2i, bool] = {}               ## where a side track runs, by TRACK_CELL
var _strip: Dictionary[Vector2i, PackedInt32Array] = {}    ## the road's samples, by ROAD_CELL
var _finds := PackedVector3Array()                          ## (x, half its ground, z)
var _pads := PackedVector3Array()                           ## (x, how far round to ask the land about it, z)
var _once: Dictionary[StringName, int] = {}                ## how many of a rare thing stand already


func _init(new_land: Land) -> void:
	land = new_land
	road = land.road
	_dice.seed = hash([road.seed_, "scenery"])
	_phase = _dice.randf() * TAU
	for part in ceili(road.length / S.edge_flora) + 1:
		_floras.append(_dice.randi_range(0, Flora.size() - 1) if part > 0 else Flora.SAGUARO)
	_note_finds_and_tracks()
	_walls()
	_climb_walls()
	for gash: Gash in road.gashes:
		_rims(gash)
	_marks()
	_at_stops()
	_at_finds()
	_trouble_signs()
	_bends()
	_poles()
	_mile_posts()
	_side_buttes()
	_far_giants()
	_middle()
	_wall_feet()
	_drop_edges()
	_roadside()
	_litter()
	_break_up()


# --- Rock walls ---

## Outcrops at the foot of a canyon's sides: two or three pieces in three sizes, one clearly the tallest, and bare cliff
## between one outcrop and the next (a row of blocks all of one size reads as a fence).
func _walls() -> void:
	for side: float in [-1.0, 1.0]:
		var i := 0
		var left := 0
		var pieces := 0
		while i < road.points.size():
			var wall := road.walls_right[i] if side > 0.0 else road.walls_left[i]
			if wall < 5.0:
				i += 3
				continue
			if left == 0:
				left = _dice.randi_range(2, 3)
				pieces = left
				i += roundi(_dice.randf_range(OUTCROPS_APART.x, OUTCROPS_APART.y) / Road.STEP)
				continue
			var share: float = OUTCROP[pieces - left]
			left -= 1
			var here := _beside(i, side * T.canyon_width)
			var foot := land.wall_foot(here.x, here.z)
			var size := clampf(wall / T.canyon_height, 0.35, 1.0) * _dice.randf_range(1.0, 1.2) * share
			_wall_piece(i, side, foot + 3.2 * size, foot - 2.0, size)
			if wall > T.canyon_height * 0.6 and share > 1.0:
				_wall_piece(i + 2, side, foot + 12.5, foot + 7.5, size * 0.8)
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
			# (as outcrops, not as a fence: runs of rock in three sizes with the bare cliff showing between them)
			if sin(i * Road.STEP * 0.07 + _phase * 5.0 + side) < -0.15:
				continue
			var size := clampf((tall + 1.6) / WALL_HEIGHT, 0.4, 1.35) * OUTCROP[(i / 3) % 3] / OUTCROP[1]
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
					_take(place, 7.0 * size)


# --- Landmarks ---

## A handful of the landmarks, one about every half kilometre, each where the road's view points before a bend: so that it
## stands ahead of the driver for a while, then slides past. It faces whoever comes.
func _marks() -> void:
	var kinds: Array[StringName] = []
	kinds.assign(MARKS.keys())
	for k in range(kinds.size() - 1, 0, -1):
		var other := _dice.randi_range(0, k)
		var swap := kinds[k]
		kinds[k] = kinds[other]
		kinds[other] = swap
	var count := clampi(roundi(road.length / S.marks_apart), 4, kinds.size() - 4)
	var span := road.length / count
	var next := 0
	for k in count:
		for attempt in 3:                          # (a kind too big for this part of the valley gives way to the next)
			var kind := kinds[next % kinds.size()]
			next += 1
			if _mark(kind, k * span, span):
				break
	marks.sort_custom(func(a: Placed, b: Placed) -> bool: return road.nearest(a.place.origin) < road.nearest(b.place.origin))


func _mark(kind: StringName, from: float, span: float) -> bool:
	var best := Vector3.ZERO
	var best_seat := Vector3.ZERO
	var best_size := 0.0
	var best_score := -1.0
	for attempt in 44:
		var i := _index(from + _dice.randf_range(0.08, 0.92) * span)
		var at := ScenerySights.ahead(road, i, _dice.randf_range(S.marks_ahead.x, S.marks_ahead.y))
		var score := float(ScenerySights.seen_for(road, i, at)) + _dice.randf()
		if attempt >= 32:                          # (no view found it a place: beside the road then)
			var side := 1.0 if _dice.randf() < 0.5 else -1.0
			at = _beside(i + 40, side * _side_room(i + 40, side) * _dice.randf_range(0.45, 0.7))
			score = _dice.randf()
		var j := _index(road.nearest(at))
		var off := Vector2(at.x - road.points[j].x, at.z - road.points[j].z).length()
		var to_side := signf((at - road.points[j]).dot(_right(j)))
		var room := _side_room(j, to_side)
		var size := clampf((room - 16.0) / (MARKS[kind] * 2.0), 0.5, 1.0)
		var reach: float = MARKS[kind] * size
		if score <= best_score or _side_rim(j, to_side) < 0.0 or off < reach + S.marks_clear or off > room - reach * 0.5:
			continue
		if not _is_free(at, reach, true, S.marks_clear, j) or _steepness(at, reach * 0.7) > reach * 0.45:
			continue
		best = at
		best_seat = road.points[i]
		best_size = size
		best_score = score
	if best_score < 0.0:
		return false
	_stand_mark(kind, best, best_seat, best_size)
	return true


func _stand_mark(kind: StringName, at: Vector3, seat: Vector3, size: float) -> void:
	var foot: float = MARKS[kind] * size
	at.y = _lowest_round(at, foot * 0.7) - 0.4
	var towards := seat - at
	var thing := _thing(kind, at, atan2(towards.x, towards.z) + (PI * 0.5 if kind in SIDE_ON else 0.0), size)
	giants.append(thing)
	marks.append(thing)
	_take(at, foot)
	# Round its foot: plants and fallen rock, so that it stands in something
	var flora := _flora(road.nearest(at))
	for one in 9:
		_clump(at + _aside(foot * _dice.randf_range(1.02, 1.4)), flora, 1.0)
	for one in 3:
		_stand(_one_of(BOULDERS), at + _aside(foot * _dice.randf_range(1.0, 1.3)), _dice.randf_range(0.7, 1.6), 9.0)


# --- Far off, and before the valley's sides ---

## Small buttes standing before the wall where the valley is wide: the middle distance.
func _side_buttes() -> void:
	for i in range(30, road.points.size() - 30, 40):
		for side: float in [-1.0, 1.0]:
			var room := _side_room(i, side)
			if room < 130.0 or _side_rim(i, side) < 0.0 or _dice.randf() > S.side_buttes or road.kinds[i] in [Kind.CANYON, Kind.CLIMB]:
				continue
			var kind := _one_of(BUTTES)
			var size := _dice.randf_range(0.26, 0.42)
			var reach: float = GIANTS[kind] * size
			var at := _beside(i, side * (room - reach * 0.8 - _dice.randf_range(0.0, 24.0)))
			if not _is_free(at, reach, true, reach + 34.0) or _steepness(at, reach * 0.6) > reach * 0.4:
				continue
			at.y = _lowest_round(at, reach * 0.7) - 1.0
			giants.append(_thing(kind, at, _dice.randf() * TAU, size))
			_take(at, reach)


## Buttes and mesas beyond the valley's sides: what the horizon is made of.
func _far_giants() -> void:
	var kinds: Array[StringName] = []
	kinds.assign(GIANTS.keys())
	var made := 0
	for attempt in 300:
		if made >= S.far_giants:
			break
		var kind := _one_of(kinds)
		var size := _dice.randf_range(0.7, 1.3)
		var foot: float = GIANTS[kind] * size
		var i := _dice.randi_range(0, road.points.size() - 1)
		var side := 1.0 if _dice.randf() < 0.5 else -1.0
		var at := _beside(i, side * (_side_room(i, side) + foot + _dice.randf_range(S.far_out.x, S.far_out.y)))
		var j := _index(road.nearest(at))
		var off := Vector2(at.x - road.points[j].x, at.z - road.points[j].z).length()
		if off < _side_room(j, signf((at - road.points[j]).dot(_right(j)))) + foot * 0.85 + 20.0 or _is_filled(at, foot + 60.0):
			continue
		if road.gashes.any(func(gash: Gash) -> bool: return gash.outside(Vector2(at.x, at.z)) < foot + 20.0):
			continue
		at.y = _lowest_round(at, foot * 0.8) - 3.0
		giants.append(_thing(kind, at, _dice.randf() * TAU, size))
		_take(at, foot)
		made += 1


# --- The open middle ---

## Between the road's edge and the valley's side: now and then one thing worth walking to, with nothing round it.
func _middle() -> void:
	var step := maxi(roundi(S.middle_apart / Road.STEP), 1)
	for i in range(step, road.points.size() - step, step):
		for side: float in [-1.0, 1.0]:
			var room := _side_room(i, side) - (20.0 if _side_rim(i, side) > 0.0 else 12.0)
			if room < S.middle_from + 6.0 or _dice.randf() > S.middle_chance:
				continue
			_sight(_beside(i + _dice.randi_range(-8, 8), side * _dice.randf_range(S.middle_from, room)), _flora(i * Road.STEP), road.points[i])


## One thing to look at, facing `seat`.
func _sight(at: Vector3, flora: Flora, seat: Vector3) -> void:
	var towards := seat - at
	var facing := atan2(towards.x, towards.z)
	var roll := _dice.randf()
	if flora == Flora.STONE or roll < 0.34:
		var kind: StringName = [&"hoodoo_a", &"hoodoo_c", &"hoodoo_b", &"spire_a", &"spire_b", &"spire_c", &"balanced_a", &"arch_a", &"stack_a",
				&"talus_b", &"slab_b"][_dice.randi_range(0, 10)]
		var tall := kind.begins_with("spire")
		var rock := _stand(kind, at, _dice.randf_range(0.55, 1.0) if tall else _dice.randf_range(1.1, 2.3), 16.0, facing + _dice.randf_range(-0.5, 0.5))
		if rock != null and _dice.randf() < 0.6:
			_stand(_one_of(BOULDERS), at + _aside((REACH.get(kind, 2.0) as float) * 2.4 + 2.0), _dice.randf_range(0.7, 1.5), 9.0)
	elif roll < 0.42 and _rare(&"windmill", 1):
		_stand(&"windmill", at, 1.0, 20.0, facing)
		for k in 5:
			_stand(&"fence_run" if k != 3 else &"fence_broken", at + Basis(Vector3.UP, facing) * Vector3(-18.0 + k * 9.0, 0.0, -7.0), 1.0, 9.0, facing)
	elif roll < 0.48 and _rare(&"water_tower", 1):
		_stand(&"water_tower", at, 1.15, 20.0, facing)
		_stand(&"oil_drums", at + _aside(5.0), 1.0, 9.0)
	elif roll < 0.55 and _rare(&"wreck", 2):
		_stand(&"wreck", at, 1.0, 12.0, facing + PI * 0.5 + _dice.randf_range(-0.5, 0.5))
		_stand(&"tyre", at + _aside(3.2), 1.0, 9.0)
	else:
		# a grove: a dozen of what grows here, big and small, close together
		for one in _dice.randi_range(5, 10):
			_stand(_one_of_flora(TALL, flora), at + _aside(_dice.randf_range(0.0, 13.0)), _dice.randf_range(0.7, 1.55), 9.0)
	for one in 2:
		_clump(at + _aside(_dice.randf_range(3.0, 9.0)), flora, 0.8)


# --- The feet of the valley's sides ---

## Fallen rock where a wall meets the floor: heaps, plates and boulders, and the biggest plants.
func _wall_feet() -> void:
	var step := maxi(roundi(S.side_apart / Road.STEP), 1)
	for i in range(step, road.points.size() - step, step):
		for side: float in [-1.0, 1.0]:
			var room := _side_room(i, side)
			if _side_rim(i, side) <= 0.0 or room < 15.0 or _dice.randf() > S.side_chance:
				continue
			var at := _beside(i, side * (room - _dice.randf_range(1.0, 9.0)))
			var kind: StringName = [&"talus_a", &"talus_b", &"boulder_a", &"boulder_c", &"boulder_d", &"slab_a", &"slab_b", &"stack_b", &"talus_a",
					&"boulder_c"][_dice.randi_range(0, 9)]
			_stand(kind, at, _dice.randf_range(0.8, 1.9), 9.5, NAN, i)
			if _dice.randf() < 0.4:
				_clump(at + _aside(_dice.randf_range(4.0, 9.0)), _flora(i * Road.STEP), 0.8, i)
			if _dice.randf() < 0.3:                # (the biggest plants grow here, where the rain runs off the wall)
				_stand(_one_of_flora(TALL, _flora(i * Road.STEP)), at + _aside(_dice.randf_range(4.0, 10.0)), _dice.randf_range(1.4, 2.0), S.edge_solid, NAN, i)


## Where the valley's side is a drop: a fence along its edge, or posts where there is no room for one.
func _drop_edges() -> void:
	const FENCE := 9.0
	var step := maxi(roundi(FENCE / Road.STEP), 1)
	for i in range(step, road.points.size() - step, step):
		for side: float in [-1.0, 1.0]:
			var out := _side_room(i, side) - 3.2
			if _side_rim(i, side) >= 0.0 or _side_rim(i - step, side) >= 0.0 or _side_rim(i + step, side) >= 0.0:
				continue
			if out > 9.0:
				if _dice.randf() < 0.9:
					_stand(&"fence_run" if _dice.randf() < 0.8 else &"fence_broken", _on_land(i, side * out), 1.0, 7.0, road.headings[i] + PI * 0.5)
			elif out > 5.3 and i % (step * 2) == 0:
				var post := _stand(&"edge_post", _on_land(i, side * maxf(out, 6.0)), 1.0, 5.6, road.headings[i])
				if post != null:
					post.place.basis = post.place.basis * Basis(Vector3.BACK, _dice.randf_range(-0.14, 0.14))


# --- The road's edge ---

## Plants in clumps along both edges, thick in some stretches and thin in others; a thinner second row behind.
func _roadside() -> void:
	var step := maxi(roundi(S.edge_apart / Road.STEP), 1)
	for i in range(step, road.points.size() - step, step):
		var metres := i * Road.STEP
		var kind := road.kinds[i]
		var sparse := 0.4 if kind in [Kind.CANYON, Kind.CLIMB] else 1.0
		var lush := 0.5 + 0.5 * sin(metres * 0.0105 + _phase) * sin(metres * 0.0041 + _phase * 2.0)
		var flora := _flora(metres)
		for side: float in [-1.0, 1.0]:
			var room := _side_room(i, side) - (2.0 if _side_rim(i, side) > 0.0 else 4.0)
			# (drifts 40 to 130 m long with bare sand between, each side of the road its own: never a hedge)
			var drift := smoothstep(0.36, 0.56, 0.5 + 0.5 * sin(metres * 0.061 + side * 1.7 + _phase * 3.0) * sin(metres * 0.023 + side * 0.6 + _phase))
			var thin := sparse * lerpf(0.16, 1.0, drift)
			if _dice.randf() < lerpf(S.edge_chance.x, S.edge_chance.y, lush) * thin:
				var out := lerpf(S.edge_out.x, S.edge_out.y, pow(_dice.randf(), 1.7))
				if out < room:
					_clump(_beside(i + _dice.randi_range(0, step - 1), side * out), flora, 1.0, i)
			if room > 30.0 and _dice.randf() < S.edge_behind * lerpf(0.5, 1.0, lush) * thin:
				_clump(_beside(i, side * _dice.randf_range(S.edge_out.y, minf(42.0, room))), flora, 0.8, i)
			for one in S.edge_strewn:
				var out := lerpf(S.edge_out.x, 34.0, pow(_dice.randf(), 1.5))
				if out < room and _dice.randf() < thin:
					_stand(_one_of_flora(LOW, flora), _beside(i + _dice.randi_range(0, step - 1), side * out), _dice.randf_range(0.8, 1.6), S.edge_out.x - 0.4, NAN, i)


## A few plants of mixed kinds and sizes close together, now and then round a tall one or a rock.
func _clump(middle: Vector3, flora: Flora, rich: float, near := -1) -> void:
	near = _nearest(middle, near)
	if _dice.randf() < 0.45 * rich:
		_stand(_one_of_flora(TALL, flora), middle + _aside(_dice.randf_range(0.0, 1.5)), _dice.randf_range(0.75, 1.35), S.edge_solid, NAN, near)
	for one in roundi(_dice.randf_range(3.0, 7.0) * rich):
		_stand(_one_of_flora(LOW, flora), middle + _aside(_dice.randf_range(0.5, 3.6)), _dice.randf_range(0.8, 1.6), S.edge_out.x - 0.4, NAN, near)
	if _dice.randf() < 0.22:
		_stand(&"boulder_b", middle + _aside(_dice.randf_range(1.0, 4.0)), _dice.randf_range(0.35, 0.8), S.edge_solid, NAN, near)


## Small things somebody or something left near the road: bones, a tyre, a tumbleweed, a cairn.
func _litter() -> void:
	var metres := 60.0
	while metres < road.length - 60.0:
		var i := _index(metres)
		metres += _dice.randf_range(70.0, 170.0)
		var kind: StringName = [&"skull", &"ribs", &"tumbleweed", &"tyre", &"tumbleweed", &"cairn", &"skull", &"oil_drum"][_dice.randi_range(0, 7)]
		_stand(kind, _on_land(i, (1.0 if _dice.randf() < 0.5 else -1.0) * _dice.randf_range(6.0, 9.5)), _dice.randf_range(0.9, 1.3),
				5.7 if kind in SceneryModels.NOT_SOLID else S.edge_solid, NAN, i)


# --- Bends ---

## Something stands where the driver is looking as each bend comes: on its outside, straight ahead of the road before it.
## A sharp one has a warning before it.
func _bends() -> void:
	const LOOK := 40                           # (samples: 80 m)
	var last := -999.0
	var i := 20
	while i < road.points.size() - LOOK - 1:
		var bend := wrapf(road.headings[i + LOOK] - road.headings[i], -PI, PI)
		var metres := i * Road.STEP
		if absf(bend) < S.bend or metres - last < 110.0 or road.kinds[i] in [Kind.CANYON, Kind.CLIMB]:
			i += 5
			continue
		last = metres
		var flora := _flora(metres)
		for ahead: float in [64.0, 78.0, 94.0, 112.0]:
			var at := ScenerySights.ahead(road, i, ahead)
			var j := _index(road.nearest(at))
			var off := Vector2(at.x - road.points[j].x, at.z - road.points[j].z).length()
			if off < 11.0 or off > _side_room(j, signf((at - road.points[j]).dot(_right(j)))) - 8.0:
				continue
			if _frame(at, flora, road.points[i]):
				for one in 3:
					_clump(at + _aside(_dice.randf_range(4.0, 10.0)), flora, 1.0)
				break
		if absf(bend) > S.bend_sign:
			_sign(&"sign_left" if bend > 0.0 else &"sign_right", metres - S.sign_before + 30.0)
		i += LOOK


## One strong shape to steer at: a stack of rock, a tall cactus, a dead tree, a billboard.
func _frame(at: Vector3, flora: Flora, seat: Vector3) -> bool:
	var towards := seat - at
	var facing := atan2(towards.x, towards.z)
	var roll := _dice.randf()
	if roll < 0.14 and _rare(&"billboard_a", 2):
		return _stand(&"billboard_a", at, 1.0, 10.0, facing) != null
	if roll < 0.5 or flora == Flora.STONE:
		var kind: StringName = [&"stack_a", &"stack_b", &"stack_c", &"hoodoo_c", &"hoodoo_a", &"spire_b", &"boulder_c", &"balanced_a"][_dice.randi_range(0, 7)]
		return _stand(kind, at, _dice.randf_range(0.6, 0.8) if kind == &"spire_b" else _dice.randf_range(1.2, 1.9), 10.0, facing) != null
	var tall: StringName = {Flora.SAGUARO: &"saguaro_c", Flora.JOSHUA: &"joshua_a", Flora.OCOTILLO: &"dead_tree"}[flora]
	var stood := _stand(tall, at, _dice.randf_range(1.35, 1.8), 9.0) != null
	for one in 3:
		_stand(_one_of_flora(TALL, flora), at + _aside(_dice.randf_range(2.5, 7.0)), _dice.randf_range(0.8, 1.3), 9.0)
	return stood


# --- What people put up ---

func _poles() -> void:
	var last := PackedVector3Array()
	var last_at := -999.0
	var metres := 30.0
	var count := 0
	while metres < road.length:
		var i := _index(metres)
		var at := _on_land(i, -S.poles_out)
		if road.kinds[i] in [Kind.FLATS, Kind.SLOT, Kind.HILLS] and _side_room(i, -1.0) > S.poles_out + 6.0 and _is_free(at, 0.4, true, 8.0):
			count += 1
			var thing := _put(&"pole_b" if count % 4 == 0 else &"pole", at - Vector3(0.0, 0.3, 0.0), road.headings[i] + _dice.randf_range(-0.05, 0.05), 1.0)
			thing.place.basis = thing.place.basis * Basis(Vector3.BACK, _dice.randf_range(-0.06, 0.06)) * Basis(Vector3.RIGHT, _dice.randf_range(-0.03, 0.03))
			var ends := PackedVector3Array()
			for arm: Vector3 in ARMS:
				ends.append(thing.place * arm)
			if metres - last_at < S.poles_apart * 3.2:
				for k in ends.size():
					if k != 2 or count % 7 != 0:       # (now and then a wire is down)
						_list(wires, at).append(PackedVector3Array([last[k], ends[k]]))
			last = ends
			last_at = metres
		metres += S.poles_apart


func _mile_posts() -> void:
	var metres := S.mile
	while metres < road.length - 100.0:
		var post := _stand(&"mile_post", _on_land(_index(metres), 6.0), 1.0, 5.6, road.headings[_index(metres)])
		if post != null:
			post.place.basis = post.place.basis * Basis(Vector3.BACK, _dice.randf_range(-0.1, 0.1))
		metres += S.mile


## Before each length of bad road, a warning that has already met what it warns of.
func _trouble_signs() -> void:
	if not road.has_method(&"troubles"):
		return
	for trouble: RoadTrouble in road.troubles():
		if SIGNS.has(trouble.kind):
			_sign(SIGNS[trouble.kind], trouble.from - S.sign_before)
		if trouble.kind == &"rocks":
			for one in 7:
				var i := _index(_dice.randf_range(trouble.from - 20.0, trouble.to + 10.0))
				_stand(_one_of(BOULDERS), _on_land(i, (1.0 if one % 2 == 0 else -1.0) * _dice.randf_range(7.6, 13.0)), _dice.randf_range(0.5, 1.2), S.edge_solid)


## A sign on the right of the road, facing whoever comes.
func _sign(kind: StringName, metres: float) -> void:
	var i := _index(maxf(metres, 20.0))
	var out := 7.7 if kind == &"sign_rocks" else 6.5              # (the rock that knocked that one over lies on its road side)
	var post := _stand(kind, _on_land(i, out), SIGN_SIZE, 5.9, road.headings[i] + _dice.randf_range(-0.12, 0.12))
	if post != null:
		_take(post.place.origin, 3.4)              # (nothing grows in front of a sign: it is there to be read)


## A stop is thick with things all round its ground (never on it, nor where the rig turns): a backdrop of rock and
## plants behind it, a billboard pointing at it from up the road.
func _at_stops() -> void:
	for stop: RoadSlot in road.stops:
		var flora := _flora(stop.metres)
		for one in 26:
			var there := Vector3(_dice.randf_range(-62.0, 62.0), 0.0, _dice.randf_range(-52.0, 30.0))
			if absf(there.x) < 36.0 and there.z > -28.0:
				continue
			_clump(stop.place * there, flora, 1.0)
		for one in 4:
			_stand(_one_of_flora(TALL, flora) if flora != Flora.STONE else _one_of(STACKS), stop.place * Vector3(_dice.randf_range(-40.0, 40.0), 0.0,
					_dice.randf_range(-48.0, -31.0)), _dice.randf_range(1.2, 1.7), 10.0)
		_stand(&"oil_drums", stop.place * Vector3(-37.0, 0.0, -12.0), 1.0, 10.0)
		_stand(&"tyres", stop.place * Vector3(37.5, 0.0, -9.0), 1.0, 10.0)
		if stop.id != &"start" and stop.metres > 260.0:
			var i := _index(stop.metres - 170.0)
			_stand(&"billboard_b", _on_land(i, 10.5), 1.0, 8.0, road.headings[i] + 0.25)


## A find is marked from the road (a cairn where its track leaves, a tall thing standing over it) and thick with plants
## round its ground.
func _at_finds() -> void:
	if not road.has_method(&"finds"):
		return
	for find: RoadSlot in road.finds():
		var middle := find.place.origin
		var flora := _flora(find.metres)
		var half := maxf(find.size.x, find.size.y) * 0.5
		for one in 8:
			_clump(middle + _aside(half * 1.5 + _dice.randf_range(3.0, 9.0)), flora, 1.0)
		var j := _index(road.nearest(middle))
		var away := (middle - road.points[j]) * Vector3(1.0, 0.0, 1.0)
		var beacon: StringName = [&"dead_tree", &"saguaro_c", &"hoodoo_a", &"joshua_a"][_dice.randi_range(0, 3)]
		_stand(beacon, middle + away.normalized() * (half * 1.5 + 3.5) + _aside(3.0), 1.7, 9.0)
		var side := signf(away.dot(_right(j)))
		_stand(&"cairn", _on_land(j + 3, side * 6.6), 1.5, 5.8)
		_stand(&"tyres" if _dice.randf() < 0.4 else &"edge_post", _on_land(j - 3, side * 7.0), 1.0, 5.8)


## Where nothing big would be seen beside the road for half a minute, a stack of rock in the middle of it.
func _break_up() -> void:
	var seen := ScenerySights.along(self)
	for k in range(1, seen.size()):
		if seen[k] - seen[k - 1] > MOST_EMPTY:
			_stack_between(seen[k - 1], seen[k])


## (not where the herd crosses: so the middle first, then to either side of it)
func _stack_between(from: float, to: float) -> void:
	for share: float in [0.5, 0.4, 0.6, 0.3, 0.7]:
		for out: float in [26.0, -26.0, 40.0, -40.0]:
			if _stand(_one_of(STACKS), _beside(roundi(lerpf(from, to, share) / Road.STEP), out), 1.5, 9.0) != null:
				return


# --- Where there is room ---

func _note_finds_and_tracks() -> void:
	for i in road.points.size():
		var cell := Vector2i((Vector2(road.points[i].x, road.points[i].z) / ROAD_CELL).floor())
		var there: PackedInt32Array = _strip.get(cell, PackedInt32Array())
		there.append(i)
		_strip[cell] = there
	for stop: RoadSlot in road.stops:
		_pads.append(Vector3(stop.place.origin.x, stop.size.length() * 0.5 + 20.0, stop.place.origin.z))
	if road.has_method(&"finds"):
		for find: RoadSlot in road.finds():
			_finds.append(Vector3(find.place.origin.x, maxf(find.size.x, find.size.y) * 0.5, find.place.origin.z))
	if &"tracks" in road:
		for track: PackedVector2Array in road.tracks:
			for k in range(1, track.size()):
				var parts := maxi(ceili(track[k].distance_to(track[k - 1]) / (TRACK_CELL * 0.5)), 1)
				for part in parts + 1:
					_tracks[Vector2i((track[k - 1].lerp(track[k], float(part) / parts) / TRACK_CELL).floor())] = true


## Whether something that reaches so far may stand there: off the road, the stops' ground, the finds' ground and their tracks,
## the cuts, where the herd crosses, and whatever big stands already.
## near: a sample of the road known to be close by (saves looking for one), or -1.
func _is_free(at: Vector3, reach: float, solid: bool, off_road: float, near := -1) -> bool:
	if is_by_road(at, off_road + reach):
		return false
	var metres := _nearest(at, near) * Road.STEP
	for pad: Vector3 in _pads:
		if Vector2(pad.x - at.x, pad.z - at.z).length() < pad.y and land.is_on_pad(at.x, at.z):
			return false
	if solid:
		if _is_by_a_stop(at, reach):
			return false
		for event: RoadSlot in road.events:
			if event.id != &"ravine" and metres > event.from - 40.0 and metres < event.to + 40.0:
				return false
	for gash: Gash in road.gashes:
		if gash.outside(Vector2(at.x, at.z)) < 8.0 + reach:
			return false
	return not _is_on_a_find_or_track(at, reach) and not _is_filled(at, reach)


func _is_on_a_find_or_track(at: Vector3, reach: float) -> bool:
	for find: Vector3 in _finds:
		if Vector2(find.x - at.x, find.z - at.z).length() < find.y * 1.42 + 2.0 + reach:
			return true
	var cell := Vector2i((Vector2(at.x, at.z) / TRACK_CELL).floor())
	var wide := ceili(reach / TRACK_CELL) + 1
	for x in range(-wide, wide + 1):
		for z in range(-wide, wide + 1):
			if _tracks.has(cell + Vector2i(x, z)):
				return true
	return false


## Whether a place is within so many metres of the road's centre line, anywhere along the road. Never ask the sample
## that is `near` instead: on a climb the road folds back, and its other leg is the one a rock lands on.
func is_by_road(at: Vector3, within: float) -> bool:
	var reach := within + 0.15                     # (the samples are 2 m apart: the line is this much nearer than a sample)
	var place := Vector2(at.x, at.z)
	var low := Vector2i(((place - Vector2(reach, reach)) / ROAD_CELL).floor())
	var high := Vector2i(((place + Vector2(reach, reach)) / ROAD_CELL).floor())
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			for i: int in _strip.get(Vector2i(x, z), PackedInt32Array()):
				if Vector2(road.points[i].x - at.x, road.points[i].z - at.z).length_squared() < reach * reach:
					return true
	return false


## The sample of the road nearest to a place; from `near`, walking along the road while it gets closer. Good for asking
## what stretch a place belongs to; not for asking how far the road is.
func _nearest(at: Vector3, near := -1) -> int:
	if near < 0:
		return _index(road.nearest(at))
	var i := clampi(near, 0, road.points.size() - 1)
	var least := Vector2(road.points[i].x - at.x, road.points[i].z - at.z).length_squared()
	for way: int in [1, -1]:
		while i + way >= 0 and i + way < road.points.size():
			var next := Vector2(road.points[i + way].x - at.x, road.points[i + way].z - at.z).length_squared()
			if next >= least:
				break
			least = next
			i += way
	return i


func _is_filled(at: Vector3, reach: float) -> bool:
	for other: Vector3 in _taken.get(Vector2i((Vector2(at.x, at.z) / TAKEN_CELL).floor()), PackedVector3Array()):
		if Vector2(other.x - at.x, other.z - at.z).length() < other.y + reach:
			return true
	return false


func _take(at: Vector3, reach: float) -> void:
	var low := Vector2i((Vector2(at.x - reach - 8.0, at.z - reach - 8.0) / TAKEN_CELL).floor())
	var high := Vector2i((Vector2(at.x + reach + 8.0, at.z + reach + 8.0) / TAKEN_CELL).floor())
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			if not _taken.has(Vector2i(x, z)):
				_taken[Vector2i(x, z)] = PackedVector3Array()
			_taken[Vector2i(x, z)].append(Vector3(at.x, reach, at.z))


## Room for truck and trailer to turn round on both sides of the road, and to pull in before a stop and out after it.
func _is_by_a_stop(at: Vector3, reach := 0.0) -> bool:
	for stop: RoadSlot in road.stops:
		var there := stop.place.affine_inverse() * at
		if absf(there.x) < 34.0 + reach and there.z > -26.0 - reach and there.z < 40.0 + reach \
				or absf(there.x) < 66.0 + reach and there.z > -4.0 - reach and there.z < 20.0 + reach:
			return true
	return false


## Stands one thing on the ground, if there is room: turned, sized, tinted and leaning a little, each its own way.
func _stand(kind: StringName, at: Vector3, size: float, off_road: float, turn := NAN, near := -1) -> Placed:
	var solid := kind not in SceneryModels.NOT_SOLID
	var reach: float = (REACH.get(kind, 0.5) as float) * size
	if not _is_free(at, reach if solid else 0.0, solid, off_road, near):
		return null
	if not solid and kind in SceneryModels.SMALL:
		at.y = NAN                                 # (Scenery finds the ground under it when it weaves its square: ON_GROUND)
	else:
		at.y = land.height(at.x, at.z)
		if reach > 2.0:
			var low := _lowest_round(at, reach * 0.75)
			if at.y - low > 0.5 * reach + 0.5:     # (too steep for it)
				return null
			at.y = low
		at.y -= (SUNK.get(kind, 0.06) as float) * size
		if reach > 1.4:
			sights.append(_nearest(at, near) * Road.STEP)
	var thing := _put(kind, at, _dice.randf() * TAU if is_nan(turn) else turn, size)
	var grows := kind in GROWS
	if grows or kind in SceneryModels.ROCKS:
		var wide := _dice.randf_range(0.88, 1.14)
		thing.place.basis = thing.place.basis.scaled_local(Vector3(wide, _dice.randf_range(0.85, 1.2), wide))    # (the physics wants x and z alike)
		var over := Vector3(_dice.randf_range(-1.0, 1.0), 0.0, _dice.randf_range(-1.0, 1.0)).normalized()
		if over.is_normalized():
			thing.place.basis = Basis(over, _dice.randf_range(0.0, 0.07)) * thing.place.basis
		var shade := _dice.randf_range(0.9, 1.07)
		thing.tint = Color(shade * _dice.randf_range(0.95, 1.05), shade, shade * _dice.randf_range(0.93, 1.05))
	if reach > 1.2 and solid:
		_take(at, reach)
	return thing


func _rare(kind: StringName, most: int) -> bool:
	if _once.get(kind, 0) >= most:
		return false
	_once[kind] = _once.get(kind, 0) + 1
	return true


func _steepness(at: Vector3, reach: float) -> float:
	return land.height(at.x, at.z) - _lowest_round(at, reach)


func _lowest_round(at: Vector3, reach: float) -> float:
	var low := land.height(at.x, at.z)
	for turn in 4:
		low = minf(low, land.height(at.x + cos(turn * TAU / 4.0 + 0.6) * reach, at.z + sin(turn * TAU / 4.0 + 0.6) * reach))
	return low


# --- Placing ---

func _index(metres: float) -> int:
	return clampi(roundi(metres / Road.STEP), 0, road.points.size() - 1)


func _right(i: int) -> Vector3:
	return Vector3(cos(road.headings[i]), 0.0, -sin(road.headings[i]))


## How far the valley's floor reaches from the centre line there, to the right (1) or the left (-1).
func _side_room(i: int, side: float) -> float:
	i = clampi(i, 0, road.points.size() - 1)
	var rooms: PackedFloat32Array = road.room_right if side > 0.0 else road.room_left
	return rooms[i] if i < rooms.size() else 160.0


## How high that side stands over the floor; below zero it is a drop.
func _side_rim(i: int, side: float) -> float:
	i = clampi(i, 0, road.points.size() - 1)
	var rims: PackedFloat32Array = road.rim_right if side > 0.0 else road.rim_left
	return rims[i] if i < rims.size() else 40.0


func _flora(metres: float) -> Flora:
	return _floras[clampi(int(metres / S.edge_flora), 0, _floras.size() - 1)] as Flora


func _one_of_flora(lists: Dictionary[Flora, Array], flora: Flora) -> StringName:
	var list: Array = lists[flora]
	return list[_dice.randi_range(0, list.size() - 1)]


## A step of so many metres, any way.
func _aside(metres: float) -> Vector3:
	var turn := _dice.randf() * TAU
	return Vector3(cos(turn), 0.0, sin(turn)) * metres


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
	for part: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:            # (all along its width: a find's ground or a track is no place for a cliff)
		if _is_on_a_find_or_track(at + Basis(Vector3.UP, turn).x * part * size, 3.0 * size) or _is_by_a_stop(at + Basis(Vector3.UP, turn).x * part * size, 3.0):
			return
	var behind := at - Basis(Vector3.UP, turn).z * 7.0 * size
	var top := minf(at.y + WALL_HEIGHT * size, maxf(land.height(at.x, at.z), land.height(behind.x, behind.z)) + 1.0 + 1.6 * size)
	at.y = minf(at.y, _lowest(at, turn, size) - 0.4)
	if top - at.y < WALL_HEIGHT * size * 0.42:     # (no cliff there to stand before)
		return
	var thing := _put(_one_of(WALLS), at, turn, size)
	thing.place.basis.y = Vector3.UP * minf((top - at.y) / WALL_HEIGHT, size * 1.8)
	walls.append(thing)
	_take(at, 7.0 * size)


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
