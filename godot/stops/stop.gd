class_name Stop
extends Node3D
## A place beside the road, 40 m along it and 30 m deep, +Z towards the road. It only holds what stands there and the
## marks others work with; it runs nothing.

const PAD := Vector2(40.0, 30.0)


## The mark with this role: the first, if there are more. null if the stop has none.
func spot(role: StringName) -> StopSpot:
	var found := spots(role)
	return found[0] if not found.is_empty() else null


func spots(role: StringName) -> Array[StopSpot]:
	var out: Array[StopSpot] = []
	for node: Node in find_children("*", "StopSpot", true, false):
		if (node as StopSpot).role == role:
			out.append(node as StopSpot)
	return out


## Where a truck stands when it is parked here, in the world: its front is +Z, `nose` metres from its origin.
func parked(nose: float) -> Transform3D:
	return spot(StopSpot.PARKING).global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, nose))


## Everything that can be bought or taken here.
func goods() -> Array[GoodsSpot]:
	var out: Array[GoodsSpot] = []
	out.assign(find_children("*", "GoodsSpot", true, false))
	return out
