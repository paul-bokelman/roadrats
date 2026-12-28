extends TrackSuite
## How the truck drives.


func test_it_stands_level_and_still() -> void:
	box_away()
	await seconds(2.0)
	near(truck.global_position.y, 0.0, "its height over the road", 0.03)
	check(truck.global_basis.y.y > 0.9998, "level: %s" % truck.global_basis.y)
	check(truck.velocity.length() < 0.02, "still: %.3f" % truck.velocity.length())


func test_it_drives_brakes_and_backs_up() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(3.0)
	var after_three := truck.forward_speed()
	await seconds(12.0)
	print("    truck: %.1f m/s after 3 s, %.1f after 15 s" % [after_three, truck.forward_speed()])
	check(after_three > 11.0, "quick off the mark: %.1f" % after_three)
	check(truck.forward_speed() > 22.0 and truck.forward_speed() < 25.5, "top speed %.1f" % truck.forward_speed())
	near(truck.global_position.x, 0.0, "it goes straight by itself", 0.3)
	var from := truck.global_position.z
	does.go = -1.0
	check(await until(func() -> bool: return truck.forward_speed() < 0.5, 6.0), "it stops")
	print("    truck: stops from top speed in %.0f m" % (truck.global_position.z - from))
	await seconds(3.0)
	check(truck.forward_speed() < -4.0 and truck.forward_speed() > -7.5, "and backs up: %.1f" % truck.forward_speed())


func test_a_full_turn_of_the_wheel_never_tips_it() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	var least := 1.0
	does.go = 1.0
	await seconds(9.0)
	for way: float in [1.0, -1.0, 1.0]:
		does.steer = way
		for i in 120:
			await steps(1)
			least = minf(least, truck.global_basis.y.y)
	print("    truck: leans %.1f degrees at most in a slalom at %.0f m/s" % [rad_to_deg(acos(least)), truck.forward_speed()])
	check(least > cos(deg_to_rad(14.0)), "it stays on its wheels")
	var turned := truck.global_basis.z
	does.steer = 1.0
	await seconds(0.7)
	check(turned.signed_angle_to(truck.global_basis.z, Vector3.UP) < -0.1, "and right is right")


func test_the_handbrake_swings_its_tail_out() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(4.0)
	does.go = 0.0
	does.steer = 1.0
	await seconds(0.3)
	does.handbrake = true
	var most := 0.0
	for i in 150:
		await steps(1)
		if truck.velocity.length() > 3.0:
			most = maxf(most, absf(rad_to_deg(truck.global_basis.z.signed_angle_to(truck.velocity, Vector3.UP))))
	print("    truck: slides %.0f degrees sideways with the handbrake" % most)
	check(most > 12.0, "it slides: %.0f degrees" % most)


func test_parked_on_a_hill_it_stays() -> void:
	truck.put_at(track.road.spot(1110.0, 0.05))
	truck.handbrake_on = true
	await seconds(2.0)
	var was := truck.global_position
	await seconds(10.0)
	check(was.distance_to(truck.global_position) < 0.05, "it crept %.3f m" % was.distance_to(truck.global_position))
	truck.handbrake_on = false
	await seconds(3.0)
	check(was.distance_to(truck.global_position) > 1.0, "and rolls when it is let go: %.2f m" % was.distance_to(truck.global_position))


func test_velocity_is_that_of_its_origin() -> void:
	track.drive(1340.0)
	truck.put_at(track.road.spot(1340.0, 0.02))
	await seconds(4.0)
	var worst := 0.0
	for i in 240:
		var was := truck.global_position
		var said := truck.velocity
		await steps(1)
		worst = maxf(worst, ((truck.global_position - was) * 120.0 - (said + truck.velocity) * 0.5).length())
	check(worst < 0.15, "over bumps it says %.2f m/s wrong" % worst)


func test_a_lap() -> void:
	var driver := track.drive()
	var fastest := 0.0
	var off := 0.0
	var began := driver.gone
	var time := 0.0
	while driver.gone - began < track.road.length and time < 240.0:
		await steps(12)
		time += 0.1
		fastest = maxf(fastest, truck.forward_speed())
		var beside := truck.global_position - track.road.at(driver.along)
		off = maxf(off, Vector2(beside.x, beside.z).length())
	print("    lap: %.0f m in %.0f s, fastest %.1f m/s, at most %.2f m off its line" % [track.road.length, time, fastest, off])
	check(time < 240.0 and off < 2.5, "it gets round and stays on the road")


func test_states_from_the_network_make_a_smooth_ride() -> void:
	var from := [Vector3.ZERO, Quaternion.IDENTITY, Vector3(0, 0, 20), Vector3.ZERO, Vector3.ZERO, 0.0]
	var to := [Vector3(0, 0, 4), Quaternion(Vector3.UP, 0.1), Vector3(0, 0, 20), Vector3.ZERO, Vector3.ZERO, 1.0]
	var half := truck.net_between(from, to, 0.5, 0.2)
	near((half[0] as Vector3).z, 2.0, "a jump of 4 m at 20 m/s is no jump")
	near((half[1] as Quaternion).get_euler().y, 0.05, "it turns halfway", 0.001)
	near((truck.net_after(to, 0.1)[0] as Vector3).z, 6.0, "a late packet: it goes on")
	eq(truck.net_between(from, [Vector3(0, 0, 90), Quaternion.IDENTITY, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, 0.0], 0.1, 0.04)[0], Vector3(0, 0, 90), "put elsewhere is")


func test_with_its_engine_off_it_only_rolls() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(4.0)
	check(truck.load > 0.5, "the engine works: %.2f" % truck.load)
	truck.set_engine(false)
	var was := truck.forward_speed()
	await seconds(3.0)
	check(truck.forward_speed() < was - 1.0 and is_zero_approx(truck.load), "it only slows down: %.1f from %.1f" % [truck.forward_speed(), was])
	does.go = -1.0
	check(await until(func() -> bool: return truck.forward_speed() < 0.5, 5.0), "the brakes still work")
	truck.set_engine(true)
	does.go = 1.0
	await seconds(2.0)
	check(truck.forward_speed() > 4.0, "and on it goes again")


func test_driving_is_no_crash_but_a_wall_is() -> void:
	var hits: Array[float] = []
	truck.crashed.connect(func(speed: float) -> void: hits.append(speed))
	track.drive(1250.0)
	track.place(1250.0, 18.0)
	await seconds(14.0)
	eq(hits.size(), 0, "crashes over the hill and the bumps: %s" % [hits])
	track.driver.stop_at = 0.0
	await seconds(5.0)
	eq(hits.size(), 0, "braking is none")
	track.driver.let_go()
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(12.0, 4.0, 1.0)
	wall.add_child(shape)
	add_child(wall)
	truck.put_at(track.road.spot(40.0, 0.02))
	wall.global_transform = truck.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 14.0))
	truck.set_off(truck.global_basis.z * 12.0)
	await seconds(3.0)
	print("    into a wall at 12 m/s: crashed %s" % [hits])
	check(hits.size() >= 1 and hits[0] > 6.0 and hits[0] < 16.0, "one blow, as hard as it was")


func test_the_model_has_every_part_that_moves() -> void:
	var look := truck.look as TruckLook
	for part: Node3D in [look.steering_wheel, look.speed_needle, look.handbrake, look.hitch_pin] + look.wheels + look.dangles:
		check(part != null, "a part is missing")
	eq(look.wheels.size(), 4, "wheels")
	for part: Node3D in [look.gas_needle, look.lamp, look.lamp_at, look.dash_lamp_at] + look.hangs:
		check(part != null, "a part is missing: the gas needle, the lamp")
	eq(truck.parts.parts.size(), 9, "what can come off")
	for part: RidePart in truck.parts.parts:
		check(part.is_drawn(), "the model has no %s" % [part.shows])
	check(not truck.find_children("Rail_*", "RideRail", false, false).is_empty(), "the model's rails can be held")
	var trailer_look := (load("res://truck/look/trailer.tscn") as PackedScene).instantiate() as TrailerLook
	for part: Node3D in [trailer_look.safety_chain, trailer_look.nose_leg] + trailer_look.wheels:
		check(part != null, "a part of the trailer is missing")
	eq(trailer_look.wheels.size(), 5, "the trailer's wheels")
	trailer_look.free()
	var does := TruckControls.new()
	truck.script_controls = does
	var was := look.steering_wheel.rotation.z
	does.steer = 1.0
	await seconds(1.0)
	check(look.steering_wheel.rotation.z < was - 1.0, "the wheel turns: %.2f" % (look.steering_wheel.rotation.z - was))


func test_horn_handbrake_and_engine_say_when_they_change() -> void:
	var said: Array[String] = []
	truck.horn.connect(func(on: bool) -> void: said.append("horn %s" % on))
	truck.handbrake_pulled.connect(func(on: bool) -> void: said.append("brake %s" % on))
	truck.engine_turned.connect(func(on: bool) -> void: said.append("engine %s" % on))
	var does := TruckControls.new()
	truck.script_controls = does
	await seconds(0.2)
	eq(said, [] as Array[String], "nothing yet")
	does.horn = true
	await seconds(0.2)
	does.horn = false
	does.handbrake = true
	await seconds(0.2)
	truck.set_engine(false)
	truck.set_engine(false)
	eq(said, ["horn true", "horn false", "brake true", "engine false"] as Array[String], "once each")


func test_got_out_of_it_with_a_dead_engine_it_can_be_pushed() -> void:
	for runs: bool in [true, false]:
		truck.set_engine(runs)
		truck.seats.sit(0, me)
		await steps(5)
		truck.seats.get_out(0)
		eq(truck.handbrake_on, runs, "the handbrake is left on, the engine %s" % runs)


func test_the_box_asleep_is_not_looked_at_until_it_is_put_elsewhere() -> void:
	var synced := track.box.get_node("Synced") as Synced
	check(await until(func() -> bool: return track.box.is_resting(), 8.0), "asleep")
	synced.rested = true
	check(synced.is_idle(), "the network leaves it alone")
	track.box.put_at(Transform3D(Basis.IDENTITY, Vector3(-20, 0.1, -20)))
	check(not synced.is_idle(), "put elsewhere, it is told")


func test_a_blow_counts_also_when_he_gets_out_at_once() -> void:
	box_away()
	var hits: Array[float] = []
	truck.crashed.connect(func(speed: float) -> void: hits.append(speed))
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(12.0, 8.0, 1.0)
	wall.add_child(shape)
	add_child(wall)
	wall.global_transform = truck.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 12.0))
	truck.set_off(truck.global_basis.z * 18.0)
	check(await until(func() -> bool: return truck.velocity.length() < 5.0, 3.0), "into the wall")
	eq(hits.size(), 0, "the blow isn't over yet")
	truck.synced.hand_over(99)
	await seconds(0.3)
	eq(hits.size(), 1, "and it counts, once")


func test_after_a_gap_in_the_news_it_glides_to_where_it_is() -> void:
	truck.synced.hand_over(99)               # (somebody else's machine moves it: his states come from here)
	await steps(2)
	var from := truck.global_position
	var turned := truck.global_basis.get_rotation_quaternion()
	var says := func(metres: float, speed: float) -> void:
		truck.net_apply([from + Vector3.BACK * metres, turned, Vector3.BACK * speed, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, 0])
	for i in 60:
		says.call(i * 0.1, 12.0)
		await steps(1)
	await steps(240)                         # (nothing for two seconds)
	var most := 0.0
	var was := truck.global_position
	for i in 120:
		says.call(7.2, 0.0)                  # (it has stopped 1.3 m further on)
		await steps(1)
		most = maxf(most, truck.global_position.distance_to(was))
		was = truck.global_position
	check(most < 0.13, "%.3f m at once" % most)
	near(truck.global_position.distance_to(from), 7.2, "and it gets there", 0.02)
