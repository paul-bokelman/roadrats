class_name ThingGround
extends RigidBody3D
## What a thing that `lays` (a plank) is while it lies still in the world: solid ground for a wheel and a foot, on
## Layers.WORLD, on every machine: a body that never moves, in the wheels' group RideWheels.GROUND. Its own body is out of
## physics meanwhile; whatever moves the thing lifts this first (Thing._lift), and it is a loose thing again. Put down, it is laid ahead of him, where he faces (before()).
## Over a gap, a Ride that takes it faster than the def's `snaps_over` breaks it (host). The look-out for that is on
## only while a Ride is over it: a plank lying alone does nothing at all. When the Ride has gone, the thing is stirred
## once, in case it leaned on it. Laid on other things (a crate, another plank), it is stirred when one of them is taken,
## goes or moves away under it (host): it looks only while one of them is awake.

const GAP := 0.2                    ## metres of nothing under it: it spans something
const ROOM := 1.6                   ## metres over it in which a Ride is looked for
const AHEAD := 0.15                 ## metres from his feet to its near end, put down: at the edge of a ditch, it reaches
const DROPS := 0.12                 ## and so far above the ground it finds: it is heard coming down
const STEEP := 1.2                  ## metres from one end to the other: steeper than this, it is put down level
const DEEP := 3.0
const RESTS := 0.04                 ## metres under it in which what carries it is looked for
const SHIFTED := 0.03               ## metres that what carries it has moved: it no longer does
const LOOKS := 0.25                 ## seconds between two looks at what carries it, while that is awake

var thing: Thing
var laid := false
var spans := false                  ## nothing carries its middle

var _box := AABB()                  ## round its shapes, seen from the thing
var _watch := Area3D.new()
var _over: Array[Ride] = []
var _ray := PhysicsRayQueryParameters3D.new()
var _room := PhysicsShapeQueryParameters3D.new()
var _below := PhysicsShapeQueryParameters3D.new()
var _carriers: Dictionary[Thing, Vector3] = {}      ## host: the things it rests on, and where each was then
var _looks := Timer.new()


func setup(of: Thing) -> void:
	thing = of
	name = "Ground"
	top_level = true
	collision_layer = 0
	collision_mask = 0
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 1.0
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	add_to_group(RideWheels.GROUND)             # (to a wheel it is firm ground, whatever the sand under it is like)
	_box = HoldPose.box(thing.solid)
	for child: Node in thing.solid.get_children():
		var shape := child as CollisionShape3D
		if shape == null:
			continue
		var twin := CollisionShape3D.new()
		twin.shape = shape.shape
		twin.transform = shape.transform
		add_child(twin)
	var over := CollisionShape3D.new()
	var room := BoxShape3D.new()
	room.size = _box.size + Vector3(0.0, ROOM, 0.6)
	over.shape = room
	over.position = _box.get_center() + Vector3.UP * ROOM * 0.5
	_watch.add_child(over)
	_watch.collision_layer = 0
	_watch.collision_mask = Layers.TRUCK
	_watch.monitorable = false
	_watch.monitoring = false
	_watch.body_entered.connect(_on_ride_came)
	_watch.body_exited.connect(_on_ride_left)
	add_child(_watch)
	_ray.collision_mask = Layers.WORLD
	_ray.exclude = [get_rid()]
	_room.collision_mask = Layers.WORLD | Layers.TRUCK
	_room.exclude = [get_rid()]
	_below.collision_mask = Layers.THINGS | Layers.WORLD
	_below.exclude = [get_rid(), thing.solid.get_rid()]
	_looks.wait_time = LOOKS
	_looks.process_callback = Timer.TIMER_PROCESS_PHYSICS
	_looks.timeout.connect(_look_at_carriers)
	add_child(_looks)
	thing.add_child(self)
	set_physics_process(false)


## Every machine: it lies still there, and is ground.
func lay(at: Transform3D) -> void:
	laid = true
	global_transform = at
	collision_layer = Layers.WORLD
	spans = _spans()
	_watch.set_deferred(&"monitoring", Net.is_host())
	if Net.is_host():
		_find_carriers()


func lift() -> void:
	laid = false
	collision_layer = 0
	_watch.set_deferred(&"monitoring", false)
	_over.clear()
	_forget_carriers()
	set_physics_process(false)


## Where it lies when he puts it down: flat on the ground ahead of him, pointing where he faces, a little above what it
## finds there, so over a ditch it comes down on both banks. In the world. Null: there is no room for that.
func before(player: Player) -> Variant:
	var feet := player.place().origin
	var ahead := Basis(Vector3.UP, player.yaw) * Vector3.FORWARD
	var length := _box.size.x
	var highs: Array[float] = []
	var steps := 6
	for i in steps + 1:
		highs.append(_ground(feet + ahead * (AHEAD + 0.1 + (length - 0.2) * i / steps) + Vector3.UP, feet.y))
	var near := highs[0]
	var far := highs[steps]
	if absf(far - near) > STEEP:
		far = near
	var up := 0.0
	for i in steps + 1:
		up = maxf(up, highs[i] - lerpf(near, far, i / float(steps)))
	var along := (ahead * (length - 0.2) + Vector3.UP * (far - near)).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var turn := Basis(along, side.cross(along), side)
	var middle := Vector3(feet.x, (near + far) * 0.5 + up + DROPS, feet.z) + ahead * (AHEAD + length * 0.5)
	var at := Transform3D(turn, middle - turn * Vector3(_box.get_center().x, _box.position.y, _box.get_center().z))
	for lifted: float in [0.0, 0.15, 0.3]:
		var there := at.translated(Vector3.UP * lifted)
		if _is_free(there):
			return there
	return null


# --- What it is over, and what is over it ------------------------------------------------------------------------------------

## How high the ground is under there. Nothing within reach: far below his feet.
func _ground(from: Vector3, feet: float) -> float:
	_ray.from = from
	_ray.to = from + Vector3.DOWN * (1.0 + DEEP)
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	return (hit["position"] as Vector3).y if not hit.is_empty() else feet - DEEP


func _is_free(at: Transform3D) -> bool:
	var space := get_world_3d().direct_space_state
	for child: Node in get_children():
		var shape := child as CollisionShape3D
		if shape == null:
			continue
		_room.shape = shape.shape
		_room.transform = at * shape.transform
		if not space.intersect_shape(_room, 1).is_empty():
			return false
	return true


func _spans() -> bool:
	var space := get_world_3d().direct_space_state
	for part: float in [0.3, 0.5, 0.7]:
		_ray.from = global_transform * Vector3(_box.position.x + _box.size.x * part, _box.position.y + 0.02, _box.get_center().z)
		_ray.to = _ray.from + Vector3.DOWN * (GAP + 0.02)
		if space.intersect_ray(_ray).is_empty():
			return true
	return false


# --- What carries it besides the ground (host) ------------------------------------------------------------------------------------

## One look as it is laid: the things right under it.
func _find_carriers() -> void:
	var space := get_world_3d().direct_space_state
	for child: Node in get_children():
		var shape := child as CollisionShape3D
		if shape == null:
			continue
		_below.shape = shape.shape
		_below.transform = (global_transform * shape.transform).translated(Vector3.DOWN * RESTS)
		for hit: Dictionary in space.intersect_shape(_below, 8):
			var other := Thing.of_node(hit["collider"] as Node)
			if other == null or other == thing or _carriers.has(other):
				continue
			_carriers[other] = other.global_position
			other.stirred.connect(_on_carrier_stirred.bind(other))
			other.tree_exiting.connect(_fall)
			if not other.is_resting():
				_looks.start()


func _forget_carriers() -> void:
	_looks.stop()
	for other: Thing in _carriers:
		if is_instance_valid(other):
			other.stirred.disconnect(_on_carrier_stirred)
			other.tree_exiting.disconnect(_fall)
	_carriers.clear()


## Taken into a hand or put away, it carries nothing. Only woken (a knock, or this very plank lying down on it), it may
## still be where it was: so that is looked at for as long as it is awake.
func _on_carrier_stirred(other: Thing) -> void:
	if other.held_by != null or not other.visible:
		_fall()
	elif _looks.is_stopped():
		_looks.start()


func _look_at_carriers() -> void:
	var awake := false
	for other: Thing in _carriers:
		if other.global_position.distance_to(_carriers[other]) > SHIFTED:
			_fall()
			return
		awake = awake or not other.is_resting()
	if not awake:
		_looks.stop()


## What it lay on is no longer there: it is loose, and lies down again where it comes to rest.
func _fall() -> void:
	if laid:
		_forget_carriers()
		thing.stir.call_deferred()


func _on_ride_came(body: Node3D) -> void:
	var ride := Ride.of(body)
	if ride != null and laid and ride not in _over:
		_over.append(ride)
		set_physics_process(spans and thing.def.snaps_over > 0.0)


## It may have leaned on that: so it is loose for a moment, and lies down again where it comes to rest.
func _on_ride_left(body: Node3D) -> void:
	_over.erase(Ride.of(body))
	if laid and _over.is_empty():
		set_physics_process(false)
		thing.stir.call_deferred()


## Host, while a Ride is over it: a wheel on it, going too fast.
func _physics_process(_delta: float) -> void:
	var back := global_transform.affine_inverse()
	for ride: Ride in _over:
		if ride.velocity.length() < thing.def.snaps_over:
			continue
		for wheel: RideWheels.Wheel in ride.wheels.wheels:
			if wheel.on_ground and _box.grow(0.08).has_point(back * wheel.ground):
				_snap()
				return


## In two where it lay: the halves fold into the gap.
func _snap() -> void:
	var things := Things.here(thing)
	var at := thing.place()
	var kinds := thing.def.breaks_into
	set_physics_process(false)
	things.broke.emit(thing, null)
	Net.tell_all(things, &"burst", [thing.middle(), int(thing.def.stuff), thing])
	for i in kinds.size():
		var along := (i + 0.5) / kinds.size() - 0.5
		var there := at * Transform3D(Basis(Vector3.UP, PI * i), Vector3(_box.get_center().x + _box.size.x * along, 0.02, _box.get_center().z))
		var half := things.put_out(kinds[i], there, Vector3.DOWN * 1.5)
		half.solid.angular_velocity = at.basis * Vector3(0.0, 0.0, 3.0 if along > 0.0 else -3.0)
	things.take_away(thing)
