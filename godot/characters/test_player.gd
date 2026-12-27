extends TrackSuite
## The player on foot, and in the cab.


func _speed() -> float:
	return Vector2(me.velocity.x, me.velocity.z).length()


func test_he_walks_runs_and_crouches() -> void:
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(4, 0.05, 40)))
	wants.move = Vector2(0, -1)
	await seconds(1.0)
	near(_speed(), me.tuning.walk_speed, "walking", 0.1)
	wants.run = true
	await seconds(0.5)
	near(_speed(), me.tuning.run_speed, "running", 0.1)
	wants.crouch = true
	await seconds(0.5)
	near(_speed(), me.tuning.crouch_speed, "crouching", 0.1)
	check(me.global_position.z < 37.0, "to where he looks")


func test_he_jumps_and_lands() -> void:
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(4, 0.05, 40)))
	await seconds(0.3)
	wants.jump = true
	var top := 0.0
	for i in 120:
		await steps(1)
		top = maxf(top, me.global_position.y)
	near(top, 0.88, "how high", 0.08)
	check(me.on_floor and not me.down, "back on his feet")


func test_he_is_knocked_down_and_gets_up() -> void:
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(4, 0.05, 40)))
	await seconds(0.2)
	me.knock_down(1.0, Vector3(4, 2, 0))
	await seconds(0.4)
	check(me.down and me.global_position.x > 4.5, "flung")
	check(await until(func() -> bool: return not me.down, 3.0), "and up again")


func test_he_drives() -> void:
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(1.9, 0.05, 1.25)))
	me.yaw = PI * 0.5
	await seconds(0.3)
	check(me.local.reach.usable() != null, "he sees the door")
	wants.use = true
	await seconds(0.2)
	check(me.seat != null and truck.seats.driver() == me, "he sits at the wheel")
	wants.move = Vector2(0, -1)
	await seconds(3.0)
	check(truck.forward_speed() > 8.0, "and drives off: %.1f m/s" % truck.forward_speed())
	wants.move = Vector2.ZERO
	wants.jump_held = true
	check(await until(func() -> bool: return truck.forward_speed() < 0.5, 6.0), "the handbrake stops it")
	wants.jump_held = false
	wants.use = true
	await seconds(0.8)
	check(me.seat == null and me.ride == null and me.on_floor and not me.down, "and he stands beside it")


func test_getting_out_at_speed_hurts() -> void:
	truck.seats.sit(0, me)
	wants.move = Vector2(0, -1)
	await seconds(4.0)
	wants.move = Vector2.ZERO
	wants.use = true
	await seconds(1.0)
	check(me.seat == null and me.down, "he tumbles")
	check(truck.forward_speed() > 8.0, "and it rolls on: %.1f" % truck.forward_speed())


func test_the_passenger_can_grab_the_wheel_and_the_handbrake() -> void:
	var beside := friend(Vector3(5, 0.05, 20))
	await steps(2)
	truck.seats.sit(0, me)
	truck.seats.sit(1, beside)
	var does := beside.local.input.script_intent
	wants.move = Vector2(0, -1)
	does.move = Vector2(1, 0)
	await seconds(2.0)
	near(truck.global_basis.z.x, 0.0, "without a hand on it he steers nothing", 0.02)
	does.reach_held = true
	await seconds(1.0)
	check(truck.global_basis.z.x < -0.15, "with it he does, to the right: %.2f" % truck.global_basis.z.x)
	does.jump_held = true
	var was := truck.forward_speed()
	await seconds(0.8)
	check(truck.forward_speed() < was, "and pulls the handbrake")


func test_a_taken_seat_stays_taken() -> void:
	var other := friend(Vector3(2.0, 0.05, 20))
	await steps(2)
	truck.seats.sit(0, me)
	var door := truck.find_child("DoorLeft") as Node
	(door.get_child(0) as Interactable).use(other)
	check(other.seat == null and truck.seats.driver() == me, "nobody sits on his lap")


func test_he_does_not_walk_through_the_truck() -> void:
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(2.2, 0.05, 1.2)))
	me.yaw = PI * 0.5
	wants.move = Vector2(0, -1)
	await seconds(2.0)
	var at := truck.global_transform.affine_inverse() * me.global_position
	check(at.x > 0.8, "stopped by the cab: %.2f" % at.x)


func test_he_is_the_guy_at_his_height() -> void:
	check(me.look is PlayerFigure, "the cast's figure")
	near(me.eye_height(), 1.135, "his eyes", 0.001)
	var wanted := Outfit.for_slot(2)
	me.wear(wanted)
	eq(me.outfit.packed(), wanted.packed(), "the outfit everybody was told")
	eq((me.look as PlayerFigure).figure.outfit.packed(), wanted.packed(), "and he wears it")


func test_use_with_a_hand_out_is_stealing() -> void:
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(1.9, 0.05, 1.25)))
	me.yaw = PI * 0.5
	await seconds(0.3)
	var heard: Array[bool] = []
	me.local.reach.usable().used.connect(func(by: Node) -> void: heard.append((by as Player).steals))
	wants.reach_held = true
	wants.use = true
	await seconds(0.2)
	eq(heard, [true] as Array[bool], "whoever is used hears it")
	check(not me.steals, "and it is over at once")
