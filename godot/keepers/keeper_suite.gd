class_name KeeperSuite
extends TripSuite
## What the tests of the keepers share: the run, its keepers, and the gas station's.

const GAS := 1

var keepers: Keepers
var keeper: Keeper


func _ready() -> void:
	super()
	keepers = place.get_node_or_null(^"Keepers") as Keepers


## Which stop of this run is of that kind; -1: none.
func stop_of(kind: StringName) -> int:
	for i in run.route.stops.size():
		if run.route.stops[i].kind == kind:
			return i
	return -1


## The rig and I at a stop of this kind (or, if this run has none, at another with a keeper), and its keeper has seen the place.
func come_to(kind: StringName) -> int:
	var stop := stop_of(kind)
	for other: StringName in [&"scrapyard", &"stall", &"diner", &"gas_station"] as Array[StringName]:      # (a run has three of the four)
		if stop < 0:
			stop = stop_of(other)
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


## He is angry at me, as if he had seen me take something.
func rob(stop: int) -> void:
	keepers.anger(stop, me)


## Something off his shelf without paying, as the shops do it: the rules count it, and it is in my hand.
func take(stop: int) -> Thing:
	me.steals = true
	check(run.steal(stop, &"beer") or run.steal(stop, &"can"), "taken")
	me.steals = false
	var thing := place.things.put_out(&"beer", Transform3D(Basis.IDENTITY, me.eyes() + Vector3.DOWN * 0.3))
	Hands.of(me).perform(&"pick_up", thing)
	await steps(3)
	return thing


## So many metres before his post, where he looks when he looks straight ahead.
func stand_before(metres: float, who := me) -> void:
	who.put_at(Transform3D(Basis.IDENTITY, keeper.post * Vector3(0.0, 0.1, -metres)))
	await steps(2)


## He watches whoever is there (true), or has turned away to his work, for as long as the test needs.
func he_watches(on: bool) -> void:
	keeper.mind._works = not on
	keeper.mind._glance = 0.0 if on else keeper.TUNING.looks_away
	keeper.mind._glance_in = 60.0
	keeper.mind._faces = Vector3.INF
	await seconds(1.2)
