class_name TruckSounds
extends SoundPart
## The truck: an old engine with a voice (it strains under load, bangs out of the exhaust when the foot comes off after a
## hard pull, stumbles when the tank is nearly dry), its brakes and handbrake, what the load does on its bed, and a crash.
## The engine is in front of the driver; what comes out of the pipe (the same firing, and the burble with the foot off) is
## under whoever rides the bed.

var revs := EngineRevs.new(T)

var _truck: Truck
var _engine: SoundBlend
var _exhaust: SoundBlend                   ## the same loops in step with it, at the pipe's end, near only
var _coast: SoundLoop
var _speed := 0.0
var _slows := 0.0                          ## metres per second per second
var _squealed := false
var _ran := 0.0                            ## seconds it has driven since the engine started
var _horn: SoundLoop
var _honks := false
var _rests := false                       ## parked for the start menu: whatever the rules say, nobody has started it yet
var _was_driven := false
var _left := 0.0                           ## seconds it has stood since with nobody at the wheel
var _is_off := false                       ## so he took the key out. (The rules know nothing of it: whoever takes the wheel just drives)
var _try_in := 0.0
var _hunt := FastNoiseLite.new()
var _time := randf() * 100.0
var _front := Vector3(0.0, 1.0, 1.9)
var _pipe := Vector3(0.7, 0.4, -3.4)       ## where the exhaust ends
var _pulled := 0.0                         ## seconds it has pulled hard
var _bang_in := 0.0                        ## seconds until it may backfire again
var _dips := 0.0                           ## seconds the engine still stumbles


func setup(truck: Truck) -> void:
	_truck = truck
	var place := Node3D.new()
	place.name = "EngineSound"
	place.position = _front
	truck.add_child(place)
	var fires: Dictionary[StringName, float] = {&"engine_idle": 33.0, &"engine_low": 70.0, &"engine_mid": 105.0, &"engine_high": 140.0}
	_engine = Audio.blend(fires, place)
	var end := truck.find_child("exhaust", true, false) as Node3D
	if end != null:
		_pipe = truck.global_transform.affine_inverse() * end.global_position
	var pipe := Node3D.new()
	pipe.name = "PipeSound"
	pipe.position = _pipe
	truck.add_child(pipe)
	_exhaust = Audio.blend(fires, pipe)
	for i in _exhaust.loops.size():
		_exhaust.loops[i].twin = _engine.loops[i]
		_engine.loops[i].twin = _exhaust.loops[i]
		_exhaust.loops[i].near(T.pipe_near)
	_coast = Audio.loop(&"engine_coast", pipe, 0.0, &"Bed")
	_horn = Audio.loop(&"horn", place)
	truck.coughed.connect(func() -> void:
		if _runs():
			coughs())
	truck.crashed.connect(_on_crashed)
	truck.engine_turned.connect(_turned)
	truck.horn.connect(_on_horn)
	truck.handbrake_pulled.connect(func(on: bool) -> void: Audio.play(&"handbrake_on" if on else &"handbrake_off", at_engine()))
	for door: RideDoor in truck.doors:
		door.swung.connect(func(open: bool) -> void: Audio.play(&"truck_door_open" if open else &"truck_door_close", door.global_position))


func at_engine() -> Vector3:
	return _truck.global_transform * _front


func _process(delta: float) -> void:
	if _truck == null or delta <= 0.0:
		return
	var speed := _truck.forward_speed()
	_slows = lerpf(_slows, (absf(_speed) - absf(speed)) / delta, 1.0 - exp(-8.0 * delta))
	_speed = speed
	var on := _runs()
	var pedal := _truck.load > 0.0 or _slows < _truck.tuning.engine_brake * 0.4 and absf(speed) > _truck.tuning.top_speed * 0.6
	revs.step(delta, speed, _truck.load, pedal and on, _truck.tuning.top_speed)
	if revs.changed and on:
		var grinds := revs.up and _truck.load > 0.7 and randf() < T.grinds
		Audio.play(&"gear_grind" if grinds else &"gear_shift", at_engine())
	var level := lerpf(T.outside, 1.0, Audio.room.cab) * _truck.engine_loud() if on else 0.0     # (louder with no hood over it)
	_dips -= delta
	if _dips > 0.0:
		level *= T.cough_dip
	var pulling := lerpf(T.unloaded, T.strained, pow(revs.pull, 1.4))
	var idles := clampf(inverse_lerp(T.gears[0] * 2.6, T.idle_hz, revs.hz), 0.0, 1.0)
	_time += delta
	var hz := revs.hz * (1.0 + T.hunts * _hunt.get_noise_1d(_time * 40.0))
	_engine.to(hz, level * lerpf(pulling, 1.0, idles) * T.front, 0.06 if on else 0.35)
	_exhaust.to(hz, level * lerpf(pulling, 1.0, idles) * T.pipe, 0.06 if on else 0.35)
	_coast.pitch = hz / 85.0
	_coast.to(level * sqrt(1.0 - revs.pull) * smoothstep(T.coast_from.x, T.coast_from.y, revs.hz), 0.06)
	_ran = _ran + delta if on and absf(speed) > 1.0 else _ran


func rest(on: bool) -> void:
	_rests = on
	if on:
		_tick(0.0)
	elif _runs():
		_turned(true)


func _runs() -> bool:
	return _truck.engine_on and not _rests and not _is_off


## At a stop it falls silent once its driver is out, so that the place can be heard; it starts when somebody takes the wheel.
func _mind_the_key(delta: float) -> void:
	var driver := _truck.seats.driver()
	_was_driven = _was_driven or driver != null
	var stands := _was_driven and driver == null and _truck.script_controls == null and absf(_speed) < 0.3
	_left = _left + delta if stands else 0.0
	if _truck.engine_on and not _rests and (_left > T.left_for) != _is_off:
		_is_off = not _is_off
		_turned(not _is_off)
	# No gas, or too hot: the starter turns and turns. (Only his own machine knows that he tries.)
	_try_in -= delta
	if not _truck.engine_on and driver != null and driver.is_mine and driver.controls.go > 0.5 and _try_in < 0.0:
		_try_in = T.tries_every
		Audio.play(&"engine_fail", at_engine())


func _turned(on: bool) -> void:
	if _rests or on and _is_off:
		return
	if on:
		_ran = 0.0
		Audio.play(&"engine_start", at_engine())
		return
	Audio.play(&"engine_stop", at_engine())
	if _ran > 10.0:
		_tick(0.0)


## Hot metal, slower and slower.
func _tick(gone: float) -> void:
	if _runs() or gone > T.cools:
		return
	Audio.play(&"metal_tick", near_ears(at_engine()) if _rests else at_engine(), randf_range(0.4, 1.0))
	var wait := lerpf(T.ticks.x, T.ticks.y, gone / T.cools) * randf_range(0.5, 1.5)
	after(wait, _tick.bind(gone + wait))


## Running dry, or nearly: it misses, and catches again (Truck.coughed, on every machine).
func coughs() -> void:
	Audio.play(&"engine_cough", at_engine())
	_dips = T.cough_seconds


## Off the throttle after a hard pull, now and then: a bang out of the exhaust. Where it does is the same on every machine,
## near enough: the place decides, not a die.
func _mind_the_pipe(delta: float) -> void:
	_bang_in -= delta
	if revs.pull > T.backfire_pull:
		_pulled += delta
		return
	if revs.pull < 0.3 and _pulled > T.backfire_after and _bang_in < 0.0 and revs.hz > T.coast_from.y:
		_bang_in = T.backfire_apart
		var here := _truck.global_position
		if posmod(roundi(here.x / 12.0) + roundi(here.z / 12.0), T.backfire_one_in) == 0:
			Audio.play(&"engine_backfire", _truck.global_transform * _pipe)
	if revs.pull < 0.3:
		_pulled = 0.0


func look(delta: float) -> void:
	if _truck == null:
		return
	_mind_the_key(delta)
	if _runs():
		_mind_the_pipe(delta)
	var fast := absf(_speed)
	var brakes := _slows > T.squeals_from and fast < T.squeals_below and fast > 0.8
	if brakes and not _squealed:
		Audio.play(&"brake_squeal", _truck.global_position, clampf(_slows / 6.0, 0.4, 1.0))
	_squealed = brakes or _squealed and fast > 0.8
	if _truck.felt.length() > T.slides_from:
		Audio.play(&"load_slide", _truck.global_transform * Vector3(0.0, _truck.deck_height, -1.5), clampf(_truck.felt.length() / 9.0, 0.4, 1.0))


## A tap, and if the button stays down the horn goes on.
func _on_horn(on: bool) -> void:
	_honks = on
	if not on:
		_horn.to(0.0, 0.08)
		return
	Audio.play(&"horn_tap", at_engine())
	after(0.2, func() -> void:
		if _honks:
			_horn.to(1.0, 0.05))


func _on_crashed(speed: float) -> void:
	if speed >= T.crash_from:
		Audio.play(&"truck_crash", _truck.global_position, clampf(speed / 12.0, 0.6, 1.0))
	else:
		Audio.play(&"body_knock", _truck.global_position, 1.0)
		Audio.play(&"metal_hard", _truck.global_position, clampf(speed / T.crash_from, 0.3, 1.0))
