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
## It is seen and heard through the driver's eyes. With --music he turns the radio on after a while; without it, no music at all.

var _args: Dictionary[String, String] = {}
var _place: TripPlace
var _begun: Array[String] = []
var _known: Dictionary[StringName, float] = {}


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
	if _args.has("loops"):
		_tell_loops()
	if _args.has("day"):
		_set_day(_args["day"].to_float())
	await _seconds(2.0)                       # (until the cover is gone)
	if _args.has("music"):
		_radio_on()
	match _args.get("moment", "drive"):
		"drive": _drive(_where())
		"rough": await _rough()
		"stop": await _stop(1)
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
	if _place == null or not _args.has("loops"):
		return
	for pool: SoundPool in [Audio._flat, Audio._world] as Array[SoundPool]:
		for id: StringName in pool._last_start:
			if pool._last_start[id] != _known.get(id, -1.0):
				_known[id] = pool._last_start[id]
				_begun.append("%s %.1f" % [id, _known[id]])


## Until the place has the statue itself: one on the trailer with two ropes over it, and the crate out of its way.
func _bring_the_statue() -> void:
	_place.cargo.put_on(_place.truck, Transform3D(Basis.IDENTITY, Vector3(0.0, _place.truck.deck_height, 0.8)))
	var statue := (load("res://cargo/statue.tscn") as PackedScene).instantiate() as Statue
	statue.name = "Statue"
	_place.add_child(statue)
	var cargo := Cargo.new()
	cargo.name = "FilmCargo"
	_place.add_child(cargo)
	cargo.setup(null, statue, _place.trailer)
	cargo.place_roped(2)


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
	if sounds.cargo.lashings.is_empty():
		_bring_the_statue()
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
