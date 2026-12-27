class_name HandRail
## What one can hold on to in the world, as to the truck's walls: any body in this group, on Layers.PEOPLE_ONLY or WORLD. It may
## move, and when nothing is under him any more he hangs from it.
##   body.add_to_group(HandRail.GROUP)

const GROUP := &"hand_rails"
const EDGE := 0.05                  ## metres under the top of its box his hand is
const SEES := Layers.PEOPLE_ONLY | Layers.WORLD | Layers.TRUCK


## The one he looks at within reach, and where: {rail, at (seen from it)}. Empty: there is none.
static func before(player: Player, reach: float) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(player.eyes(), player.eyes() + player.facing() * reach, SEES, [player.mover.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or not (hit["collider"] as Node).is_in_group(GROUP):
		return {}
	var rail := hit["collider"] as CollisionObject3D
	var part := rail.shape_owner_get_owner(rail.shape_find_owner(hit["shape"] as int)) as CollisionShape3D
	var at := part.global_transform.affine_inverse() * (hit["position"] as Vector3)
	if part.shape is BoxShape3D:             # (its upper edge is the rope: what is under that is only air, for stopping people)
		at.y = (part.shape as BoxShape3D).size.y * 0.5 - EDGE
	return {"rail": rail, "at": rail.global_transform.affine_inverse() * part.global_transform * at}


## Where it is, as drawn.
static func shown(rail: Node3D) -> Transform3D:
	var ride := rail as Ride
	return ride.shown_transform() if ride != null else rail.global_transform


## How much faster he goes for hanging from it: his arm is this long, and gets no longer. moves: how fast the rail does.
static func holds(player: Player, at: Vector3, moves: Vector3, arm: float) -> Vector3:
	var off := player.eyes() - at
	var over := off.length() - arm
	if over <= 0.0:
		return Vector3.ZERO
	var out := off.normalized()
	return -out * maxf(0.0, (player.true_velocity() - moves).dot(out) + minf(over * 8.0, 4.0))
