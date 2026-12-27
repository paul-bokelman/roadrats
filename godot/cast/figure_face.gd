class_name FigureFace
extends RefCounted
## What moves in his face, and the odd thing about each of them: moustache, big mouth, eyelid, comb-over, ears, price tag.
## The face itself stays blank.

const TALKS := 0.06                 ## louder than this he is speaking

var _figure: Figure
var _bones: FigureBones
var _tuning: FigureTuning
var _eyes: int
var _mouth: int
var _odd: Array[int] = []
var _blink := 1.0                   ## seconds to the next
var _look := FigureSpring.new()
var _voice := 0.0
var _speaks := 0.0
var _bob := FigureSpring.new()      ## what the odd thing does, up and down
var _sway := FigureSpring.new()     ## and sideways
var _nod := FigureSpring.new()      ## and forward
var _head := Vector3.ZERO
var _head_speed := Vector3.ZERO
var _time := 0.0
var _known := false
var _sleeve := Vector3.ZERO
var _sleeve_speed := Vector3.ZERO
var _sleeve_known := 0


func _init(figure: Figure) -> void:
	_figure = figure
	_bones = figure.bones
	_tuning = Figure.TUNING
	_eyes = _bones.find(&"eyes")
	_mouth = _bones.find(&"mouth")
	for bone: StringName in [&"tash_L", &"tash_R", &"jaw", &"lid", &"hair", &"hair_tip", &"ear_L", &"ear_R", &"tag"]:
		if _bones.find(bone) >= 0:
			_odd.append(_bones.find(bone))


func step(delta: float) -> void:
	_time += delta
	_voice = lerpf(_voice, _figure.loudness, 1.0 - exp(-30.0 * delta))
	_speaks = 1.0 if _figure.loudness > TALKS else maxf(_speaks - delta * 3.0, 0.0)
	var jolt := _jolt(delta)
	_blink -= delta
	if _blink < -_tuning.blink_seconds:
		_blink = randf_range(_tuning.blink_every.x, _tuning.blink_every.y)
	var shut := clampf(1.0 - absf(_blink + _tuning.blink_seconds * 0.5) / (_tuning.blink_seconds * 0.5), 0.0, 1.0)
	if _eyes >= 0:
		_look_round(shut, delta)
	if _mouth >= 0:
		_bones.size(_mouth, Vector3(1.0 - 0.25 * _voice, 1.0 + 4.5 * _voice, 1.0))
	if _voice > 0.02:
		_bones.turn[FigureBones.HEAD] *= Quaternion(Vector3.RIGHT, 0.1 * _voice)
	match _figure.guy.oddity:
		GuyDef.Oddity.MOUSTACHE: _moustache(jolt, delta)
		GuyDef.Oddity.MOUTH: _jaw()
		GuyDef.Oddity.EYELID: _eyelid(shut)
		GuyDef.Oddity.HAIR: _hair(jolt, delta)
		GuyDef.Oddity.EARS: _ears(jolt, delta)
		GuyDef.Oddity.TAG: _tag(delta)


## By how much his head's speed changed: what is loose on it goes the other way.
func _jolt(delta: float) -> Vector3:
	var at := _figure.position + _bones.pose_of(FigureBones.HEAD).origin
	var speed := (at - _head) / maxf(delta, 0.001)
	var change := (speed - _head_speed).limit_length(6.0) if _known else Vector3.ZERO
	_known = _head != Vector3.ZERO
	_head = at
	_head_speed = speed
	return change


## The eyes get there first, the head after them.
func _look_round(shut: float, delta: float) -> void:
	var aside := clampf(_figure.gait.aim * 0.35, -_tuning.eyes_turn, _tuning.eyes_turn)
	_look.follow(aside, 420.0, 30.0, delta)
	_bones.turn[_eyes] = Quaternion(Vector3.UP, _look.at)
	_bones.shift[_eyes] = _bones.offset[_eyes] + Vector3.UP * clampf(_figure.look_pitch, -0.8, 0.8) * 0.03
	if _figure.guy.oddity != GuyDef.Oddity.EYELID:
		_bones.size(_eyes, Vector3(1.0, 1.0 - 0.9 * shut, 1.0))


func _moustache(jolt: Vector3, delta: float) -> void:
	_bob.speed -= jolt.y * 0.2
	_bob.follow(_voice * 0.55, 330.0, 9.0, delta)
	_sway.speed -= jolt.dot(_figure.global_basis.x) * 0.5
	_sway.follow(0.0, 200.0, 8.0, delta)
	var flap := clampf(_bob.at, -0.35, 0.6)
	_bones.turn[_odd[0]] = Quaternion(Vector3.BACK, -flap + clampf(_sway.at, -0.3, 0.3))
	_bones.turn[_odd[1]] = Quaternion(Vector3.BACK, flap + clampf(_sway.at, -0.3, 0.3))
	for bone: int in _odd:
		_bones.shift[bone] = _bones.offset[bone] + Vector3.UP * clampf(_bob.at * 0.03, -0.02, 0.03)


## Silent, it hangs open. Speaking, it shuts between the words.
func _jaw() -> void:
	var open := lerpf(1.0, clampf(_voice * 1.6, 0.0, 1.25), minf(_speaks, 1.0))
	_bones.shift[_odd[0]] = _bones.offset[_odd[0]] + Vector3(0.0, 0.115, 0.018) * (1.0 - open)


func _eyelid(shut: float) -> void:
	var up := 0.022 * _voice + clampf(_figure.look_pitch, -0.6, 0.6) * 0.03 + (0.02 if not _figure.on_floor else 0.0)
	_bob.follow(up, 500.0, 30.0, 0.016)
	_bones.shift[_odd[0]] = _bones.offset[_odd[0]] + Vector3(0.0, lerpf(_bob.at, -0.062, shut), 0.0)


## The wind gets under it and it stands up like a lid.
func _hair(jolt: Vector3, delta: float) -> void:
	var air := maxf(_figure.wind, 0.0) + _head_speed.length()
	var lifts := smoothstep(_tuning.hair_lifts_from, _tuning.hair_up_at, air)
	var flutter := sin(_time * 23.0) * 0.6 + sin(_time * 37.0) * 0.4
	_bob.speed -= jolt.y * 0.35
	_bob.follow(lifts * (1.45 + 0.25 * flutter), 160.0, 9.0, delta)
	_bob.at = clampf(_bob.at, 0.0, 2.1)
	_sway.follow(_bob.at * 0.45 + lifts * 0.3 * sin(_time * 29.0), 120.0, 7.0, delta)
	_bones.turn[_odd[0]] = Quaternion(Vector3.BACK, _bob.at * 0.75)
	_bones.turn[_odd[1]] = Quaternion(Vector3.BACK, clampf(_sway.at, -0.1, 1.2))


func _ears(jolt: Vector3, delta: float) -> void:
	_bob.speed -= jolt.y * 0.7
	_bob.follow(_voice * 0.25, 260.0, 6.0, delta)
	_nod.speed += jolt.dot(_figure.global_basis.z) * 0.8
	_nod.follow(0.0, 220.0, 6.0, delta)
	var flap := clampf(_bob.at, -0.6, 0.6)
	var back := clampf(_nod.at, -0.5, 0.7)
	_bones.turn[_odd[0]] = Quaternion.from_euler(Vector3(0.0, back, -flap))
	_bones.turn[_odd[1]] = Quaternion.from_euler(Vector3(0.0, -back, flap))


## It hangs straight down from his sleeve, whatever the arm does.
func _tag(delta: float) -> void:
	var sleeve := _bones.pose_of(FigureBones.FORE_L)
	var at := _figure.global_basis * (sleeve * _bones.offset[_odd[0]]) + _figure.position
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
	_bones.turn[_odd[0]] = sleeve.basis.get_rotation_quaternion().inverse() * Quaternion.from_euler(Vector3(_nod.at, 0.0, _sway.at))
