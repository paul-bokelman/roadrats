extends TrackSuite
## Who and what rides on the trailer, and gets on it and off.


func _tows() -> bool:
	return true


func test_an_idle_rider_stays_where_he_is() -> void:
	track.drive()
	track.ride(me, 0.7, -1.0, PI, trailer)
	await seconds(1.0)
	var was := on_deck()
	var worst := 0.0
	for i in 5 * 60 * 10:
		await steps(12)
		worst = maxf(worst, on_deck().distance_to(was))
	print("    idle on the trailer: %.4f m from where he was, at most, in 5 minutes (%.0f m driven)" % [worst, track.driver.gone])
	check(me.ride == trailer and worst < 0.01, "he drifted %.3f m" % worst)


func test_a_walking_rider_never_loses_the_floor() -> void:
	track.place(1250.0)
	track.drive(1250.0)
	box_away()
	track.ride(me, 0.0, -1.4, PI, trailer)
	var lost := 0
	var count := 0
	var bounced := 0.0
	wants.move = Vector2(0, -1)
	await seconds(0.5)
	for i in 18 * 120:
		await steps(1)
		if on_deck().z > 1.4:
			wants.move = Vector2(0, 1)
		elif on_deck().z < -1.4:
			wants.move = Vector2(0, -1)
		count += 1
		bounced = maxf(bounced, absf(trailer.velocity_at(me.global_position).y - truck.velocity.y))
		lost += 0 if me.on_floor and me.ride == trailer else 1
	print("    walking on the trailer: %d of %d steps without a floor; under him it bounces %.1f m/s" % [lost, count, bounced])
	eq(lost, 0, "steps without a floor")
	check(track.driver.along > 1450.0, "the bumps were driven over: %.0f, %.1f m/s" % [track.driver.along, truck.forward_speed()])


## Over the hitch, walking all the way: [largest change of speed in one step (over what he does himself), of place (but for a step up), changes of frame, when he arrived].
func _cross(to: Ride, way: Vector2, at_most := 4.0) -> Array[float]:
	var jump := 0.0
	var gap := 0.0
	var changes := 0
	var time := 0.0
	var on := me.ride
	var before := me.true_velocity()
	var place := me.global_position
	while time < at_most and not (me.ride == to and me.on_floor and absf(on_deck().z) < 1.7):
		wants.move = way
		var own := me.velocity
		await steps(1)
		time += 1.0 / 120.0
		if me.ride != on:
			changes += 1
			on = me.ride
			var did := me.true_velocity() - before
			jump = maxf(jump, Vector2(did.x, did.z).length())
			if me.global_position.y - place.y < 0.05:
				gap = maxf(gap, (me.global_position - place).distance_to(before / 120.0))
		before = me.true_velocity()
		place = me.global_position
		if own.y > 90.0:
			break
	wants.move = Vector2.ZERO
	return [jump, gap, changes, time]


func test_he_crosses_to_the_trailer_and_back_at_speed() -> void:
	box_away()
	track.drive()
	check(await until(func() -> bool: return truck.forward_speed() > 20.0, 30.0), "at speed")
	track.ride(me, 0.0, -2.0, 0.0)
	await seconds(0.3)
	var speed := truck.forward_speed()
	var out := await _cross(trailer, Vector2(0, -1))
	print("    to the trailer at %.1f m/s: speed changes by %.3f m/s, place by %.4f m, %d changes, %.1f s" % [speed, out[0], out[1], out[2], out[3]])
	check(me.ride == trailer and not me.down and out[0] < 0.5 and out[1] < 0.03 and out[2] == 1, "over the hitch")
	await seconds(0.5)
	me.yaw = PI
	speed = truck.forward_speed()
	var back := await _cross(truck, Vector2(0, -1))
	print("    and back at %.1f m/s: speed changes by %.3f m/s, place by %.4f m, %d changes, %.1f s" % [speed, back[0], back[1], back[2], back[3]])
	check(me.ride == truck and not me.down and back[0] < 0.5 and back[1] < 0.03 and back[2] == 1, "and back again")


func test_he_can_stand_on_the_toolbox() -> void:
	box_away()
	track.place(1250.0)
	track.drive(1250.0)
	track.ride(me, 0.0, 2.38, PI, trailer)
	await seconds(12.0)
	check(me.ride == trailer and me.on_floor and absf(on_deck().y - 0.92) < 0.03, "still there over the bumps: %s" % on_deck())


func test_off_the_toolbox_the_trailer_runs_him_over() -> void:
	box_away()
	track.drive()
	check(await until(func() -> bool: return truck.forward_speed() > 15.0, 30.0), "at speed")
	track.ride(me, 0.8, 2.4, PI, trailer)
	check(await until(func() -> bool: return me.ride == null, 2.0), "between the two, onto the road")
	check(await until(func() -> bool: return me.down, 2.0), "down")
	await seconds(4.0)
	check(me.ride == null and me.global_position.distance_to(trailer.global_position) > 10.0, "and left behind")
	near(me.global_position.y, 0.0, "on the ground, not in it", 0.3)


func test_the_box_rests_at_constant_speed() -> void:
	track.drive()
	check(await until(func() -> bool: return truck.forward_speed() > 23.0, 30.0), "at speed")
	check(await until(func() -> bool: return track.box.is_resting(), 8.0), "asleep at %.1f m/s" % truck.forward_speed())
	var was := track.box.in_frame().origin
	await seconds(3.0)
	check(track.box.is_resting() and was.is_equal_approx(track.box.in_frame().origin), "and stays asleep")
