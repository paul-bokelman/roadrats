extends TrackSuite
## Over the real truck and trailer on foot: the steps between them at speed, and up the treads at its side.


func _tows() -> bool:
	return true


## Where he is seen, from the truck, while he goes on for so long: [the most in one step, how he went].
func _seen(time: float) -> Array:
	var most := 0.0
	var where := 0.0
	var was := _at()
	for i in int(time * 120.0):
		await steps(1)
		var now := _at()
		if now.distance_to(was) > most:
			most = now.distance_to(was)
			where = now.z
		was = now
	return [most, where]


## As his friends are told, seen from the truck.
func _at() -> Vector3:
	return truck.global_transform.affine_inverse() * (me.frame() * (me.net_state()[1] as Vector3))


func test_from_deck_to_deck_and_back_at_speed() -> void:
	box_away()
	track.place(300.0, 20.0)
	track.drive(300.0)
	track.ride(me, 0.0, -2.5, 0.0)
	await seconds(0.5)
	for back: bool in [true, false]:
		me.yaw = 0.0 if back else PI
		wants.move = Vector2(0, -1)
		var seen: Array = await _seen(1.5)
		wants.move = Vector2.ZERO
		await seconds(0.3)
		print("    at %.0f m/s to the %s: %.3f m at most in one step, at %.2f; walking is %.3f; now at " % [truck.forward_speed(), "trailer" if back else "truck", seen[0], seen[1], me.tuning.walk_speed / 120.0], _at())
		check((me.ride == trailer) == back and me.ride != null and not me.down, "he gets across")
		check(seen[0] as float < 0.075, "without a jerk: %.3f" % seen[0])


func test_up_the_treads_at_its_side_without_a_jump() -> void:
	box_away()
	track.trailer.coupling.use(me)
	truck.handbrake_on = true
	truck.linear_velocity = Vector3.ZERO
	await seconds(1.0)
	for side: float in [1.0, -1.0]:
		me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(side * 2.4, 0.05, -0.9)))
		me.yaw = truck.global_basis.get_euler().y + PI * 0.5 * side
		await seconds(0.3)
		wants.move = Vector2(0, -1)
		for i in 240:
			await steps(1)
			if me.ride == truck and me.on_floor and absf(me.in_frame().origin.x) < 0.9:
				break
		wants.move = Vector2.ZERO
		await seconds(0.4)
		var on := truck.global_transform.affine_inverse() * me.global_position
		print("    side %d: walked up the treads to " % side, on)
		check(me.ride == truck and absf(on.x) < 1.15 and absf(on.y - truck.deck_height) < 0.1, "he is on the deck")


func test_from_the_running_board_into_the_cab() -> void:
	truck.handbrake_on = true
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(2.0, 0.05, 1.5)))
	me.yaw = truck.global_basis.get_euler().y + PI * 0.5
	wants.move = Vector2(0, -1)
	wants.jump = true
	await seconds(1.0)
	wants.move = Vector2.ZERO
	await seconds(0.3)
	print("    at the door: ", truck.global_transform.affine_inverse() * me.global_position, me.ride)
	check(me.local.reach.usable() != null, "the door is before him")
	wants.use = true
	await seconds(0.3)
	check(me.seat != null, "and he is in")
