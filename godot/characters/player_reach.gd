class_name PlayerReach
extends RefCounted
## What the local player looks at within arm's length. People and things that ride collide somewhere else (Traveller), so it
## looks in the world and on every Ride near him, and takes the nearest. Hands ask here, not the physics.

const NEAR := 10.0                  ## metres to the middle of a Ride

var hit: Node = null                ## the thing: a body, or the very shape of it (a door is a shape of the truck); null: nothing
var point := Vector3.ZERO           ## where, in the world

var _player: Player
var _ray := PhysicsRayQueryParameters3D.new()


func _init(player: Player) -> void:
	_player = player
	_ray.exclude = [player.mover.get_rid()]


## What he could use there, or null.
func usable() -> Interactable:
	var found := Component.of(hit, Interactable) as Interactable if is_instance_valid(hit) else null
	if found == null or not found.can_use(_player) or _player.eyes().distance_to(point) > found.reach:
		return null
	return found


## He looks at nothing.
func forget() -> void:
	hit = null


## Whether that is something of this Ride itself: he can hold on to it.
func touches(ride: Ride) -> bool:
	return is_instance_valid(hit) and (hit == ride or hit.get_parent() == ride)


func step() -> void:
	hit = null
	var from := _player.eyes()
	var way := _player.facing()
	var nearest := _look(from, way, _player.tuning.look_distance, Transform3D.IDENTITY,
			Layers.WORLD | Layers.TRUCK | Layers.THINGS | Layers.PEOPLE | Layers.ANIMALS)
	for ride: Ride in Ride.all:
		if from.distance_to(ride.global_position) > NEAR:
			continue
		var frame := ride.global_transform
		var back := frame.affine_inverse()
		var up_there := Deck.origin_of(ride)
		frame.origin -= frame.basis * up_there
		nearest = _look(back * from + up_there, back.basis * way, nearest, frame, Layers.THINGS | Layers.PEOPLE | Layers.ANIMALS)


## Returns how far away the nearest thing is now. frame: from where the ray is to the world.
func _look(from: Vector3, way: Vector3, reach: float, frame: Transform3D, layers: int) -> float:
	_ray.from = from
	_ray.to = from + way * reach
	_ray.collision_mask = layers
	var found := _player.get_world_3d().direct_space_state.intersect_ray(_ray)
	if found.is_empty():
		return reach
	var at := found["position"] as Vector3
	point = frame * at
	hit = found["collider"] as Node
	var body := hit as CollisionObject3D
	if body != null:
		hit = body.shape_owner_get_owner(body.shape_find_owner(found["shape"] as int)) as Node
	return from.distance_to(at)
