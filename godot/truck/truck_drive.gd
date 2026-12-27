class_name TruckDrive
extends RideWheels
## What makes the truck go: steering, engine and brakes, on RideWheels.

var braking := 0.0                  ## what its brakes do now, at most (metres per second per second): the trailer's work with them

var works := 0.0                    ## the share of its pull that the engine gives now

var _truck: Truck
var _tuning: TruckTuning


func _init(truck: Truck) -> void:
	super(truck)
	_truck = truck
	_tuning = truck.tuning
	var front := -INF
	var rear := INF
	for wheel: Wheel in wheels:
		front = maxf(front, wheel.at.z)
		rear = minf(rear, wheel.at.z)
	var on_front := (truck.center_of_mass.z - rear) / (front - rear)
	for wheel: Wheel in wheels:
		wheel.front = wheel.at.z > truck.center_of_mass.z
		wheel.share = (on_front if wheel.front else 1.0 - on_front) * 0.5


## Radians the front wheels are turned, to the right.
func angle() -> float:
	return steer * most_angle(_truck.forward_speed())


## How far they turn at this speed. Fast, only as far as the tyres can follow: anybody can drive it.
func most_angle(speed: float) -> float:
	var between := wheels[0].at.z - wheels[-1].at.z
	return minf(deg_to_rad(_tuning.steer_degrees), atan(absf(between) * _tuning.steer_sideways / maxf(speed * speed, 0.01)))


func turn_wheel(delta: float, to: float) -> void:
	var back := absf(to) < absf(steer) or to * steer < 0.0
	steer = move_toward(steer, clampf(to, -1.0, 1.0), (_tuning.steer_back if back else _tuning.steer_in) * delta)


func step(delta: float, controls: TruckControls) -> void:
	turn_wheel(delta, controls.steer)
	feel(delta)
	var speed := _truck.forward_speed()
	var stopping := _stop(controls, speed)
	braking = maxf(0.0, stopping - _tuning.engine_brake)
	var engine := _pull(controls.go, speed) if _truck.engine_on else 0.0
	works = absf(engine) / _tuning.pull
	var by_hand := _by_hand(controls, speed)
	if by_hand != 0.0:
		roll(delta, by_hand * _tows(), 0.0, false)
	else:
		roll(delta, engine * _tows(), stopping, controls.handbrake)


## What the engine does, in metres per second per second.
func _pull(go: float, speed: float) -> float:
	if go > 0.0 and speed > -STANDING:
		return go * _tuning.pull * (1.0 - pow(clampf(speed / _tuning.top_speed, 0.0, 1.0), 3.0))
	if go < 0.0 and speed < STANDING:
		return go * _tuning.pull * (1.0 - pow(clampf(-speed / _tuning.top_reverse, 0.0, 1.0), 3.0))
	return 0.0


## What people who walk against it do, with its engine off and nobody's foot or hand on a brake.
func _by_hand(controls: TruckControls, speed: float) -> float:
	var many := absi(_truck.push.strength)
	var braked := controls.go * speed < 0.0 and absf(speed) >= STANDING or controls.handbrake and not _truck.handbrake_on
	if many == 0 or _truck.engine_on or braked:
		return 0.0
	var way := signf(_truck.push.strength)
	var to := _tuning.push_speed + _tuning.push_speed_more * (many - 1)
	return way * clampf((to - speed * way) * 2.0, 0.0, 1.0) * _tuning.push_pull * many


## What the brakes do, at most. The handbrake is the rear wheels' own.
func _stop(controls: TruckControls, speed: float) -> float:
	if controls.go * speed < 0.0 and absf(speed) >= STANDING:
		return absf(controls.go) * _tuning.brake
	return _tuning.engine_brake if is_zero_approx(controls.go) or not _truck.engine_on else 0.0


## The engine works harder with a trailer behind it.
func _tows() -> float:
	return 1.0 + _tuning.pulls_trailer * _truck.trailer.mass / _truck.mass if _truck.trailer != null else 1.0


func _handbrake() -> float:
	return _tuning.handbrake


func _holds_from() -> float:
	return _tuning.engine_brake
