extends TestSuite
## What stands in the land: every run has its landmarks, the same on every machine, and nothing stands where it must not.


func test_every_run_has_its_landmarks() -> void:
	SceneryModels.load_all()
	for number in range(1, 7):
		var plan := SceneryPlan.new(Land.new(Road.make(number)))
		var kinds: Dictionary[StringName, bool] = {}
		var where := PackedStringArray()
		for mark: SceneryPlan.Placed in plan.marks:
			kinds[mark.kind] = true
			where.append("%s %d m" % [String(mark.kind).trim_prefix("mark_"), plan.road.nearest(mark.place.origin)])
			check(plan.road.distance(mark.place.origin) > SceneryPlan.MARKS[mark.kind] * mark.place.basis.x.length() + 10.0, "seed %d: %s stands on the road" % [number, mark.kind])
		print("    seed %d: %s" % [number, ", ".join(where)])
		check(plan.marks.size() >= 5, "seed %d: only %d landmarks" % [number, plan.marks.size()])
		eq(kinds.size(), plan.marks.size(), "seed %d: no landmark twice" % number)


func test_the_same_seed_stands_the_same_things() -> void:
	SceneryModels.load_all()
	var one := SceneryPlan.new(Land.new(Road.make(2)))
	var two := SceneryPlan.new(Land.new(Road.make(2)))
	eq(one.cells.size(), two.cells.size(), "squares")
	for cell: Vector2i in one.cells:
		var a: Array = one.cells[cell]
		var b: Array = two.cells.get(cell, [])
		eq(a.size(), b.size(), "things in %s" % cell)
		if a.size() == b.size() and not a.is_empty():
			var first := (a[-1] as SceneryPlan.Placed).place
			var second := (b[-1] as SceneryPlan.Placed).place
			check(first.basis.is_equal_approx(second.basis) and is_equal_approx(first.origin.x, second.origin.x) and is_equal_approx(first.origin.z, second.origin.z),
					"the last thing in %s" % cell)
	eq(one.giants.size(), two.giants.size(), "giants")


## The ground of a find and the track to it stay clear, and so does the ground of a stop.
func test_finds_tracks_and_pads_stay_clear() -> void:
	SceneryModels.load_all()
	for number: int in [1, 4]:
		var land := Land.new(Road.make(number))
		var road := land.road
		var plan := SceneryPlan.new(land)
		var things: Array[SceneryPlan.Placed] = []
		for list: Array in plan.cells.values():
			things.append_array(list)
		var on_find := 0
		var on_pad := 0
		var on_track := 0
		for thing: SceneryPlan.Placed in things + plan.giants:
			var at := thing.place.origin
			for stop: RoadSlot in road.stops:
				var there := stop.place.affine_inverse() * at
				if absf(there.x) < stop.size.x * 0.5 + 2.0 and absf(there.z) < stop.size.y * 0.5 + 2.0:
					on_pad += 1
			for find: RoadSlot in road.finds():
				var there := find.place.affine_inverse() * at
				if absf(there.x) < find.size.x * 0.5 + 1.0 and absf(there.z) < find.size.y * 0.5 + 1.0:
					on_find += 1
			var place := Vector2(at.x, at.z)
			for track: PackedVector2Array in road.tracks:
				for k in range(1, track.size()):
					if Geometry2D.get_closest_point_to_segment(place, track[k - 1], track[k]).distance_to(place) < 2.5:
						on_track += 1
		eq(on_pad, 0, "seed %d: things on a stop's ground, of %d" % [number, things.size()])
		eq(on_find, 0, "seed %d: things on a find's ground" % number)
		eq(on_track, 0, "seed %d: things on a side track" % number)
		check(things.size() < 40000, "seed %d: %d things" % [number, things.size()])
		print("    seed %d: %d things, %d always seen (%d of them landmarks)" % [number, things.size(), plan.giants.size(), plan.marks.size()])


## A name the kit does not have can't stop the world from being built.
func test_a_missing_piece_gets_a_stand_in() -> void:
	SceneryModels.load_all()
	check(SceneryModels.of(&"no_such_piece") != null, "a stand-in for a piece that isn't there")
	for kind: StringName in SceneryPlan.MARKS.keys() + SceneryPlan.GIANTS.keys() + SceneryPlan.REACH.keys() + SceneryPlan.SIGNS.values():
		check(SceneryModels.of(kind) != SceneryModels.of(&"no_such_piece") or kind == SceneryModels.STAND_IN, "the plan names %s, which the kit doesn't have" % kind)
	for flora: SceneryPlan.Flora in SceneryPlan.TALL:
		for kind: StringName in SceneryPlan.TALL[flora] + SceneryPlan.LOW[flora]:
			check(SceneryModels.of(kind) != SceneryModels.of(&"no_such_piece") or kind == SceneryModels.STAND_IN, "the plan names %s, which the kit doesn't have" % kind)


## The plan is part of every loading screen.
func test_the_plan_is_made_quickly() -> void:
	SceneryModels.load_all()
	var began := Time.get_ticks_msec()
	var land := Land.new(Road.make(3))
	var middle := Time.get_ticks_msec()
	var plan := SceneryPlan.new(land)
	var took := Time.get_ticks_msec() - middle
	print("    road and land %d ms, what stands on it %d ms (%d squares)" % [middle - began, took, plan.cells.size()])
	check(took < 3000, "the plan took %d ms" % took)
