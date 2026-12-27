extends TestSuite
## The land: solid wherever it has to be, level where a stop goes, deep where the road is dangerous, and quick to build.

const BUILD_TIME := 6000                  ## ms: well under two on the Mac it was made on
const MOST_GROUND := 330                  ## squares of ground shown at once


func _desert(number: int) -> Desert:
	var desert := Desert.new()
	add_child(desert)
	desert.build(number)
	return desert


func test_it_builds_quickly_and_stays_small() -> void:
	var took := 0
	var desert: Desert = null
	for attempt in 2:                          # (the better of two: another program may be busy)
		if desert != null:
			desert.free()
		var began := Time.get_ticks_msec()
		desert = _desert(5)
		took = Time.get_ticks_msec() - began if attempt == 0 else mini(took, Time.get_ticks_msec() - began)
	check(took < BUILD_TIME, "building took %d ms" % took)
	for metres: float in [100.0, 5000.0, 11000.0]:
		desert.prepare(desert.road.at(metres).origin)
		check(desert.loaded()[&"ground"] < MOST_GROUND, "%d squares of ground at %d m" % [desert.loaded()[&"ground"], metres])
		check(desert.loaded()[&"solid"] < 60, "%d solid squares at %d m" % [desert.loaded()[&"solid"], metres])


## Along the whole road, across its width and well beside it, something solid is where the desert says the ground is.
func test_the_ground_is_solid() -> void:
	for number: int in [1, 4]:
		var desert := _desert(number)
		var truck := Node3D.new()
		add_child(truck)
		truck.global_position = desert.road.at(0.0).origin
		desert.follow(truck)
		var off := 0
		for metres in range(4, int(desert.road.length) - 4, 26):
			var place := desert.road.at(metres + 0.7)
			truck.global_position = place.origin
			desert.follow(truck)
			desert.prepare_solid(place.origin)
			await steps(2)
			for across: float in ([-1.0, 0.2, 1.0] if desert.road.is_over_ravine(metres) else [-3.0, 0.2, 3.0, -5.0, 5.0, -9.0, 9.0]):
				var at := place * Vector3(across, 0.0, 0.0)
				var found := _solid_at(at)
				if found.is_empty():
					check(false, "seed %d: nothing to stand on at %d m, %d m across" % [number, metres, across])
				elif absf(across) <= 3.0:
					var out := absf((found.position as Vector3).y - at.y)
					check(out < 0.16, "seed %d: the road is %.2f m off its line at %d m, %d m across (%s)" % [number, out, metres, across, found.collider])
				elif absf((found.position as Vector3).y - desert.height(at.x, at.z)) > 0.35:
					off += 1                   # (a rock or a pole may stand there)
		check(off < 60, "seed %d: %d places where the solid ground isn't where it is said to be" % [number, off])
		desert.queue_free()
		truck.queue_free()
		await steps(2)


## Floors, people and wheels stand at the height a slot says: the solid ground itself, over a stop's 40 x 30 m.
func test_stops_are_level() -> void:
	for number: int in [2, 3, 7]:
		var desert := _desert(number)
		var somebody := Node3D.new()
		add_child(somebody)
		somebody.global_position = desert.road.stops[0].place.origin
		desert.follow(somebody)
		var space := desert.get_world_3d().direct_space_state
		for stop: RoadSlot in desert.road.stops:
			somebody.global_position = stop.place.origin
			desert.prepare_solid(stop.place.origin)
			for x: float in [-20.0, 0.0, 20.0]:
				for z: float in [-15.0, 15.0]:
					desert.prepare_solid(stop.place * Vector3(x, 0.0, z))      # (waits for what is under it)
			await steps(3)
			var worst := 0.0
			var where := Vector3.ZERO
			for x in range(-20, 21):
				for z in range(-15, 16):
					var at := stop.place * Vector3(x, 0.0, z)
					var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 3.0, Layers.WORLD)
					var found := space.intersect_ray(ray)
					var off := absf((found.position as Vector3).y - at.y) if not found.is_empty() else INF
					if off > worst:
						worst = off
						where = Vector3(x, 0.0, z)
			check(worst < 0.01, "seed %d, %s: the ground is %.3f m off its floor at %s" % [number, stop.id, worst, where])
			var apart := 0.0
			for metres in range(int(stop.from), int(stop.to) + 1, 2):
				apart = maxf(apart, absf(desert.road.at(metres).origin.y - stop.place.origin.y))
			check(apart < 0.16, "seed %d, %s: the road is %.2f m above or below it" % [number, stop.id, apart])
		somebody.free()
		desert.free()                     # (or the next seed's stops stand in this one's hills)


## Off the road and back on, anywhere: no step or ditch beside it that catches the trailer. On the solid ground itself.
func test_no_ditch_beside_the_road() -> void:
	var desert := _desert(6)
	await steps(2)
	var space := desert.get_world_3d().direct_space_state
	var worst := 0.0
	var where := 0.0
	for metres in range(40, int(desert.road.length) - 40, 90):
		if desert.road.is_over_ravine(metres) or absf(metres - desert.road.slot(&"ravine").metres) < 40.0:
			continue
		var place := desert.road.at(metres)
		desert.prepare_solid(place.origin)
		await steps(1)
		for side: float in [-1.0, 1.0]:
			for out: float in [4.0, 5.0, 5.7, 6.3, 7.0, 7.8]:
				var at := place * Vector3(side * out, 0.0, 0.0)
				var found := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 3.0, Layers.WORLD))
				var off := absf((found.position as Vector3).y - place.origin.y) if not found.is_empty() else INF
				if off > worst:
					worst = off
					where = metres
	print("    beside the road the ground is %.2f m off it at most, at %.0f m" % [worst, where])
	check(worst < 0.3, "%.2f m off the road at %.0f m" % [worst, where])


## Stops by numbers, for more seeds: the solid ground's own corners, two metres apart, and what lies between them.
func test_stops_are_level_on_ten_roads() -> void:
	const CELL := SolidGround.CELL
	for number in range(11, 21):
		var road := Road.make(number)
		var land := Land.new(road)
		for stop: RoadSlot in road.stops:
			var from := Vector2(floorf(stop.place.origin.x / CELL) - 16.0, floorf(stop.place.origin.z / CELL) - 16.0) * CELL
			var patch := land.patch(from, CELL, 34)
			var worst := 0.0
			for x in range(-20, 21):
				for z in range(-15, 16):
					var at := stop.place * Vector3(x, 0.0, z)
					var on := (Vector2(at.x, at.z) - from) / CELL
					var corner := Vector2i(on.floor())
					var share := on - on.floor()
					var i := corner.y * patch.side + corner.x
					var h := patch.heights
					var one := h[i] + share.x * (h[i + 1] - h[i]) + share.y * (h[i + patch.side] - h[i]) if share.x + share.y < 1.0 \
							else h[i + patch.side + 1] + (1.0 - share.x) * (h[i + patch.side] - h[i + patch.side + 1]) + (1.0 - share.y) * (h[i + 1] - h[i + patch.side + 1])
					worst = maxf(worst, absf(one - at.y))
			check(worst < 0.01, "seed %d, %s: %.3f m off" % [number, stop.id, worst])


## No rock hangs in the air: the foot of every cliff piece is in the ground all along its front.
func test_rock_stands_on_the_ground() -> void:
	SceneryModels.load_all()
	for number: int in [1, 3, 5, 8]:
		var land := Land.new(Road.make(number))
		var hanging := 0
		var plan := SceneryPlan.new(land)
		for wall: SceneryPlan.Placed in plan.walls:
			for foot: Vector3 in SceneryPlan.FEET:
				var at := wall.place * foot
				if at.y > land.height(at.x, at.z) - 0.2:
					hanging += 1
					break
		eq(hanging, 0, "seed %d: pieces that hang, of %d" % [number, plan.walls.size()])


## Falling off the climb is noticed; driving, walking and jumping about on the road under it isn't.
func test_falls_between_the_legs_are_marked() -> void:
	var desert := _desert(3)
	var fall: SceneryPlan.Fall = null
	for one: SceneryPlan.Fall in SceneryPlan.new(desert.land).falls:
		if fall == null or one.top.y - one.foot.y > fall.top.y - fall.foot.y:
			fall = one
	check(fall != null and fall.top.y - fall.foot.y > 10.0, "there is a cliff to fall from")
	var right := Vector3(fall.beside.basis.x.x, 0.0, fall.beside.basis.x.z).normalized() * fall.side
	var fallen: Array[Node] = []
	for drop: Node in get_tree().get_nodes_in_group(Drop.GROUP):
		(drop as Drop).body_entered.connect(func(who: Node3D) -> void: fallen.append(who))
	var below := _somebody(fall.beside.origin + right * fall.foot.x + Vector3.UP * (fall.foot.y - fall.beside.origin.y + 4.9))
	below.freeze = true
	await steps(30)
	check(below not in fallen, "somebody jumping on the truck's roof is left alone")
	var faller := _somebody(fall.beside.origin + right * (fall.foot.x - 1.5) + Vector3.UP * (fall.top.y - fall.beside.origin.y + 1.0))
	check(await until(func() -> bool: return faller in fallen, 4.0), "whoever falls off the road above is noticed")


func _somebody(at: Vector3) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = Layers.PEOPLE
	body.collision_mask = 0
	var solid := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.6
	solid.shape = shape
	body.add_child(solid)
	add_child(body)
	body.global_position = at
	return body


func test_the_ravine_is_deep_and_marked() -> void:
	var desert := _desert(6)
	var ravine := desert.road.slot(&"ravine")
	var beside := ravine.place * Vector3(9.0, 0.0, 0.0)
	check(ravine.place.origin.y - desert.land.height(beside.x, beside.z) > 38.0, "it is deep")
	var drops := get_tree().get_nodes_in_group(Drop.GROUP)
	eq(drops.size(), 3, "the ravine, the gorge and the climb are marked")
	var faller := RigidBody3D.new()
	faller.collision_layer = Layers.PEOPLE
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	faller.add_child(shape)
	add_child(faller)
	faller.global_position = beside
	var fallen: Array[Node3D] = []
	for drop: Drop in drops:
		drop.body_entered.connect(func(body: Node3D) -> void: fallen.append(body))
	check(await until(func() -> bool: return faller in fallen, 6.0), "whoever falls in is noticed")


func test_nothing_stands_on_the_road() -> void:
	for number: int in [3, 8]:
		var road := Road.make(number)
		SceneryModels.load_all()
		var plan := SceneryPlan.new(Land.new(road))
		var count := 0
		for cell: Vector2i in plan.cells:
			for thing: SceneryPlan.Placed in plan.cells[cell]:
				count += 1
				var model := SceneryModels.of(thing.kind)
				for i in model.shapes.size():
					var box := model.shapes[i].get_debug_mesh().get_aabb()
					for corner in 8:
						var at := thing.place * model.places[i] * box.get_endpoint(corner)
						var metres := road.nearest(at)
						if at.y > road.at(metres).origin.y + 0.1 and road.distance(at) < 4.6:
							check(false, "seed %d: a %s on the road at %d m" % [number, thing.kind, metres])
							break
		check(count < 6000, "seed %d: %d things" % [number, count])


## Empty desert is the look, but never for more than about 40 seconds.
func test_there_is_something_to_look_at() -> void:
	SceneryModels.load_all()
	for number in range(1, 11):
		var road := Road.make(number)
		var seen := ScenerySights.along(SceneryPlan.new(Land.new(road)))
		for k in range(1, seen.size()):
			check(seen[k] - seen[k - 1] < 800.0, "seed %d: nothing beside the road from %d to %d m" % [number, seen[k - 1], seen[k]])


func _solid_at(at: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 9.0, Layers.WORLD)
	return get_viewport().world_3d.direct_space_state.intersect_ray(query)
