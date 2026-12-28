class_name SceneryPlan
extends SceneryPlanRock
## What stands where in the valley, from the road's own dice. Dense where a person is (the road's edge, bends, stops, finds,
## landmarks), open in the middle distance so that the big shapes read, and beyond the valley's sides buttes and mesas.
## A handful of landmarks stand where the road's views point: what a run is steered by and remembered for.
## In three files: `SceneryPlanRoom` (what it knows, where there is room, putting a thing down), `SceneryPlanRock` (rock,
## buttes, the valley's sides), and this one (the order of it all, landmarks, the road's edge, what people put up).

func _init(new_land: Land) -> void:
	land = new_land
	road = land.road
	_dice.seed = hash([road.seed_, "scenery"])
	_phase = _dice.randf() * TAU
	for part in ceili(road.length / S.edge_flora) + 1:
		_floras.append(_dice.randi_range(0, Flora.size() - 1) if part > 0 else Flora.SAGUARO)
	_note_finds_and_tracks()
	_walls()
	_climb_walls()
	for gash: Gash in road.gashes:
		_rims(gash)
	_marks()
	_at_stops()
	_at_finds()
	_trouble_signs()
	_bends()
	_poles()
	_mile_posts()
	_side_buttes()
	_far_giants()
	_middle()
	_wall_feet()
	_drop_edges()
	_roadside()
	_litter()
	_break_up()


# --- Landmarks ---

## A handful of the landmarks, one about every half kilometre, each where the road's view points before a bend: so that it
## stands ahead of the driver for a while, then slides past. It faces whoever comes.
func _marks() -> void:
	var kinds: Array[StringName] = []
	kinds.assign(MARKS.keys())
	for k in range(kinds.size() - 1, 0, -1):
		var other := _dice.randi_range(0, k)
		var swap := kinds[k]
		kinds[k] = kinds[other]
		kinds[other] = swap
	var count := clampi(roundi(road.length / S.marks_apart), 4, kinds.size() - 4)
	var span := road.length / count
	var next := 0
	for k in count:
		for attempt in 3:                          # (a kind too big for this part of the valley gives way to the next)
			var kind := kinds[next % kinds.size()]
			next += 1
			if _mark(kind, k * span, span):
				break
	marks.sort_custom(func(a: Placed, b: Placed) -> bool: return road.nearest(a.place.origin) < road.nearest(b.place.origin))


func _mark(kind: StringName, from: float, span: float) -> bool:
	var best := Vector3.ZERO
	var best_seat := Vector3.ZERO
	var best_size := 0.0
	var best_score := -1.0
	for attempt in 44:
		var i := _index(from + _dice.randf_range(0.08, 0.92) * span)
		var at := ScenerySights.ahead(road, i, _dice.randf_range(S.marks_ahead.x, S.marks_ahead.y))
		var score := float(ScenerySights.seen_for(road, i, at)) + _dice.randf()
		if attempt >= 32:                          # (no view found it a place: beside the road then)
			var side := 1.0 if _dice.randf() < 0.5 else -1.0
			at = _beside(i + 40, side * _side_room(i + 40, side) * _dice.randf_range(0.45, 0.7))
			score = _dice.randf()
		var j := _index(road.nearest(at))
		var off := Vector2(at.x - road.points[j].x, at.z - road.points[j].z).length()
		var to_side := signf((at - road.points[j]).dot(_right(j)))
		var room := _side_room(j, to_side)
		var size := clampf((room - 16.0) / (MARKS[kind] * 2.0), 0.5, 1.0)
		var reach: float = MARKS[kind] * size
		if score <= best_score or _side_rim(j, to_side) < 0.0 or off < reach + S.marks_clear or off > room - reach * 0.5:
			continue
		if not _is_free(at, reach, true, S.marks_clear, j) or _steepness(at, reach * 0.7) > reach * 0.45:
			continue
		best = at
		best_seat = road.points[i]
		best_size = size
		best_score = score
	if best_score < 0.0:
		return false
	_stand_mark(kind, best, best_seat, best_size)
	return true


func _stand_mark(kind: StringName, at: Vector3, seat: Vector3, size: float) -> void:
	var foot: float = MARKS[kind] * size
	at.y = _lowest_round(at, foot * 0.7) - 0.4
	var towards := seat - at
	var thing := _thing(kind, at, atan2(towards.x, towards.z) + (PI * 0.5 if kind in SIDE_ON else 0.0), size)
	giants.append(thing)
	marks.append(thing)
	_take(at, foot)
	# Round its foot: plants and fallen rock, so that it stands in something
	var flora := _flora(road.nearest(at))
	for one in 9:
		_clump(at + _aside(foot * _dice.randf_range(1.02, 1.4)), flora, 1.0)
	for one in 3:
		_stand(_one_of(BOULDERS), at + _aside(foot * _dice.randf_range(1.0, 1.3)), _dice.randf_range(0.7, 1.6), 9.0)


# --- The road's edge ---

## Plants in clumps along both edges, thick in some stretches and thin in others; a thinner second row behind.
func _roadside() -> void:
	var step := maxi(roundi(S.edge_apart / Road.STEP), 1)
	for i in range(step, road.points.size() - step, step):
		var metres := i * Road.STEP
		var kind := road.kinds[i]
		var sparse := 0.4 if kind in [Kind.CANYON, Kind.CLIMB] else 1.0
		var lush := 0.5 + 0.5 * sin(metres * 0.0105 + _phase) * sin(metres * 0.0041 + _phase * 2.0)
		var flora := _flora(metres)
		for side: float in [-1.0, 1.0]:
			var room := _side_room(i, side) - (2.0 if _side_rim(i, side) > 0.0 else 4.0)
			# (drifts 40 to 130 m long with bare sand between, each side of the road its own: never a hedge)
			var drift := smoothstep(0.36, 0.56, 0.5 + 0.5 * sin(metres * 0.061 + side * 1.7 + _phase * 3.0) * sin(metres * 0.023 + side * 0.6 + _phase))
			var thin := sparse * lerpf(0.16, 1.0, drift)
			if _dice.randf() < lerpf(S.edge_chance.x, S.edge_chance.y, lush) * thin:
				var out := lerpf(S.edge_out.x, S.edge_out.y, pow(_dice.randf(), 1.7))
				if out < room:
					_clump(_beside(i + _dice.randi_range(0, step - 1), side * out), flora, 1.0, i)
			if room > 30.0 and _dice.randf() < S.edge_behind * lerpf(0.5, 1.0, lush) * thin:
				_clump(_beside(i, side * _dice.randf_range(S.edge_out.y, minf(42.0, room))), flora, 0.8, i)
			for one in S.edge_strewn:
				var out := lerpf(S.edge_out.x, 34.0, pow(_dice.randf(), 1.5))
				if out < room and _dice.randf() < thin:
					_stand(_one_of_flora(LOW, flora), _beside(i + _dice.randi_range(0, step - 1), side * out), _dice.randf_range(0.8, 1.6), S.edge_out.x - 0.4, NAN, i)


## Small things somebody or something left near the road: bones, a tyre, a tumbleweed, a cairn.
func _litter() -> void:
	var metres := 60.0
	while metres < road.length - 60.0:
		var i := _index(metres)
		metres += _dice.randf_range(70.0, 170.0)
		var kind: StringName = [&"skull", &"ribs", &"tumbleweed", &"tyre", &"tumbleweed", &"cairn", &"skull", &"oil_drum"][_dice.randi_range(0, 7)]
		_stand(kind, _on_land(i, (1.0 if _dice.randf() < 0.5 else -1.0) * _dice.randf_range(6.0, 9.5)), _dice.randf_range(0.9, 1.3),
				5.7 if kind in SceneryModels.NOT_SOLID else S.edge_solid, NAN, i)


# --- Bends ---

## Something stands where the driver is looking as each bend comes: on its outside, straight ahead of the road before it.
## A sharp one has a warning before it.
func _bends() -> void:
	const LOOK := 40                           # (samples: 80 m)
	var last := -999.0
	var i := 20
	while i < road.points.size() - LOOK - 1:
		var bend := wrapf(road.headings[i + LOOK] - road.headings[i], -PI, PI)
		var metres := i * Road.STEP
		if absf(bend) < S.bend or metres - last < 110.0 or road.kinds[i] in [Kind.CANYON, Kind.CLIMB]:
			i += 5
			continue
		last = metres
		var flora := _flora(metres)
		for ahead: float in [64.0, 78.0, 94.0, 112.0]:
			var at := ScenerySights.ahead(road, i, ahead)
			var j := _index(road.nearest(at))
			var off := Vector2(at.x - road.points[j].x, at.z - road.points[j].z).length()
			if off < 11.0 or off > _side_room(j, signf((at - road.points[j]).dot(_right(j)))) - 8.0:
				continue
			if _frame(at, flora, road.points[i]):
				for one in 3:
					_clump(at + _aside(_dice.randf_range(4.0, 10.0)), flora, 1.0)
				break
		if absf(bend) > S.bend_sign:
			_sign(&"sign_left" if bend > 0.0 else &"sign_right", metres - S.sign_before + 30.0)
		i += LOOK


## One strong shape to steer at: a stack of rock, a tall cactus, a dead tree, a billboard.
func _frame(at: Vector3, flora: Flora, seat: Vector3) -> bool:
	var towards := seat - at
	var facing := atan2(towards.x, towards.z)
	var roll := _dice.randf()
	if roll < 0.14 and _rare(&"billboard_a", 2):
		return _stand(&"billboard_a", at, 1.0, 10.0, facing) != null
	if roll < 0.5 or flora == Flora.STONE:
		var kind: StringName = [&"stack_a", &"stack_b", &"stack_c", &"hoodoo_c", &"hoodoo_a", &"spire_b", &"boulder_c", &"balanced_a"][_dice.randi_range(0, 7)]
		return _stand(kind, at, _dice.randf_range(0.6, 0.8) if kind == &"spire_b" else _dice.randf_range(1.2, 1.9), 10.0, facing) != null
	var tall: StringName = {Flora.SAGUARO: &"saguaro_c", Flora.JOSHUA: &"joshua_a", Flora.OCOTILLO: &"dead_tree"}[flora]
	var stood := _stand(tall, at, _dice.randf_range(1.35, 1.8), 9.0) != null
	for one in 3:
		_stand(_one_of_flora(TALL, flora), at + _aside(_dice.randf_range(2.5, 7.0)), _dice.randf_range(0.8, 1.3), 9.0)
	return stood


# --- What people put up ---

func _poles() -> void:
	var last := PackedVector3Array()
	var last_at := -999.0
	var metres := 30.0
	var count := 0
	while metres < road.length:
		var i := _index(metres)
		var at := _on_land(i, -S.poles_out)
		if road.kinds[i] in [Kind.FLATS, Kind.SLOT, Kind.HILLS] and _side_room(i, -1.0) > S.poles_out + 6.0 and _is_free(at, 0.4, true, 8.0):
			count += 1
			var thing := _put(&"pole_b" if count % 4 == 0 else &"pole", at - Vector3(0.0, 0.3, 0.0), road.headings[i] + _dice.randf_range(-0.05, 0.05), 1.0)
			thing.place.basis = thing.place.basis * Basis(Vector3.BACK, _dice.randf_range(-0.06, 0.06)) * Basis(Vector3.RIGHT, _dice.randf_range(-0.03, 0.03))
			var ends := PackedVector3Array()
			for arm: Vector3 in ARMS:
				ends.append(thing.place * arm)
			if metres - last_at < S.poles_apart * 3.2:
				for k in ends.size():
					if k != 2 or count % 7 != 0:       # (now and then a wire is down)
						_list(wires, at).append(PackedVector3Array([last[k], ends[k]]))
			last = ends
			last_at = metres
		metres += S.poles_apart


func _mile_posts() -> void:
	var metres := S.mile
	while metres < road.length - 100.0:
		var post := _stand(&"mile_post", _on_land(_index(metres), 6.0), 1.0, 5.6, road.headings[_index(metres)])
		if post != null:
			post.place.basis = post.place.basis * Basis(Vector3.BACK, _dice.randf_range(-0.1, 0.1))
		metres += S.mile


## Before each length of bad road, a warning that has already met what it warns of.
func _trouble_signs() -> void:
	for trouble: RoadTrouble in road.troubles():
		if SIGNS.has(trouble.kind):
			_sign(SIGNS[trouble.kind], trouble.from - S.sign_before)
		if trouble.kind == &"rocks":
			for one in 7:
				var i := _index(_dice.randf_range(trouble.from - 20.0, trouble.to + 10.0))
				_stand(_one_of(BOULDERS), _on_land(i, (1.0 if one % 2 == 0 else -1.0) * _dice.randf_range(7.6, 13.0)), _dice.randf_range(0.5, 1.2), S.edge_solid)


## A sign on the right of the road, facing whoever comes.
func _sign(kind: StringName, metres: float) -> void:
	var i := _index(maxf(metres, 20.0))
	var out := 7.7 if kind == &"sign_rocks" else 6.5              # (the rock that knocked that one over lies on its road side)
	var post := _stand(kind, _on_land(i, out), SIGN_SIZE, 5.9, road.headings[i] + _dice.randf_range(-0.12, 0.12))
	if post != null:
		_take(post.place.origin, 3.4)              # (nothing grows in front of a sign: it is there to be read)


## A stop is thick with things all round its ground (never on it, nor where the rig turns): a backdrop of rock and
## plants behind it, a billboard pointing at it from up the road.
func _at_stops() -> void:
	for stop: RoadSlot in road.stops:
		var flora := _flora(stop.metres)
		for one in 26:
			var there := Vector3(_dice.randf_range(-62.0, 62.0), 0.0, _dice.randf_range(-52.0, 30.0))
			if absf(there.x) < 36.0 and there.z > -28.0:
				continue
			_clump(stop.place * there, flora, 1.0)
		for one in 4:
			_stand(_one_of_flora(TALL, flora) if flora != Flora.STONE else _one_of(STACKS), stop.place * Vector3(_dice.randf_range(-40.0, 40.0), 0.0,
					_dice.randf_range(-48.0, -31.0)), _dice.randf_range(1.2, 1.7), 10.0)
		_stand(&"oil_drums", stop.place * Vector3(-37.0, 0.0, -12.0), 1.0, 10.0)
		_stand(&"tyres", stop.place * Vector3(37.5, 0.0, -9.0), 1.0, 10.0)
		if stop.id != &"start" and stop.metres > 260.0:
			var i := _index(stop.metres - 170.0)
			_stand(&"billboard_b", _on_land(i, 10.5), 1.0, 8.0, road.headings[i] + 0.25)


## A find is marked from the road (a cairn where its track leaves, a tall thing standing over it) and thick with plants
## round its ground.
func _at_finds() -> void:
	for find: RoadSlot in road.finds():
		var middle := find.place.origin
		var flora := _flora(find.metres)
		var half := maxf(find.size.x, find.size.y) * 0.5
		for one in 8:
			_clump(middle + _aside(half * 1.5 + _dice.randf_range(3.0, 9.0)), flora, 1.0)
		var j := _index(road.nearest(middle))
		var away := (middle - road.points[j]) * Vector3(1.0, 0.0, 1.0)
		var beacon: StringName = [&"dead_tree", &"saguaro_c", &"hoodoo_a", &"joshua_a"][_dice.randi_range(0, 3)]
		_stand(beacon, middle + away.normalized() * (half * 1.5 + 3.5) + _aside(3.0), 1.7, 9.0)
		var side := signf(away.dot(_right(j)))
		_stand(&"cairn", _on_land(j + 3, side * 6.6), 1.5, 5.8)
		_stand(&"tyres" if _dice.randf() < 0.4 else &"edge_post", _on_land(j - 3, side * 7.0), 1.0, 5.8)


## Where nothing big would be seen beside the road for half a minute, a stack of rock in the middle of it.
func _break_up() -> void:
	var seen := ScenerySights.along(self)
	for k in range(1, seen.size()):
		if seen[k] - seen[k - 1] > MOST_EMPTY:
			_stack_between(seen[k - 1], seen[k])


## (not where the herd crosses: so the middle first, then to either side of it)
func _stack_between(from: float, to: float) -> void:
	for share: float in [0.5, 0.4, 0.6, 0.3, 0.7]:
		for out: float in [26.0, -26.0, 40.0, -40.0]:
			if _stand(_one_of(STACKS), _beside(roundi(lerpf(from, to, share) / Road.STEP), out), 1.5, 9.0) != null:
				return
