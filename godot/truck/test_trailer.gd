extends TrackSuite
## The trailer: how it follows, sways, folds up, is undone and done up again; and who and what rides on it.


func _tows() -> bool:
	return true


## Degrees between the truck and the trailer, seen from above.
func _fold() -> float:
	return rad_to_deg(Vector2(truck.global_basis.z.x, truck.global_basis.z.z).angle_to(Vector2(trailer.global_basis.z.x, trailer.global_basis.z.z)))


func _hitch_gap() -> float:
	return (truck.global_transform * truck.hitch.position).distance_to(trailer.global_transform * trailer.eye.position)


func test_it_stands_behind_the_truck() -> void:
	await seconds(2.0)
	check(trailer.truck == truck and truck.trailer == trailer, "hitched")
	near(_hitch_gap(), 0.0, "the hitch", 0.01)
	check(trailer.global_basis.y.y > 0.999, "level: %.1f degrees" % rad_to_deg(acos(trailer.global_basis.y.y)))
	check(trailer.velocity.length() < 0.02, "still: %.3f" % trailer.velocity.length())


func test_it_runs_straight_at_top_speed() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(3.0)
	var after_three := truck.forward_speed()
	await seconds(12.0)
	var fold := 0.0
	var gap := 0.0
	for i in 480:
		await steps(1)
		fold = maxf(fold, absf(_fold()))
		gap = maxf(gap, _hitch_gap())
	print("    towing: %.1f m/s after 3 s, %.1f after 15 s; folds %.2f degrees at most, the hitch gives %.1f mm" % [after_three, truck.forward_speed(), fold, gap * 1000.0])
	check(truck.forward_speed() > 22.0 and fold < 0.5 and gap < 0.03, "straight")
	does.steer = 0.5                     # a jerk at the wheel: it swings, and calms down
	await seconds(0.35)
	does.steer = -0.5
	await seconds(0.35)
	does.steer = 0.0
	var most := 0.0
	var calm := 0.0
	for i in 120 * 6:
		await steps(1)
		most = maxf(most, absf(_fold()))
		if absf(_fold()) > 0.7:
			calm = i / 120.0
	print("    a jerk at the wheel at %.0f m/s: it swings %.1f degrees, calm after %.1f s" % [truck.forward_speed(), most, calm])
	check(most > 1.0 and calm < 4.0 and trailer.global_basis.y.y > 0.95, "it swings and calms down")


func test_a_lap_with_it() -> void:
	var driver := track.drive()
	var off := 0.0
	var fold := 0.0
	var lean := 1.0
	var gap := 0.0
	var began := driver.gone
	var time := 0.0
	while driver.gone - began < track.road.length and time < 240.0:
		await steps(4)
		time += 1.0 / 30.0
		var beside := truck.global_position - track.road.at(driver.along)
		off = maxf(off, Vector2(beside.x, beside.z).length())
		fold = maxf(fold, absf(_fold()))
		lean = minf(lean, trailer.global_basis.y.y)
		gap = maxf(gap, _hitch_gap())
	print("    lap towing: %.0f s, at most %.2f m off its line, folds %.0f degrees, tilts %.1f, the hitch gives %.1f mm" % [time, off, fold, rad_to_deg(acos(lean)), gap * 1000.0])
	check(time < 240.0 and off < 2.5 and track.box.ride == trailer, "it gets round, with the box still on it")


func test_it_folds_up_in_reverse() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = -0.6
	does.steer = 0.25
	var folds := 0.0
	var time := 0.0
	for i in 120 * 8:
		await steps(1)
		time += 1.0 / 120.0 if absf(_fold()) < 40.0 else 0.0
		folds = maxf(folds, absf(_fold()))
	print("    backing up: folded past 40 degrees after %.1f s, %.0f at most; the hitch gives %.0f mm" % [time, folds, _hitch_gap() * 1000.0])
	check(folds > 40.0 and folds < 100.0, "it folds, and no further than the two bodies let it: %.0f" % folds)
	check(_hitch_gap() < 0.05 and truck.velocity.length() < 10.0, "and nothing explodes")
	does.go = 1.0
	does.steer = 0.0
	await seconds(6.0)
	check(absf(_fold()) < 6.0, "forwards it straightens: %.1f" % _fold())


func test_undone_at_speed_it_rolls_on_and_stops() -> void:
	track.drive()
	check(await until(func() -> bool: return truck.forward_speed() > 23.0, 30.0), "fast")
	track.ride(me, 0.0, 1.0, PI, trailer)
	var was := trailer.velocity
	var from := trailer.global_position
	trailer.coupling.use(me)
	await steps(3)
	check(trailer.truck == null and truck.trailer == null, "undone")
	check(trailer.velocity.distance_to(was) < 0.5, "nothing jumps: %.2f" % trailer.velocity.distance_to(was))
	var time := 0.0
	while trailer.velocity.length() > 0.05 and time < 40.0:
		await steps(12)
		time += 0.1
	print("    undone at %.0f m/s it rolls on %.0f m in %.1f s, tilted %.1f degrees" % [was.length(), trailer.global_position.distance_to(from), time, rad_to_deg(acos(trailer.global_basis.y.y))])
	check(time < 30.0 and not trailer.is_tipped() and me.ride == trailer and track.box.ride == trailer, "it stops, with all that is on it")


func test_undone_over_the_bumps_it_stays_on_its_wheels() -> void:
	track.place(1290.0, 22.0)
	track.load_box(trailer)
	track.drive(1290.0)
	track.ride(me, 0.6, -1.4, PI, trailer)
	check(await until(func() -> bool: return track.driver.along > 1362.0, 10.0), "at the bumps")
	var speed := trailer.velocity.length()
	trailer.coupling.use(me)
	var least := 1.0
	for i in 120 * 8:
		await steps(1)
		least = minf(least, trailer.global_basis.y.y)
	print("    undone over the bumps at %.0f m/s: it tilts %.1f degrees at most" % [speed, rad_to_deg(acos(least))])
	check(speed > 15.0 and least > 0.9 and me.ride == trailer and track.box.ride == trailer, "with all that is on it")


func test_it_can_be_done_up_again() -> void:
	trailer.coupling.use(me)
	await seconds(1.0)
	check(trailer.truck == null, "undone")
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 0.4
	await seconds(2.0)
	check(not trailer.coupling.enabled, "too far away")
	trailer.coupling.use(me)
	check(trailer.truck == null, "nothing happens")
	does.go = -0.25
	check(await until(func() -> bool: return trailer.coupling.enabled, 15.0), "backed up to it")
	does.go = 0.0
	does.handbrake = true
	await seconds(1.0)
	if not trailer.coupling.enabled:
		check(false, "close enough: %.2f m" % _hitch_gap())
		return
	var gap := _hitch_gap()
	trailer.coupling.use(me)
	var most := 0.0
	for i in 180:
		await steps(1)
		most = maxf(most, trailer.velocity.length())
	print("    done up over %.2f m, moving %.1f m/s at most" % [gap, most])
	check(trailer.truck == truck and _hitch_gap() < 0.02 and most < 5.0, "together, gently")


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


func test_tipped_it_can_be_pushed_up_again() -> void:
	trailer.uncouple()
	box_away()
	for who: int in [1, 2]:
		trailer.put_at(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(20, 1.3, 40)))
		await seconds(1.0)
		check(trailer.is_tipped(), "on its side")
		var pushers: Array[Player] = [me]
		me.put_at(Transform3D(Basis.IDENTITY, Vector3(17.5, 0.05, 40)))
		if who == 2:
			pushers.append(friend(Vector3(17.5, 0.05, 42)))
		var righting := trailer.get_node("Righting") as Righting
		var time := 0.0
		while trailer.global_basis.y.y < 0.9 and time < 20.0:
			for one: Player in pushers:
				righting.use(one)
			await seconds(0.5)
			time += 0.5
		await seconds(3.0)
		print("    %d pushing: on its wheels after %.1f s" % [who, time])
		check(trailer.global_basis.y.y > 0.97 and trailer.velocity.length() < 0.3, "back on its wheels: %.2f" % trailer.global_basis.y.y)


func test_a_low_sign_knocks_the_box_off() -> void:
	track.drive()
	check(await until(func() -> bool: return truck.forward_speed() > 18.0, 30.0), "at speed")
	var sign := StaticBody3D.new()
	sign.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(4.0, 1.0, 0.1)
	sign.add_child(shape)
	add_child(sign)                      # (it comes down behind the truck: over the trailer's sides, in the way of the box)
	sign.global_transform = truck.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.05, -4.6))
	var before := trailer.velocity
	var plane := sign.global_transform.affine_inverse()
	var through := -INF
	for i in 60:
		await steps(1)
		through = maxf(through, (plane * track.box.global_position).z)
	check(track.box.ride == null, "knocked off")
	check(through < 0.0, "and never on the other side of it: %.2f m" % through)
	print("    knocked off at %.1f m/s; the trailer loses %.2f m/s by it" % [before.length(), before.length() - trailer.velocity.length()])
	await seconds(2.0)
	check(not trailer.is_tipped() and absf(_fold()) < 5.0, "the trailer drives on")
	near(track.box.global_position.y, 0.0, "it lies on the road", 0.6)


func test_people_push_it_when_the_engine_is_off() -> void:
	box_away()
	var does := TruckControls.new()
	truck.script_controls = does
	var other := friend(Vector3(-0.7, 0.05, 0))
	other.local.input.script_intent = wants
	for many: int in [1, 2]:
		track.place(20.0)
		truck.set_engine(true)
		me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(0.7, 0.05, -2.5)))
		other.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(-0.7, 0.05, -2.5) if many == 2 else Vector3(-20, 0.05, 0)))
		me.yaw = trailer.global_rotation.y + PI
		other.yaw = me.yaw
		wants.move = Vector2(0, -1)
		await seconds(2.0)
		check(truck.velocity.length() < 0.1, "with the engine on it stands: %.2f" % truck.velocity.length())
		truck.set_engine(false)
		truck.push.set_physics_process(false)
		truck.push.add_up(many)                  # (one machine speaks for one player only)
		await seconds(5.0)
		print("    %d pushing the whole rig: %.2f m/s after 5 s" % [many, truck.forward_speed()])
		check(truck.forward_speed() > 0.6 and truck.forward_speed() < 2.0 and not me.down, "it rolls")
	truck.push.set_physics_process(true)
	truck.push.add_up(0)
	track.place(20.0)
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(0.7, 0.05, -2.5)))
	me.yaw = trailer.global_rotation.y + PI
	other.put_at(Transform3D(Basis.IDENTITY, Vector3(-20, 0.05, 0)))
	await seconds(2.0)
	eq(truck.push.strength, 1, "walking against it counts")
	for side: float in [-1.0, -0.4, 0.4, 0.8, 1.0]:
		me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(side, 0.05, -2.3)))
		await seconds(0.5)
		eq(truck.push.strength, 1, "also %.1f to the left" % side)
	await seconds(2.0)
	check(truck.forward_speed() > 0.5, "it rolls: %.2f" % truck.forward_speed())
	does.handbrake = true
	await seconds(2.0)
	check(truck.push.strength == 1 and truck.velocity.length() < 0.05, "not with the handbrake on: %.2f" % truck.velocity.length())
	does.handbrake = false
	await seconds(2.0)
	check(truck.forward_speed() > 0.5, "let go, it rolls again: %.2f" % truck.forward_speed())
	wants.move = Vector2.ZERO
	await seconds(2.0)
	check(truck.push.strength == 0 and truck.velocity.length() < 0.1, "and it stops when he does: %.2f" % truck.velocity.length())


func test_one_alone_pushes_the_trailer_that_stands_by_itself() -> void:
	box_away()
	trailer.uncouple()
	await seconds(1.0)
	truck.put_at(truck.global_transform.translated_local(Vector3(0.0, 0.0, 8.0)))
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(0.0, 0.05, 3.7)))
	me.yaw = trailer.global_rotation.y
	wants.move = Vector2(0, -1)
	await seconds(3.0)
	eq([trailer.push.strength, truck.push.strength], [-1, 0], "at the drawbar he pushes it back, and only it")
	print("    one alone pushes the trailer: %.2f m/s" % trailer.forward_speed())
	check(trailer.forward_speed() < -0.5, "it rolls")
	wants.move = Vector2.ZERO
	await seconds(2.0)
	check(trailer.velocity.length() < 0.05, "and stands when he stops")


func test_pushed_uphill_it_rolls_back() -> void:
	box_away()
	track.place(1110.0)
	truck.script_controls = TruckControls.new()
	truck.set_engine(false)
	truck.push.set_physics_process(false)
	print("    a slope of %.1f degrees" % rad_to_deg(asin(truck.global_basis.z.y)))
	truck.push.add_up(4)
	await seconds(4.0)
	print("    four pushing it uphill: %.2f m/s" % truck.forward_speed())
	check(truck.forward_speed() > 0.2, "four get it up")
	truck.push.add_up(0)
	await seconds(4.0)
	print("    let go: %.2f m/s" % truck.forward_speed())
	check(truck.forward_speed() < -0.3, "it rolls back when they let go")


func test_it_says_when_it_is_hitched_and_undone() -> void:
	var said: Array[bool] = []
	trailer.coupled.connect(func(on: bool) -> void: said.append(on))
	trailer.couple()
	trailer.uncouple()
	trailer.uncouple()
	trailer.couple()
	eq(said, [false, true] as Array[bool], "once each time")


func test_it_says_when_it_swings() -> void:
	var said: Array[float] = []
	trailer.swung.connect(func(amount: float) -> void: said.append(amount))
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(5.0)
	eq(said.size(), 0, "straight on it doesn't")
	for way: float in [1.0, -1.0, 1.0, -1.0]:
		does.steer = way * 0.4
		await seconds(0.7)
	print("    weaving: it swings %s" % [said])
	check(said.size() >= 2 and said.size() <= 6, "once for each way")


func test_the_nose_wheel_stands_down_and_goes_up() -> void:
	var look := trailer.look as TrailerLook
	await seconds(1.0)
	var up := look.nose_leg.position.y
	trailer.uncouple()
	await seconds(2.0)
	near(look.nose_leg.position.y, trailer.nose_wheel.position.y, "down, it stands on it", 0.08)
	check(up > look.nose_leg.position.y + 0.2, "up while it is towed: %.2f" % up)
	check(not look.safety_chain.visible, "the chain is off")


## The tyres let go long before it would tip: whatever he does with the wheel, on the road it slides.
func test_no_turn_of_the_wheel_rolls_the_rig_over() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(12.0)
	for pulls: bool in [false, true]:
		var fast := truck.forward_speed()
		var most := Vector2.ZERO
		for way: float in [1.0, -1.0, 1.0, -1.0]:
			does.steer = way
			does.handbrake = pulls
			for i in 180:
				await steps(1)
				most = most.max(Vector2(_rolls(truck), _rolls(trailer)))
		does.steer = 0.0
		does.handbrake = false
		print("    the wheel from lock to lock at %.0f m/s%s: the truck rolls %.1f degrees, the trailer %.1f" % [fast, ", handbrake pulled" if pulls else "", most.x, most.y])
		check(most.x < 15.0 and most.y < 15.0, "neither goes over")
		await seconds(9.0)


static func _rolls(ride: Ride) -> float:
	return absf(rad_to_deg(asin(clampf(ride.global_basis.x.y, -1.0, 1.0))))
