class_name RoadSounds
extends SoundPart
## What the road does to truck and trailer: tyres by what is under them, bumps, creaks, the hitch, a skid, the bridge.

const TYRES: Array[StringName] = [&"tyres_road", &"tyres_dirt", &"tyres_sand", &"tyres_planks"]

var _truck: Truck
var _trailer: Trailer
var _under := Callable()                   ## () -> what is under the wheels: one of TYRES, or &""
var _tyres: Dictionary[StringName, SoundLoop] = {}
var _skid: SoundLoop
var _rattle: SoundLoop
var _bump_in := 2.0
var _creak_in := 5.0
var _speed := 0.0
var _speeds_up := 0.0
var _under_now := &"tyres_road"
var _ground := FastNoiseLite.new()         ## no stretch of road is quite like the next
var _gone := 0.0                           ## metres


func setup(truck: Truck, trailer: Trailer, under: Callable) -> void:
	_truck = truck
	_trailer = trailer
	_under = under
	for id: StringName in TYRES:
		_tyres[id] = Audio.loop(id, truck, 0.0, &"Bed")
	_skid = Audio.loop(&"tyres_skid", truck)
	if trailer != null:
		trailer.coupled.connect(func(on: bool) -> void: Audio.play(&"hitch_on" if on else &"hitch_off", _hitch()))
		trailer.swung.connect(_swings)
		_rattle = Audio.loop(&"trailer_rattle", trailer, 0.0, &"Bed")
		trailer.crashed.connect(func(speed: float) -> void:
			Audio.play(&"truck_crash" if speed >= T.crash_from else &"metal_hard", trailer.global_position, clampf(speed / 12.0, 0.4, 1.0)))


func _hitch() -> Vector3:
	return _truck.hitch.global_position


## How loud and how high something that rolls is at this speed.
func _by_speed(speed: float) -> float:
	return 0.0 if speed < T.rolls_from else speed / T.made_at


func look(delta: float) -> void:
	if _truck == null:
		return
	var speed := _truck.forward_speed()
	var fast := absf(speed)
	_roll(delta, fast)
	_mind_slack(delta, speed)
	_skids(fast)
	_shake(delta, fast)


func _roll(delta: float, fast: float) -> void:
	var rolls := false
	for wheel: RideWheels.Wheel in _truck.wheels.wheels:
		rolls = rolls or wheel.on_ground
	_under_now = _under.call() as StringName
	_gone += fast * delta
	var level := _by_speed(fast) * T.tyres * (1.0 + T.uneven * _ground.get_noise_1d(_gone)) * lerpf(T.outside, 1.0, Audio.room.cab)
	for id: StringName in _tyres:
		_tyres[id].pitch = 0.6 + 0.4 * fast / T.made_at
		_tyres[id].to(minf(level, 1.6) if id == _under_now and rolls else 0.0, LOOKS_EVERY * (1.0 if level > 0.0 else 2.0))
	if _trailer != null:
		var behind := absf(_trailer.forward_speed())
		_rattle.pitch = 0.7 + 0.3 * behind / T.made_at
		_rattle.to(minf(_by_speed(behind) * T.trailer_rattle, 1.4), LOOKS_EVERY)


## Pulling off and braking take up the slack in the hitch.
func _mind_slack(delta: float, speed: float) -> void:
	var speeds_up := (speed - _speed) / delta
	_speed = speed
	if _trailer != null and _trailer.truck != null and absf(speeds_up - _speeds_up) > T.slack:
		Audio.play(&"hitch_clank", _hitch(), clampf(absf(speeds_up - _speeds_up) / 5.0, 0.35, 1.0))
	_speeds_up = speeds_up


## It sways behind the truck: at each end of it the hitch knocks and the bed works.
func _swings(much: float) -> void:
	Audio.play(&"hitch_clank", _hitch(), lerpf(0.4, 1.0, much))
	Audio.play(&"trailer_creak", _trailer.global_transform * Vector3(0.0, _trailer.deck_height, 0.0), lerpf(0.5, 1.2, much))


func _skids(fast: float) -> void:
	var rear := _truck.velocity_at(_truck.global_transform * _truck.wheel_middles[-1])
	var aside := absf(rear.dot(_truck.global_basis.x)) if _truck.wheels.wheels[-1].on_ground else 0.0
	var much := clampf((aside - T.skids_from) / 3.0, 0.0, 1.0)
	_skid.to(sqrt(much) if _under_now == &"tyres_road" else 0.0, LOOKS_EVERY)
	if much > 0.0 and _under_now != &"tyres_road" and fast > 1.0:
		Audio.play(&"gravel_spit", _truck.global_transform * _truck.wheel_middles[-1], 0.4 + 0.6 * much)


## The road isn't even, though the wheels don't show it: bumps in ones to threes, and the bodies work.
func _shake(delta: float, fast: float) -> void:
	if fast < 1.5:
		return
	var rough := 1.0 if _under_now == &"tyres_road" else 2.0
	_bump_in -= delta * rough * minf(fast / T.made_at, 1.5)
	if _bump_in < 0.0:
		_bump_in = any(T.bumps_every)
		var level := any(T.bump) * clampf(fast / T.made_at, 0.3, 1.2)
		for i in randi_range(1, 3):
			after(i * randf_range(0.12, 0.3), _bump.bind(level * randf_range(0.5, 1.0)))
	_creak_in -= delta * (2.0 if _truck.felt.length() > T.creaks_from else 0.7)
	if _creak_in < 0.0:
		_creak_in = any(T.creaks_every)
		if _trailer != null and randf() < 0.4:
			Audio.play(&"trailer_creak" if randf() < 0.7 else &"chain_swing", _trailer.global_transform * Vector3(0.0, _trailer.deck_height, 0.0))
		else:
			Audio.play(&"wood_creak", _truck.global_transform * Vector3(0.0, _truck.deck_height + 0.8, randf_range(-2.0, 1.0)))


func _bump(level: float) -> void:
	Audio.play(&"body_knock", _truck.global_transform * Vector3(randf_range(-0.8, 0.8), 0.7, randf_range(-1.5, 1.8)), level)
	if _trailer != null and _trailer.truck != null and randf() < T.bump_clanks:
		after(0.12, func() -> void: Audio.play(&"hitch_clank", _hitch(), level))
