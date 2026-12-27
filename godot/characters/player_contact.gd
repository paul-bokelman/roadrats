class_name PlayerContact
extends RefCounted
## What his body does to loose things: he pushes what he walks into. But when he is suddenly elsewhere, physics takes the jump
## for a movement and throws off whatever touched him, at 150 m/s: so for that moment nothing feels him.

const JUMPS := 0.25                 ## metres in one step: nobody walks, rides or falls that fast
const MOMENT := 2                   ## steps: one that physics makes without him
const PUSHES_FROM := 0.25           ## metres

var _mover: CharacterBody3D
var _passes := 0


func _init(mover: CharacterBody3D) -> void:
	_mover = mover


## Before his body is put there.
func goes_to(there: Vector3) -> void:
	if _mover.global_position.distance_squared_to(there) > JUMPS * JUMPS:
		_mover.collision_layer = 0
		_passes = MOMENT


func step() -> void:
	if _passes > 0:
		_passes -= 1
		if _passes == 0:
			_mover.collision_layer = Layers.PEOPLE


## Host: whoever walks into something loose moves it.
func push(velocity: Vector3) -> void:
	var way := Vector3(velocity.x, 0.0, velocity.z).normalized()
	var hit := KinematicCollision3D.new()
	if _mover.test_move(_mover.global_transform, way * PUSHES_FROM, hit):
		var thing := LooseThing.of(hit.get_collider() as Node)
		if thing != null:
			thing.push(way, hit.get_position())
