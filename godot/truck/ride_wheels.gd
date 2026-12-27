class_name RideWheels
extends RefCounted
## What a Ride rolls on: a spring at each wheel that feels for the ground, and tyres with a grip of their own. The machine
## that has the Ride runs roll(); the others only feel(), to put the wheels where the ground is.

const HEADROOM := 0.3               ## metres above its highest that a wheel's ray begins
const MOST_LOAD := 6.0              ## a spring never pushes harder than so many times what it carries standing
const WOUND_UP := 0.3               ## metres that a wheel out of use is lifted
const STANDING := 0.5               ## metres a second: slower than this it can change direction

class Wheel:
	var at := Vector3.ZERO           ## its middle, at rest, seen from the ride
	var front := false               ## it steers
	var share := 0.25                ## of the weight
	var radius := 0.46
	var casters := false             ## it carries, and turns whichever way it goes
	var is_up := false               ## it doesn't touch the ground now
	var height := 0.0                ## how far above that it is now
	var spin := 0.0                  ## radians
	var on_ground := false
	var ground := Vector3.ZERO
	var normal := Vector3.UP
	var friction := 1.0
	var stands_at := Vector3.INF     ## the spot a braked wheel holds on to; INF: none

var wheels: Array[Wheel] = []
var steer := 0.0                    ## where the steering wheel is: 1 all the way to the right

var _ride: Ride
var _numbers: RideNumbers
var _ray := PhysicsRayQueryParameters3D.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _init(ride: Ride) -> void:
	_ride = ride
	_numbers = ride.numbers
	_ray.collision_mask = Layers.WORLD
	for middle: Vector3 in ride.wheel_middles:
		var wheel := Wheel.new()
		wheel.at = middle
		wheel.radius = ride.wheel_radius
		wheel.share = 1.0 / ride.wheel_middles.size()
		wheels.append(wheel)


## Radians the front wheels are turned, to the right.
func angle() -> float:
	return 0.0


## Where the ground is under each wheel.
func feel(delta: float) -> void:
	var frame := _ride.global_transform
	var space := _ride.get_world_3d().direct_space_state
	var above := _numbers.bump + HEADROOM
	for wheel: Wheel in wheels:
		if wheel.is_up:
			wheel.on_ground = false
			wheel.height = move_toward(wheel.height, WOUND_UP, delta)
			continue
		_ray.from = frame * (wheel.at + Vector3.UP * above)
		_ray.to = frame * (wheel.at + Vector3.DOWN * (wheel.radius + _numbers.droop))
		var hit := space.intersect_ray(_ray)
		wheel.on_ground = not hit.is_empty()
		if wheel.on_ground:
			wheel.ground = hit["position"]
			wheel.normal = hit["normal"]
			wheel.height = above + wheel.radius - _ray.from.distance_to(wheel.ground)
			var body := hit["collider"] as StaticBody3D
			var feels := body.physics_material_override if body != null else null
			wheel.friction = feels.friction if feels != null else 1.0
		else:
			wheel.height = move_toward(wheel.height, -_numbers.droop, 2.0 * delta)
		wheel.spin = fposmod(wheel.spin + _ride.forward_speed() / wheel.radius * delta, TAU)



## stopping: what the brakes do at most. handbrake: held by the wheels that don't steer. Both in metres per second per second.
func roll(delta: float, pushing: float, stopping: float, handbrake: bool) -> void:
	for wheel: Wheel in wheels:
		if not wheel.on_ground:
			wheel.stands_at = Vector3.INF
			continue
		var load := _spring(wheel)
		if not wheel.casters:
			_tyre(delta, wheel, load, pushing, stopping, handbrake)


## Pushes it up, and returns how hard.
func _spring(wheel: Wheel) -> float:
	var carries := _ride.mass * wheel.share * _gravity
	var stiff := carries / _numbers.droop
	var force := stiff * (wheel.height + _numbers.droop) + stiff * _numbers.stop_stiffness * maxf(0.0, wheel.height - _numbers.bump)
	var damping := 2.0 * _numbers.damping * sqrt(stiff * _ride.mass * wheel.share)
	force -= damping * _ride.velocity_at(wheel.ground).dot(wheel.normal)
	force = clampf(force, 0.0, carries * MOST_LOAD)
	_ride.apply_force(wheel.normal * force, wheel.ground - _ride.global_position)
	return force


func _handbrake() -> float:
	return 0.0


## Brakes stronger than this hold it on a slope.
func _holds_from() -> float:
	return 1.0


func _tyre(delta: float, wheel: Wheel, load: float, pushing: float, stopping: float, handbrake: bool) -> void:
	var along := _ride.global_basis.z
	if wheel.front:
		along = along.rotated(_ride.global_basis.y, -angle())
	along = along.slide(wheel.normal).normalized()
	var side := wheel.normal.cross(along)
	var moves := _ride.velocity_at(wheel.ground)
	var forward := moves.dot(along)
	var sideways := moves.dot(side)
	var weighs := _ride.mass * wheel.share
	var downhill := Vector3.DOWN * _gravity
	var pulled := handbrake and not wheel.front
	var alone := 0.5 / wheel.share if pulled else 1.0         # (two wheels hold it all)
	if pulled:
		pushing = 0.0
		stopping += _handbrake() * alone
	var holds := downhill.dot(along) * alone if stopping > _holds_from() and absf(forward) < _numbers.hold_speed else 0.0
	var back := _back_to_its_spot(wheel, along if stopping <= _holds_from() else Vector3.ZERO, handbrake or stopping > _holds_from(), moves)
	var answer := _numbers.grip_answer if wheel.stands_at == Vector3.INF else maxf(_numbers.grip_answer, _numbers.stands_answer)
	var go := pushing + clampf(-forward / delta * answer - holds + back.dot(along), -stopping, stopping)
	var across := -sideways / delta * answer - downhill.dot(side) + back.dot(side)
	var most := _numbers.grip * wheel.friction * load
	if absf(sideways) > _numbers.slides_from:
		most *= _numbers.grip_sliding
	var most_across := most * (_numbers.grip_handbrake if pulled and absf(forward) > STANDING else 1.0)
	var force := Vector2(go, across) * weighs
	force.y = clampf(force.y, -most_across, most_across)
	force = force.limit_length(most)
	var at := wheel.ground - _ride.global_position
	at += _ride.global_basis.y * _ride.center_of_mass.y * _numbers.roll_height
	_ride.apply_force(along * force.x + side * force.y, at)


## Grip alone only slows a drift down: parked across a slope, the trailer would swing slowly round its hitch. So a braked wheel
## that stands remembers where; so does one that only steers, but it still rolls along (rolls: which way; none: it is braked).
## What pulls it back there, in metres per second per second.
func _back_to_its_spot(wheel: Wheel, rolls: Vector3, held: bool, moves: Vector3) -> Vector3:
	if not held or (wheel.stands_at == Vector3.INF and moves.length() > _numbers.stands_below):
		wheel.stands_at = Vector3.INF
		return Vector3.ZERO
	if wheel.stands_at.distance_squared_to(wheel.ground) > 1.0:      # (none yet, or the ride was put elsewhere)
		wheel.stands_at = wheel.ground
	var off := wheel.stands_at - wheel.ground
	off = (off - rolls * off.dot(rolls)).limit_length(_numbers.stands_most)
	wheel.stands_at = wheel.ground + off
	return off * _numbers.stands_spring
