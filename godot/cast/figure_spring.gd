class_name FigureSpring
extends RefCounted
## A number that follows another and swings past it.

var at := 0.0
var speed := 0.0


func follow(target: float, stiff: float, drag: float, delta: float) -> float:
	speed = (speed + (target - at) * stiff * delta) / (1.0 + drag * delta)
	at += speed * delta
	return at
