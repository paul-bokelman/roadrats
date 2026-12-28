class_name Slip
extends RefCounted
## Something shown on this machine has to be somewhere else from one step to the next (another machine moves it now, or it
## is measured from something else). It doesn't jump: it starts from where it was seen and makes up the difference.

const PER_METRE := 0.2              ## seconds
const LEAST := 0.2
const MOST := 1.5
const TOO_FAR := 30.0               ## metres: then it was put there

var _at := Vector3.ZERO
var _turn := Quaternion.IDENTITY
var _seconds := LEAST
var _left := 0.0


func begin(seen: Transform3D, really: Transform3D) -> void:
	_at = seen.origin - really.origin
	_turn = seen.basis.get_rotation_quaternion() * really.basis.get_rotation_quaternion().inverse()
	_seconds = clampf(_at.length() * PER_METRE, LEAST, MOST)
	_left = _seconds if _at.length() < TOO_FAR else 0.0


func stop() -> void:
	_left = 0.0


## Whether it is drawn where it really is again.
func is_over() -> bool:
	return _left <= 0.0


func step(delta: float) -> void:
	_left = maxf(0.0, _left - delta)


func on(really: Transform3D) -> Transform3D:
	if _left <= 0.0:
		return really
	var part := smoothstep(0.0, 1.0, _left / _seconds)
	return Transform3D(Basis(Quaternion.IDENTITY.slerp(_turn, part)) * really.basis, really.origin + _at * part)
