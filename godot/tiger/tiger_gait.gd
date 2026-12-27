class_name TigerGait
extends RefCounted
## The tiger's four feet, and what walking does to its trunk. A paw on the floor stays exactly where it stands, seen from what
## the tiger is on, until it is lifted. Walking: left hind, left fore, right hind, right fore, three feet down, the head
## still and the shoulder blades working. Fast: bounds, off both hind legs. On the spot it steps when a foot stands wrong.

const WALK: Array[float] = [0.25, 0.75, 0.0, 0.5]        ## when each lands, of a whole cycle; by TigerPose.Leg
const BOUND: Array[float] = [0.56, 0.47, 0.0, 0.09]
const SIDES: Array[float] = [1.0, -1.0, 1.0, -1.0]
const HOLDS := 0.42                 ## metres from under its joint that a paw can stay behind, at most

var phase := 0.0
var run := 0.0                      ## 0 walking, 1 bounding
var going := 0.0                    ## 0 standing, 1 on its way, easing between them
var foot: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      ## the ball of each paw, seen from what it stands on
var facing: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
var ball: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      ## and seen from the tiger
var home: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      ## where each belongs, seen from the tiger
var heel: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]      ## how far the back of the paw is up, radians
var carries: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0]   ## how much weight is on it
var room := Vector3.ZERO             ## half the room for its feet, seen from what it stands on: +-X, -Z, +Z. Zero: the open
var landed := 0                     ## paws put down since the last picture, as a mask

var _tuning: TigerTuning
var _from: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _step: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0]     ## how far a step is; 1: it stands
var _begins: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]   ## how much of its time in the air was over when it was lifted
var _since: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
var _started := false


func _init(tuning: TigerTuning) -> void:
	_tuning = tuning


## Every foot where it belongs, at once: it was put there, or lands from a leap.
func plant(place: Transform3D, bend: float, lying: float) -> void:
	_find_homes(bend, lying)
	for leg in 4:
		foot[leg] = place * home[leg]
		facing[leg] = place.basis.get_euler().y
		_step[leg] = 1.0
		heel[leg] = 0.0
	_started = true


## What it stands on is another thing now: by takes places on the old one to the new one.
func change_floor(by: Transform3D) -> void:
	var turned := by.basis.get_euler().y
	for leg in 4:
		foot[leg] = by * foot[leg]
		_from[leg] = by * _from[leg]
		facing[leg] += turned


## place, velocity, turning: seen from what it stands on. asks: which paws something else holds, and where.
func step(place: Transform3D, velocity: Vector3, turning: float, bend: float, lying: float, asks: TigerPose, delta: float) -> void:
	if not _started:
		plant(place, bend, lying)
	_find_homes(bend, lying)
	if room != Vector3.ZERO:
		for leg in 4:
			home[leg] = place.affine_inverse() * _between_the_bars(place * home[leg])
	landed = 0
	var speed := Vector2(velocity.x, velocity.z).length()
	run = move_toward(run, smoothstep(_tuning.bounds_from, _tuning.bounds_from * 1.35, speed), delta * 5.0)
	var walks := speed > _tuning.still and lying < 0.3
	going = move_toward(going, 1.0 if walks else 0.0, delta * 4.0)
	if walks:
		_walk(place, velocity, speed, turning, delta)
	else:
		_stand(place, delta)
	var back := place.affine_inverse()
	for leg in 4:
		if asks.free[leg] > 0.99:
			_step[leg] = 0.0                  # (let go, it comes down from there in a step of its own)
			_begins[leg] = 0.0
			foot[leg] = place * asks.paw[leg]
			_from[leg] = foot[leg]
			heel[leg] = asks.toes[leg]
		elif room != Vector3.ZERO and asks.free[leg] <= 0.0:
			foot[leg] = foot[leg].lerp(_between_the_bars(foot[leg]), 1.0 - exp(-20.0 * delta))
		ball[leg] = back * foot[leg]
		carries[leg] = move_toward(carries[leg], 1.0 if _step[leg] >= 1.0 and asks.free[leg] < 0.5 else 0.0, delta * 9.0)


func _between_the_bars(at: Vector3) -> Vector3:
	return Vector3(clampf(at.x, -room.x, room.x), at.y, clampf(at.z, -room.y, room.z))


func _find_homes(bend: float, lying: float) -> void:
	var narrow := lerpf(1.0, _tuning.narrow, going)
	var half := Vector3(0.0, 0.0, -TigerBody.BACK).rotated(Vector3.UP, bend * 0.5) + Vector3(0.0, 0.0, TigerBody.CHEST_AT)
	for side in 2:
		home[side] = Vector3(SIDES[side] * _tuning.stance.x * narrow, 0.0, _tuning.stance.y)
		home[side + 2] = half + Vector3(SIDES[side] * lerpf(_tuning.stance.x * narrow, 0.21, lying), 0.0, _tuning.stance.z + lying * 0.25).rotated(Vector3.UP, bend)


func _walk(place: Transform3D, velocity: Vector3, speed: float, turning: float, delta: float) -> void:
	var stride := lerpf(lerpf(_tuning.stride_slow, _tuning.stride, clampf(speed / _tuning.prowl_speed, 0.0, 1.0)), _tuning.stride_bound, run)
	var seconds := stride / speed
	var duty := lerpf(_tuning.duty, _tuning.duty_bound, run)
	phase = fposmod(phase + delta / seconds, 1.0)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	for leg in 4:
		var part := fposmod(phase - lerpf(WALK[leg], BOUND[leg], run), 1.0)
		_since[leg] += delta
		var gone := (part - duty) / (1.0 - duty)
		if part >= duty and _step[leg] >= 1.0 and gone < 0.6:
			_step[leg] = 0.0
			_from[leg] = foot[leg]
			_begins[leg] = gone
		if part >= duty and _step[leg] < 1.0:
			var along := maxf((gone - _begins[leg]) / (1.0 - _begins[leg]), minf(_step[leg] + 0.001, 0.999))
			var left := (1.0 - along) * (1.0 - duty) * seconds
			var ahead := (flat * (left + duty * seconds * 0.5)).limit_length(HOLDS * 1.6)
			var spot := place * (home[leg].rotated(Vector3.UP, clampf(turning * left, -0.8, 0.8))) + ahead
			_swing(leg, along, spot, place.basis.get_euler().y + turning * left, lerpf(_tuning.lift, _tuning.lift_bound, run))
		elif _step[leg] < 1.0 and absf(foot[leg].y - place.origin.y) > 0.05:
			_swing(leg, minf(_step[leg] + delta / _tuning.step_seconds, 1.0), place * home[leg] + flat * 0.1, place.basis.get_euler().y, 0.0)
		elif _step[leg] < 1.0:
			_put_down(leg)
		if _step[leg] >= 1.0:
			var progress := clampf(part / duty, 0.0, 1.0)
			heel[leg] = lerpf(-0.12, 0.75, smoothstep(0.45, 1.0, progress)) * lerpf(0.75, 1.0, run)
			var off := foot[leg] - place * home[leg]
			off.y = 0.0
			if off.length() > HOLDS:                 # (it can't stay that far behind)
				foot[leg] -= off - off.limit_length(HOLDS)


## One foot after the other until all stand where they belong.
func _stand(place: Transform3D, delta: float) -> void:
	var worst := -1
	var most := _tuning.steps_from
	var busy := 0
	for leg in 4:
		_since[leg] += delta
		if _step[leg] < 1.0:
			busy += 1
			_swing(leg, minf(_step[leg] + delta / _tuning.step_seconds, 1.0), place * home[leg], place.basis.get_euler().y, _tuning.lift * 0.8)
			if _step[leg] >= 1.0:
				_put_down(leg)
			continue
		heel[leg] = lerpf(heel[leg], 0.0, 1.0 - exp(-12.0 * delta))
		var off := foot[leg].distance_to(place * home[leg]) + absf(wrapf(facing[leg] - place.basis.get_euler().y, -PI, PI)) * 0.08
		if off > most and _since[leg] > 0.05:
			most = off
			worst = leg
	if worst >= 0 and (busy == 0 or (busy == 1 and most > _tuning.steps_from * 2.5)):
		_step[worst] = 0.0
		_begins[worst] = 0.0
		_from[worst] = foot[worst]


func _swing(leg: int, along: float, spot: Vector3, yaw: float, lift: float) -> void:
	_step[leg] = along
	var over := smoothstep(0.0, 1.0, along)
	foot[leg] = _from[leg].lerp(spot, over)
	foot[leg].y = lerpf(_from[leg].y, spot.y, over) + lift * sin(PI * pow(along, 0.8))
	facing[leg] = lerp_angle(facing[leg], yaw, over)
	heel[leg] = lerpf(maxf(heel[leg], 0.0) if along < 0.15 else 0.95, -0.15, smoothstep(0.15, 0.95, along))


func _put_down(leg: int) -> void:
	_step[leg] = 1.0
	_since[leg] = 0.0
	landed |= 1 << leg


# --- What it does to the trunk ------------------------------------------------------------------------------------------------------

## Up and down, twice in a walking cycle; in bounds once for each time it flies.
func bob() -> float:
	return going * lerpf(-cos(TAU * 2.0 * (phase - 0.08)) * _tuning.bob, cos(TAU * 2.0 * (phase - 0.43)) * _tuning.bob_bound, run)


## + bent together, - stretched out.
func hunch() -> float:
	return going * run * cos(TAU * (phase - 0.95)) * _tuning.hunch_bound


func pitch() -> float:
	return -going * run * cos(TAU * (phase - 0.17)) * _tuning.pitch_bound


## + when its left side carries it. hind: the hips, else the shoulders.
func side(hind: bool) -> float:
	return going * (1.0 - run) * cos(TAU * (phase - (0.33 if hind else 0.58)))


## A shoulder blade goes back with the paw and stands up while it carries.
func blade(leg: int) -> Vector3:
	var back := clampf(ball[leg].z - home[leg].z, -HOLDS, HOLDS)
	return Vector3(0.0, (carries[leg] - 0.6) * _tuning.blade_up * going, back * _tuning.blade_goes)
