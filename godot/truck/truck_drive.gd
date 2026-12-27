class_name TruckDrive
extends RefCounted
## What makes the truck go: four springs that feel for the ground, and tyres with a grip of their own. The machine that has
## the truck runs step(); the others only feel(), to put the wheels where the ground is.

const HEADROOM := 0.3               ## metres above its highest that a wheel's ray begins
const MOST_LOAD := 6.0              ## a spring never pushes harder than so many times what it carries standing
const STANDING := 0.5               ## metres a second: slower than this it can change direction

class Wheel:
	var at := Vector3.ZERO           ## its middle, at rest, seen from the truck
	var front := false
	var share := 0.25                ## of the truck's weight
	var height := 0.0                ## how far above that it is now
	var spin := 0.0                  ## radians
	var on_ground := false
	var ground := Vector3.ZERO
	var normal := Vector3.UP
	var friction := 1.0

var wheels: Array[Wheel] = []
var radius := 0.46
var steer := 0.0                    ## where the steering wheel is: 1 all the way to the right

var _truck: Truck
var _tuning: TruckTuning
var _ray := PhysicsRayQueryParameters3D.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _init(truck: Truck, middles: Array[Vector3], wheel_radius: float) -> void:
	_truck = truck
	_tuning = truck.tuning
	radius = wheel_radius
	_ray.collision_mask = Layers.WORLD
	var front := -INF
	var rear := INF
	for middle: Vector3 in middles:
		front = maxf(front, middle.z)
		rear = minf(rear, middle.z)
	var on_front := (truck.center_of_mass.z - rear) / (front - rear)
	for middle: Vector3 in middles:
		var wheel := Wheel.new()
		wheel.at = middle
		wheel.front = middle.z > truck.center_of_mass.z
		wheel.share = (on_front if wheel.front else 1.0 - on_front) * 0.5
		wheels.append(wheel)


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


## Where the ground is under each wheel.
func feel(delta: float) -> void:
	var frame := _truck.global_transform
	var space := _truck.get_world_3d().direct_space_state
	var above := _tuning.bump + HEADROOM
	for wheel: Wheel in wheels:
		_ray.from = frame * (wheel.at + Vector3.UP * above)
		_ray.to = frame * (wheel.at + Vector3.DOWN * (radius + _tuning.droop))
		var hit := space.intersect_ray(_ray)
		wheel.on_ground = not hit.is_empty()
		if wheel.on_ground:
			wheel.ground = hit["position"]
			wheel.normal = hit["normal"]
			wheel.height = above + radius - _ray.from.distance_to(wheel.ground)
			var body := hit["collider"] as StaticBody3D
			var feels := body.physics_material_override if body != null else null
			wheel.friction = feels.friction if feels != null else 1.0
		else:
			wheel.height = move_toward(wheel.height, -_tuning.droop, 2.0 * delta)
		wheel.spin = fposmod(wheel.spin + _truck.forward_speed() / radius * delta, TAU)


func step(delta: float, controls: TruckControls) -> void:
	turn_wheel(delta, controls.steer)
	feel(delta)
	var speed := _truck.forward_speed()
	var pushing := _push(controls.go, speed)
	var stopping := _stop(controls, speed)
	for wheel: Wheel in wheels:
		if wheel.on_ground:
			_tyre(delta, wheel, _spring(wheel), pushing, stopping, controls.handbrake)


## What the engine does, in metres per second per second.
func _push(go: float, speed: float) -> float:
	if go > 0.0 and speed > -STANDING:
		return go * _tuning.pull * (1.0 - pow(clampf(speed / _tuning.top_speed, 0.0, 1.0), 3.0))
	if go < 0.0 and speed < STANDING:
		return go * _tuning.pull * (1.0 - pow(clampf(-speed / _tuning.top_reverse, 0.0, 1.0), 3.0))
	return 0.0


## What the brakes do, at most. The handbrake is the rear wheels' own.
func _stop(controls: TruckControls, speed: float) -> float:
	if controls.go * speed < 0.0 and absf(speed) >= STANDING:
		return absf(controls.go) * _tuning.brake
	return _tuning.engine_brake if is_zero_approx(controls.go) else 0.0


## Pushes the truck up, and returns how hard.
func _spring(wheel: Wheel) -> float:
	var carries := _truck.mass * wheel.share * _gravity
	var stiff := carries / _tuning.droop
	var force := stiff * (wheel.height + _tuning.droop) + stiff * _tuning.stop_stiffness * maxf(0.0, wheel.height - _tuning.bump)
	var damping := 2.0 * _tuning.damping * sqrt(stiff * _truck.mass * wheel.share)
	force -= damping * _truck.velocity_at(wheel.ground).dot(wheel.normal)
	force = clampf(force, 0.0, carries * MOST_LOAD)
	_truck.apply_force(wheel.normal * force, wheel.ground - _truck.global_position)
	return force


func _tyre(delta: float, wheel: Wheel, load: float, pushing: float, stopping: float, handbrake: bool) -> void:
	var along := _truck.global_basis.z
	if wheel.front:
		along = along.rotated(_truck.global_basis.y, -angle())
	along = along.slide(wheel.normal).normalized()
	var side := wheel.normal.cross(along)
	var moves := _truck.velocity_at(wheel.ground)
	var forward := moves.dot(along)
	var sideways := moves.dot(side)
	var weighs := _truck.mass * wheel.share
	var downhill := Vector3.DOWN * _gravity
	var pulled := handbrake and not wheel.front
	var alone := 0.5 / wheel.share if pulled else 1.0         # (two wheels hold it all)
	if pulled:
		pushing = 0.0
		stopping += _tuning.handbrake * alone
	var holds := downhill.dot(along) * alone if stopping > _tuning.engine_brake and absf(forward) < _tuning.hold_speed else 0.0
	var go := pushing + clampf(-forward / delta * _tuning.grip_answer - holds, -stopping, stopping)
	var across := -sideways / delta * _tuning.grip_answer - downhill.dot(side)
	var most := _tuning.grip * wheel.friction * load
	if absf(sideways) > _tuning.slides_from:
		most *= _tuning.grip_sliding
	var most_across := most * (_tuning.grip_handbrake if pulled and absf(forward) > STANDING else 1.0)
	var force := Vector2(go, across) * weighs
	force.y = clampf(force.y, -most_across, most_across)
	force = force.limit_length(most)
	var at := wheel.ground - _truck.global_position
	at += _truck.global_basis.y * _truck.center_of_mass.y * _tuning.roll_height
	_truck.apply_force(along * force.x + side * force.y, at)
