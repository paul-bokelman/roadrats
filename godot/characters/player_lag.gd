class_name PlayerLag
extends RefCounted
## Up a step a player's body is at once; he is seen to follow. How far he is seen from where he is, in his own frame.

var now := Vector3.ZERO

var _before := Vector3.ZERO


func begin_step(faster: float, delta: float) -> void:
	_before = now
	now *= exp(-faster * delta)


## His body has just moved; by: from where it is to where it was.
func add(by: Vector3, most: float) -> void:
	now = (now + by).limit_length(most)


func stop() -> void:
	now = Vector3.ZERO
	_before = Vector3.ZERO


func turn(by: float) -> void:
	now = now.rotated(Vector3.UP, by)
	_before = _before.rotated(Vector3.UP, by)


## In this picture.
func shown() -> Vector3:
	return _before.lerp(now, Engine.get_physics_interpolation_fraction())
