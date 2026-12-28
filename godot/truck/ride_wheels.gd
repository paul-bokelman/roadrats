class_name RideWheels
extends RefCounted
## What a Ride rolls on: a spring at each wheel that feels for the ground, and tyres with a grip of their own. The machine
## that has the Ride runs roll(); the others only feel(), to put the wheels where the ground is.

const HEADROOM := 0.3               ## metres above its highest that a wheel's ray begins
const MOST_LOAD := 6.0              ## a spring never pushes harder than so many times what it carries standing
const WOUND_UP := 0.3               ## metres that a wheel out of use is lifted
const STANDING := 0.5               ## metres a second: slower than this it can change direction
const GROUND := &"wheel_ground"     ## a loose thing in this group is ground to a wheel: a plank

static var softness := Callable()   ## how soft the ground is at a place in the world, 0 firm to 1 axle-deep. None: firm everywhere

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
	var gone := false                ## it has come off: that corner stands on its hub and ploughs
	var wobble := 0.0                ## radians it sits crooked: it is loose
	var soft := 0.0                  ## how soft the ground under it is, 0 to 1
	var rests := 0.0                 ## seconds until it can be jolted again

var wheels: Array[Wheel] = []
var steer := 0.0                    ## where the steering wheel is: 1 all the way to the right

var _ride: Ride
var _numbers: RideNumbers
var jolts: Array[Vector2i] = []      ## in this step: [wheel, thousandths over what a jolt begins at]
var bogged := 0.0                   ## how soft the ground is under all of them, 0 to 1
var planked := 0                    ## how many of them stand on a laid plank
var towed_by: RideWheels = null     ## the wheels of what pulls it: planks under those help it too

var _ray := PhysicsRayQueryParameters3D.new()
var _steps := 0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _init(ride: Ride) -> void:
	_ride = ride
	_numbers = ride.numbers
	_ray.collision_mask = Layers.WORLD | Layers.THINGS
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
	_steps += 1
	var looks := softness.is_valid() and _steps % _numbers.soft_every == 0
	bogged = 0.0
	if looks:
		planked = 0
	for wheel: Wheel in wheels:
		if wheel.is_up:
			wheel.on_ground = false
			wheel.height = move_toward(wheel.height, WOUND_UP, delta)
			continue
		var radius := wheel.radius * (_numbers.hub if wheel.gone else 1.0) - wheel.soft * _numbers.soft_sinks
		_ray.from = frame * (wheel.at + Vector3.UP * above)
		_ray.to = frame * (wheel.at + Vector3.DOWN * (radius + _numbers.droop))
		var hit := _ground(space)
		wheel.on_ground = not hit.is_empty()
		if wheel.on_ground:
			wheel.ground = hit["position"]
			wheel.normal = hit["normal"]
			wheel.height = above + radius - _ray.from.distance_to(wheel.ground)
			var body := hit["collider"] as StaticBody3D
			var feels := body.physics_material_override if body != null else null
			wheel.friction = feels.friction if feels != null else 1.0
			if looks:
				var plank := body == null or body.is_in_group(GROUND)
				planked += 1 if plank and not wheel.casters else 0
				wheel.soft = 0.0 if plank else clampf(softness.call(wheel.ground), 0.0, 1.0)
			bogged += wheel.soft * wheel.share
		else:
			wheel.height = move_toward(wheel.height, -_numbers.droop, 2.0 * delta)
		var slips := wheel.soft * _ride.works() * _numbers.soft_spins if wheel.on_ground and not wheel.casters else 0.0     # (sunk in, a driven wheel spins)
		wheel.spin = fposmod(wheel.spin + (_ride.forward_speed() + slips) / wheel.radius * delta, TAU)



## What a wheel stands on: the world, or a loose thing that is ground to it (a plank). Whatever else lies there it rolls through.
func _ground(space: PhysicsDirectSpaceState3D) -> Dictionary:
	var hit := space.intersect_ray(_ray)
	if hit.is_empty() or hit["collider"] is StaticBody3D or (hit["collider"] as Node).is_in_group(GROUND):
		return hit
	_ray.collision_mask = Layers.WORLD
	hit = space.intersect_ray(_ray)
	_ray.collision_mask = Layers.WORLD | Layers.THINGS
	return hit


## stopping: what the brakes do at most. handbrake: held by the wheels that don't steer. Both in metres per second per second.
## by_hand: people push it, and nothing else does.
func roll(delta: float, pushing: float, stopping: float, handbrake: bool, by_hand := false) -> void:
	jolts.clear()
	var helping := absi(_ride.push.strength) + planked + (towed_by.planked if towed_by != null else 0)
	var helped := 0.0 if by_hand else pow(_numbers.soft_pushed, helping)      # (by hand it always goes; a wheel on a plank helps like one who pushes)
	for i in wheels.size():
		var wheel := wheels[i]
		wheel.rests -= delta
		if not wheel.on_ground:
			wheel.stands_at = Vector3.INF
			continue
		var load := _spring(wheel)
		var times := load / (_ride.mass * wheel.share * _gravity)
		if times > _numbers.jolt_from and wheel.rests <= 0.0:
			wheel.rests = _numbers.jolt_wait
			jolts.append(Vector2i(i, int((times - _numbers.jolt_from) * 1000.0)))
		if wheel.gone:
			_plough(delta, wheel, load)
		elif not wheel.casters:
			var sunk := wheel.soft * helped
			_tyre(delta, wheel, load, pushing * (1.0 - sunk * _numbers.soft_slips), stopping + sunk * _numbers.soft_drag, handbrake)


## A corner with no wheel stands on its hub: that ploughs the ground, the faster the more, and holds little sideways.
func _plough(delta: float, wheel: Wheel, load: float) -> void:
	var moves := _ride.velocity_at(wheel.ground).slide(wheel.normal)
	var speed := moves.length()
	if speed < 0.01:
		return
	var weighs := _ride.mass * wheel.share
	var drag := minf(_numbers.hub_drag + _numbers.hub_drag_faster * speed, speed / delta * _numbers.grip_answer)
	var side := wheel.normal.cross(_ride.global_basis.z).normalized()
	var most := _numbers.grip * _numbers.hub_grip * wheel.friction * load
	var across := clampf(-moves.dot(side) / delta * _numbers.grip_answer * weighs, -most, most)
	_ride.apply_force(-moves / speed * drag * weighs + side * across, wheel.ground - _ride.global_position)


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
