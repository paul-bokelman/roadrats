class_name TigerTail
extends RefCounted
## The tiger's tail: it hangs, curls round where there is no room, lags behind every turn, swishes harder the angrier the
## tiger is, and its end flicks now and then.

const WRAPS: Array[float] = [0.35, 0.49, 0.6, 0.6, 0.52, 0.45]      ## round it, by joint
const LIES: Array[float] = [-0.45, 0.14, 0.45, 0.38, 0.07, -0.2]    ## along the floor
const STRETCHED: Array[float] = [0.3, 0.3, 0.2, 0.05, -0.2, -0.3]   ## out behind it, bounding

var _body: TigerBody
var _bones: TigerBones
var _tuning: TigerTuning
var _yaw: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _yaw_speed: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _pitch: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _time := randf() * 9.0
var _flick := 1.5
var _flicked := 9.0
var _flicks := 1.0


func _init(body: TigerBody) -> void:
	_body = body
	_bones = body.bones
	_tuning = TigerBody.TUNING


func step(turning: float, bend: float, delta: float) -> void:
	var asks := _body.asks
	var temper := _body.temper
	_time += delta * lerpf(1.0, 2.6, temper)
	_flick -= delta
	_flicked += delta
	if _flick < 0.0:
		_flick = randf_range(_tuning.flicks_every.x, _tuning.flicks_every.y) * lerpf(1.2, 0.5, temper)
		_flicked = 0.0
		_flicks = -_flicks
	var wraps := clampf(_body.curl + asks.tail_side, -1.0, 1.0)
	var swish := lerpf(_tuning.swish, _tuning.swish_angry, temper)
	var tip := sin(minf(_flicked * 11.0, TAU)) * exp(-_flicked * 3.0) * _flicks
	var run := _body.gait.run * _body.gait.going
	var lying := _body.down()
	for i in TigerBones.TAILS:
		var part := float(i) / (TigerBones.TAILS - 1)
		var yaw := -WRAPS[i] * wraps + sin(_time * 1.9 - i * 0.75) * swish * (0.25 + 0.75 * part) * (1.0 - 0.6 * absf(wraps))
		yaw += tip * 0.7 * maxf(part - 0.5, 0.0) * 2.0
		yaw -= clampf(turning, -6.0, 6.0) * 0.05 + bend * 0.04
		_yaw_speed[i] = (_yaw_speed[i] + (yaw - _yaw[i]) * (150.0 - 70.0 * part) * delta) / (1.0 + 13.0 * delta)
		_yaw[i] += _yaw_speed[i] * delta
		var pitch := asks.tail_up * (0.55 - 0.18 * i) + STRETCHED[i] * run + LIES[i] * lying - 0.04 * absf(wraps) + sin(_time * 1.3 - i * 0.8) * 0.05
		_pitch[i] = lerpf(_pitch[i], pitch, 1.0 - exp(-(9.0 - 4.0 * part) * delta))
		var bone := TigerBones.TAIL + i
		_bones.turn[bone] = Quaternion.from_euler(Vector3(_pitch[i], _yaw[i], 0.0))
