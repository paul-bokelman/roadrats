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
	var began := Time.get_ticks_msec()
	var desert := _desert(5)
	var took := Time.get_ticks_msec() - began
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


func test_stops_are_level() -> void:
	var desert := _desert(2)
	for stop: RoadSlot in desert.road.stops:
		for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2.ZERO]:
			var at := stop.place * Vector3(corner.x * stop.size.x, 0.0, corner.y * stop.size.y * 0.8)
			near(desert.land.height(at.x, at.z), stop.place.origin.y, "%s, corner %s" % [stop.id, corner], 0.35)
		check(desert.land.height(stop.place.origin.x, stop.place.origin.z) < stop.place.origin.y + 0.01, "%s: sand over its floor" % stop.id)


func test_the_ravine_is_deep_and_marked() -> void:
	var desert := _desert(6)
	var ravine := desert.road.slot(&"ravine")
	var beside := ravine.place * Vector3(9.0, 0.0, 0.0)
	check(ravine.place.origin.y - desert.land.height(beside.x, beside.z) > 38.0, "it is deep")
	var drops := get_tree().get_nodes_in_group(Drop.GROUP)
	eq(drops.size(), 2, "the ravine and the gorge are marked")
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
			for thing: SceneryPlan.Thing in plan.cells[cell]:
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


func _solid_at(at: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 9.0, Layers.WORLD)
	return get_viewport().world_3d.direct_space_state.intersect_ray(query)
