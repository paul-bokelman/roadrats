class_name RoadPlan
## What a road is made of, in which order, and the wide sweep it follows up the valley. All from the dice it is given.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const Kind := RoadStretch.Kind
## Sweeps across a region of radius 1, begun at one side: an S, a horseshoe, a hook.
const SWEEPS: Array[Array] = [
	[Vector2(-0.86, -0.42), Vector2(-0.2, -0.70), Vector2(0.55, -0.58), Vector2(0.80, -0.08), Vector2(0.35, 0.16), Vector2(-0.35, 0.10),
			Vector2(-0.78, 0.40), Vector2(-0.35, 0.80), Vector2(0.45, 0.72)],
	[Vector2(-0.62, 0.70), Vector2(-0.80, 0.0), Vector2(-0.55, -0.66), Vector2(0.10, -0.82), Vector2(0.70, -0.50), Vector2(0.80, 0.15),
			Vector2(0.42, 0.72), Vector2(-0.15, 0.50), Vector2(-0.10, -0.15)],
	[Vector2(-0.90, 0.10), Vector2(-0.45, 0.62), Vector2(0.25, 0.80), Vector2(0.80, 0.38), Vector2(0.72, -0.35), Vector2(0.15, -0.72),
			Vector2(-0.50, -0.62), Vector2(-0.52, -0.08), Vector2(0.20, 0.12)],
]


static func order(dice: RandomNumberGenerator) -> Array[RoadStretch]:
	var middle: Array[RoadStretch] = []
	for attempt in 200:
		middle = _shuffled(dice)
		if _is_varied(middle):
			break
	var out: Array[RoadStretch] = [RoadStretch.make(Kind.SLOT, T.length_slot, &"", &"start")]
	var stop := 0
	for i in middle.size():
		out.append(middle[i])
		# (a stop after every second stretch; a fourth, while something still asks for it, before the last)
		if stop < T.stops and (i % 2 == 1 or i == middle.size() - 1):
			stop += 1
			out.append(RoadStretch.make(Kind.SLOT, T.length_slot, &"", StringName("stop_%d" % stop)))
	out.append(RoadStretch.make(Kind.SLOT, T.length_slot, &"", &"buyer"))
	return out


static func _shuffled(dice: RandomNumberGenerator) -> Array[RoadStretch]:
	var bag: Array[RoadStretch] = [
		RoadStretch.make(Kind.FLATS, T.length_flats, &"stampede"), RoadStretch.make(Kind.FLATS, T.length_flats, &"dust_devil"),
		RoadStretch.make(Kind.HILLS, T.length_hills), RoadStretch.make(Kind.HILLS, T.length_hills * 0.8),
		RoadStretch.make(Kind.CANYON, T.length_canyon),
		RoadStretch.make(Kind.CLIMB, 0.0), RoadStretch.make(Kind.RAVINE, T.length_ravine, &"ravine"),
	]
	bag[3].paved = false
	bag[4].paved = false
	bag[5].paved = false
	var out: Array[RoadStretch] = []
	while not bag.is_empty():
		out.append(bag.pop_at(dice.randi_range(0, bag.size() - 1)))
	return out


## Never the same kind twice running, an easy start, and the events spread over the run.
static func _is_varied(list: Array[RoadStretch]) -> bool:
	if list[0].kind != Kind.HILLS or list[-1].kind == Kind.RAVINE:
		return false
	var last_event := -9
	for i in list.size():
		if i > 0 and list[i].kind == list[i - 1].kind:
			return false
		if list[i].event != &"":
			if i - last_event < 2:
				return false
			last_event = i
	return true


## The sweep to steer by: a point every 20 m or so, as long as the road.
static func sweep(dice: RandomNumberGenerator) -> PackedVector2Array:
	var turn := dice.randf() * TAU
	var flip := Vector2(1.0, -1.0 if dice.randf() < 0.5 else 1.0)
	var curve := Curve2D.new()
	var knots: Array[Vector2] = []
	for knot: Vector2 in SWEEPS[dice.randi_range(0, SWEEPS.size() - 1)]:
		var strayed := knot + Vector2(dice.randf_range(-0.05, 0.05), dice.randf_range(-0.05, 0.05))
		knots.append((strayed * flip).rotated(turn))
	for i in knots.size():
		var way := (knots[mini(i + 1, knots.size() - 1)] - knots[maxi(i - 1, 0)]) / 6.0
		curve.add_point(knots[i], -way, way)
	# (the road's bends and its climb use up about a fifth of it)
	var size := T.length_road * 0.86 / curve.get_baked_length()
	var sized := Curve2D.new()
	for i in knots.size():
		sized.add_point(curve.get_point_position(i) * size, curve.get_point_in(i) * size, curve.get_point_out(i) * size)
	sized.bake_interval = 20.0
	return sized.get_baked_points()
