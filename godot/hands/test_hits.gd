extends ThingsSuite
## Blows, and what they do to people.


func test_the_harder_the_hit_the_longer_he_is_out() -> void:
	near(Hits.seconds(Hits.TUNING.hit_floors), Hits.TUNING.down_least, "the least")
	near(Hits.seconds(500.0), Hits.TUNING.down_most, "the most")
	check(Hits.seconds(60.0) < Hits.seconds(120.0), "in between")


func test_a_strike_floors_or_staggers() -> void:
	eq(Hits.strike(me, Vector3(0, 0, 10)), 0.0, "a small one")
	await steps(3)
	check(not me.down and me.velocity.length() > 0.3, "he staggers: %.2f" % me.velocity.length())
	var rock := hold(me, &"rock")
	var out := Hits.strike(me, Vector3(0, 0, 90))
	await seconds(0.1)
	check(out > 1.0 and me.down, "a big one floors him")
	check(hands.is_empty() and rock.held_by == null, "and he drops what he held")
	check(await until(func() -> bool: return not me.down, 9.0), "he gets up")


func test_a_punch_knocks_him_out_a_shove_does_not() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.1), PI)
	me.pitch = -0.1
	await seconds(0.3)
	await press("punch", 0.05)
	await seconds(0.3)
	check(not other.down and other.global_position.z < YARD.z - 1.25, "shoved: %.2f" % (YARD.z - other.global_position.z))
	stand(other, YARD + Vector3(0, 0, -1.1), PI)
	await seconds(0.4)
	await press("punch", 1.0)
	check(await until(func() -> bool: return other.down, 0.5), "out")


func test_a_thrown_rock_hits_a_friend_not_the_thrower() -> void:
	var other := friend(YARD + Vector3(0, 0, -5), PI)
	hold(me, &"rock")
	me.pitch = 0.0
	await seconds(0.3)
	await press("punch", 1.4)
	check(await until(func() -> bool: return other.down, 1.5), "he goes down")
	check(not me.down, "the one who threw it doesn't")


func test_a_shovel_hits_harder_than_a_fist() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.2), PI)
	hold(me, &"shovel")
	me.pitch = -0.1
	var out: Array[float] = []
	Hands.of(other).floored.connect(func(time: float, by: Player) -> void: out.append(time if by == me else -1.0))
	await seconds(0.3)
	await press("punch", 1.0)
	await seconds(0.4)
	check(out.size() == 1 and out[0] > Hits.seconds(Hits.TUNING.punch_blow), "how long: %s" % [out])


func test_he_drags_and_throws_a_friend_who_is_out() -> void:
	var other := friend(YARD + Vector3(0, 0, -1.2), PI)
	await seconds(0.2)
	Hits.strike(other, Vector3(0, 0, -30))
	other.local.movement._down_left = 6.0
	await seconds(0.5)
	look_at_it(me, other.global_position + Vector3.UP * 0.3)
	wants.reach_held = true
	await seconds(0.4)
	check(hands.haul.friend == other, "he has hold of him")
	me.yaw = 0.0
	me.pitch = 0.2
	wants.move = Vector2(0, 1)
	await seconds(1.0)
	check(other.global_position.distance_to(me.global_position) < 1.3, "he comes along: %.2f" % other.global_position.distance_to(me.global_position))
	wants.move = Vector2.ZERO
	await press("punch", 1.4)
	var from := other.global_position.z
	await seconds(1.0)
	check(hands.haul.friend == null and other.down and from - other.global_position.z > 2.0, "he flies: %.2f m" % (from - other.global_position.z))
