class_name PlayerLift
extends RefCounted
## He floats: up, slowly, however heavy he is. Nothing carries him along any more but the air, so what he stood on drives out
## from under him as soon as he is out of its shelter. Under a roof he bumps along. Whoever has hold of him can pull him about.

var _player: Player
var _tuning: PlayerTuning
var _speed := 0.0
var _left := 0.0
var _ray := PhysicsRayQueryParameters3D.new()


func _init(player: Player) -> void:
	_player = player
	_tuning = player.tuning
	_ray.collision_mask = Layers.WORLD | Layers.TRUCK | Layers.DECK
	_ray.exclude = [player.mover.get_rid()]


## speed: metres a second, upwards. No seconds: it is over.
func start(speed: float, seconds: float) -> void:
	_speed = speed
	_left = seconds
	_player.floating = seconds > 0.0
	if _player.floating:
		_player.on_floor = false
		_player.velocity.y = maxf(_player.velocity.y, 0.3)


func stop() -> void:
	_left = 0.0
	_player.floating = false


func step(delta: float, way: Vector3) -> void:
	_left -= delta
	if _left <= 0.0:
		stop()
		return
	var speed := _player.velocity
	if _player.holds_on:
		_player.velocity = speed.move_toward(Vector3.ZERO, _tuning.lift_holds * delta)
		return
	if _player.mover.is_on_ceiling():
		speed.y = -_speed * _tuning.lift_bumps
	speed.y = move_toward(speed.y, _speed, _tuning.lift_pull * delta)
	speed += _air() * delta
	if speed.dot(way) < _tuning.lift_swims:
		speed += way * _tuning.lift_steers * delta
	_player.velocity = speed


## What the air does to him, seen from what he is measured from.
func _air() -> Vector3:
	var goes := _player.true_velocity().slide(Vector3.UP)
	var slows := _player.frame().basis.inverse() * -goes * _tuning.lift_drag
	slows.y = 0.0
	var ride := _player.ride
	if ride == null:
		return slows
	return Vector3(ride.felt.x, 0.0, ride.felt.z) + slows * _exposed(ride)


## 0: in the shelter of the walls, or under a roof. 1: in the wind.
func _exposed(ride: Ride) -> float:
	_ray.from = _player.mover.global_position + Vector3.UP * _player.body_height()
	_ray.to = _ray.from + Vector3.UP * 3.0
	if not _player.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty():
		return 0.0
	return smoothstep(0.2, _tuning.lift_shelter, _player.in_frame().origin.y - ride.deck_height)
