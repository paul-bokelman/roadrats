class_name TruckSounds
extends SoundPart
## The truck: its engine, its brakes and handbrake, what the load does on its bed, and a crash.

var revs := EngineRevs.new(T)

var _truck: Truck
var _engine: SoundBlend
var _coast: SoundLoop
var _hiss: SoundLoop
var _speed := 0.0
var _slows := 0.0                          ## metres per second per second
var _squealed := false
var _ran := 0.0                            ## seconds it has driven since the engine started
var _horn: SoundLoop
var _honks := false
var _rests := false                       ## parked for the start menu: whatever the rules say, nobody has started it yet
var _front := Vector3(0.0, 1.0, 1.9)


func setup(truck: Truck) -> void:
	_truck = truck
	var place := Node3D.new()
	place.name = "EngineSound"
	place.position = _front
	truck.add_child(place)
	_engine = Audio.blend({&"engine_idle": 33.0, &"engine_low": 70.0, &"engine_mid": 105.0, &"engine_high": 140.0}, place)
	_coast = Audio.loop(&"engine_coast", place, 0.0, &"Bed")
	_hiss = Audio.loop(&"radiator_hiss", place)
	_horn = Audio.loop(&"horn", place)
	truck.crashed.connect(_on_crashed)
	truck.engine_turned.connect(_turned)
	truck.horn.connect(_on_horn)
	truck.handbrake_pulled.connect(func(on: bool) -> void: Audio.play(&"handbrake_on" if on else &"handbrake_off", at_engine()))
	for door: RideDoor in truck.doors:
		door.swung.connect(func(open: bool) -> void: Audio.play(&"truck_door_open" if open else &"truck_door_close", door.global_position))


## Steam from the hood.
func steams(on: bool) -> void:
	_hiss.to(1.0 if on else 0.0, 1.5)


func bursts() -> void:
	Audio.play(&"radiator_burst", at_engine())


func at_engine() -> Vector3:
	return _truck.global_transform * _front


func _process(delta: float) -> void:
	if _truck == null or delta <= 0.0:
		return
	var speed := _truck.forward_speed()
	_slows = lerpf(_slows, (absf(_speed) - absf(speed)) / delta, 1.0 - exp(-8.0 * delta))
	_speed = speed
	var on := _truck.engine_on and not _rests
	var pedal := _truck.load > 0.0 or _slows < _truck.tuning.engine_brake * 0.4 and absf(speed) > _truck.tuning.top_speed * 0.6
	revs.step(delta, speed, _truck.load, pedal and on, _truck.tuning.top_speed)
	if revs.changed and on:
		var grinds := revs.up and _truck.load > 0.7 and randf() < T.grinds
		Audio.play(&"gear_grind" if grinds else &"gear_shift", at_engine())
	var level := lerpf(T.outside, 1.0, Audio.room.cab) if on else 0.0
	var pulling := lerpf(T.unloaded, 1.0, revs.pull)
	var idles := clampf(inverse_lerp(T.gears[0] * 2.6, T.idle_hz, revs.hz), 0.0, 1.0)
	_engine.to(revs.hz, level * lerpf(pulling, 1.0, idles), 0.06 if on else 0.35)
	_coast.pitch = revs.hz / 85.0
	_coast.to(level * sqrt(1.0 - revs.pull) * smoothstep(T.coast_from.x, T.coast_from.y, revs.hz), 0.06)
	_ran = _ran + delta if on and absf(speed) > 1.0 else _ran


func rest(on: bool) -> void:
	_rests = on
	if on:
		_tick(0.0)
	elif _truck.engine_on:
		_turned(true)


func _turned(on: bool) -> void:
	if on:
		_ran = 0.0
		Audio.play(&"engine_start", at_engine())
		return
	Audio.play(&"engine_stop", at_engine())
	if _ran > 10.0:
		_tick(0.0)


## Hot metal, slower and slower.
func _tick(gone: float) -> void:
	if _truck.engine_on and not _rests or gone > T.cools:
		return
	Audio.play(&"metal_tick", near_ears(at_engine()) if _rests else at_engine(), randf_range(0.4, 1.0))
	var wait := lerpf(T.ticks.x, T.ticks.y, gone / T.cools) * randf_range(0.5, 1.5)
	after(wait, _tick.bind(gone + wait))


## Running dry.
func coughs() -> void:
	Audio.play(&"engine_cough", at_engine())


func look(_delta: float) -> void:
	if _truck == null:
		return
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
