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
	Net.me().outfit = PackedStringArray()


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


func test_use_turns_the_knob_he_looks_at() -> void:
	var knob := Interactable.new()
	var heard: Array[Node] = []
	knob.used.connect(func(by: Node) -> void: heard.append(by))
	truck.find_child("DoorLeft").add_child(knob)
	truck.seats.sit(0, me)
	await steps(3)
	me.local.at_hand = knob
	wants.use = true
	await steps(5)
	eq(heard, [me] as Array[Node], "the knob hears it")
	check(me.seat != null, "and he still sits")
	me.local.at_hand = null
	wants.use = true
	await seconds(0.3)
	check(heard.size() == 1 and me.seat == null, "with nothing at hand he gets out")


func test_punch_is_pressed_once_and_held_on() -> void:
	var pressed := 0
	wants.punch_held = true
	wants.throw_held = true
	for i in 12:
		await steps(1)
		pressed += int(me.local.intent.punch) + int(me.local.intent.throw)
	eq([pressed, me.local.intent.punch_held, me.local.intent.throw_held], [2, true, true], "one press each, and held")
	wants.punch_held = false
	await steps(2)
	check(not me.local.intent.punch_held and me.local.intent.throw_held, "each by itself")


func test_he_looks_the_same_in_the_next_place() -> void:
	var usual := Outfit.for_slot(0).packed()
	var wanted := Outfit.for_slot(2)
	me.wear(wanted)
	await steps(2)
	check(usual != wanted.packed(), "something else than he had")
	var next := Players.new()
	add_child(next)
	eq(next.me().outfit.packed(), wanted.packed(), "the next place's player wears it")
	check(Hands.of(next.me()) != null, "and has hands")
	Net.me().outfit = PackedStringArray()


## Seen from beside: from the ground onto a step 30 cm up, at a run.
func test_he_goes_up_a_step_without_a_jump() -> void:
	var step := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 0.3, 4)
	shape.shape = box
	step.add_child(shape)
	add_child(step)
	step.global_position = Vector3(6, 0.15, 36)
	step.collision_layer = Layers.WORLD
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(6, 0.05, 41.0)))
	me.yaw = 0.0
	wants.move = Vector2(0, -1)
	wants.run = true
	var most := 0.0
	var sent := 0.0
	var seen := me.shown_transform().origin
	var told := me.net_state()[1] as Vector3
	for i in 110:
		await steps(1)
		var now := me.shown_transform().origin
		var tells := me.net_state()[1] as Vector3
		most = maxf(most, now.distance_to(seen))
		sent = maxf(sent, tells.distance_to(told))
		seen = now
		told = tells
	check(me.global_position.y > 0.28, "he is up: %.2f" % me.global_position.y)
	print("    a step up at a run: %.3f m at most in one step as he sees it, %.3f as friends do; running is %.3f" % [most, sent, me.tuning.run_speed / 120.0])
	check(most < 0.09 and sent < 0.09, "no jump")
