class_name RoadExtras
## What is added to a road once it fits: its troubles (bad road), and the places to find beside it with a track to each.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const Kind := RoadStretch.Kind
## What goes wrong where: by the kind of stretch.
const TROUBLES: Dictionary[Kind, Array] = {
	Kind.FLATS: [&"washboard", &"sand", &"ruts", &"washboard"],
	Kind.SLOT: [&"washboard", &"ruts"],
	Kind.HILLS: [&"washout", &"ruts", &"rocks", &"washboard"],
	Kind.CANYON: [&"rocks", &"washout", &"sand", &"ruts"],
	Kind.CLIMB: [&"rocks", &"washboard"],
	Kind.RAVINE: [&"ruts", &"washboard"],
}
const LENGTHS: Dictionary[StringName, Vector2] = {
	&"washboard": Vector2(60.0, 110.0), &"ruts": Vector2(50.0, 90.0), &"rocks": Vector2(34.0, 50.0), &"sand": Vector2(40.0, 70.0),
	&"washout": Vector2(24.0, 24.0),
}
const FIND_KINDS: Array[StringName] = [&"wreck", &"shack", &"camp"]


static func add(road: Road, dice: RandomNumberGenerator, pitches: Array[Vector2]) -> void:
	_add_troubles(road, dice, pitches)
	_add_finds(road, dice)


# --- Troubles ---

static func _add_troubles(road: Road, dice: RandomNumberGenerator, pitches: Array[Vector2]) -> void:
	var list: Array[RoadTrouble] = []
	for pitch: Vector2 in pitches:
		var loose := RoadTrouble.new()
		loose.kind = &"loose_climb"
		loose.from = snappedf(pitch.x, Road.STEP)
		loose.to = snappedf(pitch.y, Road.STEP)
		loose.hard = lerpf(0.35, 1.0, loose.from / road.length)
		loose.phase = dice.randf() * TAU
		list.append(loose)
	var metres := dice.randf_range(150.0, 230.0)
	var last := &""
	var tries := 0
	while metres < road.length - 170.0 and tries < 400:
		tries += 1
		var kinds: Array = TROUBLES[road.kind_at(metres)]
		var kind: StringName = kinds[dice.randi_range(0, kinds.size() - 1)]
		var long := snappedf(dice.randf_range(LENGTHS[kind].x, LENGTHS[kind].y), Road.STEP)
		var from := snappedf(metres, Road.STEP)
		if kind == last and dice.randf() < 0.75:
			continue                           # (rather something else than the same again)
		if not _is_free(road, list, from, from + long, kind):
			# (where an event is, a washboard is all the road may have: better that than a kilometre of nothing)
			if kind != &"washboard" and _is_free(road, list, from, from + 70.0, &"washboard"):
				kind = &"washboard"
				long = 70.0
			else:
				metres += 30.0
				continue
		var one := RoadTrouble.new()
		one.kind = kind
		one.from = from
		one.to = from + long
		one.hard = lerpf(0.35, 1.0, from / road.length)
		one.phase = dice.randf() * TAU
		match kind:
			&"washout": _washout(road, one, dice)
			&"rocks": _rocks(one, dice)
		list.append(one)
		last = kind
		metres = from + dice.randf_range(T.trouble_apart.x, T.trouble_apart.y)
	list.sort_custom(func(a: RoadTrouble, b: RoadTrouble) -> bool: return a.from < b.from)
	road._troubles = list
	# (trouble is where the tar has gone)
	for one: RoadTrouble in list:
		for i in range(maxi(roundi(one.from / Road.STEP) - 3, 0), mini(roundi(one.to / Road.STEP) + 4, road.points.size())):
			road.paved[i] = 0


## Not at a stop, on the bridge, in a hairpin, or on top of another.
static func _is_free(road: Road, list: Array[RoadTrouble], from: float, to: float, kind: StringName) -> bool:
	for stop: RoadSlot in road.stops:
		if from < stop.metres + 70.0 and to > stop.metres - 70.0:
			return false
	for event: RoadSlot in road.events:
		# (the herd and the dust devil can do with a washboard under them; the bridge with nothing)
		var margin := 70.0 if event.id == &"ravine" else 20.0
		if from < event.to + margin and to > event.from - margin and (event.id == &"ravine" or kind != &"washboard"):
			return false
	for one: RoadTrouble in list:
		if from < one.to + 90.0 and to > one.from - 90.0:
			return false
	for i in range(roundi(from / Road.STEP) - 7, roundi(to / Road.STEP) + 8):
		if i < 4 or i >= road.points.size():
			return false
		var bend := absf(wrapf(road.headings[i] - road.headings[i - 4], -PI, PI)) / (4.0 * Road.STEP)
		if bend > 1.0 / 30.0:                  # (a hairpin is trouble enough)
			return false
	return true


## A ditch across part of the road, or across all of it and well beyond on one side.
static func _washout(road: Road, one: RoadTrouble, dice: RandomNumberGenerator) -> void:
	one.at = (one.from + one.to) * 0.5
	one.gap = lerpf(T.trouble_gap.x, T.trouble_gap.y, one.hard) * dice.randf_range(0.85, 1.0)
	var side := 1.0 if dice.randf() < 0.5 else -1.0
	var whole := one.hard > 0.55 and dice.randf() < 0.6
	# (right across the road only where there is a way round it: open floor on that side, no drop, no canyon)
	var i := roundi(one.at / Road.STEP)
	var room := INF
	for k in range(maxi(i - 20, 0), mini(i + 21, road.points.size())):
		room = minf(room, (road.room_right[k] if side > 0.0 else road.room_left[k]) if (road.rim_right[k] if side > 0.0 else road.rim_left[k]) > 0.0 else 0.0)
	whole = whole and room > 36.0 and road.kinds[i] in [Kind.FLATS, Kind.HILLS]
	for squeeze: Vector3 in road.squeezes:
		whole = whole and absf(squeeze.x - one.at) > 60.0          # (a fin of rock would stand in the way round)
	var ends := 7.0 if whole else dice.randf_range(0.2, 1.0)
	one.across = Vector2(-40.0, ends) if side > 0.0 else Vector2(-ends, 40.0)
	var past := (ends + (3.4 if whole else 2.5)) * side
	var hold := 9.0 if whole else 13.0
	one.way = PackedVector2Array([Vector2(one.at - hold, past), Vector2(one.at + hold, past)])
	if whole:
		# others have gone round it before: their wheels show, and nothing stands in the way. A long way out and back:
		# the trailer has to follow (over 21 m it folded 42 degrees)
		one.ease = 33.0
		var track := PackedVector2Array()
		for step in 23:
			var metres := one.at - 44.0 + step * 4.0
			var at := road.at(metres) * Vector3(one.way_at(metres), 0.0, 0.0)
			track.append(Vector2(at.x, at.z))
		one.track = track


## Rocks fallen on the road, with a way to wind between them.
static func _rocks(one: RoadTrouble, dice: RandomNumberGenerator) -> void:
	var long := one.to - one.from
	var swing := dice.randf_range(1.5, 2.3) * (1.0 if dice.randf() < 0.5 else -1.0)
	var wave := dice.randf_range(26.0, 34.0)
	var metres := 6.0
	while metres < long - 5.0:
		var path := swing * sin((metres - 6.0) * TAU / wave)
		one.way.append(Vector2(one.from + metres, path))
		metres += 4.0
	var count := roundi(lerpf(9.0, 15.0, one.hard) * long / 40.0)
	for attempt in count * 12:
		if one.rocks.size() >= count:
			break
		var along := dice.randf_range(7.0, long - 7.0)
		var across := dice.randf_range(-4.6, 4.6)
		var size := dice.randf_range(0.36, 0.62 + 0.5 * one.hard)
		var path := swing * sin((along - 6.0) * TAU / wave)
		if absf(across - path) < 2.05 + size:
			continue
		var is_clear := true
		for rock: Vector3 in one.rocks:
			is_clear = is_clear and Vector2(rock.x - across, rock.y - one.from - along).length() > rock.z + size + 0.5
		if is_clear:
			one.rocks.append(Vector3(across, one.from + along, size))


# --- Finds ---

static func _add_finds(road: Road, dice: RandomNumberGenerator) -> void:
	var count := dice.randi_range(T.finds.x, T.finds.y)
	var from := 190.0
	var each := (road.length - 380.0) / count
	for n in count:
		for attempt in 60:
			var metres := snappedf(from + each * (n + dice.randf_range(0.08, 0.92)), Road.STEP)
			var side := 1.0 if dice.randf() < 0.5 else -1.0
			var off := dice.randf_range(20.0, 120.0)
			if _find(road, metres, side, off, dice):
				break
	# (where a part of the road had no room for one, another part gets two)
	for attempt in 400:
		if road._finds.size() >= T.finds.x:
			break
		var metres := snappedf(dice.randf_range(from, road.length - from), Road.STEP)
		if road._finds.all(func(find: RoadSlot) -> bool: return absf(find.metres - metres) > 170.0):
			_find(road, metres, 1.0 if dice.randf() < 0.5 else -1.0, dice.randf_range(20.0, 120.0), dice)
	road._finds.sort_custom(func(a: RoadSlot, b: RoadSlot) -> bool: return a.metres < b.metres)
	road.tracks.clear()
	for n in road._finds.size():
		road._finds[n].id = StringName("find_%d" % (n + 1))
		road.tracks.append(road._finds[n].track)
	for one: RoadTrouble in road.troubles():
		if not one.track.is_empty():
			road.tracks.append(one.track)


static func _find(road: Road, metres: float, side: float, off: float, dice: RandomNumberGenerator) -> bool:
	var i := roundi(metres / Road.STEP)
	var kind := road.kinds[i] as Kind
	var rims := road.rim_right if side > 0.0 else road.rim_left
	var rooms := road.room_right if side > 0.0 else road.room_left
	var half := T.find_pad * 0.5
	if kind in [Kind.CLIMB, Kind.RAVINE] or road.kinds[maxi(i - 30, 0)] == Kind.CLIMB or road.kinds[mini(i + 30, road.points.size() - 1)] == Kind.CLIMB:
		return false
	if kind == Kind.CANYON:
		off = minf(off, 44.0)                  # (an alcove in the wall)
	for stop: RoadSlot in road.stops:
		if absf(metres - stop.metres) < 110.0 and (side > 0.0 or absf(metres - stop.metres) < 40.0):
			return false
	for event: RoadSlot in road.events:
		if metres > event.from - 40.0 and metres < event.to + 40.0:
			return false
	for one: RoadTrouble in road.troubles():
		if one.kind == &"washout" and absf(metres - one.at) < 60.0:
			return false
	for squeeze: Vector3 in road.squeezes:
		if absf(metres - squeeze.x) < 80.0 and squeeze.y * side >= 0.0:
			return false
	# room for it: the bend must not bring the road round to it, and the valley's side is moved back if it has to be
	for k in range(maxi(i - 20, 0), mini(i + 21, road.points.size())):
		if rims[k] < 0.0:
			return false
	var place := road.at(metres)
	var out := Vector3(place.basis.x.x, 0.0, place.basis.x.z).normalized() * side
	var middle := place.origin + out * off
	for k in range(0, road.points.size(), 4):
		var away := Vector2(road.points[k].x - middle.x, road.points[k].z - middle.z).length()
		if away < minf(off - 2.0, 60.0) and absf(k * Road.STEP - metres) > 14.0:
			return false
		if absf(k * Road.STEP - metres) > 300.0 and away < off + half + T.valley_between:
			return false
	for k in range(maxi(i - 30, 0), mini(i + 31, road.points.size())):
		var share := 1.0 - smoothstep(24.0, 60.0, absf(k - i) * Road.STEP)
		rooms[k] = maxf(rooms[k], (off + half + 16.0) * share)
	var slot := RoadSlot.new()
	slot.id = StringName("find_%d" % (road._finds.size() + 1))
	slot.kind = FIND_KINDS[dice.randi_range(0, FIND_KINDS.size() - 1)]
	slot.metres = metres
	slot.from = metres - half
	slot.to = metres + half
	slot.size = Vector2(T.find_pad, T.find_pad)
	slot.place = Transform3D(Basis.looking_at(out), middle + Vector3.DOWN * Road.OVER_LAND)
	road._finds.append(slot)
	# its track: off the road a little before it, in a curve
	var lead := clampf(off * 0.8, 14.0, 40.0)
	var begins := road.at(metres - lead).origin
	var leaves := road.at(metres - lead)
	slot.side = side
	slot.junction_metres = metres - lead
	slot.junction = Transform3D(leaves.basis, leaves.origin + leaves.basis.x * side * 6.5)
	var bends := road.at(metres - lead * 0.25).origin + out * minf(off * 0.35, 12.0)
	var track := PackedVector2Array()
	for step in 13:
		var share := step / 12.0
		var at := begins.lerp(bends, share).lerp(bends.lerp(middle, share), share)
		track.append(Vector2(at.x, at.z))
	# and back onto the road a little after it, so that nobody has to turn a truck and trailer round out there
	var returns := road.at(minf(metres + lead, road.length - 4.0)).origin
	var bends_back := road.at(minf(metres + lead * 0.25, road.length - 4.0)).origin + out * minf(off * 0.35, 12.0)
	for step in range(1, 13):
		var share := step / 12.0
		var at := middle.lerp(bends_back, share).lerp(bends_back.lerp(returns, share), share)
		track.append(Vector2(at.x, at.z))
	slot.track = track
	road.tracks.append(track)
	return true
