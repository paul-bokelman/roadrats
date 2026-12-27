class_name PlayerModifier
extends RefCounted
## Something that bends a player's controls or his sight for a while (beer, legs that won't stop). Extend it, override what it
## needs, and on his own machine:  player.local.add_modifier(it)  ...  player.local.remove_modifier(it)
## They work in the order they were added, each on what the last one made of it.


## What is added to the camera, after it has been placed.
class Sight:
	var turn := Vector3.ZERO        ## radians: up, left, and rolled to the left
	var offset := Vector3.ZERO      ## metres, seen from the camera: right, up, back
	var scale := 1.0                ## of how much he sees: 1.2 is a fifth wider

	func clear() -> void:
		turn = Vector3.ZERO
		offset = Vector3.ZERO
		scale = 1.0


## Every physics step: what he wants, on its way to his feet and the wheel. It may change anything in it: move, run, pace, buttons.
func steer(_intent: PlayerIntent, _delta: float) -> void:
	pass


## Every picture: how far he turned (radians to the right and down), on its way to his eyes. Returns what comes of it.
func aim(turned: Vector2, _delta: float) -> Vector2:
	return turned


## Every picture: adds to what he sees.
func see(_sight: Sight, _delta: float) -> void:
	pass
