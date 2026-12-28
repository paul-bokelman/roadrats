extends Node
## Moments of a run to listen to, for measuring the mix in the game itself (docs/SOUND.md):
##   tools/film.sh /abs/out.mp4 res://audio/wiring/sound_film.tscn --seconds=28 --moment=drive|rough|stop [--seed=1] [--music]
##   --moment=rough: from the truck's bed over the first washboard (--on=rocks|ruts|sand: that instead): parts work loose
##     and rattle, the hood goes, the statue knocks in its ropes, cracks, a rope lets go, a wheel goes, and he runs out of breath.
##   --day=0.95: the hour (0 midday, 0.6 golden hour, 0.9 dusk, 1 night), for the land's air.
##   --at=stampede|dust_devil|ravine|climb|canyon|hills: drive begins a little before that, not on the flats (--before=metres).
##   --from=bed: heard from the truck's bed, not from the driver's seat.
##   --moment=delivered|lost: the end, by the rules, with its board and photo.
##   --moment=leg: from one stop to the next, through the herd (about 150 s). --buses=/abs/folder: what each bus sent, as files.
##   --moment=warn_rope|warn_wheel|warn_cough|warn_breath: one warning before its disaster, heard from --ears=10 metres beside
##     the truck (keeping pace with it at --speed=8 m/s, its engine running): the ropes work loose and let go; a wheel wobbles
##     more and more and comes off; the tank runs nearly dry, it coughs and dies; somebody on the bed tires and is spent.
##   --moment=place --what=stop|<a stop's number>|find|<a find's kind or id> --ears=80: a place heard from that far, the truck's
##     engine off (--idles: on). --deaf: the same with the place silent, to measure against.
##   --marks=/abs/file.txt: every sound as it begins and every step of a moment, with its second, for measuring.
## It is seen and heard through the driver's eyes. With --music he turns the radio on after a while; without it, no music at all.

var _args: Dictionary[String, String] = {}
var _place: TripPlace
var _begun: Array[String] = []
var _known: Dictionary[StringName, float] = {}
var _marks: FileAccess = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	App.begin()
	App.game.next_seed = _args.get("seed", "1").to_int()
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	_place = App.game.here as TripPlace
	if _place.get_node_or_null("Sounds") == null:
		_place.add_child(SoundWiring.create(_place))
	if not _args.has("music"):
		AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	Audio.hero_started.connect(func(id: StringName) -> void: print("[sound] %s at %.1f" % [id, Audio._now]))
	if _args.has("buses"):
		_record_buses(_args["buses"])
	if _args.has("talks"):     # --talks: somebody beside the ears talks all the while, so what goes on and on makes way
		get_tree().process_frame.connect(func() -> void: Audio.room.voice_near(true))
	if _args.has("loops"):
		_tell_loops()
	if _args.has("marks"):
		_marks = FileAccess.open(_args["marks"], FileAccess.WRITE)
	if _args.has("day"):
		_set_day(_args["day"].to_float())
	await _seconds(2.0)                       # (until the cover is gone)
	if _args.has("music"):
		_radio_on()
	match _args.get("moment", "drive"):
		"drive": _drive(_where())
		"rough": await _rough()
		"stop": await _stop(1)
		"warn_rope": await _warn_rope()
		"warn_wheel": await _warn_wheel()
		"warn_cough": await _warn_cough()
		"warn_breath": await _warn_breath()
		"place": await _hear_place()
		"leg": await _leg()
		"delivered": await _end(true)
		"lost": await _end(false)


func _radio_on() -> void:
	await _seconds(8.0)
	var radio := _place.music.radio
	radio.hear(TruckRadio.Power.ON, radio.station, radio.turns, radio.on_dial, _place.players.me())


## Every loop that is heard, once in two seconds: with --loops.
func _tell_loops() -> void:
	while is_inside_tree():
		await _seconds(2.0)
		var line := ""
		for sound: SoundLoop in Audio._loops:
			if sound.is_alive() and sound.level > 0.01:
				line += " %s %.2f x%.2f" % [(sound.player.get(&"stream") as AudioStream).resource_path.get_file().get_basename(), sound.level, sound.pitch]
		print("[begun] ", ", ".join(_begun))
		_begun.clear()
		var sounds := _place.get_node("Sounds") as SoundWiring
		print("[loops] %.1f m/s, load %.2f, on %s, %d wheels hit, day %.2f:%s" % [_place.truck.forward_speed(), _place.truck.load, sounds.road._under_now, sounds.road.thumps, sounds.world.day, line])


## Every sound as it begins: with --loops.
func _process(_delta: float) -> void:
	if _place == null or not (_args.has("loops") or _marks != null):
		return
	for pool: SoundPool in [Audio._flat, Audio._world] as Array[SoundPool]:
		for id: StringName in pool._last_start:
			if pool._last_start[id] != _known.get(id, -1.0):
				_known[id] = pool._last_start[id]
				_begun.append("%s %.1f" % [id, _known[id]])
				_mark(id, _known[id])


func _mark(what: String, at := -1.0) -> void:
	if _marks != null:
		_marks.store_line("%.2f %s" % [at if at >= 0.0 else Audio._now, what])
		_marks.flush()


## The hour, for the air that has one and for the ears.
func _set_day(day: float) -> void:
	var air := _place.get_node_or_null("Air") as DesertAir
	(_place.get_node("Sounds") as SoundWiring).world._clock = func() -> float: return day
	while air != null and is_inside_tree():      # (the run sets the air's hour as it goes: the film's word is the last)
		air.day = day
		await get_tree().physics_frame


## Rough ground from the bed, and everything that works loose there. What the game does by itself is left to it; what the
## film cannot wait for is told here as the host would tell it.
func _rough() -> void:
	var road := _place.way.road
	var from := _first(RoadStretch.Kind.HILLS)
	for trouble: RoadTrouble in road.troubles():
		if trouble.kind == StringName(_args.get("on", "washboard")):
			from = trouble.from
			break
	_drive(from - (_args.get("before", "40") as String).to_float(), false)
	_stand_in_the_bed()
	var sounds := _place.get_node("Sounds") as SoundWiring
	var parts := _place.truck.parts
	await _seconds(4.0)
	for i in parts.parts.size():               # (a door, the hood, a wheel: looser and looser)
		if parts.parts[i].name in [&"door_l", &"hood", &"wheel_rl", &"tailgate"]:
			parts.shake(i, 0.4)
	await _seconds(4.0)
	for i in parts.parts.size():
		if parts.parts[i].name in [&"door_l", &"hood", &"wheel_rl", &"tailgate"]:
			parts.shake(i, 0.9)
	for lashing: Lashing in sounds.cargo.lashings:
		lashing.jolt(0.5)
		lashing.knock(0.4)
	await _seconds(1.5)
	for lashing: Lashing in sounds.cargo.lashings:
		lashing.knock(0.8)
	await _seconds(2.5)
	parts.lose(&"hood", _place.truck.velocity + Vector3(1.5, 3.0, 0.0))
	await _seconds(2.0)
	for lashing: Lashing in sounds.cargo.lashings:
		lashing.knock(1.0)
		if lashing.load is Statue:
			(lashing.load as Statue).crack(0.8)
		lashing.undo(0)
	await _seconds(2.5)
	parts.lose(&"wheel_rl", _place.truck.velocity + Vector3(-2.0, 1.0, 0.0))
	_place.players.me().strength = 0.2


# --- The warnings ----------------------------------------------------------------------------------------------------------

## The truck rolls along a quiet stretch with its engine running; the ears keep pace beside it, --ears metres to its left,
## level with the back of the bed: about that far from its engine, its rear wheel and the statue alike.
func _rolls_past() -> void:
	var road := _place.way.road
	var from := _where()
	var clear := 0.0
	for one: RoadStretch in road.stretches:    # (far from the dust devil, the herd and the stops: they would be all one hears)
		var nearest := INF
		for slot: RoadSlot in road.events + road.stops:
			nearest = minf(nearest, absf(slot.metres - one.from - 120.0))
		if one.kind == RoadStretch.Kind.FLATS and nearest > clear:
			clear = nearest
			from = one.from + 60.0
	var driver := _drive(from, false)
	driver.top = (_args.get("speed", "8") as String).to_float()
	_place.truck.set_off(_place.truck.global_basis.z * driver.top)
	_place.trailer.set_off(_place.truck.global_basis.z * driver.top)
	_stand_in_the_bed()
	_ears_at(_place.truck, Vector3((_args.get("ears", "10") as String).to_float(), 1.7, -3.0), Vector3(0.0, 1.2, -3.0))


func _ears_at(on: Node3D, at: Vector3, looks_at: Vector3) -> void:
	var ears := Camera3D.new()
	ears.name = "FilmEars"
	on.add_child(ears)
	ears.position = at
	ears.look_at(on.global_transform * looks_at)
	ears.make_current()


## Jolt after jolt the ropes work loose (the creak comes oftener and higher, each step is a slip), then one lets go.
func _warn_rope() -> void:
	_rolls_past()
	var cargo := (_place.get_node("Sounds") as SoundWiring).cargo
	await _seconds(3.0)
	for step in 6:
		for lashing: Lashing in cargo.lashings:
			lashing.jolt(0.11)
		_mark("step rope %d" % (step + 1))
		await _seconds(2.2)
	for lashing: Lashing in cargo.lashings:
		lashing.jolt(1.0)
	_mark("disaster rope")


## A rear wheel on the ears' side, looser and looser, then off.
func _warn_wheel() -> void:
	_rolls_past()
	var parts := _place.truck.parts
	var wheel := -1
	for i in parts.parts.size():
		if parts.parts[i].name in [&"wheel_rl", &"wheel_rr"] and parts.parts[i].position.x > 0.0:
			wheel = i
	await _seconds(3.0)
	for step in 5:
		parts.shake(wheel, 0.2 * (step + 1))
		_mark("step wheel %.1f" % (0.2 * (step + 1)))
		await _seconds(2.6)
	parts.lose(parts.parts[wheel].name, _place.truck.velocity + _place.truck.global_basis.x * 2.0 + Vector3.UP)
	_mark("disaster wheel")


## The tank nearly dry: it coughs for eleven seconds, then it is dry.
func _warn_cough() -> void:
	_rolls_past()
	await _seconds(4.0)
	_mark("step cough")
	for i in 44:                               # (eleven seconds of the last half litre)
		_place.run.truck.gas = 0.5
		_place.truck.set_coughs(true)
		await _seconds(0.25)
	_place.run.truck.gas = 0.0
	_place.truck.set_coughs(false)
	_place.truck.set_engine(false)
	_mark("disaster cough")


## Somebody on the bed tires, step by step, until his hands open. --ears=2: as the friend beside him hears it.
func _warn_breath() -> void:
	_rolls_past()
	var me := _place.players.me()
	await _seconds(2.0)
	for step in 9:
		me.tire(0.115)
		_mark("step breath %.2f" % me.strength)
		await _seconds(1.5)
	me.tire(1.0)
	_mark("disaster breath")


# --- The places -----------------------------------------------------------------------------------------------------------

## A stop or a find, heard from --ears metres off (80), the truck parked that far away with its engine off (--idles: running).
func _hear_place() -> void:
	var what: String = _args.get("what", "stop")
	var there := _place.stops[1].global_transform
	var sounds := _place.get_node("Sounds") as SoundWiring
	if what.is_valid_int():
		there = _place.stops[what.to_int()].global_transform
	elif what != "stop":
		for find: Find in _place.finds.all():
			if what == "find" or find.kind == StringName(what) or find.id == StringName(what):
				there = find.global_transform
				what = find.id
				break
	if _args.has("deaf"):                      # (the same without the place's own sounds: what to measure against)
		for part: PlaceSounds in (sounds.stops as Array) + [sounds.finds]:
			part.set_physics_process(false)
	var far := (_args.get("ears", "80") as String).to_float()
	var metres := _place.way.metres(there.origin)
	var off := 0.0                             # (along the road, towards the start, until it is that far)
	while _place.way.spot(metres - off).origin.distance_to(there.origin) < far and off < 400.0:
		off += 2.0
	_place.desert.prepare(there.origin)
	_place.put_rig(metres - off)
	_place.truck.handbrake_on = true
	_place.truck.set_engine(_args.has("idles"))
	var me := _place.players.me()
	me.global_position = _place.truck.global_transform * Vector3(3.0, 0.2, 1.0)
	_ears_at(_place.truck, Vector3(3.0, 1.7, 1.0), _place.truck.global_transform.affine_inverse() * (there.origin + Vector3.UP * 2.0))
	var ids: Array[StringName] = []
	for find: Find in _place.finds.all():
		ids.append(find.id)
	_mark("place %s at %.0f m; stops %s; finds %s" % [what, ears().distance_to(there.origin), sounds.stops.map(func(stop: StopSounds) -> StringName: return stop._kind), ids])


func ears() -> Vector3:
	return get_viewport().get_camera_3d().global_position


func _where() -> float:
	var road := _place.way.road
	var before := (_args.get("before", "150") as String).to_float()
	match _args.get("at", ""):
		"stampede", "dust_devil", "ravine": return road.slot(StringName(_args["at"])).metres - before
		"climb": return _first(RoadStretch.Kind.CLIMB) - before
		"canyon": return _first(RoadStretch.Kind.CANYON) - before
		"hills": return _first(RoadStretch.Kind.HILLS) - before
	for one: RoadStretch in road.stretches:
		if one.kind == RoadStretch.Kind.FLATS and one.paved:
			return one.from + 60.0
	return 100.0


func _first(kind: RoadStretch.Kind) -> float:
	for one: RoadStretch in _place.way.road.stretches:
		if one.kind == kind:
			return one.from
	return 300.0


func _drive(from: float, sits := true) -> RoadDriver:
	if sits and _args.get("from", "seat") == "seat":
		_sit()
	var driver := RoadDriver.new()
	add_child(driver)
	_place.desert.prepare(_place.way.road.at(from).origin)
	driver.top = 17.0
	driver.setup(_place.truck, _place.trailer, _place.way.road, from)
	_place.truck.handbrake_on = false
	_place.truck.set_off(_place.truck.global_basis.z * 12.0)
	_place.trailer.set_off(_place.truck.global_basis.z * 12.0)
	_fill_up()
	if _args.get("from", "") == "bed":
		_stand_in_the_bed()
	return driver


## The rules think it drove here.
func _fill_up() -> void:
	for i in 6:
		await _seconds(0.25)
		_place.run.truck.gas = 80.0


## Looking back over the trailer, as everybody there does.
func _stand_in_the_bed() -> void:
	var me := _place.players.me()
	me.put_on(_place.truck, Transform3D(Basis(Vector3.UP, 0.0), Vector3(0.0, _place.truck.deck_height + 0.05, -1.8)))
	me.yaw = 0.0
	me.pitch = -0.1


## The whole way between two stops, the one with the herd, and in at the second.
func _leg() -> void:
	var metres := _place.way.road.slot(&"stampede").metres
	var next := 1
	while _place.run.route.stops[next].metres < metres:
		next += 1
	var driver := _drive(_place.run.route.stops[next - 1].metres + 80.0)
	while driver.along < _place.run.route.stops[next].metres - 60.0:
		await get_tree().physics_frame
	driver.queue_free()
	await _stop(next)


## The last metres, or the truck gone for good.
func _end(well: bool) -> void:
	_sit()
	_place.put_rig(_place.run.route.buyer().metres - (6.0 if well else 300.0))
	_place.truck.handbrake_on = true
	await _seconds(2.0)
	if not well:
		_place.run.truck_in_ravine()


## Everything a bus sends on, written down until the end: for finding out what hides what.
func _record_buses(folder: String) -> void:
	for i in AudioServer.bus_count:
		var recorder := AudioEffectRecord.new()
		recorder.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(i, recorder)
		recorder.set_recording_active(true)
		var bus := AudioServer.get_bus_name(i)
		tree_exiting.connect(func() -> void: recorder.get_recording().save_to_wav(folder.path_join(bus + ".wav")))


func _stop(number: int) -> void:
	_sit()
	var stop := _place.stops[number]
	_place.desert.prepare(stop.global_position)
	var driver := RigDriver.new()
	add_child(driver)
	driver.waits = 60.0
	driver.setup(_place.truck, _place.trailer, stop)
	while driver.leg != RigDriver.Leg.PARKED:
		await get_tree().physics_frame
	await _seconds(1.0)
	_place.truck.set_engine(false)


func _sit() -> void:
	var me := _place.players.me()
	if me.seat == null:
		(_place.truck.seats._seats[0] as Seat).door.use(me)
	me.pitch = -0.06


func _seconds(many: float) -> void:
	for i in roundi(many * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
