class_name LooseThing
extends Traveller
## Something loose with weight, on a Ride or on the ground: it slides when that brakes or corners, falls off, and
## can be pushed by walking into it. The host moves it; everybody sees it. Its scene has a RigidBody3D "Body" with the
## shapes, and a "Look" with what is seen.

const SKIN := 0.03                    ## metres
const PLAIN := 4                      ## parts of a state that says no more than where it is

@export var tuning: LooseTuning = preload("res://truck/loose_tuning.tres")

var _synced: Synced
var _heard := 0.0                     ## seconds until it may be heard again
var _was := Vector3.ZERO
var _loose_left := 0.0                ## seconds that no ride touches it: something has just knocked it off
var _shapes: Array[CollisionShape3D] = []
var _box := AABB()                    ## round all of them, seen from the body
var _around := PhysicsShapeQueryParameters3D.new()

@onready var solid: RigidBody3D = $Body
@onready var look: Node3D = $Look


## The loose thing a body belongs to, or null.
static func of(hit: Node) -> LooseThing:
	return hit.get_parent() as LooseThing if hit is RigidBody3D else null


func _ready() -> void:
	body = solid
	solid.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	look.top_level = true
	_around.collision_mask = Layers.WORLD
	for child: Node in solid.get_children():
		if child is CollisionShape3D:
			var shape := child as CollisionShape3D
			var box := shape.transform * shape.shape.get_debug_mesh().get_aabb()
			_box = _box.merge(box) if not _shapes.is_empty() else box
			_shapes.append(shape)
	super()
	_synced = Synced.make()
	add_child(_synced)
	is_mine = _synced.is_mine()
	if net_state().size() == PLAIN:
		_synced._body = solid           # (asleep it isn't even looked at. What has a lid or contents always is)
	solid.freeze = not is_mine


func _own_velocity() -> Vector3:
	return solid.linear_velocity


func _set_own_velocity(velocity: Vector3) -> void:
	if is_mine:
		solid.linear_velocity = velocity


## Put somewhere: the others have to hear of it, asleep or not.
func _put(at: Transform3D, velocity: Vector3) -> void:
	super(at, velocity)
	if _synced != null:
		_synced.rested = false


func _turned(by: float) -> void:
	_synced.rested = false
	solid.angular_velocity = solid.angular_velocity.rotated(Vector3.UP, by)
	_heard = 0.25                       # (its speed is counted from something else now: no knock)


func is_resting() -> bool:
	return solid.sleeping


func _physics_process(delta: float) -> void:
	begin_step()
	if is_mine:
		_shake()
		_mind_the_world(delta)
		_change_frame()
	end_step(delta)
	_sound(delta)


## The deck under it is still; what the ride does to it comes as a force. A small one it wouldn't feel, so it can rest.
func _shake() -> void:
	if ride == null:
		return
	if ride.tossed_step == Engine.get_physics_frames():
		solid.sleeping = false
		solid.linear_velocity.y += ride.tossed_speed * tuning.tossed
	var push := Vector3(ride.felt.x, clampf(ride.felt.y, -tuning.lifts_most, tuning.lifts_most), ride.felt.z)
	var sideways := Vector2(push.x, push.z).length()
	if solid.sleeping and sideways < tuning.wakes_at:
		return
	if sideways > tuning.wakes_at * 0.5 or absf(push.y) > tuning.wakes_at:
		solid.apply_central_force(push * solid.mass * tuning.feels)


## On whatever it lies on. It stays measured from its own as long as it touches that too.
func _change_frame() -> void:
	if ride != null and has_left(tuning.over_edge):
		change_to(null)
		return
	if solid.sleeping or _loose_left > 0.0:
		return
	var onto: Ride = null
	for touched: Node3D in solid.get_colliding_bodies():
		var other := Ride.of(touched)
		if other == null:
			continue
		if other == ride:
			return
		var at := other.global_transform.affine_inverse() * global_transform.origin
		if not other.is_tipped() and other.deck.holds(at, 0.0) and at.y > other.deck.outline.position.y:
			onto = other
	if onto != null:
		change_to(onto)


## Riding, its body is far from the world, so it looks whether something solid is where it is about to be: a low sign, a rock
## wall. That knocks it off, and for a moment what it rode on goes on under it without taking it along again.
func _mind_the_world(delta: float) -> void:
	if _loose_left > 0.0:
		_loose_left -= delta
		if _loose_left <= 0.0:
			for one: Ride in Ride.all:
				solid.remove_collision_exception_with(one)
	if ride == null or ride.velocity.length_squared() < tuning.hits_from * tuning.hits_from:
		return
	if ride.open_air(delta).encloses((_now * _box).grow(_own_velocity().length() * delta + SKIN)):
		return
	var goes := true_velocity()
	var at := place()
	for shape: CollisionShape3D in _shapes:
		_around.shape = shape.shape
		_around.transform = (at * shape.transform).translated(goes * delta)
		var hit := get_world_3d().direct_space_state.get_rest_info(_around)
		if hit.is_empty():
			continue
		var out := hit["normal"] as Vector3
		change_to(null)
		for one: Ride in Ride.all:
			solid.add_collision_exception_with(one)
		_loose_left = tuning.loose_seconds
		solid.linear_velocity = goes - out * minf(goes.dot(out), 0.0) * (1.0 + tuning.bounces) + Vector3.UP * tuning.pops_up
		return


## Host: somebody walks into it. way: flat, seen from what it rides on, 1 long at most.
func push(way: Vector3, at: Vector3) -> void:
	if solid.linear_velocity.dot(way) < tuning.push_speed:
		var low := Vector3(at.x, solid.global_position.y, at.z)    # (it slides, it doesn't topple)
		solid.apply_force(way * tuning.push_force, low - solid.global_position)


func _sound(delta: float) -> void:
	_heard -= delta
	var velocity := (_now.origin - _before.origin) / delta
	var knock := (velocity - _was).length()
	_was = velocity
	if knock > tuning.heard_from and _heard <= 0.0:
		_heard = 0.25
		Audio.knock(&"wood", global_position, clampf(knock / tuning.loud, 0.1, 1.0))      # (a box. What is made of something else says so itself)


func _process(_delta: float) -> void:
	look.global_transform = shown_transform()


func net_state() -> Array:
	return [ride.number if ride != null else 0, _now.origin, _own_velocity(), _now.basis.get_rotation_quaternion()]


func net_apply(state: Array) -> void:
	follow(state[0], Transform3D(Basis(state[3] as Quaternion), state[1] as Vector3))
