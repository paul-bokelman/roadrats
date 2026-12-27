class_name PlayerLook
extends Node3D
## What is seen of a player: a scene with this script (or one that extends it), named by Player.LOOK. pose() puts it where he
## is drawn and moves it; the real model replaces the insides and keeps setup(), pose(), land() and hide_from_owner().

const OWN_LAYER := 1 << 1           ## seen by everybody but himself (project.godot: own_body)
const STRIDE := 0.72                ## metres between two steps

@export var bean: Node3D            ## origin at his feet
@export var colours: Array[Material] = []        ## by slot
@export var painted: Array[MeshInstance3D] = []

var _player: Player
var _walked := 0.0
var _down := 0.0
var _roll := 0.0
var _tall := 1.0
var _tilt := Quaternion.IDENTITY    ## of what he stands on: it changes at once when he gets on or off, he doesn't


func setup(player: Player) -> void:
	_player = player
	for part: MeshInstance3D in painted:
		part.material_override = colours[player.slot % colours.size()]


## His own machine: he doesn't look out of his own head. His shadow stays.
func hide_from_owner() -> void:
	for part: Node in find_children("*", "VisualInstance3D", true, false):
		(part as VisualInstance3D).layers = OWN_LAYER


## Every picture. at: his feet, and how what he stands on is turned.
func pose(at: Transform3D, delta: float) -> void:
	_tilt = _tilt.slerp(at.basis.get_rotation_quaternion(), 1.0 - exp(-18.0 * delta)) if _player.truck == null else at.basis.get_rotation_quaternion()
	global_transform = Transform3D(Basis(_tilt) * Basis(Vector3.UP, _player.yaw), at.origin)
	var flat := Vector3(_player.velocity.x, 0.0, _player.velocity.z).rotated(Vector3.UP, -_player.yaw)
	var speed := flat.length()
	_down = move_toward(_down, 1.0 if _player.down else 0.0, delta / (0.15 if _player.down else _player.tuning.up_seconds))
	_roll = _roll + speed * delta * 2.2 * signf(-flat.z) if _player.down else 0.0
	var walks := speed > 0.3 and _player.on_floor and _player.seat == null and not _player.down
	if walks:
		var before := floori(_walked / STRIDE)
		_walked += speed * delta
		if floori(_walked / STRIDE) != before:
			Audio.play(&"footstep", global_position, 0.7)
	var phase := _walked / STRIDE * PI
	var much := clampf(speed / _player.tuning.run_speed, 0.0, 1.0) if walks else 0.0
	bean.rotation = Vector3(-_down * PI * 0.5 - much * 0.12 - _roll, 0.0, sin(phase) * 0.09 * much)
	var tall := 1.0 if _player.seat == null else 0.8
	if _player.crouching and not _player.down:
		tall = _player.tuning.crouch_height / _player.tuning.height
	_tall = lerpf(_tall, tall, 1.0 - exp(-14.0 * delta))
	bean.scale.y = _tall
	var middle := _player.tuning.height * 0.5 * _tall      # (he tumbles about his middle, not his feet)
	bean.position = Vector3.UP * (absf(sin(phase)) * 0.05 * much + lerpf(middle, _player.tuning.radius, _down)) \
			- Basis.from_euler(bean.rotation) * Vector3.UP * middle


func land(speed: float) -> void:
	if speed > 1.5:
		Audio.play(&"land_hard" if speed > _player.tuning.falls_from * 0.6 else &"land", global_position)
