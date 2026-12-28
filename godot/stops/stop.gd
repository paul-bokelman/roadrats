class_name Stop
extends Node3D
## A place beside the road, 40 m along it and 30 m deep, +Z towards the road. It holds what stands there and the marks
## others work with. Two things happen at a stop by themselves: the gas pump blows up when the truck is driven into it
## (Pump), and the buyer's plane leaves (PlaneLeaves).

signal pump_blew(at: Vector3)        ## on every machine: the gas pump went up, there in the world
signal plane_leaving(plane: Node3D)  ## on every machine: the buyer's plane starts to roll; it is this node that flies off
signal plane_left                    ## on every machine: it is out of sight
signal bell_rang(at: Vector3)        ## on every machine: somebody rang the bell on the counter (StopBell)
signal wreck_fell(at: Vector3)       ## on every machine: the scrapyard's wreck came down off its pole and landed there (PoleWreck)

const PAD := Vector2(40.0, 30.0)
const FLOOR := 0.02                  ## metres under the ground: the top of the stop's own floor

var gas_gone := false                ## the pump blew up: nobody fills up here any more


## The desert is solid only round whoever is followed (SolidGround), and what lies loose here lies here from the start: so
## a stop has a floor of its own, just under the ground, for its things to come to rest on while everybody is far away.
func _ready() -> void:
	var floor := StaticBody3D.new()
	floor.name = "Floor"
	floor.collision_layer = Layers.WORLD
	floor.collision_mask = 0
	var slab := BoxShape3D.new()
	slab.size = Vector3(PAD.x - 0.4, 0.5, PAD.y - 0.4)
	var shape := CollisionShape3D.new()
	shape.shape = slab
	shape.position.y = -FLOOR - slab.size.y * 0.5
	floor.add_child(shape)
	add_child(floor)
	var rails := get_node_or_null(^"Rails")     # (ladders and edges to climb by: bodies on Layers.PEOPLE_ONLY, as a find's)
	if rails != null:
		for rail: Node in rails.get_children():
			rail.add_to_group(HandRail.GROUP)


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
