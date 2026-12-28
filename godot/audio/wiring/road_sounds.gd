class_name RoadSounds
extends SoundPart
## What the ground does to truck and trailer: tyres by what is under them, every wheel that takes a hit, coming down after
## air, the frame twisting, the hitch, a skid, the bridge. What rolls is heard on each side from that side's wheels, as two
## sounds that are not one: whoever rides hears the road to his left and to his right.

const TYRES: Array[StringName] = [&"tyres_road", &"tyres_dirt", &"tyres_sand", &"tyres_soft", &"tyres_rock", &"tyres_washboard", &"tyres_planks"]
const LOOSE: Array[StringName] = [&"tyres_dirt", &"tyres_sand", &"tyres_soft", &"tyres_rock", &"tyres_washboard"]   ## a skid throws stones there

var thumps := 0                            ## wheels that took a hit so far (for whoever measures)

var _truck: Truck
var _trailer: Trailer
var _under := Callable()                   ## () -> what is under the wheels: one of TYRES, or &""
var _tyres: Dictionary[StringName, Array] = {}     ## what is under the wheels -> that loop at each side (two SoundLoops)
var _skid: SoundLoop
var _rattles: Array[SoundLoop] = []                ## the trailer's, at each side
var _sides: Dictionary[Ride, Array] = {}           ## a Ride -> the place of what rolls at each of its sides (two Node3Ds)
var _axles: Dictionary[Ride, Vector2] = {}         ## and its hindmost and foremost wheels (z)
var _hit_at := -INF                                ## seconds, when a wheel last took a hit or a Ride landed
var _now := 0.0
var _bump_in := 2.0
var _creak_in := 5.0
var _speed := 0.0
var _speeds_up := 0.0
var _under_now := &"tyres_road"
var _ground := FastNoiseLite.new()         ## no stretch of road is quite like the next
var _gone := 0.0                           ## metres
var _springs: Array[Springs] = []
var _quiet_for := 0.0                      ## seconds since a wheel last took a hit
var _twist := 0.0                          ## the frame's, when it last groaned


## The springs of one Ride, as this machine sees them: which wheel is pushed in how fast, and how long it has been in the air.
class Springs:
	var ride: Ride
	var heights := PackedFloat32Array()
	var rests := PackedFloat32Array()      ## seconds until that wheel is heard again
	var rest := 0.0                        ## and until any of them is
	var aloft := 0.0                       ## seconds with no wheel on the ground
	var falls := 0.0                       ## metres a second it came down with

	func _init(of: Ride) -> void:
		ride = of
		heights.resize(of.wheels.wheels.size())
		rests.resize(heights.size())


func setup(truck: Truck, trailer: Trailer, under: Callable) -> void:
	_truck = truck
	_trailer = trailer
	_under = under
	var sides := _beside(truck)
	_keep(truck, sides)
	for id: StringName in TYRES:
		_tyres[id] = [Audio.loop(id, sides[0], 0.0, &"Bed"), Audio.loop(id, sides[1], 0.0, &"Bed")]
		for tyres: SoundLoop in _tyres[id]:
			tyres.spread(T.spread)
	_skid = Audio.loop(&"tyres_skid", truck)
	_springs.append(Springs.new(truck))
	truck.tossed.connect(_tossed.bind(truck))
	if trailer != null:
		_springs.append(Springs.new(trailer))
		trailer.tossed.connect(_tossed.bind(trailer))
		trailer.coupled.connect(func(on: bool) -> void: Audio.play(&"hitch_on" if on else &"hitch_off", _hitch()))
		trailer.swung.connect(_swings)
		_keep(trailer, _beside(trailer))
		for side: Node3D in _sides[trailer]:
			_rattles.append(Audio.loop(&"trailer_rattle", side, 0.0, &"Bed"))
			_rattles[-1].spread(T.spread)
		trailer.crashed.connect(func(speed: float) -> void:
			Audio.play(&"truck_crash" if speed >= T.crash_from else &"metal_hard", trailer.global_position, clampf(speed / 12.0, 0.4, 1.0)))


func _keep(ride: Ride, sides: Array[Node3D]) -> void:
	_sides[ride] = sides
	var ends := Vector2(INF, -INF)
	for at: Vector3 in ride.wheel_middles:
		ends = Vector2(minf(ends.x, at.z), maxf(ends.y, at.z))
	_axles[ride] = ends if ends.x <= ends.y else Vector2.ZERO


## The road goes by on both sides of whoever listens: each side's sound is level with his ears, between the axles, so it
## is beside the driver in his seat and beside whoever rides the bed.
func _level_with_ears() -> void:
	if get_viewport().get_camera_3d() == null:
		return
	var from := ears()
	for ride: Ride in _sides:
		if not is_instance_valid(ride):
			continue
		var along := clampf((ride.global_transform.affine_inverse() * from).z, _axles[ride].x, _axles[ride].y)
		for side: Node3D in _sides[ride]:
			side.position.z = along


## A place on a Ride at the middle of the wheels of each side: +x first.
static func _beside(ride: Ride) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for side: float in [1.0, -1.0] as Array[float]:
		var middle := Vector3.ZERO
		var many := 0
		for at: Vector3 in ride.wheel_middles:
			if at.x * side > 0.0:
				middle += at
				many += 1
		var place := Node3D.new()
		place.name = "Side%d" % out.size()
		place.position = middle / maxf(many, 1.0) if many > 0 else Vector3(side, 0.5, 0.0)
		ride.add_child(place)
		out.append(place)
	return out


func _hitch() -> Vector3:
	return _truck.hitch.global_position


## How loud and how high something that rolls is at this speed.
func _by_speed(speed: float) -> float:
	return 0.0 if speed < T.rolls_from else speed / T.made_at


## Every step: only whether a spring was pushed in fast. (A hit is over in less than a look.)
func _physics_process(delta: float) -> void:
	super(delta)
	for springs: Springs in _springs:
		_feel(springs, delta)


func _feel(springs: Springs, delta: float) -> void:
	var wheels := springs.ride.wheels.wheels
	var touches := false
	var from := T.thump_from * (T.thump_judders if _under_now == &"tyres_washboard" else 1.0)   # (the judder is the tyres' own sound)
	springs.rest -= delta
	for i in wheels.size():
		var wheel := wheels[i]
		var rate := (wheel.height - springs.heights[i]) / delta
		springs.heights[i] = wheel.height
		springs.rests[i] -= delta
		if wheel.is_up:
			continue
		touches = touches or wheel.on_ground
		if wheel.on_ground and rate > from and springs.rests[i] <= 0.0 and springs.rest <= 0.0 and springs.aloft < T.air_least:
			springs.rests[i] = T.thump_wait
			springs.rest = T.thump_apart
			_thump(springs.ride, i, clampf(inverse_lerp(from, T.thump_full, rate), 0.0, 1.0))
	if not touches:
		springs.aloft += delta
		springs.falls = maxf(-springs.ride.velocity.y, 0.0)
		return
	if springs.aloft >= T.air_least:
		_lands(springs)
	springs.aloft = 0.0


## One wheel took a hit: its spring, the body over it, and now and then the hitch.
func _thump(ride: Ride, wheel: int, hard: float) -> void:
	thumps += 1
	_quiet_for = 0.0
	_hit_at = _now
	var at := ride.global_transform * ride.wheel_middles[wheel]
	Audio.play(&"susp_thump", at, lerpf(T.thump.x, T.thump.y, hard))
	if hard > 0.35:
		Audio.play(&"body_knock" if ride == _truck else &"trailer_creak", at + Vector3.UP * 0.8, hard)
	if _trailer != null and _trailer.truck != null and hard > 0.3 and randf() < T.bump_clanks:
		after(0.08, func() -> void: Audio.play(&"hitch_clank", _hitch(), lerpf(0.35, 1.0, hard)))


## It comes down after air: by how fast it fell.
func _lands(springs: Springs) -> void:
	var hard := clampf(springs.falls / T.lands_full, 0.35, 1.2)
	for i in springs.rests.size():
		springs.rests[i] = T.thump_wait
	springs.rest = T.thump_wait
	_hit_at = _now
	Audio.play(&"susp_land", springs.ride.global_position, hard)
	if springs.ride == _truck:
		Audio.play(&"load_slide", _truck.global_transform * Vector3(0.0, _truck.deck_height, -1.5), hard)
	else:
		Audio.play(&"chain_swing", springs.ride.global_position + Vector3.UP, hard)


## The deck came up under whoever rides it (Ride.tossed): what lies loose on it jumps, and if no wheel was heard to take
## the blow (a crest at speed), the springs are.
func _tossed(speed: float, ride: Ride) -> void:
	var hard := clampf(speed / T.toss_full, 0.3, 1.0)
	var deck := ride.global_transform * Vector3(0.0, ride.deck_height, -1.0 if ride == _truck else 0.0)
	if _now - _hit_at > T.thump_wait:
		_hit_at = _now
		Audio.play(&"susp_land", ride.global_position, hard * T.toss_lands)
	Audio.play(&"load_slide" if ride == _truck else &"chain_swing", deck, hard)


func look(delta: float) -> void:
	if _truck == null:
		return
	_now += delta
	_level_with_ears()
	var speed := _truck.forward_speed()
	var fast := absf(speed)
	_roll(delta, fast)
	_mind_slack(delta, speed)
	_skids(fast)
	_twists()
	_shake(delta, fast)


func _roll(delta: float, fast: float) -> void:
	var rolls: Array[bool] = [false, false]
	var wheels := _truck.wheels.wheels
	for i in wheels.size():
		if wheels[i].on_ground:
			rolls[0 if _truck.wheel_middles[i].x > 0.0 else 1] = true
	_under_now = _under.call() as StringName
	_gone += fast * delta
	var level := _by_speed(fast) * T.tyres * T.each_side * lerpf(T.outside, 1.0, Audio.room.cab)
	for side in 2:
		# (each side has its own road under it: the two wander apart, and that is what is heard as wide)
		var here := minf(level * (1.0 + T.uneven * _ground.get_noise_1d(_gone + side * 977.0)), 1.6 * T.each_side)
		for id: StringName in _tyres:
			var tyres := _tyres[id][side] as SoundLoop
			tyres.pitch = 0.6 + 0.4 * fast / T.made_at
			tyres.to(here if id == _under_now and rolls[side] else 0.0, LOOKS_EVERY * (1.0 if level > 0.0 else 2.0))
	if _trailer != null:
		var behind := absf(_trailer.forward_speed())
		for rattle: SoundLoop in _rattles:
			rattle.pitch = 0.7 + 0.3 * behind / T.made_at
			rattle.to(minf(_by_speed(behind) * T.trailer_rattle, 1.4) * T.each_side, LOOKS_EVERY)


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
	_skid.to(sqrt(much) if _under_now not in LOOSE else 0.0, LOOKS_EVERY)
	if much > 0.0 and _under_now in LOOSE and fast > 1.0:
		Audio.play(&"gravel_spit", _truck.global_transform * _truck.wheel_middles[-1], 0.4 + 0.6 * much)


## One corner up and the other down: the steel frame is heard to work.
func _twists() -> void:
	var wheels := _truck.wheels.wheels
	if wheels.size() < 4:
		return
	var twist := wheels[0].height + wheels[3].height - wheels[1].height - wheels[2].height
	if absf(twist - _twist) > T.groans_from:
		Audio.play(&"frame_groan", _truck.global_transform * Vector3(0.0, 0.6, 0.0), clampf(absf(twist - _twist) / T.groans_from * 0.5, 0.5, 1.2))
		_twist = twist


## The old wood talks, more when it is pushed about; and on a road too smooth to hit a wheel, a bump now and then all the same.
func _shake(delta: float, fast: float) -> void:
	if fast < 1.5:
		return
	_quiet_for += delta
	_bump_in -= delta * minf(fast / T.made_at, 1.5)
	if _bump_in < 0.0:
		_bump_in = any(T.bumps_every)
		if _quiet_for > T.bumps_every.y:
			var level := any(T.bump) * clampf(fast / T.made_at, 0.3, 1.2)
			for i in randi_range(1, 2):
				after(i * randf_range(0.12, 0.3), _bump.bind(level * randf_range(0.5, 1.0)))
	_creak_in -= delta * (2.0 if _truck.felt.length() > T.creaks_from else 0.7)
	if _creak_in < 0.0:
		_creak_in = any(T.creaks_every)
		if _trailer != null and randf() < 0.4:
			Audio.play(&"trailer_creak" if randf() < 0.7 else &"chain_swing", _trailer.global_transform * Vector3(0.0, _trailer.deck_height, 0.0))
		else:
			Audio.play(&"wood_creak", _truck.global_transform * Vector3(0.0, _truck.deck_height + 0.8, randf_range(-2.0, 1.0)))


func _bump(level: float) -> void:
	Audio.play(&"susp_thump", _truck.global_transform * Vector3(randf_range(-0.8, 0.8), 0.4, randf_range(-1.5, 1.8)), level)
