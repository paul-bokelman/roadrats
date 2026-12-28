class_name RoadValley
## The valley a road runs in: how much room it has to each side, and what closes that side: a mesa wall, or a drop. Wide on
## the flats, a slot in the canyon, a ledge on the climb; and never so wide that two parts of the road share one floor.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const Kind := RoadStretch.Kind
const NARROWEST := 16.0


static func shape(road: Road, dice: RandomNumberGenerator) -> void:
	var count := road.points.size()
	for list: PackedFloat32Array in [road.room_left, road.room_right, road.rim_left, road.rim_right]:
		list.resize(count)
	var phase := dice.randf() * TAU
	for stretch: RoadStretch in road.stretches:
		var first := roundi(stretch.from / Road.STEP)
		var open_side := 0.0                  # (one of the hills looks out over a drop)
		if stretch.kind == Kind.HILLS and not stretch.paved:
			open_side = 1.0 if dice.randf() < 0.5 else -1.0
		for k in roundi(stretch.length / Road.STEP):
			var i := first + k
			if i >= count:
				break
			var along := k * Road.STEP
			var metres := i * Road.STEP
			var wave_left := 0.5 + 0.5 * sin(phase + metres * TAU / 610.0)
			var wave_right := 0.5 + 0.5 * sin(phase * 1.7 + 2.0 + metres * TAU / 470.0)
			var room := T.valley_hills
			match stretch.kind:
				Kind.FLATS: room = T.valley_flats
				Kind.SLOT: room = T.valley_slot
				Kind.RAVINE: room = T.valley_ravine
				Kind.CLIMB: room = Vector2(T.valley_climb, T.valley_climb)
			var left := lerpf(room.x, room.y, wave_left)
			var right := lerpf(room.x, room.y, wave_right)
			var high := lerpf(T.valley_wall.x, T.valley_wall.y, 0.5 + 0.5 * sin(phase * 0.6 + metres * TAU / 830.0))
			var rim_left := high
			var rim_right := high * (0.8 + 0.4 * wave_right)
			if stretch.kind == Kind.CANYON:
				var narrow := smoothstep(20.0, 110.0, minf(along, stretch.length - along))
				left = lerpf(left, T.canyon_width + 2.0, narrow)
				right = lerpf(right, T.canyon_width + 2.0, narrow)
				rim_left = maxf(rim_left * (1.0 - narrow), road.walls_left[i] * 1.1)
				rim_right = maxf(rim_right * (1.0 - narrow), road.walls_right[i] * 1.1)
			elif stretch.kind == Kind.CLIMB and road.walls_left[i] + road.walls_right[i] > 1.0:
				# the ledge: rock on one side, nothing on the other
				var wall_is_left := road.walls_left[i] > road.walls_right[i]
				var wall := maxf(road.walls_left[i], road.walls_right[i])
				if wall_is_left:
					left = T.canyon_width
					rim_left = maxf(wall, T.valley_wall.x)
					right = T.ledge_verge
					rim_right = -T.valley_drop
				else:
					right = T.canyon_width
					rim_right = maxf(wall, T.valley_wall.x)
					left = T.ledge_verge
					rim_left = -T.valley_drop
			elif open_side != 0.0 and along > stretch.length * 0.18 and along < stretch.length * 0.82:
				if open_side > 0.0:
					right = lerpf(26.0, 54.0, wave_right)
					rim_right = -T.valley_drop
				else:
					left = lerpf(26.0, 54.0, wave_left)
					rim_left = -T.valley_drop
			road.room_left[i] = left
			road.room_right[i] = right
			road.rim_left[i] = rim_left
			road.rim_right[i] = rim_right
	_keep_apart(road)
	road.room_left = _smoothed(road.room_left, road.rim_left)
	road.room_right = _smoothed(road.room_right, road.rim_right)
	_squeeze(road, dice)


## Where the rock comes to the road: about every 350 m a fin of rock runs out from the valley's wall to 12 m from the
## centre line, from one side, or from both (a gate), so that what was far off is suddenly beside the truck. Not at stops,
## events, the canyon or the climb, which have their own shape; never from a side that is a drop. Land raises them.
## road.squeezes says where: x metres, y the side (0 both, -1 left, 1 right), z how far the fin's nose is from the middle.
static func _squeeze(road: Road, dice: RandomNumberGenerator) -> void:
	var metres := dice.randf_range(200.0, 300.0)
	while metres < road.length - 200.0:
		var i := roundi(metres / Road.STEP)
		var free := road.kinds[i] in [Kind.FLATS, Kind.HILLS, Kind.RAVINE]
		for k: int in [i - 40, i + 40]:
			free = free and road.kinds[clampi(k, 0, road.points.size() - 1)] in [Kind.FLATS, Kind.HILLS, Kind.RAVINE]
		for event: RoadSlot in road.events:
			free = free and (metres < event.from - 70.0 or metres > event.to + 70.0)
		if not free:
			metres += 40.0
			continue
		var side := 0.0 if dice.randf() < 0.5 else (1.0 if dice.randf() < 0.5 else -1.0)
		if road.rim_left[i] < 0.0 or road.rim_right[i] < 0.0:
			side = 1.0 if road.rim_left[i] < 0.0 else -1.0       # (beside a drop only the wall can come nearer)
		road.squeezes.append(Vector3(metres, side, dice.randf_range(12.0, 15.0)))
		metres += dice.randf_range(300.0, 420.0)


## Rock stays standing between two parts of the road that don't follow on each other.
static func _keep_apart(road: Road) -> void:
	const EVERY := 6
	var count := road.points.size()
	var coarse := PackedVector2Array()
	for i in range(0, count, EVERY):
		coarse.append(Vector2(road.points[i].x, road.points[i].z))
	for a in coarse.size():
		var least := INF
		var a_climbs := road.kinds[a * EVERY] == Kind.CLIMB
		for b in coarse.size():
			var apart := absi(a - b) * EVERY * Road.STEP
			if apart > (900.0 if a_climbs or road.kinds[b * EVERY] == Kind.CLIMB else 420.0):
				least = minf(least, coarse[a].distance_squared_to(coarse[b]))
		if least == INF:
			continue
		var most := maxf((sqrt(least) - T.valley_between) * 0.5, NARROWEST)
		for i in range(a * EVERY, mini(a * EVERY + EVERY, count)):
			if road.rim_left[i] > 0.0:
				road.room_left[i] = minf(road.room_left[i], most)
			if road.rim_right[i] > 0.0:
				road.room_right[i] = minf(road.room_right[i], most)


## Evened out over 50 m, but not across the place where a wall becomes a drop.
static func _smoothed(rooms: PackedFloat32Array, rims: PackedFloat32Array) -> PackedFloat32Array:
	const HALF := 12
	var out := rooms.duplicate()
	for i in rooms.size():
		var sum := 0.0
		var weight := 0.0
		for k in range(maxi(i - HALF, 0), mini(i + HALF, rooms.size() - 1) + 1, 3):
			if signf(rims[k]) == signf(rims[i]):
				sum += rooms[k]
				weight += 1.0
		out[i] = sum / weight
	return out
