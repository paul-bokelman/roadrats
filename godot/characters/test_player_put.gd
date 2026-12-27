extends TigerSuite
## Put where there is little room: into the real cage by the swap pill, and between its door and the trailer's side.


func test_put_into_the_cage_he_crouches_in_it() -> void:
	tiger.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.0, truck.deck_height, 0.0)))
	tiger.hunts = func(_who: Player) -> bool: return false
	var floor_there := cage.in_frame().origin + Vector3(0.0, TigerCage.FLOOR, 0.0)
	me.move_to(trailer, floor_there, 0.0)
	await seconds(0.5)
	check(me.crouching, "too low to stand in")
	check(me.in_frame().origin.distance_to(floor_there) < 0.05, "where he was put: %s" % me.in_frame().origin)


## The door as it once stood, turned a little further: a gap that closes to less than he is wide, and held him over the planks.
func test_wedged_he_gets_up_stands_and_walks_out() -> void:
	tiger.hunts = func(_who: Player) -> bool: return false
	cage.door_open = true
	await seconds(1.5)
	var door := cage._door_shape
	door.position = cage._door_part.position + Basis(Vector3.UP, 1.75) * Vector3(-TigerCage.DOOR_MIDDLE, 0.64, 0.0)
	door.rotation.y = 1.75
	await steps(3)
	me.put_on(trailer, Transform3D(Basis.IDENTITY, cage.in_frame() * Vector3(0.8, 0.06, 1.4)))
	me.fall(0.3)
	await seconds(2.5)
	check(not me.down, "he got up")
	check(me.local.sizing.fits(me.mover.global_position, 1.0), "where he fits")
	var in_the_air := 0
	for i in 60:
		await steps(1)
		in_the_air += 0 if me.on_floor else 1
	eq(in_the_air, 0, "and stands there")
	var from := me.in_frame().origin
	wants.move = Vector2(0, -1)
	wants.jump = true
	await seconds(1.0)
	check(me.in_frame().origin.distance_to(from) > 0.5, "he gets out")


func test_he_gets_up_beside_what_he_does_not_fit_under() -> void:
	var at := Transform3D(Basis.IDENTITY, Vector3(0.0, trailer.deck_height + 0.05, -1.5))
	me.put_on(trailer, at)
	me.fall(0.3)
	await seconds(0.4)
	var low := CollisionShape3D.new()              # (a load has come down on him: 0.6 over the planks)
	low.shape = BoxShape3D.new()
	(low.shape as BoxShape3D).size = Vector3(0.6, 0.3, 0.6)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.add_child(low)
	add_child(body)
	body.global_position = me.mover.global_position + Vector3.UP * 0.75
	check(await until(func() -> bool: return not me.down, 4.0), "he gets up")
	await steps(2)
	check(me.local.sizing.fits(me.mover.global_position, 1.0), "where he fits")
	eq(me.ride, trailer, "on the same ride")
	check(me.in_frame().origin.distance_to(at.origin) < 1.5, "close by: %s" % (me.in_frame().origin - at.origin))
