class_name PartsSounds
extends SoundPart
## What can come off a Ride (RideParts): each part rattles as loose as it is, the louder the rougher the going, so that one
## hears what is about to go; it tears off, lands as what it is made of, and goes back on with a clunk. A corner with no
## wheel drags, and the wheel rolls away.

const RATTLES: Dictionary[StringName, StringName] = {       ## how a part's name begins -> its rattle
	&"wheel": &"rattle_wheel", &"trailer_wheel": &"rattle_wheel", &"door": &"rattle_door", &"hood": &"rattle_hood",
	&"tailgate": &"rattle_tailgate", &"bumper": &"rattle_bumper",
}
const LANDS: Dictionary[StringName, StringName] = {         ## the same -> what it sounds like where it lands
	&"wheel": &"wheel_bounce", &"trailer_wheel": &"wheel_bounce", &"tailgate": &"part_wood",
}
const HARD: Array[StringName] = [&"metal_hard", &"wood_hard", &"metal_soft", &"wood_soft"]   ## a Thing's own knocks that a part answers for

var loose: Dictionary[RidePart, SoundLoop] = {}     ## the parts that rattle now

var _ride_of: Dictionary[RidePart, Ride] = {}
var _drags: Dictionary[RidePart, SoundLoop] = {}    ## corners with no wheel
var _rolls: Dictionary[Thing, SoundLoop] = {}       ## wheels on their own way


func setup(rides: Array[Ride]) -> void:
	for ride: Ride in rides:
		if ride == null or ride.parts == null:
			continue
		for part: RidePart in ride.parts.parts:
			_ride_of[part] = ride
		ride.parts.rattles.connect(_on_rattles.bind(ride))
		ride.parts.lost.connect(_on_lost.bind(ride))
		ride.parts.fitted.connect(_on_fitted.bind(ride))
		for part: RidePart in ride.parts.parts:            # (whoever joins late hears it as it is)
			if not part.is_on:
				_drag(part)
			elif part.loose > 0.0:
				_on_rattles(part.name, part.loose, ride)
	for id: StringName in HARD:
		Audio.answer(id, _knock.bind(id))


func _exit_tree() -> void:
	for id: StringName in HARD:
		Audio.answer(id, Callable())


static func family(id: StringName) -> StringName:
	for begins: StringName in RATTLES:
		if String(id).begins_with(begins):
			return begins
	return &""


func _on_rattles(id: StringName, amount: float, ride: Ride) -> void:
	var part := ride.parts.find(id)
	if part == null:
		return
	if amount <= 0.0:
		_tight(part)
	elif not loose.has(part):
		# (on the Bed: it goes on and on, it is the truck's own, and it makes way for a voice)
		loose[part] = Audio.loop(RATTLES.get(family(id), &"rattle_door"), part, 0.0, &"Bed")
		loose[part].spread(T.spread)
		_shake(part, ride, 0.0)


func _tight(part: RidePart) -> void:
	if loose.has(part):
		loose[part].end(0.3)
		loose.erase(part)


func _on_lost(id: StringName, ride: Ride) -> void:
	var part := ride.parts.find(id)
	if part == null:
		return
	_tight(part)
	var at := part.global_position
	Audio.play(&"part_tear", at)
	if not part.wheels.is_empty():
		Audio.play(&"wheel_off", at)
		_drag(part)
		after(0.1, _follow_wheel.bind(part.kind, at))


func _on_fitted(id: StringName, ride: Ride) -> void:
	var part := ride.parts.find(id)
	if part == null:
		return
	Audio.play(&"wheel_fit" if not part.wheels.is_empty() else &"part_fit", part.global_position)
	if _drags.has(part):
		_drags[part].end(0.2)
		_drags.erase(part)


func _drag(part: RidePart) -> void:
	if not part.wheels.is_empty() and not _drags.has(part):
		_drags[part] = Audio.loop(&"axle_drag", part, 0.0, &"Bed")
		_drags[part].spread(T.spread)


## The wheel that has just come off, as a Thing: it is heard rolling until it lies still.
func _follow_wheel(kind: StringName, from: Vector3) -> void:
	var nearest: Thing = null
	for thing: Thing in Thing.all:
		if thing.def.id == kind and not _rolls.has(thing) and (nearest == null or thing.global_position.distance_squared_to(from) < nearest.global_position.distance_squared_to(from)):
			nearest = thing
	if nearest != null and nearest.global_position.distance_to(from) < 6.0:
		_rolls[nearest] = Audio.loop(&"wheel_roll", nearest)


## A part that lies about and hits something sounds like that part, not like any piece of iron.
func _knock(at: Variant, volume: float, id: StringName) -> void:
	if at == null:
		Audio.play(id, at, volume)
		return
	var where := at as Vector3
	for thing: Thing in Thing.all:
		if String(thing.def.id).begins_with("part_") and thing.global_position.distance_squared_to(where) < 2.25:
			Audio.play(LANDS.get(family(StringName(String(thing.def.id).trim_prefix("part_"))), &"part_clang"), where, volume)
			return
	Audio.play(id, where, volume)


func look(_delta: float) -> void:
	for part: RidePart in loose:
		_shake(part, _ride_of[part], LOOKS_EVERY)
	for part: RidePart in _drags:
		var fast := _ride_of[part].velocity.length()
		_drags[part].pitch = 0.8 + 0.3 * minf(fast / T.made_at, 1.5)
		_drags[part].to(clampf(fast / T.drags_full, 0.0, 1.0) * T.drag if fast > 0.3 else 0.0, LOOKS_EVERY)
	for thing: Thing in _rolls.keys():
		var fast := thing.solid.linear_velocity.length() if is_instance_valid(thing) and thing.held_by == null else 0.0
		if fast < 0.25:
			_rolls[thing].end(0.4)
			_rolls.erase(thing)
			continue
		_rolls[thing].pitch = 0.7 + 0.5 * minf(fast / 8.0, 1.2)
		_rolls[thing].to(clampf(fast / 6.0, 0.2, 1.2), LOOKS_EVERY)


## As loose as it is, as rough as the going is: standing with the engine off it is still.
func _shake(part: RidePart, ride: Ride, seconds: float) -> void:
	loose[part].pitch = lerpf(T.rattle_pitch.x, T.rattle_pitch.y, part.loose)
	loose[part].to(level_of(part.loose, ride.velocity.length(), ride.felt.length()), seconds)


## How loud a part rattles: how loose it is (0 to 1), how fast its Ride goes, how hard the deck is pushed about (Ride.felt).
static func level_of(looseness: float, speed: float, felt: float) -> float:
	var going := clampf(speed / T.rattles_full, 0.0, 1.0) + felt * T.rattles_felt
	return pow(looseness, T.rattles_curve) * minf(going, 1.2) * T.rattle
