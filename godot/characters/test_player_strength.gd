extends TrackSuite
## Strength on the truck: holding on costs what the truck throws him about, a seat gives it back; a bump throws whoever
## holds nothing.


func _hold_the_wall() -> Hands:
	var hands := Hands.give(me)
	track.ride(me, 0.75, -2.0, -PI * 0.5)      # (by the left wall, looking down at it: level, he looks over it)
	me.pitch = -0.7
	wants.reach_held = true
	return hands


func test_holding_on_costs_only_when_it_is_rough() -> void:
	box_away()
	var hands := _hold_the_wall()
	await seconds(0.5)
	check(hands.rail == truck and me.holds_on, "he has hold of the wall")
	await seconds(5.0)
	check(me.strength > 0.999, "standing still it costs nothing: %.3f" % me.strength)
	for rough: float in [6.0, 12.0]:
		me.refresh(1.0)
		await steps(2)
		for i in 120 * 10:
			truck.felt = Vector3(rough, 0.0, 0.0)
			await steps(1)
		print("    strength: 10 s holding on while it throws him %.0f m/s2: %.2f left" % [rough, me.strength])
		check(me.strength < 0.95, "it costs: %.2f" % me.strength)
	wants.reach_held = false


func test_a_seat_gives_it_back_faster_than_his_feet() -> void:
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(4, 0.05, 40)))
	me.tire(0.9)
	await seconds(10.0)
	var on_foot := me.strength - 0.1
	truck.seats.sit(1, me)
	var before := me.strength
	await seconds(10.0)
	var seated := me.strength - before
	print("    strength: 10 s give %.2f back on his feet, %.2f on a seat" % [on_foot, seated])
	near(on_foot, me.tuning.rests_standing * 10.0, "on his feet", 0.01)
	check(me.seat != null and seated > on_foot * 2.5, "and a seat much more: %.2f" % seated)


func test_a_bump_throws_whoever_holds_nothing() -> void:
	box_away()
	track.ride(me, 0.6, -1.5)
	await seconds(0.5)
	truck.tossed.emit(1.5)
	await steps(3)
	check(not me.on_floor and not me.down, "a small one lifts him off his feet")
	await seconds(1.0)
	check(me.on_floor and not me.down and me.ride == truck, "and he lands on them")
	truck.tossed.emit(3.2)
	await steps(3)
	check(me.down and me.local.movement.fell_by == &"bump", "a big one takes them away")
	check(await until(func() -> bool: return not me.down, 5.0), "he gets up again")
	var hands := _hold_the_wall()
	await seconds(0.5)
	var before := me.strength
	truck.tossed.emit(3.2)
	await seconds(0.3)
	check(hands.rail == truck and me.on_floor and not me.down, "holding on, he stays")
	near(before - me.strength, 3.2 * me.tuning.held_through, "and pays for it", 0.01)
	wants.reach_held = false
