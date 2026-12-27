class_name Blows
extends RefCounted
## Feels when a Ride runs into something: speed that goes faster than any brake takes it. Only on the machine that moves it.

var _numbers: RideNumbers
var _speeds: Array[Vector3] = []     ## in the last moments
var _worst := 0.0
var _wait := 0.0


func _init(numbers: RideNumbers) -> void:
	_numbers = numbers


## Somebody else moves it from now on: the blow that isn't over yet, or 0.
func cut_short() -> float:
	var hit := _worst
	forget()
	return hit


## It was put somewhere, or another machine has moved it: that was no blow.
func forget() -> void:
	_speeds.clear()
	_worst = 0.0


## Metres a second that a blow took off it, once it is over; 0: none.
func step(delta: float, velocity: Vector3) -> float:
	_wait -= delta
	_speeds.append(velocity)
	if _speeds.size() > ceili(_numbers.crash_window / delta):
		_speeds.pop_front()
	var lost := _lost(_speeds[0], velocity)
	if lost > _numbers.crash_from and _wait <= 0.0:
		_worst = maxf(_worst, lost)
	elif _worst > 0.0:
		var hit := _worst
		_worst = 0.0
		_wait = _numbers.crash_wait
		return hit
	return 0.0


## What a wall takes off its speed, or the ground off its fall: whichever is more.
static func _lost(was: Vector3, is_now: Vector3) -> float:
	var along := Vector2(was.x, was.z).length() - Vector2(is_now.x, is_now.z).length()
	var fell := minf(is_now.y, 0.0) - was.y
	return maxf(maxf(along, fell), 0.0)
