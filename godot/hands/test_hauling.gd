extends ThingsSuite
## Heavy things, and friends who are limp, small or in the air.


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


func test_a_small_friend_is_carried_awake() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.0), PI)
	other.set_size(0.5, 0.1)
	await seconds(0.4)
	Net.tell_all(hands, &"has_friend", [other])
	wants.reach_held = true
	await seconds(1.2)
	check(hands.haul.friend == other and not other.down, "I have him, and he is awake")
	near(other.global_position.y - YARD.y, Hands.TUNING.haul_small, "off his feet", 0.2)
	check(not other.on_floor, "and dangles")
	wants.reach_held = false
	await seconds(1.0)
	check(other.global_position.y < 0.15, "and down again: %.2f" % other.global_position.y)


func test_a_friend_who_is_out_wakes_up_in_my_hands() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.0), PI)
	await seconds(0.2)
	other.knock_down(2.5)
	await seconds(0.3)
	Net.tell_all(hands, &"has_friend", [other])
	wants.reach_held = true
	await seconds(1.2)
	check(other.down and not other.on_floor and other.global_position.y > YARD.y + 0.3, "I hold him up: %.2f" % (other.global_position.y - YARD.y))
	await seconds(1.8)
	check(not other.down, "he comes round when his time is up, held or not")
	check(other.on_floor and other.global_position.y < YARD.y + 0.15, "and stands on his feet: %.2f" % (other.global_position.y - YARD.y))


func test_both_buttons_let_go_at_once_he_throws_him() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.0), PI)
	await seconds(0.2)
	other.knock_down(6.0)
	await seconds(0.3)
	Net.tell_all(hands, &"has_friend", [other])
	wants.reach_held = true
	me.pitch = 0.2
	await seconds(1.0)
	wants.punch_held = true
	await seconds(1.4)
	wants.reach_held = false
	wants.punch_held = false
	var highest := 0.0
	for i in 120:
		await steps(1)
		highest = maxf(highest, other.global_position.y - YARD.y)
	check(highest > truck.deck_height, "over the edge of the truck: %.2f m" % highest)
	check(other.global_position.distance_to(me.global_position) > 3.0, "and away: %.2f m" % other.global_position.distance_to(me.global_position))
	check(hands.haul.friend == null, "out of his hands")
