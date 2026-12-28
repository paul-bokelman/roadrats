extends TestSuite
## Every stop lies on the right, and truck and trailer can drive through it: in from the road, past the mark, out again.

const LANE := 2.0                         ## metres to each side of the way that have to be free of the desert's own things


func test_stops_lie_on_the_right() -> void:
	for number in range(1, 11):
		var road := Road.make(number)
		check(road.stops.size() == 2 + Road.T.stops, "seed %d has %d stops" % [number, road.stops.size()])
		for stop: RoadSlot in road.stops:
			var there := road.at(stop.metres).affine_inverse() * stop.place.origin      # (X: to the right of whoever drives)
			check(there.x > 15.0 and absf(there.z) < 2.0, "seed %d, %s lies at %s from the road" % [number, stop.id, there])
			check(stop.place.basis.x.dot(road.at(stop.metres).basis.z) > 0.99, "seed %d, %s: the way in is not at its +X end" % [number, stop.id])


## The stops' own way for the rig, laid on the desert: it meets the road going the road's way, over smooth and empty ground.
func test_the_lanes_join_the_road() -> void:
	var kinds := Content.all(&"stop")
	var beside := 0.0
	var angle := 0.0
	var steep := 0.0
	var bump := 0.0
	var ways: Array[PackedVector2Array] = []
	for def: Resource in kinds:
		var stop := (def as StopDef).scene.instantiate() as Stop
		ways.append(RigWay.through(stop))
		stop.free()
	for number in range(1, 11):
		var land := Land.new(Road.make(number))
		var road := land.road
		var plan := SceneryPlan.new(land)
		for slot: RoadSlot in road.stops:
			for way: PackedVector2Array in ways:
				var joins := roundi(RigWay.ON_ROAD / RigWay.STEP)
				for end: int in [joins, way.size() - 1 - joins]:
					var at := slot.place * Vector3(way[end].x, 0.0, way[end].y)
					var on := road.at(road.nearest(at))
					beside = maxf(beside, road.distance(at))
					angle = maxf(angle, absf(rad_to_deg(Vector2(on.basis.z.x, on.basis.z.z).angle_to(Vector2(slot.place.basis.x.x, slot.place.basis.x.z)))))
				# (no step higher than a wheel takes, no slope that tips a tall load)
				var before := NAN
				var rose := 0.0
				for i in range(0, way.size(), 4):
					var at := slot.place * Vector3(way[i].x, 0.0, way[i].y)
					if road.distance(at) < 5.3:
						before = NAN
						continue
					var high := land.height(at.x, at.z)
					if not is_nan(before):
						steep = maxf(steep, absf(high - before))
						bump = maxf(bump, absf(high - before - rose))
						rose = high - before
					else:
						rose = 0.0
					before = high
			for list: Array in plan.cells.values():
				for one: SceneryPlan.Placed in list:
					var there := slot.place.affine_inverse() * one.place.origin
					if one.kind in SceneryModels.NOT_SOLID or absf(there.x) > 80.0 or absf(there.z) > 40.0:
						continue
					for way: PackedVector2Array in ways:
						for i in range(0, way.size(), 4):
							if way[i].distance_to(Vector2(there.x, there.z)) < LANE + 1.0:
								check(false, "seed %d, %s: %s stands in the way at %s" % [number, slot.id, one.kind, there])
								break
	print("    the lanes meet the road at most %.2f m beside its middle and %.1f degrees across; steepest %.2f%%, sharpest change of slope %.2f%%" % [beside, angle, steep * 100.0, bump * 100.0])
	check(beside < 2.5, "a lane meets the road %.2f m beside its middle" % beside)
	check(angle < 12.0, "a lane meets the road at %.1f degrees" % angle)
	check(steep < 0.12, "a lane rises %.2f m in a metre" % steep)
	check(bump < 0.08, "a lane's slope changes by %.2f in a metre" % bump)
