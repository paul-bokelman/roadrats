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


# --- One out of many ----------------------------------------------------------------------------------------------------------------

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


# --- What pills do to him ---------------------------------------------------------------------------------------------------------------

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


func test_put_elsewhere_he_loses_what_is_heavy() -> void:
	var tyre := put(&"spare_tyre", YARD + Vector3(0, 0.02, -1.0))
	await seconds(0.5)
	Net.tell_all(hands, &"has_heavy", [tyre])
	wants.reach_held = true
	await seconds(0.2)
	me.move_to(null, YARD + Vector3(12, 0, 6))
	await seconds(0.4)
	check(hands.heavy.thing == null and tyre.holders.is_empty(), "it stays behind")
	check(tyre.global_position.distance_to(YARD) < 2.0, "where it was")


func test_a_friend_who_floats_is_held_by_the_legs() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.0), PI)
	await seconds(0.2)
	other.lift(1.6, 20.0)
	await seconds(1.0)
	var high := other.global_position.y
	check(high > 0.7, "up he goes: %.2f" % high)
	look_at_it(me, other.global_position + Vector3.UP * 0.2)
	wants.reach_held = true
	await seconds(0.3)
	check(hands.haul.friend == other, "I have him")
	await seconds(1.5)
	near(other.global_position.y, YARD.y + Hands.TUNING.haul_legs, "and he stays there", 0.25)
	me.yaw = 0.0
	wants.move = Vector2(0, 1)
	await seconds(2.0)
	check(other.global_position.distance_to(me.global_position) < 1.8 and me.global_position.z > YARD.z + 1.5, "I tow him along: %.2f m" % other.global_position.distance_to(me.global_position))
	wants.move = Vector2.ZERO
	wants.reach_held = false
	await seconds(1.5)
	check(other.global_position.y > high, "let go, he floats off: %.2f" % other.global_position.y)


func test_floating_he_hangs_on_to_a_friend() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.0), PI)
	await seconds(0.2)
	look_at_it(me, other.global_position + Vector3.UP * 0.8)
	wants.reach_held = true
	await seconds(0.3)
	me.lift(1.6, 20.0)
	await seconds(3.0)
	check(hands.haul.friend == other and me.global_position.y < 1.8, "tied to him: %.2f" % me.global_position.y)
	check(other.global_position.y < 0.2, "who stands: %.2f" % other.global_position.y)


# --- Holding on in the world -----------------------------------------------------------------------------------------------------------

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


func test_what_is_no_rail_he_cannot_hold() -> void:
	_rope(YARD + Vector3(0, 0.75, -0.8), false)
	await seconds(0.2)
	wants.reach_held = true
	await seconds(0.3)
	check(hands.rail == null, "a fence")


func test_a_small_friend_is_carried_awake() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.0), PI)
	other.set_size(0.5, 0.1)
	await seconds(0.4)
	Net.tell_all(hands, &"has_friend", [other])
	wants.reach_held = true
	await seconds(1.2)
	check(hands.haul.friend == other and not other.down, "I have him, and he is awake")
	near(other.global_position.y - YARD.y, Hands.TUNING.haul_small, "off his feet", 0.2)
	wants.reach_held = false
	await seconds(1.0)
	check(other.global_position.y < 0.15, "and down again: %.2f" % other.global_position.y)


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


func test_a_friend_flung_with_all_he_has_lands_on_the_truck() -> void:
	lab.track.trailer.coupling.use(me)
	lab.track.trailer.put_at(Transform3D(Basis.IDENTITY, Vector3(-40, 1, 0)))
	await seconds(0.3)
	var place := truck.global_transform
	stand(me, place * Vector3(0, 0.05, -6.1), place.basis.get_euler().y + PI, 0.7)
	var other := friend(place * Vector3(0, 0.05, -5.5))
	other.knock_down(6.0)
	Net.tell_all(hands, &"has_friend", [other])
	wants.reach_held = true
	await seconds(1.2)
	check(hands.haul.friend == other, "I have him")
	await press("punch", 1.8)
	wants.reach_held = false
	await seconds(1.8)
	print("    hands: flung from 2 m behind the tailgate he lies at %s of the truck" % (place.affine_inverse() * other.global_position).snappedf(0.1))
	check(other.ride == truck, "he lies on the truck")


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
