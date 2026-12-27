class_name LooseThing
extends Traveller
## Something loose with weight, on the truck or on the ground: it slides when the truck brakes or corners, falls off, and
## can be pushed by walking into it. The host moves it; everybody sees it. Its scene has a RigidBody3D "Body" with the
## shapes, and a "Look" with what is seen.

@export var tuning: LooseTuning = preload("res://truck/loose_tuning.tres")

var _heard := 0.0                     ## seconds until it may be heard again
var _was := Vector3.ZERO

@onready var solid: RigidBody3D = $Body
@onready var look: Node3D = $Look


## The loose thing a body belongs to, or null.
static func of(hit: Node) -> LooseThing:
	return hit.get_parent() as LooseThing if hit is RigidBody3D else null


func _ready() -> void:
	body = solid
	solid.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	look.top_level = true
	super()
	var synced := Synced.make()
	add_child(synced)
	is_mine = synced.is_mine()
	solid.freeze = not is_mine


func _own_velocity() -> Vector3:
	return solid.linear_velocity


func _set_own_velocity(velocity: Vector3) -> void:
	if is_mine:
		solid.linear_velocity = velocity


func _turned(by: float) -> void:
	solid.angular_velocity = solid.angular_velocity.rotated(Vector3.UP, by)
	_heard = 0.25                       # (its speed is counted from something else now: no knock)


func is_resting() -> bool:
	return solid.sleeping


func _physics_process(delta: float) -> void:
	begin_step()
	if is_mine:
		_shake()
		_change_frame()
	end_step(delta)
	_sound(delta)


## The deck under it is still; what the truck does to it comes as a force. A small one it wouldn't feel, so it can rest.
func _shake() -> void:
	if truck == null:
		return
	var push := Vector3(truck.felt.x, clampf(truck.felt.y, -tuning.lifts_most, tuning.lifts_most), truck.felt.z)
	var sideways := Vector2(push.x, push.z).length()
	if solid.sleeping and sideways < tuning.wakes_at:
		return
	if sideways > tuning.wakes_at * 0.5 or absf(push.y) > tuning.wakes_at:
		solid.apply_central_force(push * solid.mass * tuning.feels)


func _change_frame() -> void:
	if truck != null:
		if has_left(tuning.over_edge):
			change_to(null)
		return
	if solid.sleeping:
		return
	var here := Truck.here(self)
	if here == null or here.is_tipped():
		return
	var at := here.global_transform.affine_inverse() * global_transform
	var outline := here.deck.outline
	if at.origin.y > here.deck_height and Rect2(outline.position.x, outline.position.z, outline.size.x, outline.size.z).has_point(Vector2(at.origin.x, at.origin.z)) \
			and at.origin.y < ABOVE and here in solid.get_colliding_bodies():
		change_to(here)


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
		Audio.play(&"impact_hard" if knock > tuning.heard_from * 2.5 else &"impact_soft", global_position)


func _process(_delta: float) -> void:
	look.global_transform = shown_transform()


func net_state() -> Array:
	return [truck != null, _now.origin, _own_velocity(), _now.basis.get_rotation_quaternion()]


func net_apply(state: Array) -> void:
	follow(state[0], Transform3D(Basis(state[3] as Quaternion), state[1] as Vector3))
