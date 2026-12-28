extends TrackSuite
## The trailer: how it follows, sways, folds up, is undone and done up again.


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


func test_its_tail_lights_glow_with_the_trucks() -> void:
	var glows: Array[Node] = trailer.look.find_children("*_glow", "Node3D", true, false)
	check(not glows.is_empty() and not glows.any(func(glow: Node3D) -> bool: return glow.visible), "by day none glows: %d of them" % glows.size())
	truck.lights(true)
	check(glows.all(func(glow: Node3D) -> bool: return glow.visible), "they glow when the truck's lights are on")
	truck.lights(false)
	check(not glows.any(func(glow: Node3D) -> bool: return glow.visible), "and are dark with them")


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
	check(time < 240.0 and off < 2.5, "it gets round")


func test_it_folds_up_in_reverse() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	for steer: float in [0.25, -0.25]:          # (to either side: nothing of the one may catch on the other)
		does.go = -0.6
		does.steer = steer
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
		does.go = -1.0
		await until(func() -> bool: return truck.velocity.length() < 0.3, 10.0)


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


func test_parked_on_a_slope_the_rig_stays_where_it_is() -> void:
	var slope := StaticBody3D.new()
	slope.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(20.0, 1.0, 60.0)
	shape.position.y = -0.5
	slope.add_child(shape)
	add_child(slope)
	truck.script_controls = TruckControls.new()
	truck.script_controls.handbrake = true
	for degrees: float in [10.0, -10.0]:
		slope.global_transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(degrees)), Vector3(0.0, 60.0, 0.0))
		truck.put_at(slope.global_transform.translated_local(Vector3(0.0, 0.05, 4.0)))
		trailer.put_behind(truck)
		await seconds(1.5)
		var from := truck.global_position
		await seconds(5.0)
		check(truck.global_position.distance_to(from) < 0.02, "on %.0f degrees it crept %.3f m in 5 s" % [degrees, truck.global_position.distance_to(from)])


func test_parked_across_a_slope_it_does_not_swing_round_its_hitch() -> void:
	var slope := StaticBody3D.new()
	slope.collision_layer = Layers.WORLD
	slope.physics_material_override = PhysicsMaterial.new()
	slope.physics_material_override.friction = 0.65       # (dirt)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(60.0, 1.0, 60.0)
	shape.position.y = -0.5
	slope.add_child(shape)
	add_child(slope)
	slope.global_transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(10.0)), Vector3(0.0, 60.0, 0.0))
	truck.script_controls = TruckControls.new()
	truck.script_controls.handbrake = true
	for stands: Array in [[0.0, 60.0, 0.0, true], [45.0, 30.0, 1.0, true], [90.0, 0.0, 1.0, true], [90.0, 0.0, 0.0, false]]:
		trailer.uncouple()
		truck.put_at(slope.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(stands[0] as float)), Vector3(0.0, 0.05, 0.0)))
		var turned := truck.global_basis * Basis(Vector3.UP, deg_to_rad(stands[1] as float))
		trailer.put_at(Transform3D(turned, truck.global_transform * truck.hitch.position - turned * trailer.eye.position))
		if stands[3]:
			trailer.couple()
		truck.script_controls.steer = stands[2]
		await seconds(4.0)
		var from := [truck.global_position, trailer.global_position]
		var heading := trailer.global_basis.z
		await seconds(60.0)
		var moved := maxf(truck.global_position.distance_to(from[0] as Vector3), trailer.global_position.distance_to(from[1] as Vector3))
		check(moved < 0.02 and heading.angle_to(trailer.global_basis.z) < 0.01, "%s: %.3f m in a minute, turned %.2f degrees" % [stands, moved, rad_to_deg(heading.angle_to(trailer.global_basis.z))])


func test_a_side_without_its_wheels_drags_and_stays_up() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	track.place(40.0, 12.0)
	trailer.parts.lose(&"trailer_wheel_l")
	await steps(2)
	check(trailer.wheels.wheels[0].gone and trailer.wheels.wheels[2].gone and not trailer.wheels.wheels[1].gone, "both wheels of that side are gone")
	check(not (trailer.look.wheels[0] as Node3D).visible and (trailer.look.wheels[1] as Node3D).visible, "and are not drawn")
	does.go = 1.0
	var leans := 0.0
	var folds := 0.0
	for i in 120 * 10:
		await steps(1)
		leans = maxf(leans, rad_to_deg(acos(clampf(trailer.global_basis.y.y, -1.0, 1.0))))
		folds = maxf(folds, absf(_fold()))
	print("    the trailer's left wheels gone: %.1f m/s after 10 s flat out, it leans %.1f degrees and folds %.0f at most, the hitch gives %.0f mm" % [truck.forward_speed(), leans, folds, _hitch_gap() * 1000.0])
	check(truck.forward_speed() > 3.0 and truck.forward_speed() < 20.0, "it drags the rig, which still goes: %.1f m/s" % truck.forward_speed())
	check(leans < 25.0 and _hitch_gap() < 0.05, "and stays up and on its hitch")
	trailer.parts.fit(&"trailer_wheel_l")
	await steps(2)
	check(not trailer.wheels.wheels[0].gone, "fitted, they carry again")
