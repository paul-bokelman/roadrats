extends TrackSuite
## Riding: the ground on the deck is solid, getting on and off is smooth, loose things slide.


func test_an_idle_rider_stays_where_he_is() -> void:
	track.drive()
	track.ride(me, 0.7, -2.6)
	await seconds(1.0)
	var was := on_deck()
	var worst := 0.0
	for i in 5 * 60 * 10:
		await steps(12)
		worst = maxf(worst, on_deck().distance_to(was))
	print("    idle rider: %.4f m from where he was, at most, in 5 minutes (%.0f m driven)" % [worst, track.driver.gone])
	check(me.ride == truck and worst < 0.01, "he drifted %.3f m" % worst)


func test_a_walking_rider_never_loses_the_floor() -> void:
	truck.put_at(track.road.spot(1250.0, 0.02))
	track.drive(1250.0)
	box_away()
	track.ride(me, 0.0, -2.6)
	var lost := 0
	var count := 0
	wants.move = Vector2(0, -1)
	await seconds(0.5)
	for i in 14 * 120:
		await steps(1)
		if on_deck().z > -0.5:
			wants.move = Vector2(0, 1)
		elif on_deck().z < -2.6:
			wants.move = Vector2(0, -1)
		count += 1
		lost += 0 if me.on_floor and me.ride == truck else 1
	print("    walking rider: %d of %d steps without a floor, over the hill and the bumps" % [lost, count])
	eq(lost, 0, "steps without a floor")
	check(track.driver.along > 1450.0, "the bumps were driven over")


func test_he_is_where_the_truck_is() -> void:
	track.drive()
	track.ride(me, 0.7, -2.0)
	await seconds(6.0)
	var worst := 0.0
	for i in 120:
		await steps(1)
		var seen := truck.now.affine_inverse() * me.global_position
		worst = maxf(worst, seen.distance_to(on_deck()))
		check(me.true_velocity().distance_to(truck.velocity_at(me.global_position)) < 0.02, "he goes as fast as it does")
	check(truck.forward_speed() > 15.0 and worst < 0.001, "apart by %.4f m" % worst)


func test_he_climbs_onto_the_deck_and_off() -> void:
	box_away()
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(0.0, 0.05, -5.0)))
	me.yaw = PI
	await seconds(0.3)
	check(me.ride == null, "on the ground first")
	wants.move = Vector2(0, -1)
	await seconds(0.3)
	wants.jump = true
	check(await until(func() -> bool: return me.ride == truck and me.on_floor, 2.0), "over the open end")
	near(on_deck().y, truck.deck_height, "on the planks", 0.02)
	wants.move = Vector2(0, 1)
	check(await until(func() -> bool: return me.ride == null and me.on_floor, 3.0), "and down again")
	check(not me.down, "on his feet")


func test_he_gets_on_by_the_treads_at_an_opening() -> void:
	box_away()
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(2.6, 0.05, -0.9)))
	me.yaw = PI * 0.5
	wants.move = Vector2(0, -1)
	for i in 360:
		wants.jump = i % 40 == 20
		await steps(1)
		if me.ride == truck and me.on_floor and on_deck().y > 1.0 and on_deck().x < 1.0:
			break
	wants.move = Vector2.ZERO
	await seconds(0.3)
	near(on_deck().y, truck.deck_height, "on the planks", 0.02)
	check(on_deck().x < 1.05 and absf(on_deck().z + 0.9) < 0.5, "inside, through the opening: %s" % on_deck())


func test_he_climbs_on_while_it_rolls() -> void:
	box_away()
	var does := TruckControls.new()
	does.go = 0.25
	truck.script_controls = does
	await until(func() -> bool: return truck.forward_speed() > 3.0, 8.0)
	does.go = 0.02
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(0.0, 0.05, -4.8)), truck.velocity)
	me.yaw = PI
	wants.move = Vector2(0, -1)
	wants.run = true
	for i in 200:
		if i % 20 == 0:
			wants.jump = true
		await steps(1)
	check(me.ride == truck, "he caught it at %.1f m/s" % truck.forward_speed())


func test_getting_on_and_off_changes_no_speed() -> void:
	track.drive()
	track.ride(me, 0.0, -2.8)
	await seconds(9.0)
	check(truck.forward_speed() > 20.0, "fast: %.1f" % truck.forward_speed())
	wants.move = Vector2(0, 1)
	wants.run = true
	wants.jump = true
	var before := me.true_velocity()
	var place := me.global_position
	var jump := 0.0
	var gap := 0.0
	for i in 240:
		await steps(1)
		if me.ride == null:
			jump = me.true_velocity().distance_to(before)
			gap = (me.global_position - place).distance_to(before / 120.0)
			break
		before = me.true_velocity()
		place = me.global_position
	print("    off at %.1f m/s: speed changes by %.3f m/s, place by %.4f m" % [truck.forward_speed(), jump, gap])
	check(me.ride == null and jump < 0.5 and gap < 0.03, "smoothly off (%.2f m/s, %.3f m)" % [jump, gap])
	check(await until(func() -> bool: return me.down, 2.0), "he tumbles when he lands")
	var since := 0.0
	while me.down and since < 8.0:
		await steps(12)
		since += 0.1
	print("    down for %.1f s" % since)
	check(since > 1.5 and since < 6.0, "for a while: %.1f s" % since)
	check(me.global_position.distance_to(truck.global_position) > 20.0, "and is left behind")


func test_landing_on_it_from_the_world() -> void:
	track.drive()
	box_away()
	await seconds(5.0)
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(0.0, 2.0, -1.5)), truck.velocity + Vector3(0.5, 0, 0))
	var before := me.true_velocity()
	var jump := INF
	for i in 120:
		await steps(1)
		if me.ride == truck:
			var now := me.true_velocity()
			jump = Vector2(now.x - before.x, now.z - before.z).length()
			break
		before = me.true_velocity()
	print("    on at %.1f m/s: speed changes by %.3f m/s sideways" % [truck.forward_speed(), jump])
	check(jump < 0.5, "smoothly on (%.2f m/s)" % jump)


func test_the_edge_does_not_flicker() -> void:
	track.drive()
	track.ride(me, 0.0, -3.8)
	await seconds(4.0)
	var changes := 0
	var was := me.ride
	wants.crouch = true
	wants.move = Vector2(0, 0.15)
	for i in 6 * 120:
		await steps(1)
		if me.ride != was:
			changes += 1
			was = me.ride
	check(changes <= 1, "he changed %d times" % changes)


func test_the_truck_runs_him_over() -> void:
	track.drive()
	await seconds(2.0)
	me.put_at(track.road.spot(track.driver.along + 25.0, 0.05))
	check(await until(func() -> bool: return me.down, 5.0), "knocked down")


func test_the_box_rests_at_constant_speed() -> void:
	track.drive()
	check(await until(func() -> bool: return truck.forward_speed() > 23.0, 20.0), "at speed")
	check(await until(func() -> bool: return track.box.is_resting(), 6.0), "asleep at %.1f m/s" % truck.forward_speed())
	var was := track.box.in_frame().origin
	await seconds(3.0)
	check(track.box.is_resting() and was.is_equal_approx(track.box.in_frame().origin), "and stays asleep")


func test_the_box_slides_when_it_brakes() -> void:
	track.box.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0, truck.deck_height + 0.01, -2.4)))
	var driver := track.drive()
	await seconds(8.0)
	var was := track.box.in_frame().origin
	driver.stop_at = 0.0
	await seconds(4.0)
	var slid := track.box.in_frame().origin.z - was.z
	print("    braking from speed, the box slid %.2f m towards the cab" % slid)
	check(slid > 0.5 and track.box.ride == truck, "it slid %.2f m" % slid)


func test_the_box_falls_off_the_open_end() -> void:
	track.drive()
	await seconds(3.0)
	track.box.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0, truck.deck_height + 0.1, -4.1)))
	check(await until(func() -> bool: return track.box.ride == null, 4.0), "off")
	await seconds(4.0)
	near(track.box.global_position.y, 0.0, "it lies on the road", 0.6)
	check(track.box.global_position.distance_to(truck.global_position) > 20.0, "left behind")


func test_the_box_can_be_pushed() -> void:
	track.ride(me, 0.0, -2.6)
	await seconds(0.5)
	var was := track.box.in_frame().origin.z
	track.box.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0, truck.deck_height, -1.6)))
	was = -1.6
	wants.move = Vector2(0, -1)
	await seconds(1.5)
	var moved := track.box.in_frame().origin.z - was
	print("    pushed the box %.2f m in 1.5 s" % moved)
	check(moved > 0.4 and moved < 2.0, "it moved %.2f m" % moved)


func test_nobody_stays_on_a_truck_that_tips_over() -> void:
	track.ride(me, 0.5, -2.0)
	await seconds(0.3)
	truck.put_at(Transform3D(Basis(Vector3.BACK, 2.0), Vector3(0, 2, 30)))
	await steps(3)
	check(me.ride == null and track.box.ride == null, "both are off")


func test_hard_braking_makes_him_stumble() -> void:
	box_away()
	for holds: bool in [false, true]:
		truck.put_at(track.road.spot(20.0, 0.02))
		var does := TruckControls.new()
		truck.script_controls = does
		does.go = 1.0
		if holds:
			track.ride(me, 0.75, -2.0, -PI * 0.5)
			me.pitch = -1.1              # (at the low wall: something to hold on to)
			await seconds(0.3)
		else:
			track.ride(me, 0.0, -2.9)
		wants.reach_held = holds
		await seconds(9.0)
		var was := on_deck()
		does.go = -1.0
		await until(func() -> bool: return truck.forward_speed() < 1.0, 6.0)
		does.go = 0.0
		var moved := on_deck().distance_to(was)
		print("    full braking from top speed: he stumbles %.2f m%s" % [moved, " holding on" if holds else ""])
		check(not me.down and (moved < 0.05 if holds else moved > 0.15 and moved < 0.8), "%.2f m" % moved)


func test_people_bump_into_each_other() -> void:
	box_away()
	for riding: bool in [false, true]:
		var other := friend(Vector3(4, 0.05, 38)) if not riding else Player.everyone[1]
		var at := Vector3(4, 0.05, 40)
		if riding:
			track.drive()
			await seconds(3.0)
			track.ride(me, 0.5, -2.8, 0.0)
			track.ride(other, 0.5, -1.4)
			me.yaw = PI
		else:
			me.put_at(Transform3D(Basis.IDENTITY, at))
			me.yaw = 0.0
		await seconds(0.3)
		var was := other.in_frame().origin
		wants.move = Vector2(0, -1)
		var nearest := INF
		for i in 200:
			await steps(1)
			nearest = minf(nearest, me.global_position.distance_to(other.global_position))
		wants.move = Vector2.ZERO
		var shoved := other.in_frame().origin.distance_to(was)
		print("    walking into somebody%s: %.2f m between them at least, he is shoved %.2f m in 1.7 s" % [" on the deck" if riding else "", nearest, shoved])
		check(nearest > 0.33 and shoved > 0.2, "he doesn't walk through him: %.2f, %.2f" % [nearest, shoved])


func test_a_tipped_truck_can_be_pushed_up_again() -> void:
	box_away()
	truck.put_at(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(20, 1.4, 40)))
	await seconds(1.5)
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_position + Vector3(-3.4, -1.0, -1.0)))
	await seconds(0.3)
	check(truck.is_tipped(), "on its side")
	var righting := truck.get_node("Righting") as Righting
	var time := 0.0
	while truck.global_basis.y.y < 0.9 and time < 30.0:
		righting.use(me)
		await seconds(0.5)
		time += 0.5
	await seconds(3.0)
	print("    one alone pushes the truck back up in %.1f s" % time)
	check(truck.global_basis.y.y > 0.97 and time > 2.0, "on its wheels: %.2f after %.1f s" % [truck.global_basis.y.y, time])
	check(not me.down, "and he is well")


func test_the_punch_button_is_the_horn_for_whoever_drives() -> void:
	truck.seats.sit(0, me)
	wants.punch_held = true
	check(await until(func() -> bool: return truck.horn_is_on, 1.0), "it sounds")
	wants.punch_held = false
	check(await until(func() -> bool: return not truck.horn_is_on, 1.0), "and stops")
	truck.seats.get_out(0)
	truck.seats.sit(1, me)
	wants.punch_held = true
	await seconds(0.3)
	check(not truck.horn_is_on, "not from beside him")
