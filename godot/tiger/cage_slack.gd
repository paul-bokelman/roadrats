class_name CageSlack
extends RefCounted
## The cage on its last strap: it stays, but shifts to and fro as far as the strap gives, and bangs at the end of it. On the host.

var _tuning: CageTuning
var _at := Vector2.ZERO             ## out of its place: to the left, to the front
var _speed := Vector2.ZERO


func _init(tuning: CageTuning) -> void:
	_tuning = tuning


## Where it is then, seen from its place. felt: what the ride does to it. strapped: along it, where the strap is.
func step(felt: Vector3, strapped: float, delta: float) -> Transform3D:
	var push := Vector2(felt.x, felt.z)
	_speed = (_speed + push * delta).move_toward(Vector2.ZERO, _tuning.slack_grips * delta)
	_at += _speed * delta
	for axis: int in [0, 1]:
		var most := _tuning.slack[axis]
		if absf(_at[axis]) > most:
			_at[axis] = signf(_at[axis]) * most
			_speed[axis] *= -0.2
	return Transform3D(Basis(Vector3.UP, -signf(strapped) * _at.x * _tuning.slack_turns), Vector3(_at.x, 0.0, _at.y))


func stop() -> void:
	_at = Vector2.ZERO
	_speed = Vector2.ZERO
