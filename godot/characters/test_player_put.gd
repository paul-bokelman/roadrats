extends TigerSuite
## Put where there is little room, by the swap pill: the real cage.


func test_put_into_the_cage_he_crouches_in_it() -> void:
	tiger.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.0, truck.deck_height, 0.0)))
	tiger.hunts = func(_who: Player) -> bool: return false
	var floor_there := cage.in_frame().origin + Vector3(0.0, TigerCage.FLOOR, 0.0)
	me.move_to(trailer, floor_there, 0.0)
	await seconds(0.5)
	check(me.crouching, "too low to stand in")
	check(me.in_frame().origin.distance_to(floor_there) < 0.05, "where he was put: %s" % me.in_frame().origin)
