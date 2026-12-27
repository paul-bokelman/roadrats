extends ThingsSuite
## Everything two hands can do.


func test_he_picks_up_what_he_looks_at_and_puts_it_down() -> void:
	var rock := put(&"rock", YARD + Vector3(0, 0.05, -1.2))
	await seconds(0.8)
	look_at_it(me, rock.middle())
	await seconds(0.1)
	await use()
	check(hands.main() != null and hands.main().thing == rock, "in his hand")
	await seconds(0.3)
	check(rock.global_position.distance_to(me.eyes()) < 1.0, "before his eyes")
	await press("throw", 0.05)
	await seconds(1.0)
	check(hands.is_empty() and rock.global_position.y < 0.1, "on the ground again: %.2f" % rock.global_position.y)
	check(rock.global_position.distance_to(me.global_position) < 1.6, "at his feet: %.2f m" % rock.global_position.distance_to(me.global_position))


func test_one_in_each_hand_but_no_third() -> void:
	hold(me, &"beer")
	hold(me, &"rock")
	check(hands.holds[0].thing != null and hands.holds[1].thing != null, "both")
	eq(hands.hand_for(put(&"skull", YARD + Vector3(0, 0, -1))), -1, "a third")


func test_what_takes_two_hands_needs_both() -> void:
	hold(me, &"beer")
	eq(hands.hand_for(put(&"crate", YARD + Vector3(0, 0, -1))), -1, "a crate with a beer in his hand")


func test_every_thing_sits_in_his_hands() -> void:
	for kind: StringName in Content.ids(&"thing"):
		var thing := hold(me, kind) if not (Content.find(&"thing", kind) as ThingDef).is_heavy() else null
		if thing == null:
			continue
		await seconds(0.2)
		var grip := hands.main().grip
		check(grip.palm(1.0) != null, "%s: his right hand is on it" % kind)
		for side: float in [-1.0, 1.0]:
			var palm := grip.palm(side)
			if palm != null:
				check(absf(HoldPose.gap(thing.solid, palm.at)) < 0.02, "%s: his palm is on its skin, not %.3f off it" % [kind, HoldPose.gap(thing.solid, palm.at)])
				check((grip.on * palm.at).length() < 1.05, "%s: within reach: %.2f" % [kind, (grip.on * palm.at).length()])
		lab.things.take_away(thing)
		await steps(3)


func test_his_drawn_hands_are_where_the_thing_is() -> void:
	me.pitch = -0.1
	for kind: StringName in Content.ids(&"thing"):
		if (Content.find(&"thing", kind) as ThingDef).is_heavy():
			continue
		var thing := hold(me, kind)
		await seconds(0.6)
		await get_tree().process_frame
		for side in 2:
			var palm := hands.main().grip.palm(-1.0 if side == 0 else 1.0)
			if palm != null:
				var off := HandsMotion.figure_of(me).palm(side as Figure.Hand).origin.distance_to(thing.look.global_transform * palm.at)
				check(off < 0.03, "%s: hand %d is %.3f m off it" % [kind, side, off])
		lab.things.take_away(thing)
		await steps(3)


func test_the_longer_he_winds_up_the_farther_it_flies() -> void:
	me.pitch = 0.2
	var far: Array[float] = []
	for time: float in [0.25, 1.4]:
		var rock := hold(me, &"rock")
		await seconds(0.3)
		await press("punch", time)
		await seconds(2.5)
		far.append(YARD.z - rock.global_position.z)
		check(hands.is_empty(), "it has left his hands")
	check(far[1] > far[0] + 3.0 and far[1] > 8.0, "how far: %s" % [far])
	print("    hands: a rock flies %.1f m tossed, %.1f m with all he has" % far)


func test_heavy_is_thrown_less_far_than_light() -> void:
	me.pitch = 0.2
	hold(me, &"beer")
	hands.wind = 1.0
	var beer := hands.acts.throw_velocity(0.7, 4.2, 16.0).length()
	var bale := hands.acts.throw_velocity(14.0, 4.2, 16.0).length()
	hands.wind = 0.0
	check(beer > bale * 2.0, "%.1f and %.1f" % [beer, bale])


func test_he_hands_it_to_a_friend() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.3), PI)
	var beer := hold(me, &"beer")
	await seconds(0.3)
	look_at_it(me, other.global_position + Vector3.UP)
	await steps(5)
	await use()
	check(Hands.of(other).main() != null and Hands.of(other).main().thing == beer, "he has it now")
	check(hands.is_empty() and beer.held_by == Hands.of(other), "and I don't")


func test_he_drinks_and_the_rules_hear_of_it() -> void:
	var beer := hold(me, &"beer")
	var used: Array[StringName] = []
	lab.things.used_up.connect(func(thing: Thing, by: Player) -> void: used.append(thing.kind if by == me else &"?"))
	await seconds(0.4)
	await press("punch", 2.0)
	eq(used, [&"beer"] as Array[StringName], "drunk")
	check(is_instance_valid(beer) and hands.main() != null and beer.contents.is_empty(), "an empty bottle is left")


func test_he_pours_into_the_filler() -> void:
	var filler := Socket.new()
	filler.name = "Filler"
	filler.drinks = &"gas"
	filler.position = YARD + Vector3(0, 0.9, -1.0)
	lab.add_child(filler)
	var litres: Array[float] = [0.0]
	filler.poured.connect(func(much: float, _by: Player) -> void: litres[0] += much)
	var can := hold(me, &"gas_can")
	await seconds(0.4)
	look_at_it(me, filler.position)
	await press("punch", 2.5)
	check(litres[0] > 3.0, "%.1f litres" % litres[0])
	near(litres[0] + can.contents.left, 20.0, "none is lost", 0.01)


func test_he_drags_what_is_heavy() -> void:
	var tyre := put(&"spare_tyre", YARD + Vector3(0, 0.02, -1.0))
	await seconds(0.5)
	look_at_it(me, tyre.middle())
	wants.reach_held = true
	await seconds(0.3)
	check(hands.heavy.thing == tyre, "he has hold of it")
	var was := tyre.global_position
	me.yaw = 0.0
	wants.move = Vector2(0, 1)
	await seconds(3.0)
	check(tyre.global_position.z > was.z + 1.0, "it comes along: %.2f m" % (tyre.global_position.z - was.z))
	check(tyre.global_position.y < 0.2, "over the ground")
	wants.reach_held = false
	wants.move = Vector2.ZERO
	await seconds(0.3)
	check(hands.heavy.thing == null, "he lets go")


func test_two_lift_it() -> void:
	var tyre := put(&"spare_tyre", YARD + Vector3(0, 0.02, -0.9))
	var other := friend(YARD + Vector3(0, 0, -1.8), PI)
	await seconds(0.5)
	Net.tell_all(hands, &"has_heavy", [tyre])
	Net.tell_all(Hands.of(other), &"has_heavy", [tyre])
	wants.reach_held = true
	other.local.input.script_intent.reach_held = true
	await seconds(1.0)
	check(hands.heavy.is_lifted() and tyre.global_position.y > 0.25, "it hangs between them: %.2f" % tyre.global_position.y)
	wants.move = Vector2(0, 1)
	other.local.input.script_intent.move = Vector2(0, -1)
	await seconds(2.0)
	check(tyre.holders.size() == 2 and tyre.global_position.z > YARD.z + 0.6, "and walks with them: %.2f" % (tyre.global_position.z - YARD.z))
	wants.reach_held = false
	await seconds(0.8)
	check(tyre.global_position.y < 0.2, "one lets go: it comes down")


func test_he_holds_on_to_the_rail() -> void:
	me.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.75, truck.deck_height + 0.01, -1.0)))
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
