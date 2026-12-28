extends ThingsSuite
## Strength with what his hands do: carrying and dragging take it, spent his hands open, food and water give it back.


func _flat_speed() -> float:
	return Vector2(me.velocity.x, me.velocity.z).length()


func test_dragging_a_wheel_forty_metres_leaves_him_nearly_spent() -> void:
	var wheel := put(&"spare_tyre", YARD + Vector3(0, 0.02, -1.0))
	await seconds(0.5)
	look_at_it(me, wheel.middle())
	wants.reach_held = true
	await seconds(0.3)
	check(hands.heavy.thing == wheel, "he has hold of it")
	var from := me.global_position
	me.yaw = 0.0
	wants.move = Vector2(0, 1)           # (backwards: he drags it after him)
	var time := 0.0
	while me.global_position.distance_to(from) < 40.0 and time < 90.0 and not me.spent:
		await steps(12)
		time += 0.1
	var far := me.global_position.distance_to(from)
	print("    strength: a wheel of %.0f kg dragged %.1f m in %.0f s leaves him %.2f; spent: %s" % [wheel.def.mass, far, time, me.strength, me.spent])
	check(hands.heavy.thing == wheel and far >= 39.9 and not me.spent, "he gets it there: %.1f m" % far)
	check(me.strength < 0.3, "nearly spent: %.2f" % me.strength)
	check(me.tired() > 0.6, "and it shows: %.2f" % me.tired())
	wants.reach_held = false
	wants.move = Vector2.ZERO


func test_carrying_takes_it_by_the_weight() -> void:
	var left: Array[float] = []
	for kind: StringName in [&"beer", &"crate", &"boulder"]:
		me.refresh(1.0)
		stand(me, YARD)
		await seconds(0.1)
		var thing := hold(me, kind)
		wants.move = Vector2(0, -1)
		await seconds(10.0)
		wants.move = Vector2.ZERO
		left.append(me.strength)
		print("    strength: 10 s with a %s (%.1f kg): %.2f left" % [kind, thing.def.mass, me.strength])
		Net.tell_all(hands, &"lost", [thing, false])
		lab.things.take_away(thing)
		await steps(3)
	check(left[0] > 0.99, "a beer costs nothing")
	check(left[1] < 0.97 and left[2] < left[1] - 0.1, "a boulder more than a crate")


func test_spent_his_hands_open_and_hold_nothing_big_until_a_third_is_back() -> void:
	var crate := hold(me, &"crate")
	await seconds(0.2)
	var heard: Array[bool] = []
	me.spent_changed.connect(func(on: bool) -> void: heard.append(on))
	me.tire(1.0)
	await seconds(0.2)
	check(me.spent and heard == [true], "spent, and everybody hears it")
	check(hands.is_empty() and crate.is_free(), "the crate is out of his hands")
	eq(hands.hand_for(crate), -1, "and he can't take it")
	check(hands.hand_for(put(&"beer", YARD + Vector3(0.5, 0.1, -1))) >= 0, "a bottle he can")
	wants.reach_held = true
	me.refresh(0.2)
	await seconds(0.2)
	check(me.spent and not hands.reaching, "a fifth back is not enough")
	me.refresh(0.2)
	await seconds(0.2)
	check(not me.spent and heard == [true, false], "over a third: his hands hold again")
	wants.reach_held = false


func test_food_gives_it_back_and_a_blow_takes_it() -> void:
	me.tire(0.6)
	await seconds(0.1)
	var before := me.strength
	var sandwich := hold(me, &"sandwich")
	lab.things.used_up.emit(sandwich, me)
	await seconds(0.1)
	near(me.strength - before, sandwich.def.food, "a bite", 0.02)
	before = me.strength
	Hits.strike(me, Vector3(20.0, 0.0, 0.0))
	await seconds(0.1)
	near(before - me.strength, 20.0 * me.tuning.blow_tires, "a blow of 20", 0.02)
