extends ThingsSuite
## What he holds on to: the rail of the truck, a rope, the bridge.


func test_he_holds_on_to_the_rail() -> void:
	me.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.75, truck.deck_height + 0.01, -2.0)))      # (by the wall between its two openings)
	me.yaw = -PI * 0.5
	await seconds(0.2)
	var found := false
	for i in 22:
		me.pitch = -0.4 - i * 0.05
		wants.reach_held = true
		await seconds(0.08)
		if hands.rail == truck:
			found = true
			break
		wants.reach_held = false
		await seconds(0.05)
	check(found and me.holds_on, "he holds on")
	truck.handbrake_on = false
	truck.set_off(truck.global_basis.z * 18.0)
	await seconds(0.5)
	var was := me.in_frame().origin
	truck.handbrake_on = true
	await seconds(1.5)
	check(me.in_frame().origin.distance_to(was) < 0.1, "however hard it brakes: %.2f m" % me.in_frame().origin.distance_to(was))


func _rope(at: Vector3, marked := true) -> AnimatableBody3D:
	var rope := AnimatableBody3D.new()
	rope.name = "Rope"
	rope.sync_to_physics = false
	rope.collision_layer = Layers.PEOPLE_ONLY
	rope.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(2.0, 0.6, 0.06)
	rope.add_child(shape)
	rope.position = at
	if marked:
		rope.add_to_group(HandRail.GROUP)
	lab.add_child(rope)
	return rope


func test_he_hangs_from_a_rope_when_the_floor_goes_and_sways_with_it() -> void:
	var floor_ := StaticBody3D.new()
	floor_.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(3, 0.2, 3)
	floor_.add_child(shape)
	floor_.position = YARD + Vector3(0, 6.0, 0)
	lab.add_child(floor_)
	stand(me, floor_.position + Vector3(0, 0.13, 0), 0.0, -0.4)
	var rope := _rope(floor_.position + Vector3(0, 0.75, -0.8))
	await seconds(0.3)
	look_at_it(me, rope.position)
	wants.reach_held = true
	await seconds(0.3)
	check(hands.rail == rope and me.holds_on, "he has hold of the rope")
	var told := hands.net_state()
	hands.rail = null
	hands.net_apply(told)
	check(hands.rail == rope, "and the others are told which")
	floor_.queue_free()
	await seconds(1.5)
	check(me.eyes().distance_to(rope.position) < 1.6 and me.global_position.y > 4.0, "he hangs there: %.2f from it" % me.eyes().distance_to(rope.position))
	for i in 120:
		rope.position.x += 0.01
		await steps(1)
	check(me.global_position.x > YARD.x + 0.5, "and goes where it sways: %.2f m" % (me.global_position.x - YARD.x))
	wants.reach_held = false
	await seconds(0.5)
	check(hands.rail == null and me.global_position.y < 4.0, "until he lets go")


func test_hanging_by_an_arm_he_lasts_some_seconds_and_then_his_hand_opens() -> void:
	var floor_ := StaticBody3D.new()
	floor_.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(3, 0.2, 3)
	floor_.add_child(shape)
	floor_.position = YARD + Vector3(8, 6.0, 0)
	lab.add_child(floor_)
	stand(me, floor_.position + Vector3(0, 0.13, 0), 0.0, -0.4)
	var rope := _rope(floor_.position + Vector3(0, 0.75, -0.8))
	await seconds(0.3)
	look_at_it(me, rope.position)
	wants.reach_held = true
	await seconds(0.3)
	check(hands.rail == rope, "he has hold of the rope")
	floor_.queue_free()
	var time := 0.0
	while hands.rail == rope and time < 20.0:
		await steps(12)
		time += 0.1
	print("    strength: hanging by an arm he lasts %.1f s; spent: %s" % [time, me.spent])
	check(time > 4.0 and time < 12.0 and me.spent, "some seconds: %.1f" % time)
	await seconds(1.0)
	check(hands.rail == null and me.global_position.y < YARD.y + 4.0, "then he falls, though he would hold on")
	wants.reach_held = false
	rope.queue_free()


func test_what_is_no_rail_he_cannot_hold() -> void:
	_rope(YARD + Vector3(0, 0.75, -0.8), false)
	await seconds(0.2)
	wants.reach_held = true
	await seconds(0.3)
	check(hands.rail == null, "a fence")


func test_on_the_bridge_the_hand_rope_holds_him_when_the_planks_go() -> void:
	var deck := BridgeDeck.new()
	deck.position = YARD + Vector3(0, 8.0, 0)
	lab.add_child(deck)
	var row := BridgePlan.ROWS / 2
	var z := BridgePlan.row_z(row)
	var floor_ := BridgePlan.height(z) + BridgePlan.THICK
	stand(me, deck.position + Vector3(1.2, floor_ + 0.05, z), -PI * 0.5, -0.6)
	await seconds(0.4)
	check(me.on_floor, "he stands on it")
	look_at_it(me, deck.position + Vector3(BridgeDeck.ROPE_X, floor_ + 0.75, z))
	wants.reach_held = true
	await seconds(0.3)
	check(hands.rail != null and hands.rail.is_in_group(HandRail.GROUP), "he has the rope")
	for i in range(row - 5, row + 6):
		deck.open(i)
	await seconds(1.5)
	var hung := me.global_position.y - deck.position.y - floor_
	check(hands.rail != null and not me.on_floor and hung > -1.6, "he hangs from it: %.2f m" % hung)
	var most := 0.0
	for i in 240:
		deck.lean(0.12 * sin(i * 0.05))
		await steps(1)
		most = maxf(most, me.eyes().distance_to(hands.rail.global_transform * hands.rail_at) if hands.rail != null else INF)
	check(most < 1.8, "and sways with it: %.2f m from the rope at most" % most)
	wants.reach_held = false
	await seconds(0.8)
	check(me.global_position.y < deck.position.y - 2.0, "until he lets go")
	print("    hands: on the bridge he hangs %.2f m lower, %.2f m from the rope at most" % [-hung, most])
