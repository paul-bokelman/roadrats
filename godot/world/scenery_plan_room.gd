class_name SceneryPlanRoom
extends RefCounted
## The ground floor of `SceneryPlan`: what it knows (the lists, the tables), where there is room for a thing, and the one
## way to put a thing down. Nothing here decides what stands where.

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


# --- Where there is room ---

func _note_finds_and_tracks() -> void:
	for i in road.points.size():
		var cell := Vector2i((Vector2(road.points[i].x, road.points[i].z) / ROAD_CELL).floor())
		var there: PackedInt32Array = _strip.get(cell, PackedInt32Array())
		there.append(i)
		_strip[cell] = there
	for stop: RoadSlot in road.stops:
		_pads.append(Vector3(stop.place.origin.x, stop.size.length() * 0.5 + 20.0, stop.place.origin.z))
	for find: RoadSlot in road.finds():
		_finds.append(Vector3(find.place.origin.x, maxf(find.size.x, find.size.y) * 0.5, find.place.origin.z))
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


## A few plants of mixed kinds and sizes close together, now and then round a tall one or a rock.
func _clump(middle: Vector3, flora: Flora, rich: float, near := -1) -> void:
	near = _nearest(middle, near)
	if _dice.randf() < 0.45 * rich:
		_stand(_one_of_flora(TALL, flora), middle + _aside(_dice.randf_range(0.0, 1.5)), _dice.randf_range(0.75, 1.35), S.edge_solid, NAN, near)
	for one in roundi(_dice.randf_range(3.0, 7.0) * rich):
		_stand(_one_of_flora(LOW, flora), middle + _aside(_dice.randf_range(0.5, 3.6)), _dice.randf_range(0.8, 1.6), S.edge_out.x - 0.4, NAN, near)
	if _dice.randf() < 0.22:
		_stand(&"boulder_b", middle + _aside(_dice.randf_range(1.0, 4.0)), _dice.randf_range(0.35, 0.8), S.edge_solid, NAN, near)
