class_name Component
## Building blocks are small nodes added as children of the thing they describe (Interactable, Punchable...).
## Component.of(what_the_ray_hit, Interactable) finds the block on that thing, wherever in it the ray landed.

const MAX_STEPS := 6  ## how far up from the hit node the thing's root may be


static func of(hit: Node, type: Script) -> Node:
	var node := hit
	for step in MAX_STEPS:
		if node == null:
			return null
		if is_instance_of(node, type):
			return node
		for child: Node in node.get_children():
			if is_instance_of(child, type):
				return child
		node = node.get_parent()
	return null


## Metres from a point to the nearest part of the thing a block sits on. INF: it isn't in the world.
static func distance(from: Vector3, block: Node) -> float:
	if block is Interactable and (block as Interactable).seen_at != null:
		return from.distance_to((block as Interactable).seen_at.global_position)
	var thing := block.get_parent() as Node3D
	if thing == null or not thing.is_inside_tree():
		return INF
	var nearest := INF
	for found: Node in thing.find_children("*", "CollisionShape3D", true, false):
		var part := found as CollisionShape3D
		if part.shape != null:
			var box := part.shape.get_debug_mesh().get_aabb()
			nearest = minf(nearest, from.distance_to(part.to_global(part.to_local(from).clamp(box.position, box.end))))
	return nearest if is_finite(nearest) else from.distance_to(thing.global_position)
