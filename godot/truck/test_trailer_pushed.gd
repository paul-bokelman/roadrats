extends TrackSuite
## The trailer moved by hand: tipped up again, with the truck, alone, uphill.


func _tows() -> bool:
	return true


func test_tipped_it_can_be_pushed_up_again() -> void:
	trailer.uncouple()
	box_away()
	for who: int in [1, 2]:
		trailer.put_at(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(20, 1.3, 40)))
		await seconds(1.0)
		check(trailer.is_tipped(), "on its side")
		var pushers: Array[Player] = [me]
		me.put_at(Transform3D(Basis.IDENTITY, Vector3(17.5, 0.05, 40)))
		if who == 2:
			pushers.append(friend(Vector3(17.5, 0.05, 42)))
		var righting := trailer.get_node("Righting") as Righting
		var time := 0.0
		while trailer.global_basis.y.y < 0.9 and time < 20.0:
			for one: Player in pushers:
				righting.use(one)
			await seconds(0.5)
			time += 0.5
		await seconds(3.0)
		print("    %d pushing: on its wheels after %.1f s" % [who, time])
		check(trailer.global_basis.y.y > 0.97 and trailer.velocity.length() < 0.3, "back on its wheels: %.2f" % trailer.global_basis.y.y)


func test_people_push_it_when_the_engine_is_off() -> void:
	box_away()
	var does := TruckControls.new()
	truck.script_controls = does
	var other := friend(Vector3(-0.7, 0.05, 0))
	other.local.input.script_intent = wants
	for many: int in [1, 2]:
		track.place(20.0)
		truck.set_engine(true)
		me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(0.7, 0.05, -2.5)))
		other.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(-0.7, 0.05, -2.5) if many == 2 else Vector3(-20, 0.05, 0)))
		me.yaw = trailer.global_rotation.y + PI
		other.yaw = me.yaw
		wants.move = Vector2(0, -1)
		await seconds(2.0)
		check(truck.velocity.length() < 0.1, "with the engine on it stands: %.2f" % truck.velocity.length())
		truck.set_engine(false)
		truck.push.set_physics_process(false)
		truck.push.add_up(many)                  # (one machine speaks for one player only)
		await seconds(5.0)
		print("    %d pushing the whole rig: %.2f m/s after 5 s" % [many, truck.forward_speed()])
		check(truck.forward_speed() > 0.6 and truck.forward_speed() < 2.0 and not me.down, "it rolls")
	truck.push.set_physics_process(true)
	truck.push.add_up(0)
	track.place(20.0)
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(0.7, 0.05, -2.5)))
	me.yaw = trailer.global_rotation.y + PI
	other.put_at(Transform3D(Basis.IDENTITY, Vector3(-20, 0.05, 0)))
	await seconds(2.0)
	eq(truck.push.strength, 1, "walking against it counts")
	for side: float in [-1.0, -0.4, 0.4, 0.8, 1.0]:
		me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(side, 0.05, -2.3)))
		await seconds(0.5)
		eq(truck.push.strength, 1, "also %.1f to the left" % side)
	await seconds(2.0)
	check(truck.forward_speed() > 0.5, "it rolls: %.2f" % truck.forward_speed())
	does.handbrake = true
	await seconds(2.0)
	check(truck.push.strength == 1 and truck.velocity.length() < 0.05, "not with the handbrake on: %.2f" % truck.velocity.length())
	does.handbrake = false
	await seconds(2.0)
	check(truck.forward_speed() > 0.5, "let go, it rolls again: %.2f" % truck.forward_speed())
	wants.move = Vector2.ZERO
	await seconds(2.0)
	check(truck.push.strength == 0 and truck.velocity.length() < 0.1, "and it stops when he does: %.2f" % truck.velocity.length())


func test_one_alone_pushes_the_trailer_that_stands_by_itself() -> void:
	box_away()
	trailer.uncouple()
	await seconds(1.0)
	truck.put_at(truck.global_transform.translated_local(Vector3(0.0, 0.0, 8.0)))
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(0.75, 0.05, 3.0)))     # (beside the drawbar: straight at it he would walk up it, it is the step onto the trailer)
	me.yaw = trailer.global_rotation.y
	wants.move = Vector2(0, -1)
	await seconds(3.0)
	eq([trailer.push.strength, truck.push.strength], [-1, 0], "beside the drawbar he pushes it back, and only it")
	print("    one alone pushes the trailer: %.2f m/s; he is at %s seen from it, on %s" % [trailer.forward_speed(), (trailer.global_transform.affine_inverse() * me.place().origin).snappedf(0.01), me.ride])
	check(trailer.forward_speed() < -0.5, "it rolls")
	wants.move = Vector2.ZERO
	await seconds(2.0)
	check(trailer.velocity.length() < 0.05, "and stands when he stops")


func test_pushed_uphill_it_rolls_back() -> void:
	box_away()
	track.place(1110.0)
	truck.script_controls = TruckControls.new()
	truck.set_engine(false)
	truck.push.set_physics_process(false)
	print("    a slope of %.1f degrees" % rad_to_deg(asin(truck.global_basis.z.y)))
	truck.push.add_up(4)
	await seconds(4.0)
	print("    four pushing it uphill: %.2f m/s" % truck.forward_speed())
	check(truck.forward_speed() > 0.2, "four get it up")
	truck.push.add_up(0)
	await seconds(4.0)
	print("    let go: %.2f m/s" % truck.forward_speed())
	check(truck.forward_speed() < -0.3, "it rolls back when they let go")
