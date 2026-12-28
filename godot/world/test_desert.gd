extends TestSuite
## The land: solid wherever it has to be, level where a stop goes, deep where the road is dangerous, and quick to build.

const BUILD_TIME := 6000                  ## ms: well under two on the Mac it was made on
const MOST_GROUND := 330                  ## squares of ground shown at once


func _desert(number: int) -> Desert:
	var desert := Desert.new()
	desert.bare = true                     # (what stands on it has its own tests)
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
	for metres: float in [100.0, 2200.0, 4200.0]:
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
			var trouble := desert.road.trouble_at(metres + 0.7)
			if trouble != null and trouble.kind in [&"washout", &"rocks"]:
				continue                           # (a ditch's edge, a rock: the ground is not where a smooth road would be)
			for across: float in ([-1.0, 0.2, 1.0] if desert.road.is_over_ravine(metres) else [-3.0, 0.2, 3.0, -5.0, 5.0, -9.0, 9.0]):
				var at := place * Vector3(across, desert.road.rough(metres + 0.7, across), 0.0)
				var found := _solid_at(at)
				if found.is_empty() and absf(across) > 8.0:
					pass                           # (the valley's wall, or its drop)
				elif found.is_empty():
					check(false, "seed %d: nothing to stand on at %d m, %d m across" % [number, metres, across])
				elif absf(across) <= 3.0:
					var out := absf((found.position as Vector3).y - at.y)
					check(out < 0.17, "seed %d: the road is %.2f m off its line at %d m, %d m across (%s)" % [number, out, metres, across, found.collider])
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
		if desert.road.is_over_ravine(metres) or absf(metres - desert.road.slot(&"ravine").metres) < 40.0 or desert.road.trouble_at(metres) != null:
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
			var where := Vector2.ZERO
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
					if absf(one - at.y) > worst:
						worst = absf(one - at.y)
						where = Vector2(x, z)
			check(worst < 0.01, "seed %d, %s: %.3f m off at %s (%d m from the next find)" % [number, stop.id, worst, where,
					road.finds().map(func(find: RoadSlot) -> float: return find.place.origin.distance_to(stop.place.origin)).min()])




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
	eq(drops.size(), 2, "the ravine and the valley's drops are marked")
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




func _solid_at(at: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 9.0, Layers.WORLD)
	return get_viewport().world_3d.direct_space_state.intersect_ray(query)


## Nobody drives or walks out of the valley: going from the road over every slope a person can stand on,
## no place is reached that lies well outside its floor, on a mesa or in the low land under a drop.
func test_nobody_leaves_the_valley() -> void:
	const CELL := 4.0
	const TILE := 40
	for number: int in [2, 9]:
		var road := Road.make(number)
		var land := Land.new(road)
		var bounds := Rect2(road.points[0].x, road.points[0].z, 0.0, 0.0)
		for point: Vector3 in road.points:
			bounds = bounds.expand(Vector2(point.x, point.z))
		bounds = bounds.grow(150.0)
		var wide := ceili(bounds.size.x / CELL / TILE) * TILE
		var tall := ceili(bounds.size.y / CELL / TILE) * TILE
		var heights := PackedFloat32Array()
		var outside := PackedFloat32Array()
		heights.resize(wide * tall)
		outside.resize(wide * tall)
		for tile_y in range(0, tall, TILE):
			for tile_x in range(0, wide, TILE):
				var patch := land.patch(bounds.position + Vector2(tile_x, tile_y) * CELL, CELL, TILE)
				for y in TILE:
					for x in TILE:
						heights[(tile_y + y) * wide + tile_x + x] = patch.heights[y * TILE + x]
						var at := patch.from + Vector2(x, y) * CELL
						outside[(tile_y + y) * wide + tile_x + x] = land.valley.read(at.x, at.y).x
						# (whoever goes down into the ravine dies there: its Drop lies all along it)
						if road.gashes.any(func(gash: Gash) -> bool: return gash.bounds.has_point(at) and gash.outside(at) < 1.0):
							heights[(tile_y + y) * wide + tile_x + x] = -1000.0
		var reached := PackedByteArray()
		reached.resize(wide * tall)
		var front: Array[int] = []
		for i in range(20, road.points.size(), 50):
			var begin := Vector2i(((Vector2(road.points[i].x, road.points[i].z) - bounds.position) / CELL).round())
			if heights[begin.y * wide + begin.x] > -500.0:
				front.append(begin.y * wide + begin.x)
				reached[front[-1]] = 1
		var farthest := 0.0
		var where := Vector2.ZERO
		var count := 0
		while not front.is_empty():
			var at: int = front.pop_back()
			count += 1
			if outside[at] > farthest:
				farthest = outside[at]
				where = bounds.position + Vector2(at % wide, at / wide) * CELL
			for step: int in [1, -1, wide, -wide]:
				var next := at + step
				if next < 0 or next >= wide * tall or reached[next] == 1 or absi(next % wide - at % wide) > 1:
					continue
				# (a person stands on up to 45 degrees and slides off anything steeper, whichever way they walk; a little more
				# is allowed here, for a jump)
				var x := clampi(next % wide, 1, wide - 2)
				var y := clampi(next / wide, 1, tall - 2)
				var steep := Vector2(heights[y * wide + x + 1] - heights[y * wide + x - 1], heights[(y + 1) * wide + x] - heights[(y - 1) * wide + x]).length() / (2.0 * CELL)
				if absf(heights[next] - heights[at]) < CELL * 1.2 and steep < 1.2:
					reached[next] = 1
					front.append(next)
		print("    seed %d: %d ha can be reached; the farthest is %.0f m outside the valley's floor, at %s (%d m along)" % [number,
				count * CELL * CELL / 10000.0, farthest, where, road.nearest(Vector3(where.x, 0.0, where.y))])
		check(farthest < 60.0, "seed %d: a way out of the valley at %s, %d m along the road" % [number, where, road.nearest(Vector3(where.x, 0.0, where.y))])
		check(count * CELL * CELL > 300000.0, "seed %d: only %d ha of valley" % [number, count * CELL * CELL / 10000.0])


## A fin of rock stands where the road says the rock comes to it: high beside the road, and never on it.
func test_fins_stand_beside_the_road() -> void:
	for number: int in [1, 3, 7]:
		var road := Road.make(number)
		var land := Land.new(road)
		check(road.squeezes.size() >= 2, "seed %d: only %d places where the rock comes to the road" % [number, road.squeezes.size()])
		for squeeze: Vector3 in road.squeezes:
			var place := road.at(squeeze.x)
			for stop: RoadSlot in road.stops:
				check(absf(stop.metres - squeeze.x) > 150.0, "seed %d: a fin at %d m, by %s" % [number, squeeze.x, stop.id])
			for side: float in [-1.0, 1.0]:
				var on := place * Vector3(side * 8.5, 0.0, 0.0)
				near(land.height(on.x, on.z), place.origin.y, "seed %d, %d m: the verge under a fin" % [number, squeeze.x], 0.35)
				if squeeze.y == 0.0 or squeeze.y == side:
					var in_it := place * Vector3(side * (squeeze.z + 9.0), 0.0, 0.0)
					check(land.height(in_it.x, in_it.z) > place.origin.y + 8.0, "seed %d, %d m: the fin is %.1f m high, 9 m behind its nose" % [number, squeeze.x,
							land.height(in_it.x, in_it.z) - place.origin.y])


func test_finds_are_level() -> void:
	const CELL := SolidGround.CELL
	for number: int in [3, 12]:
		var road := Road.make(number)
		var land := Land.new(road)
		for find: RoadSlot in road.finds():
			var worst := 0.0
			for x in range(-6, 7, 3):
				for z in range(-6, 7, 3):
					var at := find.place * Vector3(x, 0.0, z)
					worst = maxf(worst, absf(land.height(at.x, at.z) - at.y))
			check(worst < 0.02, "seed %d, %s: %.2f m off" % [number, find.id, worst])


func test_what_the_ground_is() -> void:
	var desert := _desert(3)
	var road := desert.road
	var seen: Dictionary[StringName, bool] = {}
	for metres in range(20, int(road.length) - 20, 7):
		var on := road.at(metres)
		seen[desert.surface(on.origin)] = true
		seen[desert.surface(on * Vector3(40.0, 0.0, 0.0))] = true
	for kind: StringName in [&"tar", &"dirt", &"sand", &"soft_sand", &"rock"]:
		check(seen.has(kind), "no %s anywhere" % kind)
	for one: RoadTrouble in road.troubles():
		var middle := road.at((one.from + one.to) * 0.5).origin
		check((desert.softness(middle) > 0.3) == (one.kind == &"sand"), "a %s is %.1f soft" % [one.kind, desert.softness(middle)])
