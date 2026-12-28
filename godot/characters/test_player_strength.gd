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
	for rough: float in [4.0, 8.0]:
		me.refresh(1.0)
		await steps(2)
		for i in 120 * 10:
			truck.felt = Vector3(0.0, rough, 0.0)
			await steps(1)
		print("    strength: 10 s holding on while it shakes him %.0f m/s2 up and down: %.2f left" % [rough, me.strength])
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


## The real thing: the truck over the rough strip, and he at its wall.
func test_a_rough_road_wears_out_whoever_holds_on() -> void:
	box_away()
	var does := TruckControls.new()
	truck.script_controls = does
	track.lay_rough()
	var parts: Dictionary[String, Vector2] = {"washboard": TrackRough.WASHBOARD, "ruts": TrackRough.RUTS, "rocks": TrackRough.ROCKS}
	var cost: Dictionary[String, float] = {}
	for speed: float in [9.0, 14.0]:
		for called: String in parts:
			track.place_rough(parts[called].x - 6.0, speed)
			var hands := _hold_the_wall()
			me.refresh(1.0)
			await seconds(0.5)
			var tosses: Array[float] = []
			var toss := func(up: float) -> void: tosses.append(snappedf(up, 0.1))
			truck.tossed.connect(toss)
			var thrown := 0.0
			var up := 0.0
			var flat := 0.0
			var gone := 0
			while truck.global_position.z < track.rough.global_position.z + parts[called].y and gone < 2400:
				track.along_rough(does, speed)
				await steps(1)
				gone += 1
				thrown += truck.felt.length()
				up += absf(truck.felt.y)
				flat += Vector2(truck.felt.x, truck.felt.z).length()
			truck.tossed.disconnect(toss)
			var each := (1.0 - me.strength) / (gone / 120.0)
			cost["%s %d" % [called, speed]] = each
			print("    strength: %.0f s of %s at %.0f m/s (it throws him %.1f m/s2, up %.1f flat %.1f, kicks %s): %.2f left, so a full one lasts %.0f s; holds on: %s" % [gone / 120.0, called, speed, thrown / gone, up / gone, flat / gone, tosses, me.strength, 1.0 / maxf(each, 0.0001), hands.rail == truck and me.ride == truck])
			check(me.ride == truck and not me.down, "%s at %.0f: he is still on it" % [called, speed])
			wants.reach_held = false
			await steps(2)
	check(cost["rocks 14"] > cost["washboard 9"], "rocks at speed cost more than washboard slowly")
	check(cost["rocks 14"] > 1.0 / 60.0, "and nobody holds on through a minute of them: %.0f s" % (1.0 / cost["rocks 14"]))
	check(cost["washboard 9"] < 1.0 / 45.0, "slowly over washboard he lasts: %.0f s" % (1.0 / maxf(cost["washboard 9"], 0.0001)))
	truck.script_controls = null


func test_pushing_the_rig_costs_him_steadily() -> void:
	box_away()
	track.place(20.0)
	truck.set_engine(false)
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(0.5, 0.05, -4.9)))
	me.yaw = truck.global_rotation.y + PI
	me.refresh(1.0)
	await seconds(1.0)
	check(me.strength > 0.999, "standing behind it costs nothing")
	wants.move = Vector2(0, -1)
	await seconds(2.0)
	eq(truck.push.strength, 1, "he pushes it")
	var before := me.strength
	await seconds(5.0)
	print("    strength: 5 s pushing the rig take %.2f; it rolls at %.1f m/s" % [before - me.strength, truck.forward_speed()])
	near(before - me.strength, 5.0 * me.tuning.pushing_tires, "five seconds of it", 0.02)
	wants.move = Vector2.ZERO
	truck.set_engine(true)
