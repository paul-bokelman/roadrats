extends TestSuite
## The route: the same for everybody, different every run, and a road a truck can drive.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const Kind := RoadStretch.Kind
const SEEDS := 24
const KNOWN := 3222781377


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
		check(road.length > 4100.0 and road.length < 4900.0, "%s: %d m long" % [name, road.length])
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
		var wanted: Array[StringName] = [&"start"]
		for stop in T.stops:
			wanted.append(StringName("stop_%d" % (stop + 1)))
		wanted.append(&"buyer")
		eq(stops, wanted, "seed %d: stops" % number)
		var events := road.events.map(func(event: RoadSlot) -> StringName: return event.id)
		events.sort()
		eq(events.size(), 3, "seed %d: events" % number)
		for id: StringName in [&"stampede", &"dust_devil", &"ravine"]:
			check(id in events, "seed %d has no %s" % [number, id])
		for i in road.stops.size() - 1:
			check(road.stops[i + 1].metres - road.stops[i].metres > 150.0, "seed %d: %s comes too soon" % [number, road.stops[i + 1].id])
		for kind: Kind in Kind.values():
			check(road.stretches.any(func(one: RoadStretch) -> bool: return one.kind == kind), "seed %d: no stretch of kind %d" % [number, kind])


func test_asking_the_road() -> void:
	var road := Road.make(3)
	for metres: float in [0.0, 333.3, 2000.0, 3777.0, road.length]:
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


## Rock or a drop on both sides, all the way: nobody drives or walks out of the valley.
func test_the_valley_is_closed() -> void:
	for number in SEEDS / 3:
		var road := Road.make(number)
		for i in range(0, road.points.size(), 3):
			for side: Array in [[road.room_left, road.rim_left], [road.room_right, road.rim_right]]:
				var room: float = side[0][i]
				var rim: float = side[1][i]
				check(room >= 7.0 and room <= T.valley_flats.y + 30.0, "seed %d, %d m: %.0f m of room" % [number, i * 2, room])
				check(rim > 11.0 or rim < -40.0, "seed %d, %d m: a side %.0f m high closes nothing" % [number, i * 2, rim])


func test_it_winds() -> void:
	for number in SEEDS:
		var road := Road.make(number)
		var since := 0
		var longest := 0
		for i in range(8, road.points.size()):
			since = since + 1 if absf(wrapf(road.headings[i] - road.headings[i - 8], -PI, PI)) < 0.012 else 0
			longest = maxi(longest, since)
		check(longest * Road.STEP <= 270.0, "seed %d: a straight of %d m" % [number, longest * 2])


## Bad road about every 250 to 400 m, in order, none at a stop; five to seven places to find, each on its own flat ground.
func test_troubles_and_finds() -> void:
	for number in SEEDS:
		var road := Road.make(number)
		var name := "seed %d" % number
		var troubles := road.troubles()
		check(troubles.size() >= 8, "%s: %d troubles" % [name, troubles.size()])
		var kinds: Dictionary[StringName, bool] = {}
		for k in troubles.size():
			var one := troubles[k]
			kinds[one.kind] = true
			check(one.kind in RoadTrouble.KINDS and one.to > one.from, "%s: a %s from %d to %d" % [name, one.kind, one.from, one.to])
			if k > 0:
				check(one.from > troubles[k - 1].to + 60.0, "%s: no quiet road before %d m" % [name, one.from])
				check(one.from - troubles[k - 1].from < 900.0, "%s: nothing goes wrong from %d to %d m" % [name, troubles[k - 1].to, one.from])
			for stop: RoadSlot in road.stops:
				check(one.to < stop.from - 20.0 or one.from > stop.to + 20.0, "%s: a %s at %s" % [name, one.kind, stop.id])
			check(road.paved[roundi((one.from + one.to) * 0.25 / Road.STEP) * 2] == 0, "%s: tar under a %s" % [name, one.kind])
			if one.kind == &"washout":
				check(one.gap >= 1.0 and one.gap <= 2.5 and not one.way.is_empty(), "%s: a washout %.1f m wide" % [name, one.gap])
		check(kinds.size() >= 4, "%s: only %s" % [name, kinds.keys()])
		var finds := road.finds()
		check(finds.size() >= T.finds.x and finds.size() <= T.finds.y, "%s: %d finds" % [name, finds.size()])
		for find: RoadSlot in finds:
			near(road.distance(find.junction.origin), 6.5, "seed %d, %s: its junction is on the verge" % [number, find.id], 0.3)
			check(find.junction_metres < find.metres and find.metres - find.junction_metres < 45.0, "seed %d, %s: its track leaves the road before it" % [number, find.id])
		for find: RoadSlot in finds:
			var off := road.distance(find.place.origin)
			check(off > 18.0 and off < 122.0, "%s: %s lies %d m off the road" % [name, find.id, off])
			check(find.kind in RoadExtras.FIND_KINDS, "%s: %s is a %s" % [name, find.id, find.kind])
			check(find.place.basis.z.dot(road.at(find.metres).origin - find.place.origin) > 0.0, "%s: %s looks at the road" % [name, find.id])
		var rounds := troubles.filter(func(one: RoadTrouble) -> bool: return not one.track.is_empty()).size()
		eq(road.tracks.size(), finds.size() + rounds, "%s: a track to each find, and round each washout that is right across" % name)
		for one: RoadTrouble in troubles:
			if one.kind == &"washout" and absf(one.way[0].y) > 5.3:
				check(not one.track.is_empty() and road.kind_at(one.at) != RoadStretch.Kind.CANYON and road.kind_at(one.at) != RoadStretch.Kind.CLIMB,
						"%s: the way round the washout at %d m leaves the road where there is no room" % [name, one.at])


func test_rough_road_is_rough_only_where_it_says() -> void:
	var road := Road.make(4)
	for one: RoadTrouble in road.troubles():
		var most := 0.0
		for step in 200:
			var metres := lerpf(one.from, one.to, step / 199.0)
			for across: float in [-2.0, -1.0, 0.0, 1.0, 2.0]:
				most = maxf(most, absf(road.rough(metres, across)))
		check(most > 0.02 and most < 1.0, "a %s is %.2f m rough at most" % [one.kind, most])
		near(road.rough(one.from - 1.0, 1.0), 0.0, "before a %s" % one.kind, 0.001)
		near(road.rough(one.to + 1.0, 1.0), 0.0, "after a %s" % one.kind, 0.001)
