extends TestSuite
## The route: the same for everybody, different every run, and a road a truck can drive.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const Kind := RoadStretch.Kind
const SEEDS := 24
const KNOWN := 1930469568


func test_the_same_seed_gives_the_same_road() -> void:
	eq(Road.make(7).fingerprint(), Road.make(7).fingerprint(), "seed 7 twice")
	var seen: Dictionary[int, bool] = {}
	for number in SEEDS:
		seen[Road.make(number).fingerprint()] = true
	eq(seen.size(), SEEDS, "different roads")


## Two machines must agree. This number was worked out on a Mac: if it fails after a change to the road, write the new one
## down; if it fails on another computer without a change, players there would drive another road.
func test_the_road_everybody_knows() -> void:
	eq(Road.make(1).fingerprint(), KNOWN, "the road of seed 1")


func test_every_road_fits() -> void:
	for number in SEEDS:
		var road := Road.make(number * 977 + 5)
		var name := "seed %d" % road.seed_
		check(road.length > 10500.0 and road.length < 13000.0, "%s: %d m long" % [name, road.length])
		check(road.tries < 20, "%s took %d tries" % [name, road.tries])
		for i in range(0, road.points.size(), 5):
			check(Vector2(road.points[i].x, road.points[i].z).length() < 4000.0, "%s leaves the region at %d m" % [name, i * 2])
			check(absf(road.points[i].y) < 250.0, "%s: %d m high" % [name, road.points[i].y])


func test_the_road_never_meets_itself() -> void:
	for number in SEEDS / 2:
		var road := Road.make(number)
		for i in range(0, road.points.size(), 6):
			for j in range(i + 60, road.points.size(), 6):
				var gap := Vector2(road.points[i].x - road.points[j].x, road.points[i].z - road.points[j].z).length_squared()
				if gap < 24.0 * 24.0:
					check(false, "seed %d: %d m and %d m are %.0f m apart" % [number, i * 2, j * 2, sqrt(gap)])
					return


func test_a_truck_can_take_it() -> void:
	for number in SEEDS:
		var road := Road.make(number)
		var steepest := 0.0
		for i in range(1, road.points.size() - 1):
			var slope := (road.points[i].y - road.points[i - 1].y) / Road.STEP
			var next := (road.points[i + 1].y - road.points[i].y) / Road.STEP
			steepest = maxf(steepest, absf(slope))
			var bend := absf(road.headings[i] - road.headings[i - 1]) / Road.STEP
			var tightest := T.bend_hairpin if road.kinds[i] == Kind.CLIMB else T.bend_canyon
			check(bend < 1.02 / tightest, "seed %d, %d m: a bend of %.0f m" % [number, i * 2, 1.0 / maxf(bend, 0.0001)])
			check(absf(next - slope) / Road.STEP < 1.05 / T.tightest_crest, "seed %d, %d m: too sharp a crest or dip" % [number, i * 2])
		check(steepest <= T.steepest + 0.001, "seed %d: a slope of %.2f" % [number, steepest])


func test_every_place_is_there_once() -> void:
	for number in SEEDS:
		var road := Road.make(number)
		var stops := road.stops.map(func(stop: RoadSlot) -> StringName: return stop.id)
		eq(stops, [&"start", &"stop_1", &"stop_2", &"stop_3", &"stop_4", &"buyer"], "seed %d: stops" % number)
		var events := road.events.map(func(event: RoadSlot) -> StringName: return event.id)
		events.sort()
		eq(events.size(), 3, "seed %d: events" % number)
		for id: StringName in [&"stampede", &"dust_devil", &"ravine"]:
			check(id in events, "seed %d has no %s" % [number, id])
		for i in road.stops.size() - 1:
			check(road.stops[i + 1].metres - road.stops[i].metres > 1000.0, "seed %d: %s comes too soon" % [number, road.stops[i + 1].id])
		for kind: Kind in Kind.values():
			check(road.stretches.any(func(one: RoadStretch) -> bool: return one.kind == kind), "seed %d: no stretch of kind %d" % [number, kind])


func test_asking_the_road() -> void:
	var road := Road.make(3)
	for metres: float in [0.0, 333.3, 4000.0, 7777.0, road.length]:
		var place := road.at(metres)
		near(road.nearest(place.origin), metres, "nearest to %d m" % metres, 0.6)
		near(road.nearest(place * Vector3(3.0, 0.0, 0.0)), metres, "beside %d m" % metres, 0.8)
		near(road.distance(place * Vector3(-4.0, 0.0, 0.0)), 4.0, "distance at %d m" % metres, 0.1)
	var ahead := road.at(500.0)
	check((road.at(510.0).origin - ahead.origin).dot(-ahead.basis.z) > 9.0, "-Z looks ahead")
	eq(road.next_stop(0.0).id, &"start", "the first stop")
	eq(road.next_stop(road.slot(&"stop_1").metres + 1.0).id, &"stop_2", "after the first")
	var stop := road.slot(&"stop_2")
	check(stop.place.basis.z.dot(road.at(stop.metres).origin - stop.place.origin) > 0.0, "a stop looks at the road")
	check(road.is_over_ravine(road.slot(&"ravine").metres), "the ravine is where it says")
	eq(road.kind_at(road.slot(&"ravine").metres), Kind.RAVINE, "what kind of stretch it is")
