extends ThingsSuite
## Picking up, holding, giving, using, and taking one out of many.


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
		var def := Content.find(&"thing", kind) as ThingDef
		var thing := hold(me, kind) if not def.is_heavy() and def.money == 0 else null       # (money is gone as he takes it)
		if thing == null:
			continue
		await seconds(0.2)
		if hands.main() == null:
			check(false, "%s: he has it in his hands" % kind)
			continue
		var grip := hands.main().grip
		check(grip.palm(1.0) != null, "%s: his right hand is on it" % kind)
		for side: float in [-1.0, 1.0]:
			var palm := grip.palm(side)
			if palm != null:
				var off := 0.02 if def.hold_at == Vector3.ZERO else 0.07       # (its maker said where: a handle, a tip, where the solid shape misleads)
				check(absf(HoldPose.gap(thing.solid, palm.at)) < off, "%s: his palm is on its skin, not %.3f off it" % [kind, HoldPose.gap(thing.solid, palm.at)])
				check((grip.on * palm.at).length() < 1.05, "%s: within reach: %.2f" % [kind, (grip.on * palm.at).length()])
		lab.things.take_away(thing)
		await steps(3)


func test_his_drawn_hands_are_where_the_thing_is() -> void:
	me.pitch = -0.1
	for kind: StringName in Content.ids(&"thing"):
		if (Content.find(&"thing", kind) as ThingDef).is_heavy() or (Content.find(&"thing", kind) as ThingDef).money > 0:
			continue
		var thing := hold(me, kind)
		await seconds(0.6)
		await get_tree().process_frame
		if hands.main() == null:
			check(false, "%s: he has it in his hands" % kind)
			continue
		for side in 2:
			var palm := hands.main().grip.palm(-1.0 if side == 0 else 1.0)
			if palm != null:
				var off := HandsMotion.figure_of(me).palm(side as Figure.Hand).origin.distance_to(thing.look.global_transform * palm.at)
				check(off < 0.03, "%s: hand %d is %.3f m off it" % [kind, side, off])
		lab.things.take_away(thing)
		await steps(3)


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


func test_a_pill_out_of_the_jar_in_his_hand_and_down() -> void:
	var used: Array[StringName] = []
	lab.things.used_up.connect(func(thing: Thing, _by: Player) -> void: used.append(thing.kind))
	var jar := hold(me, &"fun_pills")
	await seconds(0.4)
	await press("punch", 0.05)
	check(hands.holds[Hands.LEFT].thing != null and hands.main().thing.kind == &"pills", "one in his other hand")
	eq([jar.contents.left, used.size()], [11.0, 0], "eleven are left, none is swallowed")
	await seconds(0.3)
	await press("punch", 0.8)
	eq(used, [&"pills"] as Array[StringName], "swallowed")
	check(hands.main() != null and hands.main().thing == jar, "the jar is still in his hand")


func test_he_takes_one_out_of_what_stands_there() -> void:
	var jar := put(&"fun_pills", YARD + Vector3(0, 0.02, -0.9))
	await seconds(0.5)
	look_at_it(me, jar.middle())
	await seconds(0.1)
	await use()
	check(hands.main() != null and hands.main().thing.kind == &"pills" and jar.contents.left == 11.0, "a pill, not the jar")
	await seconds(0.3)
	wants.reach_held = true
	await seconds(0.3)
	check(hands.find(jar) != null, "and the jar with the reach button")


func test_he_opens_the_cooler_takes_two_beers_and_shuts_it() -> void:
	var cooler := put(&"cooler", YARD + Vector3(0, 0.02, -1.0))
	await seconds(0.5)
	look_at_it(me, cooler.middle())
	for i in 4:
		await seconds(0.4)
		await use()
	eq([cooler.lid.is_open, cooler.contents.left], [false, 2.0], "two left in it, and shut")
	check(hands.holds.all(func(one: HandsHold) -> bool: return one.thing != null and one.thing.kind == &"beer"), "one in each hand")


func test_at_the_wheel_he_takes_a_pill_from_the_dash() -> void:
	var at := spot("spot_pills")
	var jar := lab.things.put_out(&"fun_pills", at.translated(Vector3.UP * 0.01), Vector3.ZERO, truck)
	truck.seats.sit(0, me)
	await seconds(0.8)
	check(me.seat != null, "he sits")
	look_at_it(me, jar.middle())
	await seconds(0.1)
	await use()
	check(me.seat != null and hands.main() != null and hands.main().thing.kind == &"pills", "a pill, and he still sits")


func test_shrunk_he_keeps_a_bottle_and_drops_a_crate() -> void:
	var crate := hold(me, &"crate")
	await seconds(0.3)
	me.set_size(0.5, 0.2)
	await seconds(0.6)
	check(hands.is_empty() and crate.is_free(), "the crate is too big for him now")
	eq(hands.hand_for(crate), -1, "nor can he take it")
	var beer := hold(me, &"beer")
	await seconds(0.6)
	await get_tree().process_frame
	var palm := hands.main().grip.palm(1.0)
	var off := HandsMotion.figure_of(me).palm(Figure.Hand.RIGHT).origin.distance_to(beer.look.global_transform * palm.at)
	check(off < 0.03, "his little hand is on the bottle: %.3f m off" % off)
	me.set_size(1.0, 0.2)
	await seconds(0.6)
	check(hands.main() != null and hands.main().thing == beer, "big again, he still has it")


func test_put_elsewhere_he_keeps_his_own_and_lets_go_of_the_rest() -> void:
	var beer := hold(me, &"beer")
	await seconds(0.3)
	me.move_to(null, YARD + Vector3(12, 0, 6))
	await seconds(0.2)
	check(hands.main() != null and beer.global_position.distance_to(me.eyes()) < 1.0, "the bottle is with him")
	lab.things.take_away(beer)
	var other := friend(me.global_position + Vector3(0, 0, -1.0), PI)
	await steps(3)
	Net.tell_all(Hands.of(other), &"has_friend", [me])
	me.move_to(truck, Vector3(0, truck.deck_height + 0.02, -2.0))
	await seconds(0.3)
	check(Hands.of(other).haul.friend == null and me.ride == truck, "whoever had him has lost him")
	check(me.in_frame().origin.distance_to(Vector3(0, truck.deck_height, -2.0)) < 0.4, "and he is where he was put")


func test_from_his_seat_he_takes_what_lies_in_the_cab() -> void:
	var beer := lab.things.put_out(&"beer", spot("spot_pills").translated(Vector3.UP * 0.01), Vector3.ZERO, truck)
	truck.seats.sit(0, me)
	await seconds(0.8)
	look_at_it(me, beer.middle())
	await steps(6)
	await use()
	await seconds(0.3)
	check(me.seat != null, "he keeps his seat")
	check(beer.held_by == hands, "and has the bottle")


func test_from_his_seat_he_passes_the_jar_on() -> void:
	var jar := lab.things.put_out(&"fun_pills", spot("spot_pills").translated(Vector3.UP * 0.01), Vector3.ZERO, truck)
	var other := friend(YARD)
	truck.seats.sit(1, me)
	truck.seats.sit(0, other)
	await seconds(0.8)
	Net.tell_all(hands, &"took", [jar, hands.hand_for(jar)])
	await seconds(0.7)
	look_at_it(me, other.eyes() - Vector3.UP * 0.35)
	await steps(6)
	check(me.local.at_hand == Hands.of(other).receive, "he may give it to who sits beside him")
	await use()
	await seconds(0.3)
	check(jar.held_by == Hands.of(other), "the driver has it")
	check(me.seat != null and other.seat != null, "both still sit")
	truck.seats.get_out(0)
	Net.tell_all(hands, &"took", [jar, hands.hand_for(jar)])
	other.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(-0.5, truck.deck_height + 0.03, 0.15)))
	await seconds(0.7)
	look_at_it(me, other.eyes() - Vector3.UP * 0.15)
	await steps(6)
	print("    hands: from the seat to who stands behind the cab, %.2f m away: %s" % [me.eyes().distance_to(other.eyes()), me.local.at_hand])
	await use()
	await seconds(0.3)
	check(jar.held_by == Hands.of(other), "through the window")
