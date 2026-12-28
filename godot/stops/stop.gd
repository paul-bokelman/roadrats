class_name Stop
extends Node3D
## A place beside the road, 40 m along it and 30 m deep, +Z towards the road. It holds what stands there and the marks
## others work with. Two things happen at a stop by themselves: the gas pump blows up when the truck is driven into it
## (Pump), and the buyer's plane leaves (PlaneLeaves).

signal pump_blew(at: Vector3)        ## on every machine: the gas pump went up, there in the world
signal plane_leaving(plane: Node3D)  ## on every machine: the buyer's plane starts to roll; it is this node that flies off
signal plane_left                    ## on every machine: it is out of sight

const PAD := Vector2(40.0, 30.0)

var gas_gone := false                ## the pump blew up: nobody fills up here any more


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


## Host: the buyer's plane rolls out and takes off, and everybody sees it go. Nothing happens where there is no plane, or
## when it has left already.
func plane_leaves() -> void:
	var plane := get_node_or_null(^"PlaneLeaves") as PlaneLeaves
	if plane != null:
		plane.leave()


## Whether the buyer's plane has started to go (or there never was one).
func plane_is_gone() -> bool:
	var plane := get_node_or_null(^"PlaneLeaves") as PlaneLeaves
	return plane == null or plane.going
