class_name PlayerLook
extends Node3D
## What is seen of a player: a scene with a script that extends this one, named by Player.LOOK. Everything here is what the player
## tells it.

const OWN_LAYER := 1 << 1           ## seen by everybody but himself (project.godot: own_body)

var _player: Player


func setup(player: Player) -> void:
	_player = player


## His own machine: he doesn't look out of his own head. His shadow stays.
func hide_from_owner() -> void:
	pass


func wear(_outfit: Outfit) -> void:
	pass


## Every picture, before pose(). 0.5: half as big.
func resize(_factor: float) -> void:
	pass


## Every picture. at: his feet, and how what he stands on is turned.
func pose(at: Transform3D, _delta: float) -> void:
	global_transform = at


func land(speed: float) -> void:
	if speed > 1.5:
		Audio.play(&"land_hard" if speed > _player.tuning.falls_from * 0.6 else &"land", global_position)
