class_name FigureGait
extends RefCounted
## His legs and trunk: steps, waddle, bounce, lean, sitting, hanging in the air. A foot on the ground stays where it stands:
## it is moved back exactly as fast as he goes. How long a step lasts comes from that, never from a clock.

const STILL := 0.25                 ## metres a second: under this he stands, and only shuffles his feet
const LEFT := 0
const RIGHT := 1
const LET_IN := PI * 0.72           ## walking further round than this is walking backwards
const HIDE_LEAN := 0.2              ## his own eyes would see his chest come up
const GROUND := Layers.WORLD | Layers.TRUCK | Layers.DECK
const HOLDS_LOW := 0.85             ## of how wide and low he stands at most: so he stands while he holds on to a rail
const BRACES := 0.03                ## radians he leans against what pushes him, for each metre a second per second
const BRACES_MOST := 0.26
const SITS_LOOSE := 0.8
const DUCKS_OVER := 0.7             ## metres from his hips to the back of his head
const DUCKS_HIPS := 0.1             ## the share of it that is his hips: more, and his belly is on the steering wheel
const SINKS := 0.28                 ## of his girth his hips are over a seat: he is round, and would hover over it if he only touched it
const OVER_TO_WHEEL := 0.42         ## radians a passenger leans over to the steering wheel
const DRUMS := 13.0                 ## radians a second: his feet on the floor, when his legs run away while he sits
const DRUMS_UP := 0.055             ## metres every beat throws him off the seat: through a window nobody sees his feet
const DRUMS_OVER := 0.15            ## radians he is thrown from side to side meanwhile
const RUNS_AWAY := 4.0              ## treads from which they do that with all their might
const DANGLES := 0.12               ## metres over the floor: from here on the feet of somebody who sits hang free
const BREATHS := Vector2(0.3, 1.5)  ## breaths a second: at ease, and with nothing left
const HEAVES := 0.03                ## of his height, in and out, with nothing left
const HUNCHES := 0.36               ## radians his trunk hangs forward then, and comes up this much of it with every breath
const HANGS_HEAD := 0.42
const FEELS := 0.4                  ## metres above and below where he is: his feet find ground this far

var facing := 0.0                   ## where his feet point, seen from what he stands on
var aim := 0.0                      ## how much further round he looks
var seat := -1.0                    ## Figure.sit()
var squash := 0.0                   ## his height, more or less: 0.1 is a tenth taller
var is_own := false
var phase := 0.0                    ## 0 to 1 over two steps; at 0 his left foot lands
var run := 0.0                      ## how fast he goes, of the fastest
var going := 0.0                    ## 0: standing, 1: walking, easing between them
var flat := Vector3.ZERO            ## how fast he goes, seen from him
var rush := Vector3.ZERO            ## how fast that changes, smoothed
var fall_speed := 0.0               ## up is plus
var trunk_pitch := 0.0
var rise := 0.0                     ## of his hips, over standing

var _figure: Figure
var _bones: FigureBones
var _tuning: FigureTuning
var _leg := 0.0                     ## hip to ankle
var _leg_part := 0.0                ## of the longest leg there is: short legs step shorter
var _ankle := 0.0
var _home: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]    ## where the soles are
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _swings: Array[bool] = [false, false]
var _step := PackedFloat32Array([1.0, 1.0])     ## how far a step on the spot is; 1: it stands
var _ground := PackedFloat32Array([0.0, 0.0])   ## how high the ground under each foot is, on what he stands on
var _slope: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]      ## and how it lies, seen from him
var _at := Vector3.ZERO
var _drums := 0.0                   ## 0 to 1: his legs run while he sits
var _size := 1.0                    ## Figure.size, when the ground was felt
var _pitch := PackedFloat32Array([0.0, 0.0])    ## toes up is plus
var _round := PackedFloat32Array([0.0, 0.0])
var _velocity := Vector3.ZERO
var _turns := false
var _started := false
var _flew := false
var _time := randf() * 20.0
var _lean := FigureSpring.new()
var _tilt := FigureSpring.new()
var _lag := FigureSpring.new()
var _press := FigureSpring.new()
var _height := FigureSpring.new()
var _crouch := 0.0
var _braced := FigureSpring.new()   ## against what pushes him, to his right
var _braced_ahead := FigureSpring.new()
var _wide := 0.0                    ## 0 to 1: how firmly he has to stand
var _over := 0.0                    ## to the steering wheel; plus is to his right
var _breath := 0.0                  ## 0 to 1 over one breath; at 0 he begins to breathe in
var _tired := 0.0


func _init(figure: Figure) -> void:
	_figure = figure
	_bones = figure.bones
	_tuning = Figure.TUNING
	_leg = _bones.rest[FigureBones.THIGH_L].y - _bones.rest[FigureBones.FOOT_L].y
	_leg_part = lerpf(0.62, 1.0, clampf(_leg / 0.365, 0.0, 1.0))
	_ankle = _bones.rest[FigureBones.FOOT_L].y
	for side in 2:
		var ankle := _bones.rest[FigureBones.FOOT_L + side * FigureBones.LEG]
		_home[side] = Vector3(ankle.x, 0.0, ankle.z)
		_foot[side] = _home[side]


## at: his feet. Everything in his own metres: a small man's are small.
func step(at: Vector3, yaw: float, velocity: Vector3, delta: float) -> void:
	_at = at
	if _figure.size != _size:               # (heights are in his own metres, and those have changed)
		for side in 2:
			_ground[side] *= _size / _figure.size
		_size = _figure.size
	if not _started:
		_started = true
		for side in 2:
			_feel(side, 1.0)
		facing = yaw
		_velocity = velocity
	_time += delta
	var before := facing
	_face(yaw, velocity, delta)
	aim = clampf(wrapf(yaw - facing, -PI, PI), -_tuning.head_most, _tuning.head_most)
	var back := Basis(Vector3.UP, -facing)
	flat = back * Vector3(velocity.x, 0.0, velocity.z)
	var change := back * (velocity - _velocity) / maxf(delta, 0.001)
	change.y = 0.0
	rush = rush.lerp(change.limit_length(40.0), 1.0 - exp(-12.0 * delta))
	fall_speed = velocity.y
	if _figure.treads > flat.length():      # (his legs run faster than he goes)
		flat = (flat.normalized() if flat.length() > 0.1 else Vector3.FORWARD) * _figure.treads
	var speed := flat.length()
	run = clampf(speed / _tuning.run_speed, 0.0, 1.2)
	var walks := speed > STILL and _figure.on_floor and seat < 0.0
	going = move_toward(going, 1.0 if walks else 0.0, delta * 7.0)
	if _figure.on_floor and _flew:
		_press.speed -= clampf(-_velocity.y * 0.42, 0.0, 3.6)
	elif not _figure.on_floor and not _flew and velocity.y > 1.0:
		_press.speed += 1.5
	_flew = not _figure.on_floor
	_velocity = velocity
	var duty := 0.6
	_brace(back, delta)
	if seat >= 0.0:
		_sit(delta)
	elif _figure.floating:
		_float(delta)
	elif not _figure.on_floor:
		_hang(delta)
	elif walks:
		duty = _walk(speed, wrapf(facing - before, -PI, PI), delta)
	else:
		_stand(wrapf(facing - before, -PI, PI), delta)
	_carry_trunk(duty, delta)


## His feet follow his eyes: at once when he walks, with little steps when he has looked far enough round.
func _face(yaw: float, velocity: Vector3, delta: float) -> void:
	var off := wrapf(yaw - facing, -PI, PI)
	var speed := Vector2(velocity.x, velocity.z).length()
	var wanted := yaw
	if seat >= 0.0:
		_turns = false
		wanted = facing if absf(off) < _tuning.head_most else yaw
	elif speed > STILL * 2.0:
		var way := wrapf(atan2(-velocity.x, -velocity.z) - yaw, -PI, PI)
		if absf(way) > LET_IN:
			way = wrapf(way + PI, -PI, PI)
		wanted = yaw + clampf(way, -0.85, 0.85) * 0.75
		_turns = true
	elif absf(off) > _tuning.turns_from:
		_turns = true
	elif absf(off) < 0.06:
		_turns = false
	if is_own:
		facing = yaw                    # (his own arms and belly turn with his eyes)
	elif _turns or seat >= 0.0:
		facing = wrapf(facing + clampf(wrapf(wanted - facing, -PI, PI) * (1.0 - exp(-_tuning.turn_rate * delta)), -9.0 * delta, 9.0 * delta), -PI, PI)


func velocity() -> Vector3:
	return _velocity


func is_swinging(side: int) -> bool:
	return _swings[side]


# --- Feet -------------------------------------------------------------------------------------------------------------------------

func _walk(speed: float, turned: float, delta: float) -> float:
	var ahead := flat / speed
	var stride := lerpf(_tuning.step_slow, _tuning.step_fast, run) * _leg_part * (0.7 if _figure.crouching else 1.0)
	var reach := minf(maxf(_tuning.reach * _leg, 0.22), stride * 0.56)
	var duty := reach / stride
	var lift := _leg * lerpf(_tuning.foot_lift, _tuning.foot_lift_fast, run)
	if going < 0.2 and not _swings[LEFT] and not _swings[RIGHT]:
		phase = duty                    # (his left foot sets off)
	phase = fposmod(phase + speed * delta / (2.0 * stride), 1.0)
	for side in 2:
		_step[side] = 1.0
		var part := fposmod(phase + 0.5 * side, 1.0)
		var middle := _home[side] * Vector3(lerpf(1.0, 0.7, run), 1.0, 1.0)
		if part < duty:
			if _swings[side]:
				_swings[side] = false
				_foot[side] = middle + ahead * (reach - part * 2.0 * stride)
				_feel(side, 1.0)
				_sound()
			else:
				_slide(side, turned, delta)
			_foot[side].y = 0.0
			_foot[side] = middle + (_foot[side] - middle).limit_length(reach * 1.5)
			_pitch[side] = lerpf(0.22, -0.42, part / duty) * run
			_round[side] *= exp(-10.0 * delta)
		else:
			if not _swings[side]:
				_swings[side] = true
				_from[side] = _foot[side]
			var along := (part - duty) / (1.0 - duty)
			var out := _from[side].lerp(middle + ahead * reach, smoothstep(0.0, 1.0, along))
			out -= ahead * _leg * 0.55 * run * sin(PI * minf(along * 1.8, 1.0))
			out += ahead * _leg * 0.4 * sin(PI * clampf(along * 1.7 - 0.7, 0.0, 1.0))
			out.y = lift * sin(PI * pow(along, 0.85))
			_foot[side] = out
			_pitch[side] = lerpf(-0.7, 0.4, smoothstep(0.1, 0.85, along)) * minf(run * 1.6, 1.0)
			_round[side] *= exp(-12.0 * delta)
			_feel(side, 1.0 - exp(-22.0 * delta))
	return duty


func _stand(turned: float, delta: float) -> void:
	for side in 2:
		_pitch[side] *= exp(-14.0 * delta)
		if _swings[side]:
			_swings[side] = false
			_step[side] = 0.0
			_from[side] = _foot[side]
		if _step[side] < 1.0:
			_step[side] = minf(_step[side] + delta / _tuning.shuffle, 1.0)
			_foot[side] = _from[side].lerp(_stance(side), smoothstep(0.0, 1.0, _step[side]))
			_foot[side].y += sin(PI * _step[side]) * _leg * 0.3
			_round[side] *= exp(-16.0 * delta)
			_feel(side, _step[side])
			if _step[side] >= 1.0:
				_sound(0.35)
			continue
		_slide(side, turned, delta)
		var off := _foot[side].distance_to(_stance(side))
		var other := 1 - side
		if (off > 0.055 or absf(_round[side]) > 0.4) and _step[other] >= 1.0 and off >= _foot[other].distance_to(_stance(other)) - 0.02:
			_step[side] = 0.0
			_from[side] = _foot[side]


## What is under a foot: one ray, only while it moves. One that stands keeps what it found.
func _feel(side: int, much: float) -> void:
	var solid := _figure.solid()
	var size := _figure.size
	var over := solid * ((_at + _foot[side].rotated(Vector3.UP, facing) * Vector3(1.0, 0.0, 1.0)) * size)
	var up := solid.basis.y * FEELS * size
	var hit := _figure.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(over + up, over - up, GROUND)) if _figure.is_inside_tree() else {}
	var height := _at.y
	var lies := Quaternion.IDENTITY
	if not hit.is_empty():
		height = (solid.affine_inverse() * (hit.position as Vector3)).y / size
		var normal := (solid.basis.inverse() * (hit.normal as Vector3)).rotated(Vector3.UP, -facing)
		if normal.y > 0.75:
			lies = Quaternion(Vector3.UP, normal)
	_ground[side] = lerpf(_ground[side], height, much)
	_slope[side] = _slope[side].slerp(lies, much)


## How much higher than he the ground under this foot is.
func _uneven(side: int) -> float:
	return clampf(_ground[side] - _at.y, -FEELS, FEELS) if _figure.on_floor and seat < 0.0 else 0.0


## Where a foot that stands goes, seen from him.
func _slide(side: int, turned: float, delta: float) -> void:
	_foot[side] = (_foot[side] - flat * delta).rotated(Vector3.UP, -turned)
	_round[side] -= turned


## In the air his legs run on.
func _hang(delta: float) -> void:
	phase = fposmod(phase + delta * 2.3, 1.0)
	for side in 2:
		_swings[side] = true
		_step[side] = 1.0
		var turn := TAU * (phase + 0.5 * side)
		var way := Vector3(0.0, 0.06 + 0.1 * maxf(sin(turn), 0.0), -cos(turn) * 0.2) * _leg / 0.365
		_foot[side] = _foot[side].lerp(_home[side] * 1.15 + way, 1.0 - exp(-16.0 * delta))
		_pitch[side] = lerpf(_pitch[side], -0.5 - 0.3 * sin(turn), 1.0 - exp(-12.0 * delta))
		_round[side] *= exp(-10.0 * delta)


## Helpless: his legs hang and tread the air, now more, now less.
func _float(delta: float) -> void:
	phase = fposmod(phase + delta * (0.55 + 0.35 * sin(_time * 0.7)), 1.0)
	for side in 2:
		_swings[side] = true
		_step[side] = 1.0
		var turn := TAU * (phase + 0.5 * side)
		var way := Vector3(0.0, 0.02 + 0.13 * maxf(sin(turn), 0.0), 0.05 - cos(turn) * 0.17) * _leg / 0.365
		_foot[side] = _foot[side].lerp(_home[side] * Vector3(1.0, 1.0, 0.6) + way, 1.0 - exp(-9.0 * delta))
		_pitch[side] = lerpf(_pitch[side], -0.75 + 0.35 * cos(turn), 1.0 - exp(-7.0 * delta))
		_round[side] *= exp(-10.0 * delta)


## What moves under him: he leans against it, stands wider and gives in his knees.
func _brace(back: Basis, delta: float) -> void:
	var push := back * _figure.pushed if _figure.on_floor else Vector3.ZERO
	if seat >= 0.0:                         # (a seat holds his hips, and the rest of him goes along with the push)
		push = -push * SITS_LOOSE
	_braced.follow(clampf(-push.x * BRACES, -BRACES_MOST, BRACES_MOST), 70.0, 10.0, delta)
	_braced_ahead.follow(clampf(push.z * BRACES, -BRACES_MOST, BRACES_MOST), 70.0, 10.0, delta)
	var much := clampf((Vector2(push.x, push.z).length() + absf(push.y) * 0.5) * 0.3, 0.0, 1.0)
	if _figure.holds_on and seat < 0.0:
		much = maxf(much, HOLDS_LOW)
	_wide = lerpf(_wide, much, 1.0 - exp(-(9.0 if much > _wide else 1.2) * delta))
	var side := _figure.arms.leans_to() if seat >= 0.0 else 0.0
	_over = lerpf(_over, side * OVER_TO_WHEEL, 1.0 - exp(-9.0 * delta))


## Where a foot stands when he stands still.
func _stance(side: int) -> Vector3:
	return _home[side] * Vector3(1.0 + 0.35 * _wide, 1.0, 1.0) + Vector3(0.0, 0.0, 0.06 * _wide * (1.0 if side == RIGHT else -1.0))


## A hiccup.
func jolt(much: float) -> void:
	_press.speed += 2.6 * much
	_lean.speed += 1.6 * much


func _sit(delta: float) -> void:
	var hips := hips_on_seat()
	_drums = move_toward(_drums, clampf(_figure.treads / RUNS_AWAY, 0.0, 1.0), delta * 5.0)
	for side in 2:
		var knee := _bones.offset[FigureBones.SHIN_L].length()
		var place := Vector3(_home[side].x * 1.25, 0.0, -knee - 0.09)
		place.y = maxf(hips - _bones.offset[FigureBones.FOOT_L].length() * 0.92 - _ankle, 0.0)
		var free := smoothstep(0.0, DANGLES, place.y)
		place.z -= lerpf(0.035, 0.1, free) * sin(_time * lerpf(1.9, 2.7, free) + side * 2.1) + clampf(rush.z * 0.012, -0.1, 0.1)
		var up := maxf(sin(_time * DRUMS + side * PI), 0.0) * _drums       # (his legs run although he sits: feet and knees go up in turn)
		place += Vector3(0.0, 0.17, 0.06) * up
		_foot[side] = place
		_swings[side] = true
		_pitch[side] = lerpf(0.2, -0.45 + 0.2 * sin(_time * 2.7 + side * 2.1), free) - 0.5 * up
		_round[side] = 0.0


func hips_on_seat() -> float:
	return seat + Figure.TUNING.girth.x * SINKS


func _sound(volume := 0.7) -> void:
	if not _figure.is_limp():
		Audio.play(&"step_ground", _figure.global_position, volume)


# --- Trunk ------------------------------------------------------------------------------------------------------------------------------

func _carry_trunk(duty: float, delta: float) -> void:
	var much := going * clampf(run * 1.7, 0.35, 1.0)
	var beat := cos(TAU * (2.0 * phase - duty)) * much               # 1: a foot is right under him
	var over := cos(TAU * (phase - duty * 0.5)) * much               # 1: the left one, -1: the right one
	var ahead := cos(TAU * phase) * much                             # 1: his left foot is in front
	var way := flat / maxf(flat.length(), 0.001)
	var quiet := HIDE_LEAN if is_own else 1.0
	var limp := _figure.on_floor or seat >= 0.0

	var bent := (_tuning.least_lean + _tuning.lean * run) * going * -way.z
	bent += clampf(-rush.z * _tuning.lean_change, -0.45, 0.45)
	if _figure.floating:
		bent = 0.16 * sin(_time * 1.3) - 0.08
	elif not limp:
		bent += clampf(fall_speed * 0.035, -0.35, 0.12)
	_lean.follow(-bent * quiet, _tuning.wobble, _tuning.wobble_drag, delta)
	var side := -(_tuning.lean * 0.6 * run * going * way.x + clampf(rush.x * _tuning.lean_change, -0.4, 0.4))
	if _figure.floating:
		side = 0.2 * sin(_time * 0.93 + 1.0)
	_tilt.follow((side + over * _tuning.waddle) * (0.4 if is_own else 1.0) + 0.018 * sin(_time * 0.9) * (1.0 - going), _tuning.wobble * 2.2, _tuning.wobble_drag * 1.6, delta)
	_lag.follow(_tilt.at, _tuning.wobble, _tuning.wobble_drag * 0.7, delta)

	_tired = move_toward(_tired, _figure.tired, delta * 0.8)
	_breath += delta * lerpf(BREATHS.x, BREATHS.y, _tired)
	if _breath >= 1.0:
		_breath -= 1.0
		if _tired > 0.12 and _figure.flop == null:
			_figure.breath.emit(_tired)
	var heave := sin(TAU * _breath) * _tired                         # 1: full of air
	_crouch = move_toward(_crouch, 1.0 if _figure.crouching else 0.0, delta * 7.0)
	var bounce := lerpf(_tuning.bounce, _tuning.bounce_fast, run) * _leg_part
	_press.follow(-0.11 * _crouch - beat * 0.035 * run, 260.0, 13.0, delta)
	squash = clampf(_press.at, -0.34, 0.22) + heave * HEAVES
	if is_own:
		squash *= 0.3
	var up := (0.35 - beat) * bounce * going - _crouch * _tuning.crouch * _leg - going * _tuning.sink * _leg - _wide * (1.0 - going) * 0.13 * _leg
	up += minf(minf(_uneven(LEFT), _uneven(RIGHT)), 0.0) * 0.8       # (down to the lower foot)
	if seat >= 0.0:
		up = hips_on_seat() - _bones.rest[FigureBones.PELVIS].y
	rise = _height.follow(up, 900.0, 48.0, delta)
	var sway := Vector3(-over * 0.022 - _tilt.at * 0.06, rise, 0.0)
	var drunk := (_figure.lean + Vector2(_braced.at, _braced_ahead.at)) * (0.3 if is_own else 1.0)            # (from his ankles, and the rest from his hips)
	sway += Vector3(sin(drunk.x * 0.6), 0.0, -sin(drunk.y * 0.6)) * _bones.rest[FigureBones.PELVIS].y

	var ducks := _figure.ducks if seat >= 0.0 and not is_own else 0.0
	sway.z -= ducks * DUCKS_HIPS
	if seat >= 0.0:
		drunk.x += _over
		if not is_own:                  # (his own eyes nod with the effect)
			var kick := sin(_time * DRUMS) * _drums
			sway.y += absf(kick) * DRUMS_UP
			drunk.x += kick * DRUMS_OVER
	var twist := -ahead * _tuning.twist * lerpf(0.5, 1.0, run)
	var pitch := _lean.at - ducks * (1.0 - DUCKS_HIPS) / DUCKS_OVER
	var hunch := -0.55 * _crouch * quiet + 0.012 * sin(_time * 2.1) + (0.08 if seat >= 0.0 else 0.0)
	hunch -= HUNCHES * (_tired - heave * 0.4) * quiet * (0.5 if seat >= 0.0 else 1.0)
	var bow := _tilt.at
	var trails := (_lag.at - _tilt.at) * 1.1
	_turn(FigureBones.PELVIS, pitch * 0.5 - drunk.y * 0.5, twist, bow * 0.7 - drunk.x * 0.5)
	_turn(FigureBones.SPINE, pitch * 0.3 + hunch * 0.5 - drunk.y * 0.3, -twist * 1.1 + _figure.twist * 0.5, trails * 0.5 - drunk.x * 0.3)
	_turn(FigureBones.CHEST, pitch * 0.2 + hunch * 0.5 - drunk.y * 0.2, -twist * 0.7 + aim * 0.16 + _figure.twist * 0.5, trails * 0.5 - bow * 0.15 - drunk.x * 0.2)
	trunk_pitch = pitch + hunch
	var nod := clampf((_figure.look_pitch * 0.8 - trunk_pitch * 0.75) * 0.5, -0.42, 0.42) + _figure.drinks * 0.3 - HANGS_HEAD * (_tired - heave * 0.3) * (1.0 - _figure.drinks) if not is_own else 0.0      # (his chin would come over his collar, before his own eyes)
	_turn(FigureBones.NECK, nod, twist * 0.4 + aim * 0.4, trails * 0.3 - bow * 0.2)
	_turn(FigureBones.HEAD, nod, twist * 0.4 + aim * 0.42, trails * 0.3 - bow * 0.1)
	_bones.shift[FigureBones.PELVIS] = _bones.offset[FigureBones.PELVIS] + sway
	_bones.shift[FigureBones.CHEST] = _bones.offset[FigureBones.CHEST] + Vector3(0.0, heave * 0.022, 0.0) * (0.3 if is_own else 1.0)
	_figure.lounging.bend_trunk()
	var hips := Transform3D(Basis(_bones.turn[FigureBones.PELVIS]), _bones.shift[FigureBones.PELVIS])
	for leg in 2:
		_solve(leg, hips)


func _turn(bone: int, pitch: float, yaw: float, roll: float) -> void:
	_bones.turn[bone] = Quaternion.from_euler(Vector3(pitch, yaw, roll))


## Thigh and shin so that the foot is where it should be. A leg too short for it stretches.
func _solve(side: int, hips: Transform3D) -> void:
	var thigh := FigureBones.THIGH_L + side * FigureBones.LEG
	var toes := _figure.lounging.toes(side, _pitch[side])
	var lies := _slope[side] if _figure.on_floor and seat < 0.0 else Quaternion.IDENTITY
	var ankle := _figure.lounging.foot(side, _foot[side]) + Vector3(0.0, maxf(-toes, 0.0) * 0.07 + _uneven(side), 0.0) + lies * Vector3(0.0, _ankle, 0.0)
	var hip := hips * _bones.offset[thigh]
	var turned := _bones.turn[FigureBones.PELVIS]
	var bent := FigureLimb.solve(hip, ankle, _bones.offset[thigh + 1], _bones.offset[thigh + 2], turned, Vector3(signf(_home[side].x) * 0.25, 0.12, -1.0), 1.8)
	_bones.turn[thigh] = turned.inverse() * bent.upper
	_bones.turn[thigh + 1] = bent.upper.inverse() * bent.lower
	_bones.turn[thigh + 2] = bent.lower.inverse() * lies * Quaternion.from_euler(Vector3(toes, _round[side], 0.0))
	_bones.shift[thigh + 1] = _bones.offset[thigh + 1] * bent.stretch
	_bones.shift[thigh + 2] = _bones.offset[thigh + 2] * bent.stretch
