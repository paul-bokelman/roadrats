class_name SceneryPlanRock
extends SceneryPlanRoom
## The rock of `SceneryPlan`: outcrops along a canyon and between a climb's legs, the lining of a cut, buttes before and
## beyond the valley's sides, what stands in the open middle, and the feet and edges of the valley's sides.

# --- Rock walls ---

## Outcrops at the foot of a canyon's sides: two or three pieces in three sizes, one clearly the tallest, and bare cliff
## between one outcrop and the next (a row of blocks all of one size reads as a fence).
func _walls() -> void:
	for side: float in [-1.0, 1.0]:
		var i := 0
		var left := 0
		var pieces := 0
		while i < road.points.size():
			var wall := road.walls_right[i] if side > 0.0 else road.walls_left[i]
			if wall < 5.0:
				i += 3
				continue
			if left == 0:
				left = _dice.randi_range(2, 3)
				pieces = left
				i += roundi(_dice.randf_range(OUTCROPS_APART.x, OUTCROPS_APART.y) / Road.STEP)
				continue
			var share: float = OUTCROP[pieces - left]
			left -= 1
			var here := _beside(i, side * T.canyon_width)
			var foot := land.wall_foot(here.x, here.z)
			var size := clampf(wall / T.canyon_height, 0.35, 1.0) * _dice.randf_range(1.0, 1.2) * share
			_wall_piece(i, side, foot + 3.2 * size, foot - 2.0, size)
			if wall > T.canyon_height * 0.6 and share > 1.0:
				_wall_piece(i + 2, side, foot + 12.5, foot + 7.5, size * 0.8)
			i += roundi(_dice.randf_range(9.0, 11.5) * size / Road.STEP)


func _wall_piece(i: int, side: float, out: float, foot: float, size: float) -> void:
	var at := _beside(i, side * out)
	var base := _beside(i, side * foot)
	at.y = land.height(base.x, base.z) - 0.6
	_wall(at, _facing_road(i, side) + _dice.randf_range(-0.2, 0.2), size)


## Between two legs of the climb the ground is a cliff: rock on it from foot to top, seen from the lower one.
func _climb_walls() -> void:
	const FIRST := 8.0
	const APART := 3.0
	var last: Dictionary[float, Vector3] = {-1.0: Vector3.INF, 1.0: Vector3.INF}
	for i in range(0, road.points.size(), 3):
		if road.kinds[i] != Kind.CLIMB or road.walls_left[i] + road.walls_right[i] > 3.0:
			continue
		for side: float in [-1.0, 1.0]:
			var heights := PackedFloat32Array()
			for k in 14:
				heights.append(_on_land(i, side * (FIRST + k * APART)).y)
			var steepest := 0
			for k in 13:
				if heights[k + 1] - heights[k] > heights[steepest + 1] - heights[steepest]:
					steepest = k
			if heights[steepest + 1] - heights[steepest] < 1.3:
				continue
			var foot := steepest
			while foot > 0 and heights[foot] - heights[foot - 1] > 0.8:
				foot -= 1
			var top := steepest + 1
			while top < 13 and heights[top + 1] - heights[top] > 0.8:
				top += 1
			var tall := heights[top] - heights[foot]
			if tall < 5.0:
				continue
			var fall := Fall.new()
			fall.beside = road.at(i * Road.STEP)
			fall.side = side
			fall.foot = Vector2(FIRST + foot * APART, heights[foot])
			fall.top = Vector2(FIRST + top * APART, heights[top])
			falls.append(fall)
			# (its front stands where the ground begins to rise, so that no sand shows under it)
			# (as outcrops, not as a fence: runs of rock in three sizes with the bare cliff showing between them)
			if sin(i * Road.STEP * 0.07 + _phase * 5.0 + side) < -0.15:
				continue
			var size := clampf((tall + 1.6) / WALL_HEIGHT, 0.4, 1.35) * OUTCROP[(i / 3) % 3] / OUTCROP[1]
			var at := _beside(i, side * (fall.foot.x + 1.0 + 5.0 * size))
			at.y = heights[foot] - 1.2
			if at.distance_to(last[side]) < 8.0 * size:
				continue
			var turn := _facing_road(i, side) + _dice.randf_range(-0.2, 0.2)
			for attempt in 4:
				if _wall(at, turn, size):
					last[side] = at
					break
				at += (at - road.points[i]).normalized() * Vector3(1.2, 0.0, 1.2)


## A cut's edges, two rows of rock down from the rim.
func _rims(gash: Gash) -> void:
	for side: float in [-1.0, 1.0]:
		for i in range(1, gash.points.size() - 1):
			if gash.halves[i] < 7.0:
				continue
			var along := (gash.points[i + 1] - gash.points[i - 1]).normalized()
			var out := Vector2(-along.y, along.x) * side
			var edge := gash.points[i] + out * (gash.halves[i] + 9.0)
			var rim := land.height(edge.x, edge.y)
			var size := _dice.randf_range(1.12, 1.35)
			for row in 3:
				var at := gash.points[i] + out * (gash.halves[i] + 2.4 - row * 2.6)
				var place := Vector3(at.x, rim - (row + 1) * WALL_HEIGHT * size + _dice.randf_range(-1.6, -0.4), at.y)
				if row > 0 or road.distance(place) > 5.0 + 9.0 * size or road.distance(place) > 5.6 + 5.6 * size:
					_put(_one_of(WALLS), place, atan2(-out.x, -out.y) + _dice.randf_range(-0.2, 0.2), size)
					_take(place, 7.0 * size)


# --- Far off, and before the valley's sides ---

## Small buttes standing before the wall where the valley is wide: the middle distance.
func _side_buttes() -> void:
	for i in range(30, road.points.size() - 30, 40):
		for side: float in [-1.0, 1.0]:
			var room := _side_room(i, side)
			if room < 130.0 or _side_rim(i, side) < 0.0 or _dice.randf() > S.side_buttes or road.kinds[i] in [Kind.CANYON, Kind.CLIMB]:
				continue
			var kind := _one_of(BUTTES)
			var size := _dice.randf_range(0.26, 0.42)
			var reach: float = GIANTS[kind] * size
			var at := _beside(i, side * (room - reach * 0.8 - _dice.randf_range(0.0, 24.0)))
			if not _is_free(at, reach, true, reach + 34.0) or _steepness(at, reach * 0.6) > reach * 0.4:
				continue
			at.y = _lowest_round(at, reach * 0.7) - 1.0
			giants.append(_thing(kind, at, _dice.randf() * TAU, size))
			_take(at, reach)


## Buttes and mesas beyond the valley's sides: what the horizon is made of.
func _far_giants() -> void:
	var kinds: Array[StringName] = []
	kinds.assign(GIANTS.keys())
	var made := 0
	for attempt in 300:
		if made >= S.far_giants:
			break
		var kind := _one_of(kinds)
		var size := _dice.randf_range(0.7, 1.3)
		var foot: float = GIANTS[kind] * size
		var i := _dice.randi_range(0, road.points.size() - 1)
		var side := 1.0 if _dice.randf() < 0.5 else -1.0
		var at := _beside(i, side * (_side_room(i, side) + foot + _dice.randf_range(S.far_out.x, S.far_out.y)))
		var j := _index(road.nearest(at))
		var off := Vector2(at.x - road.points[j].x, at.z - road.points[j].z).length()
		if off < _side_room(j, signf((at - road.points[j]).dot(_right(j)))) + foot * 0.85 + 20.0 or _is_filled(at, foot + 60.0):
			continue
		if road.gashes.any(func(gash: Gash) -> bool: return gash.outside(Vector2(at.x, at.z)) < foot + 20.0):
			continue
		at.y = _lowest_round(at, foot * 0.8) - 3.0
		giants.append(_thing(kind, at, _dice.randf() * TAU, size))
		_take(at, foot)
		made += 1


# --- The open middle ---

## Between the road's edge and the valley's side: now and then one thing worth walking to, with nothing round it.
func _middle() -> void:
	var step := maxi(roundi(S.middle_apart / Road.STEP), 1)
	for i in range(step, road.points.size() - step, step):
		for side: float in [-1.0, 1.0]:
			var room := _side_room(i, side) - (20.0 if _side_rim(i, side) > 0.0 else 12.0)
			if room < S.middle_from + 6.0 or _dice.randf() > S.middle_chance:
				continue
			_sight(_beside(i + _dice.randi_range(-8, 8), side * _dice.randf_range(S.middle_from, room)), _flora(i * Road.STEP), road.points[i])


## One thing to look at, facing `seat`.
func _sight(at: Vector3, flora: Flora, seat: Vector3) -> void:
	var towards := seat - at
	var facing := atan2(towards.x, towards.z)
	var roll := _dice.randf()
	if flora == Flora.STONE or roll < 0.34:
		var kind: StringName = [&"hoodoo_a", &"hoodoo_c", &"hoodoo_b", &"spire_a", &"spire_b", &"spire_c", &"balanced_a", &"arch_a", &"stack_a",
				&"talus_b", &"slab_b"][_dice.randi_range(0, 10)]
		var tall := kind.begins_with("spire")
		var rock := _stand(kind, at, _dice.randf_range(0.55, 1.0) if tall else _dice.randf_range(1.1, 2.3), 16.0, facing + _dice.randf_range(-0.5, 0.5))
		if rock != null and _dice.randf() < 0.6:
			_stand(_one_of(BOULDERS), at + _aside((REACH.get(kind, 2.0) as float) * 2.4 + 2.0), _dice.randf_range(0.7, 1.5), 9.0)
	elif roll < 0.42 and _rare(&"windmill", 1):
		_stand(&"windmill", at, 1.0, 20.0, facing)
		for k in 5:
			_stand(&"fence_run" if k != 3 else &"fence_broken", at + Basis(Vector3.UP, facing) * Vector3(-18.0 + k * 9.0, 0.0, -7.0), 1.0, 9.0, facing)
	elif roll < 0.48 and _rare(&"water_tower", 1):
		_stand(&"water_tower", at, 1.15, 20.0, facing)
		_stand(&"oil_drums", at + _aside(5.0), 1.0, 9.0)
	elif roll < 0.55 and _rare(&"wreck", 2):
		_stand(&"wreck", at, 1.0, 12.0, facing + PI * 0.5 + _dice.randf_range(-0.5, 0.5))
		_stand(&"tyre", at + _aside(3.2), 1.0, 9.0)
	else:
		# a grove: a dozen of what grows here, big and small, close together
		for one in _dice.randi_range(5, 10):
			_stand(_one_of_flora(TALL, flora), at + _aside(_dice.randf_range(0.0, 13.0)), _dice.randf_range(0.7, 1.55), 9.0)
	for one in 2:
		_clump(at + _aside(_dice.randf_range(3.0, 9.0)), flora, 0.8)


# --- The feet of the valley's sides ---

## Fallen rock where a wall meets the floor: heaps, plates and boulders, and the biggest plants.
func _wall_feet() -> void:
	var step := maxi(roundi(S.side_apart / Road.STEP), 1)
	for i in range(step, road.points.size() - step, step):
		for side: float in [-1.0, 1.0]:
			var room := _side_room(i, side)
			if _side_rim(i, side) <= 0.0 or room < 15.0 or _dice.randf() > S.side_chance:
				continue
			var at := _beside(i, side * (room - _dice.randf_range(1.0, 9.0)))
			var kind: StringName = [&"talus_a", &"talus_b", &"boulder_a", &"boulder_c", &"boulder_d", &"slab_a", &"slab_b", &"stack_b", &"talus_a",
					&"boulder_c"][_dice.randi_range(0, 9)]
			_stand(kind, at, _dice.randf_range(0.8, 1.9), 9.5, NAN, i)
			if _dice.randf() < 0.4:
				_clump(at + _aside(_dice.randf_range(4.0, 9.0)), _flora(i * Road.STEP), 0.8, i)
			if _dice.randf() < 0.3:                # (the biggest plants grow here, where the rain runs off the wall)
				_stand(_one_of_flora(TALL, _flora(i * Road.STEP)), at + _aside(_dice.randf_range(4.0, 10.0)), _dice.randf_range(1.4, 2.0), S.edge_solid, NAN, i)


## Where the valley's side is a drop: a fence along its edge, or posts where there is no room for one.
func _drop_edges() -> void:
	const FENCE := 9.0
	var step := maxi(roundi(FENCE / Road.STEP), 1)
	for i in range(step, road.points.size() - step, step):
		for side: float in [-1.0, 1.0]:
			var out := _side_room(i, side) - 3.2
			if _side_rim(i, side) >= 0.0 or _side_rim(i - step, side) >= 0.0 or _side_rim(i + step, side) >= 0.0:
				continue
			if out > 9.0:
				if _dice.randf() < 0.9:
					_stand(&"fence_run" if _dice.randf() < 0.8 else &"fence_broken", _on_land(i, side * out), 1.0, 7.0, road.headings[i] + PI * 0.5)
			elif out > 5.3 and i % (step * 2) == 0:
				var post := _stand(&"edge_post", _on_land(i, side * maxf(out, 6.0)), 1.0, 5.6, road.headings[i])
				if post != null:
					post.place.basis = post.place.basis * Basis(Vector3.BACK, _dice.randf_range(-0.14, 0.14))
