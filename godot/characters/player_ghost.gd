class_name PlayerGhost
extends RefCounted
## The local player while he is dead: he hangs in the air about the truck and goes where it goes, however it shakes, looks where
## he likes, and drifts a little way round it. He has no body: nothing stops him and nobody sees him.

const FOLLOWS := 2.5                ## how fast he gets to where he wants to be: from where he died, too
const RISES := 3.0                  ## and how fast he takes the truck's ups and downs
const TOO_FAR := 30.0               ## metres: then he is there at once

var _player: Player
var _tuning: PlayerTuning
var _wants := Vector3.ZERO          ## from the truck, turned as it is, but level
var _off := Vector3.ZERO            ## where he is on his way there
var _level := 0.0                   ## the truck's height, without the bumps


func _init(player: Player) -> void:
	_player = player
	_tuning = player.tuning


func begin() -> void:
	var truck := Truck.here(_player)
	if truck == null:
		return
	_wants = _tuning.ghost_at + Vector3.RIGHT * _tuning.ghost_apart * (_player.slot - 1.5)
	_off = _heading(truck).inverse() * (_player.place().origin - truck.global_position)
	_level = truck.global_position.y
	if _off.length() > TOO_FAR:
		_off = _wants
		_player.put_on(truck, Transform3D(Basis.IDENTITY, _off))
	_player.change_to(truck)
	_player.yaw = PI                 # (he sees them drive on)
	_player.pitch = -0.3


func step(delta: float, intent: PlayerIntent) -> void:
	_player.velocity = Vector3.ZERO
	var truck := Truck.here(_player)
	if truck == null:
		_player.change_to(null)
		return
	_player.change_to(truck)
	var drift := Vector3(intent.move.x, float(intent.jump_held) - float(intent.crouch), intent.move.y)
	_wants += Basis(Vector3.UP, _player.yaw) * drift * _tuning.ghost_speed * delta
	_wants = _wants.clamp(_tuning.ghost_least, _tuning.ghost_most)
	_off = _off.lerp(_wants, 1.0 - exp(-FOLLOWS * delta))
	_level = lerpf(_level, truck.global_position.y, 1.0 - exp(-RISES * delta))
	var at := truck.global_position + _heading(truck) * _off
	at.y += _level - truck.global_position.y
	_player.shift_to(truck.global_transform.affine_inverse() * at + Deck.origin_of(truck))


func _heading(truck: Truck) -> Basis:
	return Basis(Vector3.UP, truck.global_basis.get_euler().y)
