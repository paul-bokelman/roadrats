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
			var metres := plan.road.nearest(mark.place.origin)
			var up := mark.place.origin.y - plan.road.at(metres).origin.y
			where.append("%s %d m%s" % [String(mark.kind).trim_prefix("mark_"), metres, " (up on the side, %d m beside)" % plan.road.distance(mark.place.origin) if up > 5.0 else ""])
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


## Nothing solid reaches the road, a side track, a stop's ground or a find's: asked of the shapes themselves, on ten
## roads. (A climb folds back on itself: rocks set beside one leg of it once stood on the other, and a truck lost its nose.)
func test_nothing_solid_reaches_the_road() -> void:
	SceneryModels.load_all()
	for number in range(1, 11):
		var road := Road.make(number)
		var plan := SceneryPlan.new(Land.new(road))
		var near_road: Dictionary[Vector2i, PackedInt32Array] = {}     # (the road's samples in each square of 32 m and in those next to it)
		var near_track: Dictionary[Vector2i, bool] = {}                # (squares with a track in them or next to them)
		for i in road.points.size():
			var middle := Vector2i((Vector2(road.points[i].x, road.points[i].z) / SQUARE).floor())
			for x in range(-1, 2):
				for z in range(-1, 2):
					var there: PackedInt32Array = near_road.get(middle + Vector2i(x, z), PackedInt32Array())
					there.append(i)
					near_road[middle + Vector2i(x, z)] = there
		for track: PackedVector2Array in road.tracks:
			for k in range(1, track.size()):
				var parts := ceili(track[k].distance_to(track[k - 1]) / 8.0) + 1
				for part in parts + 1:
					_note(near_track, track[k - 1].lerp(track[k], float(part) / parts))
		var solid: Array[SceneryPlan.Placed] = []
		for list: Array in plan.cells.values():
			for thing: SceneryPlan.Placed in list:
				if thing.kind not in SceneryModels.NOT_SOLID:
					solid.append(thing)
		var on_road: Array[String] = []
		var on_track: Array[String] = []
		var on_pad: Array[String] = []
		for thing: SceneryPlan.Placed in solid + plan.giants:
			var model := SceneryModels.of(thing.kind)
			var at := Vector2(thing.place.origin.x, thing.place.origin.z)
			var bound := 0.0
			var shapes: Array[PackedVector3Array] = []
			for k in model.shapes.size():
				var points := _corners(model.shapes[k], thing.place * model.places[k])
				shapes.append(points)
				for point: Vector3 in points:
					bound = maxf(bound, Vector2(point.x, point.z).distance_to(at))
			var said := "%s at (%.0f, %.0f)" % [thing.kind, at.x, at.y]
			var is_big := bound >= SQUARE - ROAD_CLEAR
			check(not is_big or thing in plan.giants, "%s is solid %.0f m from its middle: too big for this test's squares" % [thing.kind, bound])
			var square := Vector2i((at / SQUARE).floor())
			var samples: PackedInt32Array = near_road.get(square, PackedInt32Array())
			if is_big:
				samples = PackedInt32Array(range(road.points.size()))
			var close := PackedInt32Array()                            # (the samples this thing could reach at all)
			for i: int in samples:
				if Vector2(road.points[i].x, road.points[i].z).distance_to(at) < ROAD_CLEAR + bound + 1.0:
					close.append(i)
			if close.size() > 0:
				for points: PackedVector3Array in shapes:
					var top := -INF
					for point: Vector3 in points:
						top = maxf(top, point.y)
					for point: Vector3 in points:
						for i: int in close:
							var on := road.points[i]
							if Vector2(on.x - point.x, on.z - point.z).length() < ROAD_CLEAR and top > on.y - 0.5 and said not in on_road:
								on_road.append(said)
			for track: PackedVector2Array in road.tracks:
				if not is_big and not near_track.has(square):
					break
				for k in range(1, track.size()):
					if Geometry2D.get_closest_point_to_segment(at, track[k - 1], track[k]).distance_to(at) > TRACK_CLEAR + bound:
						continue
					for points: PackedVector3Array in shapes:
						for point: Vector3 in points:
							var place := Vector2(point.x, point.z)
							if Geometry2D.get_closest_point_to_segment(place, track[k - 1], track[k]).distance_to(place) < TRACK_CLEAR and said not in on_track:
								on_track.append(said)
			for slot: RoadSlot in road.stops + road.finds():
				if slot.place.origin.distance_to(thing.place.origin) > slot.size.length() + bound:
					continue
				for points: PackedVector3Array in shapes:
					for point: Vector3 in points:
						var there := slot.place.affine_inverse() * point
						if absf(there.x) < slot.size.x * 0.5 + 0.5 and absf(there.z) < slot.size.y * 0.5 + 0.5 and said not in on_pad:
							on_pad.append(said)
		eq(on_road.size(), 0, "seed %d: solid within %.1f m of the road's middle: %s" % [number, ROAD_CLEAR, ", ".join(on_road.slice(0, 8))])
		eq(on_track.size(), 0, "seed %d: solid on a side track: %s" % [number, ", ".join(on_track.slice(0, 8))])
		eq(on_pad.size(), 0, "seed %d: solid on a stop's or a find's ground: %s" % [number, ", ".join(on_pad.slice(0, 8))])


const SQUARE := 32.0


func _note(squares: Dictionary[Vector2i, bool], place: Vector2) -> void:
	var middle := Vector2i((place / SQUARE).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			squares[middle + Vector2i(x, z)] = true


const ROAD_CLEAR := 5.5                   ## metres from the road's centre line that stay free of solid shapes (the road is 3.5 to a side)
const TRACK_CLEAR := 2.2


## Points over a solid shape as it stands in the world: its top and its bottom, a metre and a half apart (a butte's: up
## to four metres, or a mesa alone would be sixteen thousand points).
func _corners(shape: Shape3D, place: Transform3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	var box := shape as BoxShape3D
	var cylinder := shape as CylinderShape3D
	if box != null:
		var wide := box.size.x * place.basis.x.length()
		var deep := box.size.z * place.basis.z.length()
		var across := maxi(ceili(wide / clampf(wide / 24.0, 1.5, 4.0)), 1)
		var along := maxi(ceili(deep / clampf(deep / 24.0, 1.5, 4.0)), 1)
		for x in across + 1:
			for z in along + 1:
				for y: float in [-0.5, 0.5]:
					points.append(place * (box.size * Vector3(float(x) / across - 0.5, y, float(z) / along - 0.5)))
	elif cylinder != null:
		for y: float in [-0.5, 0.5]:
			points.append(place * Vector3(0.0, y * cylinder.height, 0.0))
			for k in 8:
				points.append(place * Vector3(cos(k * TAU / 8.0) * cylinder.radius, y * cylinder.height, sin(k * TAU / 8.0) * cylinder.radius))
	else:
		check(false, "a solid shape that is neither a box nor a cylinder: %s" % shape)
	return points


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
