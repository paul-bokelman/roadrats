extends TrackSuite
## The truck's parts: what a crash takes off, what jolts work loose, what a missing wheel does, and how they go back on.

var things := Things.new()


func _ready() -> void:
	super()
	things.name = "Things"
	track.add_child(things)
	box_away()


func _wall(ahead: float) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(12.0, 4.0, 1.0)
	wall.add_child(shape)
	add_child(wall)
	wall.global_transform = truck.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, ahead))


func _things_of(kind: StringName) -> Array:
	return Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == kind and not thing.is_queued_for_deletion())


func test_a_crash_takes_off_what_was_nearest() -> void:
	var gone: Array[StringName] = []
	truck.parts.lost.connect(func(id: StringName) -> void: gone.append(id))
	var thrown: Array[float] = []
	var throws := func(up: float) -> void: thrown.append(snappedf(up, 0.1))
	truck.tossed.connect(throws)
	truck.put_at(track.road.spot(40.0, 0.02))
	_wall(14.0)
	truck.set_off(truck.global_basis.z * 16.0)
	await seconds(3.0)
	print("    into a wall at 16 m/s: off %s, loose %s" % [gone, truck.parts.parts.filter(func(part: RidePart) -> bool: return part.loose > 0.0).map(func(part: RidePart) -> String: return "%s %.1f" % [part.name, part.loose])])
	check(&"bumper" in gone and &"hood" in gone, "the bumper and the hood are off: %s" % [gone])
	truck.tossed.disconnect(throws)
	check(not thrown.is_empty() and thrown.max() >= 4.0, "and who holds on to nothing is thrown: %s" % [thrown])
	check(not &"tailgate" in gone and truck.parts.is_on(&"wheel_rl"), "what is at the back stays")
	check((truck.get_node(^"Bumper") as CollisionShape3D).disabled and not (truck.get_node(^"Tailgate") as CollisionShape3D).disabled, "the bumper is no longer solid, the tailgate is")
	eq(_things_of(&"part_bumper").size(), 1, "a bumper lies there")
	var bumper := _things_of(&"part_bumper")[0] as Thing
	check(bumper.global_position.distance_to(truck.global_position) < 25.0 and bumper.global_position.y > -0.5, "near the truck, on the ground: %s" % bumper.global_position)
	check(not (truck.look.find_child("bumper_front", true, false) as Node3D).visible, "and the truck is drawn without it")


func test_a_slow_bump_takes_nothing_off() -> void:
	truck.put_at(track.road.spot(40.0, 0.02))
	_wall(8.0)
	truck.set_off(truck.global_basis.z * 3.5)
	await seconds(3.0)
	eq(truck.parts.off().size(), 0, "off at 3.5 m/s: %s" % [truck.parts.off()])


func test_without_its_tailgate_the_way_to_the_trailer_is_gone() -> void:
	truck.parts.lose(&"tailgate")
	await seconds(0.3)
	check((truck.get_node(^"Tailgate") as CollisionShape3D).disabled, "nothing to stand on there")
	check(truck.copies_of(truck.get_node(^"Tailgate") as CollisionShape3D).all(func(copy: CollisionShape3D) -> bool: return copy.disabled), "nor for whoever rides")
	eq(_things_of(&"part_tailgate").size(), 1, "it lies on the road")


func test_no_hood_is_a_loud_engine_and_no_door_lets_him_fall_out() -> void:
	near(truck.engine_loud(), 1.0, "with its hood")
	truck.parts.lose(&"hood")
	check(truck.engine_loud() > 1.3, "louder without: %.1f" % truck.engine_loud())
	truck.seats.sit(0, me)
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(5.0)
	does.steer = 1.0
	await seconds(3.0)
	check(me.seat != null, "with his door he stays in a hard right bend")
	truck.parts.lose(&"door_l")
	check(await until(func() -> bool: return me.seat == null, 6.0), "without it he falls out")


func test_it_coughs_when_told_and_its_light_goes_on() -> void:
	var coughs: Array[int] = [0]
	truck.coughed.connect(func() -> void: coughs[0] += 1)
	truck.set_coughs(true)
	await seconds(6.0)
	check(coughs[0] >= 2 and coughs[0] <= 9, "it stumbles every second or two: %d in 6 s" % coughs[0])
	truck.set_coughs(false)
	var before := coughs[0]
	await seconds(3.0)
	eq(coughs[0], before, "and no longer once it has gas")
	var glows: Array[Node] = truck.look.find_children("*_glow", "Node3D", true, false)
	check(glows.size() >= 2 and not glows.any(func(glow: Node3D) -> bool: return glow.visible), "by day no lens glows: %d of them" % glows.size())
	truck.lights(true)
	check((truck.look as TruckLook).lamp.visible, "the headlight is on")
	check(glows.all(func(glow: Node3D) -> bool: return glow.visible), "and its lenses glow")
	truck.lights(false)
	check(not (truck.look as TruckLook).lamp.visible, "and off")
	check(not glows.any(func(glow: Node3D) -> bool: return glow.visible), "and they are dark again")


func test_a_knock_counts_like_a_crash_there() -> void:
	var blows: Array[float] = []
	truck.crashed.connect(func(speed: float) -> void: blows.append(speed))
	truck.knock(12.0, truck.global_transform * Vector3(1.3, 1.5, 1.6))
	await seconds(0.5)
	check(not truck.parts.is_on(&"door_l") and truck.parts.is_on(&"door_r"), "the door on that side is off: %s" % [truck.parts.off()])
	eq(blows.size(), 1, "and it is heard as a crash")


func test_jolts_work_a_part_loose_before_it_goes() -> void:
	var heard: Array = []
	truck.parts.rattles.connect(func(id: StringName, amount: float) -> void: heard.append([id, amount]))
	for i in 200:
		truck.parts.jolt(0, 1.0)
		if not truck.parts.is_on(&"wheel_fl"):
			break
	check(heard.size() >= 5 and heard.all(func(one: Array) -> bool: return one[1] > 0.0 and one[1] <= 1.0), "it rattles more and more first: %d times" % heard.size())
	check(not truck.parts.is_on(&"wheel_fl"), "then the wheel goes")
	check(truck.parts.is_on(&"wheel_rr"), "the one furthest from it stays")
	eq(_things_of(&"part_wheel").size(), 1, "one wheel lies there")


func test_a_missing_wheel_drags_and_pulls_to_its_side() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	truck.parts.lose(&"wheel_fl")
	does.go = 1.0
	await seconds(10.0)
	var one := truck.forward_speed()
	var pulled := truck.global_position.x
	print("    front left wheel gone: %.1f m/s after 10 s flat out, pulled %.1f m to the left, leans %.1f degrees" % [one, pulled, rad_to_deg(asin(truck.global_basis.x.y))])
	check(one > 4.0 and one < 14.0, "slow but still moving: %.1f" % one)
	check(pulled > 1.0, "it pulls to the left: %.1f m" % pulled)
	check(truck.global_basis.y.y > 0.9, "and it has not gone over")
	truck.parts.lose(&"wheel_rr")
	await seconds(8.0)
	print("    two wheels gone: %.1f m/s" % truck.forward_speed())
	check(truck.forward_speed() < one * 0.6 and truck.forward_speed() > 0.3, "two gone, it barely crawls: %.1f" % truck.forward_speed())


func test_a_wheel_goes_back_on() -> void:
	truck.parts.lose(&"wheel_rl")
	await seconds(1.0)
	var wheel := _things_of(&"part_wheel")[0] as Thing
	var socket := truck.parts.find(&"wheel_rl").socket
	check(socket.fits(wheel), "its place takes it")
	check(socket.fits(things.put_out(&"spare_tyre", Transform3D(Basis.IDENTITY, Vector3(5, 0.1, 5)))), "and the spare")
	socket.fill(wheel, me)
	await seconds(0.3)
	check(truck.parts.is_on(&"wheel_rl"), "it is on again")
	eq(_things_of(&"part_wheel").size(), 0, "and no longer lies about")
	check((truck.look.find_child("wheel_RL", true, false) as Node3D).visible, "and is drawn")
	check(not truck.wheels.wheels[2].gone, "and rolls")


func test_a_wheel_dragged_to_its_hub_goes_on() -> void:
	truck.parts.lose(&"wheel_rl")
	await seconds(1.0)
	var wheel := _things_of(&"part_wheel")[0] as Thing
	var hub := truck.parts.find(&"wheel_rl").global_position
	me.put_at(Transform3D(Basis.IDENTITY, hub + truck.global_basis.x * 3.6 - Vector3.UP * 0.45))
	wheel.put_at(Transform3D(Basis(Vector3.BACK, PI * 0.5), hub + truck.global_basis.x * 2.4 - Vector3.UP * 0.2))
	await seconds(0.8)
	check(not truck.parts.is_on(&"wheel_rl"), "lying beside the truck it is not on")
	Net.tell_all(Hands.of(me), &"has_heavy", [wheel])
	wants.reach_held = true
	me.yaw = truck.global_rotation.y + PI * 0.5
	wants.move = Vector2(0, -1)
	var on := await until(func() -> bool: return truck.parts.is_on(&"wheel_rl"), 8.0)
	print("    dragging the wheel to its hub: on %s, he is %.1f m from the hub, the wheel %s" % [on, me.global_position.distance_to(hub), "gone" if _things_of(&"part_wheel").is_empty() else "%.1f m" % (_things_of(&"part_wheel")[0] as Thing).middle().distance_to(hub)])
	check(on, "pushed up to its hub it goes on")
	wants.reach_held = false
	wants.move = Vector2.ZERO


func test_rough_ground_at_a_sensible_speed() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	track.lay_rough()
	var parts: Dictionary[String, Vector2] = {"washboard": TrackRough.WASHBOARD, "ruts": TrackRough.RUTS, "rocks": TrackRough.ROCKS, "washout and jump": Vector2(TrackRough.WASHOUT.x, TrackRough.JUMP.y + 12.0)}
	for speed: float in [9.0, 14.0, 20.0]:
		for called: String in parts:
			for id: StringName in truck.parts.off():
				truck.parts.fit(id)
			truck.parts.tighten()
			track.place_rough(parts[called].x - 12.0, speed)
			var tossed: Array[float] = []
			var toss := func(up: float) -> void: tossed.append(snappedf(up, 0.1))
			truck.tossed.connect(toss)
			var jolts := 0
			var tilt := 1.0
			var pitch := 0.0
			var roll := 0.0
			var air := 0
			var steps_gone := 0
			var slowest := speed
			var kicked := 0.0
			while truck.global_position.z < track.rough.global_position.z + parts[called].y + 4.0 and steps_gone < 3000:
				track.along_rough(does, speed)
				await steps(1)
				steps_gone += 1
				jolts += truck.wheels.jolts.size()
				tilt = minf(tilt, truck.global_basis.y.y)
				pitch = maxf(pitch, absf(asin(truck.global_basis.z.y)))
				roll = maxf(roll, absf(asin(truck.global_basis.x.y)))
				slowest = minf(slowest, truck.forward_speed())
				kicked = maxf(kicked, -truck.felt.y)
				air += truck.wheels.wheels.filter(func(wheel: RideWheels.Wheel) -> bool: return not wheel.on_ground).size()
			truck.tossed.disconnect(toss)
			var loose := truck.parts.parts.filter(func(part: RidePart) -> bool: return part.loose > 0.0).map(func(part: RidePart) -> String: return "%s %.1f" % [part.name, part.loose])
			print("    %s at %.0f m/s: pitch %.0f, roll %.0f degrees, %d jolts, wheels in the air %d%%, slowest %.1f, kicked %.0f m/s2, tossed %s, loose %s, off %s" % [called, speed, rad_to_deg(pitch), rad_to_deg(roll), jolts, air * 25 / maxi(steps_gone, 1), slowest, kicked, tossed, loose, truck.parts.off()])
			if speed < 15.0:
				check(tilt > 0.75, "it stays on its wheels in the %s at %.0f m/s" % [called, speed])
				check(steps_gone < 3000, "and gets through")
