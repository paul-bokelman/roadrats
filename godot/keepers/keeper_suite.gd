class_name KeeperSuite
extends TripSuite
## What the tests of the keepers share: the run, its keepers, and the gas station's.

const GAS := 1

var keepers: Keepers
var keeper: Keeper


func _ready() -> void:
	super()
	keepers = place.get_node_or_null(^"Keepers") as Keepers


## The rig and I at a stop, and its keeper has seen the place.
func come_to(kind: StringName) -> int:
	var stop := 0
	for i in run.route.stops.size():
		if run.route.stops[i].kind == kind:
			stop = i
	place.desert.prepare_solid(place.stops[stop].global_position)
	place.truck.put_at(place.stops[stop].parked(RigWay.nose_of(place.truck)).translated_local(Vector3.UP * 0.05))
	place.trailer.put_behind(place.truck)
	place.truck.handbrake_on = true
	keeper = keepers.of_stop[stop]
	stand(Vector3(0.0, 0.1, 7.0), stop)
	check(await until(func() -> bool: return keeper.mind.map.is_ready, 4.0), "he knows his lot")
	return stop


## From the stop's middle.
func stand(at: Vector3, stop: int, who := me) -> void:
	who.put_at(Transform3D(Basis.IDENTITY, place.stops[stop].global_transform * at))
	await steps(2)


func here(stop: int, who: Node3D = keeper) -> Vector3:
	return place.stops[stop].global_transform.affine_inverse() * who.global_position


func apart() -> float:
	return Vector2(me.global_position.x - keeper.global_position.x, me.global_position.z - keeper.global_position.z).length()


func rob(stop: int) -> void:
	me.steals = true
	check(run.steal(stop, &"beer") or run.steal(stop, &"can"), "stolen")
	me.steals = false
