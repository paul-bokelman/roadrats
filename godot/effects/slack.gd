class_name Slack
extends RefCounted
## Something that follows late and, the less it settles, swings past where it should stop.

const FINE := 0.2                   ## of its own time: a longer step is cut up, so it never blows up

var at := Vector2.ZERO
var speed := Vector2.ZERO


## quick: how fast it answers, in radians a second. settles: 1 stops there, less overshoots.
func follow(to: Vector2, quick: float, settles: float, delta: float) -> void:
	var parts := maxi(1, ceili(quick * delta / FINE))
	var part := delta / parts
	for i in parts:
		speed += ((to - at) * quick * quick - speed * 2.0 * settles * quick) * part
		at += speed * part


func forget() -> void:
	at = Vector2.ZERO
	speed = Vector2.ZERO
