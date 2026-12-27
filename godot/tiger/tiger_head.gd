class_name TigerHead
extends RefCounted
## The tiger's neck, head and face: the head turns to what it watches and stays still while the body works under it; the eyes
## go first. Blinking, ears, jaw and lids.

const EYES_UP := 0.05               ## its eyes are over the middle of its head

var stalk := 0.0                    ## how far its head hangs down in walking and slinking

var _body: TigerBody
var _bones: TigerBones
var _tuning: TigerTuning
var _yaw := 0.0
var _pitch := 0.0
var _eye := Vector2.ZERO
var _blink := 1.0                   ## seconds until the next
var _flick := 2.0
var _flicks := 0                    ## which ear
var _flicked := 9.0                 ## seconds ago
var _ears := 0.0
var _jaw := 0.0


func _init(body: TigerBody) -> void:
	_body = body
	_bones = body.bones
	_tuning = TigerBody.TUNING


func step(delta: float) -> void:
	var asks := _body.asks
	var chest := _bones.face[TigerBones.CHEST]
	var level := chest.get_euler(EULER_ORDER_YXZ)
	var seat := _bones.at[TigerBones.CHEST] + chest * (_bones.offset[TigerBones.NECK] + _bones.offset[TigerBones.HEAD])
	var way := _body.from_floor(_body.watches) - seat
	var yaw := 0.0
	var pitch := 0.0
	if way.length_squared() > 0.01 and asks.gaze > 0.0:
		yaw = wrapf(atan2(way.x, way.z) - level.y, -PI, PI)
		pitch = -atan2(way.y - EYES_UP, maxf(Vector2(way.x, way.z).length(), 0.3))
		if absf(yaw) > 2.7:                      # (straight behind it: it doesn't throw its head from side to side)
			yaw = 2.7 * signf(_yaw) if absf(_yaw) > 0.1 else yaw
	var wants := Vector2(clampf(yaw, -_tuning.looks_round, _tuning.looks_round), clampf(pitch, -_tuning.looks_up, _tuning.looks_down)) * asks.gaze
	var follows := 1.0 - exp(-_tuning.head_rate * delta)
	_yaw += (wants.x - _yaw) * follows
	_pitch += (wants.y - _pitch) * follows

	var hangs := asks.neck + stalk
	var neck := chest * Quaternion.from_euler(Vector3(hangs + _pitch * 0.3, _yaw * 0.45 + asks.head.y * 0.4, 0.0))
	_bones.face_to(TigerBones.NECK, neck)
	var whole := Quaternion.from_euler(Vector3(_pitch + asks.head.x + level.x * 0.25, level.y + _yaw + asks.head.y, level.z * 0.3 - asks.head.z - _yaw * 0.12))
	_bones.face_to(TigerBones.HEAD, whole)

	_jaw += (asks.jaw - _jaw) * (1.0 - exp(-28.0 * delta))
	_bones.turn[TigerBones.JAW] = Quaternion(Vector3.RIGHT, _jaw * 0.68)
	_look(Vector2(yaw, pitch) * asks.gaze, delta)
	_lids(delta)
	_turn_ears(delta)


func _look(wants: Vector2, delta: float) -> void:
	var most := _tuning.eye_most
	var off := Vector2(clampf(wants.x - _yaw, -most, most), clampf(wants.y - _pitch, -most * 0.6, most * 0.6))
	_eye = _eye.lerp(off, 1.0 - exp(-22.0 * delta))
	var turned := Quaternion.from_euler(Vector3(_eye.y, _eye.x, 0.0))
	_bones.turn[TigerBones.EYE_L] = turned
	_bones.turn[TigerBones.EYE_R] = turned


func _lids(delta: float) -> void:
	var asks := _body.asks
	_blink -= delta
	var shut := asks.lids
	if _blink < 0.0:
		shut = maxf(shut, sin(PI * clampf(-_blink / _tuning.blink_seconds, 0.0, 1.0)))
		if _blink < -_tuning.blink_seconds:
			_blink = randf_range(_tuning.blinks_every.x, _tuning.blinks_every.y) * (1.0 + _body.temper)
	var glare := maxf(asks.snarl, _body.temper * 0.6) * (1.0 - shut)
	for side in 2:
		var mirror := 1.0 if side == 0 else -1.0
		var axes := _bones.axes[TigerBones.LID_UP_L + side]
		_bones.turn[TigerBones.LID_UP_L + side] = Quaternion(-axes.x, deg_to_rad(30.0 * shut + 2.0 * glare)) * Quaternion(axes.y, deg_to_rad(9.0) * glare * mirror)
		_bones.turn[TigerBones.LID_LOW_L + side] = Quaternion(-axes.x, deg_to_rad(-16.0 * shut - 10.0 * glare))


func _turn_ears(delta: float) -> void:
	_flick -= delta
	_flicked += delta
	if _flick < 0.0:
		_flick = randf_range(_tuning.flicks_every.x, _tuning.flicks_every.y)
		_flicks = randi() % 2
		_flicked = 0.0
	_ears += (_body.asks.ears - _ears) * (1.0 - exp(-9.0 * delta))
	for side in 2:
		var mirror := 1.0 if side == 0 else -1.0
		var twitch := sin(minf(_flicked * 14.0, PI * 2.0)) * exp(-_flicked * 5.0) if side == _flicks else 0.0
		_bones.turn[TigerBones.EAR_L + side] = Quaternion.from_euler(Vector3(-0.84 * _ears, (0.35 * twitch + clampf(_yaw * mirror, -0.2, 0.2) * 0.4) * mirror, -0.45 * _ears * mirror + 0.25 * twitch * mirror))
