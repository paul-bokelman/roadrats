extends ThingsSuite
## A person can use every find: he walks over it from its track, through its doorways and up its steps, pulls himself over
## what he reaches, and so gets his hands on every loot spot. Worked out with a body of his size over a grid, by the
## player's own numbers (player_tuning.tres); and a real player, by script, walks the ways it found, to keep it honest.
## (The grid is the way of stops/test_stops.gd, with floors at any height: a copy, since that one knows only flat ground.)

const TUNING: PlayerTuning = preload("res://characters/player_tuning.tres")
const SITE := Vector3(80.0, 30.0, 80.0)      ## where a find is stood, on a floor of its own
const CELL := 0.25                   ## metres: the grid he is moved over
const HALF := 7.25                   ## metres from the middle of the find that he goes
const START := Vector3(0.0, 0.0, 6.75)       ## where he comes from: the track side
const REACH := 2.0                   ## metres from his eyes to what he takes (an Interactable's reach is 2.2)
const OVER := 1.25                   ## metres ahead that an edge he pulls himself over may be (his reach, and how far behind its face he lands)
const ROOF := 2.6                    ## metres over his feet: under something this low he is indoors
const INDOORS: Dictionary[StringName, int] = {&"school_bus": 12, &"miners_shack": 12, &"flamingo_trailer": 8}     ## squares inside, at least

var _space: PhysicsDirectSpaceState3D
var _body := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _floors: Dictionary[Vector2i, PackedFloat32Array] = {}
var _came: Dictionary[Vector3i, Vector3i] = {}


func test_a_person_gets_to_every_spot_and_into_every_room() -> void:
	for def: FindDef in Content.all(&"find"):
		var find := await _stand(def)
		var walked := _reached(false, START)
		var climbed := _reached(true, START)
		var easy := 0
		for spot: FindSpot in find.spots():
			var at := spot.position + Vector3.UP * 0.1
			var on_foot := _hands_get_to(at, walked)
			easy += int(on_foot)
			if not on_foot and not _hands_get_to(at, climbed):
				check(false, "%s: nobody gets to %s (%s, %s%s): the nearest he stands, his eyes are %.2f m from it" % [
						def.id, spot.name, spot.position, spot.suits, ", high" if spot.high else "", _nearest(at, climbed)])
		check(easy >= 2, "%s: only %d spots are reached without a climb" % [def.id, easy])
		if INDOORS.has(def.id):
			var inside := walked.filter(_is_indoors).size()
			check(inside >= INDOORS[def.id], "%s: %d squares inside are walked to, %d are wanted: is its doorway free?" % [def.id, inside, INDOORS[def.id]])
		print("    %s: %d places on foot, %d more by pulling himself up; %d of %d spots without a climb" % [def.id, walked.size(), climbed.size() - walked.size(), easy, find.spots().size()])
		find.free()
		await steps(1)


func test_a_player_walks_in_at_the_bus_door_and_out_at_its_back() -> void:
	await _stand(Content.find(&"find", &"school_bus") as FindDef)
	var inside := _reached(false, START).filter(_is_indoors)
	check(not inside.is_empty(), "nowhere inside the bus is walked to")
	if inside.is_empty():
		return
	var front: Vector3 = inside[0]
	var back: Vector3 = inside[0]
	for place: Vector3 in inside:
		front = place if place.x > front.x else front
		back = place if place.x < back.x else back
	stand(me, SITE + START + Vector3.UP * 0.05)
	await seconds(0.3)
	check(await _goes(START, front), "he does not get in at the door: he is at %s, the place is %s" % [me.global_position - SITE, front])
	check(await _goes(front, back), "he does not get along the bus: he is at %s, the place is %s" % [me.global_position - SITE, back])
	var behind := Vector3(-6.75, 0.0, back.z)
	check(await _goes(back, behind), "he does not get out at the back: he is at %s, the place is %s" % [me.global_position - SITE, behind])


func test_a_player_walks_into_the_miners_shack() -> void:
	await _stand(Content.find(&"find", &"miners_shack") as FindDef)
	var inside := _reached(false, START).filter(_is_indoors)
	check(not inside.is_empty(), "nowhere inside the shack is walked to")
	if inside.is_empty():
		return
	var deep: Vector3 = inside[0]
	for place: Vector3 in inside:
		deep = place if place.z < deep.z else deep
	stand(me, SITE + START + Vector3.UP * 0.05)
	await seconds(0.3)
	check(await _goes(START, deep), "he does not get in at the doorway: he is at %s, the place is %s" % [me.global_position - SITE, deep])


## A rail is only held (hands/hand_rail.gd): no ladder is climbed by it. Where a ladder leads higher than he pulls himself
## up (mantle_height), crates beside it are the way: the ground, the crates, the walkway.
func test_a_player_climbs_the_crates_onto_the_tanks_walkway() -> void:
	await _stand(Content.find(&"find", &"leaky_tank") as FindDef)
	var deck := START
	for place: Vector3 in _reached(true, START):
		deck = place if place.y > deck.y and place.y < 3.6 else deck
	check(deck.y > 3.0, "the walkway is not reached: the highest he gets is %.2f m" % deck.y)
	stand(me, SITE + START + Vector3.UP * 0.05)
	await seconds(0.3)
	check(await _goes(START, deck, true, 1.0), "he does not get up there: he is at %s, the place is %s" % [me.global_position - SITE, deck])


## One find on a floor of its own, away from the lab's truck.
func _stand(def: FindDef) -> Find:
	if _space == null:
		var ground := StaticBody3D.new()
		var flat := CollisionShape3D.new()
		flat.shape = BoxShape3D.new()
		(flat.shape as BoxShape3D).size = Vector3(40.0, 1.0, 40.0)
		ground.add_child(flat)
		ground.position = SITE + Vector3.DOWN * 0.5
		add_child(ground)
		var capsule := CapsuleShape3D.new()
		capsule.radius = TUNING.radius
		capsule.height = TUNING.height - TUNING.step_height
		_body.shape = capsule
		_body.collision_mask = Layers.WORLD | Layers.PEOPLE_ONLY
		_ray.collision_mask = Layers.WORLD | Layers.PEOPLE_ONLY
		_space = get_viewport().find_world_3d().direct_space_state
	var find := def.scene.instantiate() as Find
	find.position = SITE
	add_child(find)
	await steps(3)
	_floors.clear()
	return find


## The real player walks the way the grid found, from one of its places to another. Whether he got there (so near).
func _goes(from: Vector3, to: Vector3, climbs := false, within := 0.4) -> bool:
	var places := _reached(climbs, from)
	var goal: Vector3 = places[0]
	for place: Vector3 in places:
		if place.distance_to(to) < goal.distance_to(to):
			goal = place
	var way: Array[Vector3] = [goal]
	var key := _key(goal)
	while _came.has(key) and way.size() < 400:
		key = _came[key]
		way.append(Vector3(key.x * CELL, key.y * 0.1, key.z * CELL))
	way.reverse()
	for next: Vector3 in way:
		for i in 360:
			var off := (SITE + next - me.global_position) * Vector3(1, 0, 1)
			var up := SITE.y + next.y - me.global_position.y
			if off.length() < 0.15 and up < TUNING.step_height:
				break
			me.yaw = atan2(-off.x, -off.z)
			wants.move = Vector2(0, -1)
			wants.jump = up > TUNING.step_height and me.on_floor         # (at an edge over his head he jumps: PlayerLedge pulls him up)
			await steps(1)
	wants.move = Vector2.ZERO
	wants.jump = false
	await seconds(0.3)
	var off_goal := me.global_position - SITE - goal
	return Vector2(off_goal.x, off_goal.z).length() < within and absf(off_goal.y) < 0.3


## Every place he can stand that he gets to from there: on foot, up steps and down drops; with `climbs` also over the
## edges he can pull himself up (as PlayerLedge: no higher than mantle_height over his feet, with room to go up and over).
## _came says from where each was reached.
func _reached(climbs: bool, from: Vector3) -> Array[Vector3]:
	var out: Dictionary[Vector3i, Vector3] = {_key(from): from}
	var open: Array[Vector3] = [from]
	var next_open: Array[Vector3] = []
	_came.clear()
	var around: Array[Vector2i] = []
	var most := ceili(OVER / CELL)
	for x in range(-most, most + 1):
		for z in range(-most, most + 1):
			if Vector2(x, z).length() * CELL <= OVER and (x != 0 or z != 0):
				around.append(Vector2i(x, z))
	while not open.is_empty():
		for here: Vector3 in open:               # (ring by ring: so _came leads back the shortest way)
			var cell := Vector2i(roundi(here.x / CELL), roundi(here.z / CELL))
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				for level: float in _levels(cell + way):             # (highest first: he steps up, walks on, or drops onto the first below)
					if level <= here.y + TUNING.step_height + 0.01:
						_add(Vector3((cell.x + way.x) * CELL, level, (cell.y + way.y) * CELL), here, out, next_open)
						break
			if not climbs:
				continue
			for way: Vector2i in around:
				for level: float in _levels(cell + way):
					if level <= here.y + TUNING.step_height or level > here.y + TUNING.mantle_height:
						continue
					var top := Vector3((cell.x + way.x) * CELL, level, (cell.y + way.y) * CELL)
					var up := Vector3(here.x, level - TUNING.step_height + 0.06, here.z)
					if not out.has(_key(top)) and _fits(up) and _fits(up.lerp(top, 0.5)):
						_add(top, here, out, next_open)
		open = next_open
		next_open = []
	var places: Array[Vector3] = []
	places.assign(out.values())
	return places


func _add(place: Vector3, from: Vector3, out: Dictionary[Vector3i, Vector3], open: Array[Vector3]) -> void:
	if not out.has(_key(place)):
		out[_key(place)] = place
		_came[_key(place)] = _key(from)
		open.append(place)


func _key(place: Vector3) -> Vector3i:
	return Vector3i(roundi(place.x / CELL), roundi(place.y * 10.0), roundi(place.z / CELL))


## The floors of a square of the grid that he can stand on, the highest first: flat enough, wide enough, with room for him.
func _levels(cell: Vector2i) -> PackedFloat32Array:
	if _floors.has(cell):
		return _floors[cell]
	var out := PackedFloat32Array()
	var at := Vector2(cell) * CELL
	if absf(at.x) <= HALF and absf(at.y) <= HALF:
		var from := 9.0
		for i in 10:
			var hit := _down(Vector3(at.x, from, at.y), from + 0.3)
			if hit.is_empty():
				break
			var floor_at := (hit["position"] as Vector3) - SITE
			if (hit["normal"] as Vector3).y > 0.7 and _carries(floor_at) and _fits(floor_at):
				out.append(floor_at.y)
			from = floor_at.y - 0.03
	_floors[cell] = out
	return out


func _down(from: Vector3, far: float) -> Dictionary:
	_ray.from = SITE + from
	_ray.to = SITE + from + Vector3.DOWN * far
	return _space.intersect_ray(_ray)


## There is 0.2 m of it to stand on (as PlayerLedge.STANDS): a rail's top is no floor.
func _carries(floor_at: Vector3) -> bool:
	for corner: Vector3 in [Vector3(0.1, 0, 0.1), Vector3(-0.1, 0, 0.1), Vector3(0.1, 0, -0.1), Vector3(-0.1, 0, -0.1)]:
		var hit := _down(floor_at + corner + Vector3.UP * 0.15, 0.3)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
			return false
	return true


## His body has room with its feet there. What is lower than a step doesn't count: he walks up it.
func _fits(feet: Vector3) -> bool:
	_body.transform = Transform3D(Basis.IDENTITY, SITE + feet + Vector3.UP * (TUNING.step_height + (TUNING.height - TUNING.step_height) * 0.5))
	return _space.intersect_shape(_body, 1).is_empty()


## From one of those places his hand gets to it: within reach of his eyes, with nothing solid between.
func _hands_get_to(at: Vector3, places: Array[Vector3]) -> bool:
	for feet: Vector3 in places:
		var eyes := feet + Vector3.UP * TUNING.eye_height
		if eyes.distance_to(at) > REACH:
			continue
		_ray.from = SITE + eyes
		_ray.to = SITE + at
		var hit := _space.intersect_ray(_ray)
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(SITE + at) < 0.25:
			return true
	return false


func _nearest(at: Vector3, places: Array[Vector3]) -> float:
	var least := INF
	for feet: Vector3 in places:
		least = minf(least, (feet + Vector3.UP * TUNING.eye_height).distance_to(at))
	return least


func _is_indoors(feet: Vector3) -> bool:
	_ray.from = SITE + feet + Vector3.UP * TUNING.height
	_ray.to = SITE + feet + Vector3.UP * ROOF
	return not _space.intersect_ray(_ray).is_empty()
