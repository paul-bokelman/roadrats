class_name FigureFlop
extends RefCounted
## Knocked down: eleven loose bodies on joints, thrown the way he went, and the skeleton follows them. rise() brings him from
## however he lies to his feet in one movement. Every machine tumbles him by itself; only where he is comes from the player.

const LIMP: Array[int] = [
	FigureBones.PELVIS, FigureBones.CHEST, FigureBones.HEAD,
	FigureBones.UPPER_L, FigureBones.FORE_L, FigureBones.UPPER_R, FigureBones.FORE_R,
	FigureBones.THIGH_L, FigureBones.SHIN_L, FigureBones.THIGH_R, FigureBones.SHIN_R,
]
const HANGS_ON: Array[int] = [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9]     ## index in LIMP
const SWINGS: Array[float] = [0.0, 42.0, 38.0, 85.0, 75.0, 85.0, 75.0, 75.0, 65.0, 75.0, 65.0]   ## degrees
const TOUCHES := Layers.WORLD | Layers.TRUCK | Layers.DECK | Layers.THINGS
const STILL := 0.3                  ## metres a second: slower than this for a while, and he lies where he lies
const STILL_SECONDS := 0.5
const LIES := 0.16                  ## metres from the middle of his trunk down to the floor the player is on, at least: over an edge
                                    ## that he hasn't left he hangs no lower, and slides back over it
const BACK := 0.2                   ## metres from the player: he is back on the deck
const LOST := 5.0                   ## metres from the player: it is put back

var _figure: Figure
var _bones: FigureBones
var _tuning: FigureTuning
var _bodies: Array[RigidBody3D] = []
var _joints: Array[Joint3D] = []
var _up := -1.0                     ## 0 to 1 while he gets up
var _lay_turn: Array[Quaternion] = []
var _lay_at := Vector3.ZERO
var _held_at := Vector3.INF         ## where the player was in the last picture, while a friend has him
var _calm := 0.0                    ## seconds that he has hardly moved
var _rests_by := Vector3.ZERO       ## where the player was then
var _over_edge := false             ## he hangs beyond the edge of a deck and comes back: no rail holds him out there
var _joins := false                 ## he has just left the truck, or got on it: he flies on as fast as the player does


func _init(figure: Figure, velocity: Vector3) -> void:
	_figure = figure
	_bones = figure.bones
	_tuning = Figure.TUNING
	_make()
	throw(velocity)


func is_rising() -> bool:
	return _up >= 0.0


## velocity: seen from what he stands on.
func throw(velocity: Vector3) -> void:
	var tall := Figure.TUNING.eye_height + 0.2
	var over := Vector3.UP.cross(velocity) * _tuning.topple / tall
	var spin := Vector3(randf_range(-1.0, 1.0), randf_range(-2.5, 2.5), randf_range(-1.0, 1.0)) * minf(velocity.length() * 0.35, 2.0)
	_calm = 0.0
	for i in _bodies.size():
		var part := clampf(_bones.rest[LIMP[i]].y / tall, 0.0, 1.0)
		var speed := velocity * (1.0 - _tuning.topple * 0.5 + _tuning.topple * part)
		if i > 2:
			speed += Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 1.5), randf_range(-1.0, 1.0)) * minf(velocity.length() * 0.2, 1.2)
		_bodies[i].linear_velocity = _figure.solid().basis * speed
		_bodies[i].angular_velocity = _figure.solid().basis * (over + spin)
		_bodies[i].sleeping = false


## Every picture. Whether he is on his feet again.
func step(at: Vector3, delta: float) -> bool:
	if _up >= 0.0:
		return _rise(delta)
	var place := _figure.solid() * at
	var off := place - _bodies[0].global_position
	if off.length() > LOST:
		for body: RigidBody3D in _bodies:
			body.global_position += off + Vector3.UP * 0.4
	if _figure.held:
		_hang(place, delta)
		_follow()
		return false
	_held_at = Vector3.INF
	off.y = 0.0
	var hangs := _figure.on_floor and _keep_up(place)
	_come_back(hangs and (_over_edge or off.length() > _tuning.tether) and off.length() > BACK)
	var tether := 0.0 if _over_edge else _tuning.tether
	_settle(place, delta)
	if _calm < STILL_SECONDS and off.length() > tether:
		var pull := off.normalized() * (off.length() - tether) * _tuning.tether_pull
		for i in 3:
			_bodies[i].linear_velocity += (pull - _bodies[i].linear_velocity * Vector3(2.0, 0.0, 2.0)) * delta
	if _joins:
		_joins = false
		var change := _figure.solid().basis * _figure.gait.velocity() - _bodies[1].linear_velocity
		for body: RigidBody3D in _bodies:
			body.linear_velocity += change
	_follow()
	return false


## Beyond the edge of a deck there is nothing to lie on, and the player is still on it: his trunk and head don't drop away from him. Whether he hung there.
func _keep_up(place: Vector3) -> bool:
	var hangs := false
	for i in 3:
		var low := place.y + (LIES if i < 2 else 0.0) - _bodies[i].global_position.y
		if low > 0.0:
			hangs = true
			_bodies[i].global_position.y += low
			_bodies[i].linear_velocity.y = maxf(_bodies[i].linear_velocity.y, 0.0)
	return hangs


func _come_back(on: bool) -> void:
	if on == _over_edge:
		return
	_over_edge = on
	for body: RigidBody3D in _bodies:
		body.collision_mask = 0 if on else TOUCHES


## A friend has hold of him by the chest: that goes where the player is, however high, and the rest of him hangs from it.
func _hang(place: Vector3, delta: float) -> void:
	_calm = 0.0
	var goes := (place - _held_at) / maxf(delta, 0.001) if _held_at.is_finite() else Vector3.ZERO
	_held_at = place
	var want := goes.limit_length(_tuning.held_most) + (place - _bodies[1].global_position) * _tuning.held_pull
	_bodies[1].linear_velocity = want.limit_length(_tuning.held_most)
	_bodies[1].sleeping = false
	_keep_clear(_figure.solid() * _figure.held_from)


## Neither his hips nor his head swing into the eyes of whoever holds him.
func _keep_clear(eyes: Vector3) -> void:
	for i: int in [0, 2]:                   # (his chest is where the friend holds it)
		var shape := _bodies[i].get_child(0) as CollisionShape3D
		var capsule := shape.shape as CapsuleShape3D
		var half := shape.global_basis.y * (capsule.height * 0.5 - capsule.radius)
		var middle := shape.global_position
		var off := Geometry3D.get_closest_point_to_segment(eyes, middle - half, middle + half) - eyes
		var gap := capsule.radius + _tuning.held_clear * _figure.size - off.length()
		if gap <= 0.0 or off.is_zero_approx():
			continue
		var way := off.normalized()
		var push := gap * _tuning.held_push
		_bodies[i].linear_velocity += way * maxf(0.0, push - _bodies[i].linear_velocity.dot(way))


## Nearly still: physics may forget him, until something touches him or the player moves away.
func _settle(place: Vector3, delta: float) -> void:
	if _calm >= STILL_SECONDS:
		if place.distance_to(_rests_by) > _tuning.tether or awake() > 0:
			_calm = 0.0
		return
	for i in 3:                         # (his trunk: an arm he lies on may twitch for ever)
		if _bodies[i].linear_velocity.length() > STILL:
			_calm = 0.0
			return
	_calm += delta
	if _calm >= STILL_SECONDS:
		_rests_by = place
		for body: RigidBody3D in _bodies:
			body.sleeping = true


func change_floor(between: Transform3D, old: Transform3D, new: Transform3D) -> void:
	if _up >= 0.0:
		return
	var moved := new * between * old.affine_inverse()
	for body: RigidBody3D in _bodies:
		body.global_transform = moved * body.global_transform
		body.linear_velocity = moved.basis * body.linear_velocity
		body.angular_velocity = moved.basis * body.angular_velocity
	_joins = true


func rise() -> void:
	_follow()
	_lay_turn = _bones.turn.duplicate()
	_lay_at = _bones.shift[FigureBones.PELVIS]
	_up = 0.0
	free_bodies()


## How many of his bodies physics still moves. 0: he has come to rest.
func awake() -> int:
	var count := 0
	for body: RigidBody3D in _bodies:
		count += 0 if body.sleeping else 1
	return count


func free_bodies() -> void:
	for joint: Joint3D in _joints:
		joint.queue_free()
	for body: RigidBody3D in _bodies:
		body.queue_free()
	_joints.clear()
	_bodies.clear()


## His hips and trunk swing up first and a little too far, the limbs come after.
func _rise(delta: float) -> bool:
	_up = minf(_up + delta / _tuning.up_seconds, 1.0)
	var t := _up - 1.0
	var over := 1.0 + 2.9 * t * t * t + 1.9 * t * t
	var after := smoothstep(0.12, 1.0, _up)
	for bone: int in _bones.turn.size():
		if bone == FigureBones.PELVIS or bone == FigureBones.SPINE or bone == FigureBones.CHEST:
			_bones.turn[bone] = _lay_turn[bone].slerp(_bones.turn[bone], over)
		else:
			_bones.turn[bone] = _lay_turn[bone].slerp(_bones.turn[bone], after)
	var hips := _bones.shift[FigureBones.PELVIS]
	_bones.shift[FigureBones.PELVIS] = _lay_at.lerp(hips, smoothstep(0.0, 0.75, _up)) + Vector3.UP * _tuning.up_hop * sin(PI * _up)
	return _up >= 1.0


## The skeleton lies as the bodies do; the bones between them share the bend.
func _follow() -> void:
	var into := _bones.skeleton.global_transform.affine_inverse() * _figure.shown() * _figure.solid().affine_inverse()
	var turned: Array[Quaternion] = []
	for body: RigidBody3D in _bodies:
		turned.append((into.basis * body.global_basis).get_rotation_quaternion())
	_bones.turn[FigureBones.PELVIS] = turned[0]
	_bones.shift[FigureBones.PELVIS] = into * _bodies[0].global_position
	var bend := turned[0].inverse() * turned[1]
	_bones.turn[FigureBones.SPINE] = Quaternion.IDENTITY.slerp(bend, 0.5)
	_bones.turn[FigureBones.CHEST] = _bones.turn[FigureBones.SPINE].inverse() * bend
	bend = turned[1].inverse() * turned[2]
	_bones.turn[FigureBones.NECK] = Quaternion.IDENTITY.slerp(bend, 0.5)
	_bones.turn[FigureBones.HEAD] = _bones.turn[FigureBones.NECK].inverse() * bend
	for i in range(3, LIMP.size()):
		_bones.turn[LIMP[i]] = turned[HANGS_ON[i]].inverse() * turned[i]
		_bones.shift[LIMP[i]] = _bones.offset[LIMP[i]]
	for bone: int in [FigureBones.HAND_L, FigureBones.HAND_R, FigureBones.FOOT_L, FigureBones.FOOT_R]:
		_bones.turn[bone] = Quaternion.IDENTITY
		_bones.shift[bone] = _bones.offset[bone]


# --- The bodies --------------------------------------------------------------------------------------------------------------------------

## Made as the model stands, so that the joints know what straight is, and then put as he is now.
func _make() -> void:
	var girth := Figure.TUNING.girth
	var top := _bones.rest[FigureBones.HEAD] * Vector3(1, 0, 1) + Vector3.UP * (Figure.TUNING.eye_height + 0.18)
	var ends: Array[Vector3] = [
		_bones.rest[FigureBones.SPINE], _bones.rest[FigureBones.NECK], top,
		_bones.rest[FigureBones.FORE_L], _bones.rest[FigureBones.MIDDLE_TIP_L], _bones.rest[FigureBones.FORE_R], _bones.rest[FigureBones.MIDDLE_TIP_R],
		_bones.rest[FigureBones.SHIN_L], _bones.rest[FigureBones.FOOT_L] * Vector3(1, 0.6, 1), _bones.rest[FigureBones.SHIN_R], _bones.rest[FigureBones.FOOT_R] * Vector3(1, 0.6, 1),
	]
	var thick: Array[float] = [girth.x * 0.85, girth.y * 0.9, girth.z * 0.92, 0.045, 0.05, 0.045, 0.05, 0.06, 0.06, 0.06, 0.06]
	var size := _figure.size
	var mass := _tuning.limb_mass * size
	var heavy: Array[float] = [mass.x, mass.x, mass.x * 0.8, mass.y, mass.y, mass.y, mass.y, mass.z, mass.z, mass.z, mass.z]
	var now: Array[Transform3D] = []
	var out := _figure.solid() * _figure.shown().affine_inverse() * _bones.skeleton.global_transform
	for i in LIMP.size():
		now.append(out * _bones.pose_of(LIMP[i]))
		_bodies.append(_body(_bones.rest[LIMP[i]] * size, ends[i] * size, thick[i] * size, heavy[i]))
	for i in range(1, LIMP.size()):
		_joints.append(_joint(_bodies[HANGS_ON[i]], _bodies[i], (ends[i] - _bones.rest[LIMP[i]]).normalized(), SWINGS[i]))
	for i in LIMP.size():
		_bodies[i].global_transform = now[i].orthonormalized()


func _body(from: Vector3, to: Vector3, radius: float, mass: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.top_level = true
	body.collision_layer = 0
	body.collision_mask = TOUCHES
	body.mass = mass
	body.angular_damp = _tuning.limp_drag
	body.continuous_cd = true
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = maxf(from.distance_to(to) + radius, radius * 2.0)
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5 - from)
	body.add_child(shape)
	_figure.add_child(body)
	body.global_transform = Transform3D(Basis.IDENTITY, _figure.solid().origin + from)
	return body


func _joint(a: RigidBody3D, b: RigidBody3D, along: Vector3, swing: float) -> Joint3D:
	var joint := ConeTwistJoint3D.new()
	joint.top_level = true
	joint.swing_span = deg_to_rad(swing)
	joint.twist_span = deg_to_rad(28.0)
	_figure.add_child(joint)
	joint.global_transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, along)), b.global_position)
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)
	return joint
