class_name FigureFace
extends RefCounted
## What moves in his face: the big mouth, and the small eyes, which stay blank. And the price tag on the jacket's sleeve.

const TALKS := 0.06                 ## louder than this he is speaking

var _figure: Figure
var _bones: FigureBones
var _tuning: FigureTuning
var _eyes: int
var _jaw_bone: int
var _tag: int
var _blink := 1.0                   ## seconds to the next
var _look := FigureSpring.new()
var _voice := 0.0
var _speaks := 0.0
var _sway := FigureSpring.new()     ## the tag, sideways
var _nod := FigureSpring.new()      ## and forward
var _sleeve := Vector3.ZERO
var _sleeve_speed := Vector3.ZERO
var _sleeve_known := 0


func _init(figure: Figure) -> void:
	_figure = figure
	_bones = figure.bones
	_tuning = Figure.TUNING
	_eyes = _bones.find(&"eyes")
	_jaw_bone = _bones.find(&"jaw")
	_tag = _bones.find(&"tag")


func step(delta: float) -> void:
	_voice = lerpf(_voice, _figure.loudness, 1.0 - exp(-30.0 * delta))
	_speaks = 1.0 if _figure.loudness > TALKS else maxf(_speaks - delta * 3.0, 0.0)
	_blink -= delta
	if _blink < -_tuning.blink_seconds:
		_blink = randf_range(_tuning.blink_every.x, _tuning.blink_every.y)
	var shut := clampf(1.0 - absf(_blink + _tuning.blink_seconds * 0.5) / (_tuning.blink_seconds * 0.5), 0.0, 1.0)
	shut = maxf(shut, maxf(_figure.lounging.winces, _figure.lounging.yawns))
	_look_round(shut, delta)
	_speak()
	if _figure.outfit.worn(WearDef.Place.TOP).mesh == &"Top_jacket":
		_swing_tag(delta)


## The eyes get there first, the head after them.
func _look_round(shut: float, delta: float) -> void:
	var aside := clampf(_figure.gait.aim * 0.35, -_tuning.eyes_turn, _tuning.eyes_turn)
	_look.follow(aside, 420.0, 30.0, delta)
	_bones.turn[_eyes] = Quaternion(Vector3.UP, _look.at)
	_bones.shift[_eyes] = _bones.offset[_eyes] + Vector3.UP * clampf(_figure.look_pitch, -0.8, 0.8) * 0.03
	_bones.size(_eyes, Vector3(1.0, 1.0 - 0.9 * shut, 1.0))


## Silent, it hangs open, and so it does when he is knocked down. Speaking, it shuts between the words.
func _speak() -> void:
	var open := lerpf(1.0, clampf(_voice * 1.6, 0.0, 1.25), _speaks)
	if _figure.is_limp():
		open = maxf(open, 1.15)
	elif _figure.lounging.yawns > 0.0:
		open = lerpf(open, 1.35, _figure.lounging.yawns)
	elif _figure.drinks > 0.0:
		open = lerpf(open, 1.1, _figure.drinks)
	elif _voice > 0.02:
		_bones.turn[FigureBones.HEAD] *= Quaternion(Vector3.RIGHT, 0.1 * _voice)
	_bones.shift[_jaw_bone] = _bones.offset[_jaw_bone] + Vector3(0.0, 1.0, 0.15) * _tuning.jaw_travel * (1.0 - open)


## It hangs straight down from his sleeve, whatever the arm does.
func _swing_tag(delta: float) -> void:
	var sleeve := _bones.pose_of(FigureBones.FORE_L)
	var at := _figure.global_basis * (sleeve * _bones.offset[_tag]) + _figure.position
	var speed := (at - _sleeve) / maxf(delta, 0.001)
	var change := (speed - _sleeve_speed).limit_length(6.0) if _sleeve_known > 1 else Vector3.ZERO
	_sleeve_known += 1
	_sleeve_speed = speed
	_sleeve = at
	change = change * _figure.global_basis
	_sway.speed -= change.x * 5.0
	_nod.speed += change.z * 5.0
	_sway.follow(-0.15, 90.0, 2.2, delta)
	_nod.follow(0.0, 90.0, 2.2, delta)
	_sway.at = clampf(_sway.at, -1.6, 0.9)
	_nod.at = clampf(_nod.at, -1.4, 1.4)
	_bones.turn[_tag] = sleeve.basis.get_rotation_quaternion().inverse() * Quaternion.from_euler(Vector3(_nod.at, 0.0, _sway.at))
