extends ThingsSuite
## The plank: lying still it is ground, picked up a thing again; laid over a gap it carries the truck, and snaps under one in a hurry.

const ACROSS := Basis(Vector3.UP, PI * 0.5)      ## lengthwise along the road


func test_lying_still_it_is_ground_and_in_his_hands_a_thing_again() -> void:
	var plank := put(&"plank", YARD + Vector3(0, 0.2, -3))
	check(await until(plank.is_laid, 3.0), "it is laid")
	var lay := plank.global_position
	eq(plank.ground.collision_layer, Layers.WORLD, "its ground is the world's")
	eq(plank.solid.collision_layer, 0, "its own body is out of the way")
	check(not plank.ground.spans, "flat on the ground it spans nothing")
	check(not plank.is_physics_processing() and not plank.ground.is_physics_processing(), "it costs nothing")
	check(plank.is_resting(), "and rests")
	eq(Thing.of_node(plank.ground.get_child(0)), plank, "looked at, it is still the plank")
	var rock := put(&"rock", lay + Vector3(0.6, 0.5, 0))
	await seconds(2.0)
	check(rock.global_position.y > 0.06 and rock.global_position.y < 0.2, "a rock lies on it: %.2f" % rock.global_position.y)
	near(plank.global_position.distance_to(lay), 0.0, "and it didn't move", 0.001)
	Hits.strike(plank, Vector3(0, 0, -60), me)
	await seconds(0.3)
	check(plank.is_laid(), "a punch doesn't shift it")
	Net.tell_all(hands, &"took", [plank, hands.hand_for(plank)])
	await steps(2)
	check(not plank.is_laid() and plank.ground.collision_layer == 0, "picked up it is no ground")
	stand(me, YARD + Vector3(4, 0, 0))
	await seconds(0.2)
	hands.perform(&"put_down", plank)
	check(await until(plank.is_laid, 3.0), "put down it is laid again")
	var middle := plank.middle()
	near(middle.z, YARD.z - ThingGround.AHEAD - 1.5, "ahead of him: %.2f" % (YARD.z - middle.z), 0.15)
	near(middle.x, YARD.x + 4.0, "straight ahead", 0.1)
	check(absf(plank.global_basis.x.z) > 0.98 and plank.global_basis.y.y > 0.98, "pointing where he faces, flat")
	check(middle.y < 0.1, "on the ground: %.2f" % middle.y)


func test_two_over_a_gap_carry_the_truck_and_one_snaps_when_rushed() -> void:
	var gap := lab.dig_ditch(3.0)
	var planks: Array[Thing] = []
	for side: float in [-0.99, 0.99]:
		planks.append(lab.things.put_out(&"plank", Transform3D(ACROSS, gap + Vector3(side, 0.05, 0))))
	check(await until(func() -> bool: return planks[0].is_laid() and planks[1].is_laid(), 3.0), "both are laid")
	check(planks[0].ground.spans and planks[1].ground.spans, "they span the gap")
	stand(me, gap + Vector3(0.99, 0.05, -1.6), PI, 0.0)
	wants.move = Vector2(0, -1)
	check(await until(func() -> bool: return me.global_position.z > gap.z + 1.3, 3.0), "he walks across on one: %.1f m" % (me.global_position.z - gap.z))
	wants.move = Vector2.ZERO
	check(me.global_position.y > gap.y - 0.05, "and didn't fall in: %.2f" % (me.global_position.y - gap.y))
	stand(me, gap + Vector3(-3.0, 0.05, 4.0))
	var broke: Array[Thing] = []
	lab.things.broke.connect(func(thing: Thing, _by: Player) -> void: broke.append(thing))
	var grip := 0.0
	var sinks := 0.0
	var before := RideWheels.softness
	RideWheels.softness = func(at: Vector3) -> float: return 1.0 if absf(at.z - gap.z) < 0.9 else 0.0      # (deep sand in the gap)
	var does := TruckControls.new()
	truck.script_controls = does
	truck.handbrake_on = false
	var fastest := 0.0
	var lowest := INF
	for i in 1800:
		does.go = clampf((3.0 - truck.forward_speed()) * 0.6, -1.0, 1.0)
		fastest = maxf(fastest, truck.forward_speed())
		lowest = minf(lowest, minf(truck.global_position.y, lab.track.trailer.global_position.y))
		var wheel := truck.wheels.wheels[0]
		if wheel.on_ground and absf(wheel.ground.z - gap.z) < 0.8:
			grip = wheel.friction
			sinks = maxf(sinks, wheel.soft)
		if truck.global_position.z > gap.z + 11.0:
			break
		await steps(1)
	check(truck.global_position.z > gap.z + 11.0, "the truck is across: %.1f m past the gap" % (truck.global_position.z - gap.z))
	check(lab.track.trailer.global_position.z > gap.z + 1.5, "and its trailer: %.1f" % (lab.track.trailer.global_position.z - gap.z))
	check(lowest > 0.6, "nothing fell in: lowest %.2f" % lowest)
	RideWheels.softness = before
	near(grip, 1.0, "over the gap its wheel stood on the plank, which grips", 0.01)
	near(sinks, 0.0, "and is firm, however soft the sand under it", 0.001)
	check(fastest < 4.5, "at a crawl: %.1f m/s" % fastest)
	check(broke.is_empty(), "the planks held")
	check(await until(func() -> bool: return planks[0].is_laid() and planks[1].is_laid(), 2.0), "and are ground again once the rig has gone")
	near(planks[0].global_position.distance_to(gap + Vector3(-0.99, 0, 0)), 0.0, "where they lay", 0.05)
	lab.dig_ditch(7.0)
	truck.set_off(Vector3(0, 0, 9.0))
	lab.track.trailer.set_off(Vector3(0, 0, 9.0))
	does.go = 1.0
	check(await until(func() -> bool: return not broke.is_empty(), 3.0), "rushed at 9 m/s, one snaps")
	await seconds(0.3)
	var halves := Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == &"plank_half")
	check(halves.size() >= 2, "and leaves two halves: %d" % halves.size())


func test_against_a_ledge_two_are_a_ramp() -> void:
	var ledge := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 0.35, 10)
	shape.shape = box
	ledge.add_child(shape)
	ledge.collision_layer = Layers.WORLD
	ledge.position = Vector3(-16, 0.175, 25)
	add_child(ledge)
	var planks: Array[Thing] = []
	for side: float in [-0.99, 0.99]:
		stand(me, Vector3(-16 + side, 0.03, 17.4), PI)
		await seconds(0.2)
		planks.append(hold(me, &"plank"))
		await seconds(0.2)
		hands.perform(&"put_down", planks[-1])
		check(await until(planks[-1].is_laid, 4.0), "put down before the ledge, it is laid")
	for plank: Thing in planks:
		var far := plank.place() * Vector3(-1.45 if plank.global_basis.x.z < 0.0 else 1.45, 0.0, 0.0)
		var slope := rad_to_deg(asin(absf(plank.global_basis.x.y)))
		check(slope > 4.0 and slope < 12.0, "it leans on the ledge: %.1f degrees" % slope)
		check(far.z > 20.0 and far.y > 0.3, "its far end is up there: %.2f high, %.2f in" % [far.y, far.z - 20.0])
	stand(me, Vector3(-11, 0.03, 15))
	truck.put_at(Transform3D(Basis.IDENTITY, Vector3(-16, 0.05, 13.0)))
	lab.track.trailer.put_behind(truck)
	var does := TruckControls.new()
	truck.script_controls = does
	truck.handbrake_on = false
	var jolt := 0.0
	for i in 1200:
		does.go = clampf((2.0 - truck.forward_speed()) * 0.6, -1.0, 1.0)
		jolt = maxf(jolt, absf(truck.velocity.y))
		if truck.global_position.z > 24.0:
			break
		await steps(1)
	check(truck.global_position.z > 24.0 and truck.global_position.y > 0.3, "the truck is up: %.1f m along, %.2f high" % [truck.global_position.z, truck.global_position.y])
	check(jolt < 1.2, "without a jolt: %.2f m/s up or down at most" % jolt)
	check(await until(func() -> bool: return planks[0].is_laid() and planks[1].is_laid(), 2.0), "and the planks are ground again")


func test_laid_on_crates_it_comes_down_when_one_is_taken() -> void:
	var at := YARD + Vector3(-12, 0, 6)
	var crates: Array[Thing] = [put(&"crate", at + Vector3(-1.0, 0.1, 0)), put(&"crate", at + Vector3(1.0, 0.1, 0))]
	await seconds(1.5)
	var plank := put(&"plank", at + Vector3(0, 0.9, 0))
	check(await until(plank.is_laid, 4.0), "across two crates it is laid")
	var high := plank.middle().y
	check(high > 0.35, "up on them: %.2f" % high)
	await seconds(1.5)
	check(plank.is_laid() and not plank.ground.is_physics_processing(), "and stays laid: what it woke under it has not moved")
	lab.things.take_away(crates[0])
	check(await until(func() -> bool: return not plank.is_laid(), 0.5), "one crate is taken away: it is loose")
	check(await until(plank.is_laid, 3.0), "and lies down again")
	check(plank.middle().y < high - 0.1, "lower, leaning on the other: %.2f" % plank.middle().y)
	Net.tell_all(hands, &"took", [crates[1], hands.hand_for(crates[1])])
	check(await until(func() -> bool: return not plank.is_laid(), 0.5), "the other is picked up: loose again")
	check(await until(plank.is_laid, 3.0), "and it lies down")
	check(plank.middle().y < 0.12, "flat on the ground: %.2f" % plank.middle().y)
	var upper := put(&"plank", plank.global_position + Vector3(0, 0.3, 0))
	check(await until(upper.is_laid, 4.0), "a second one lies down on it")
	hands.perform(&"put_down", crates[1])
	lab.things.take_away(plank)
	check(await until(func() -> bool: return not upper.is_laid(), 0.5), "the lower one goes: the upper is loose")
	check(await until(upper.is_laid, 3.0) and upper.middle().y < 0.12, "and lies on the ground: %.2f" % upper.middle().y)


func test_bogged_in_sand_a_wheel_on_a_plank_stands_firm() -> void:
	lab.into_sand(258.0, 2.0)
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(6.0)
	var stuck := truck.global_position
	await seconds(5.0)
	var crept := truck.global_position.distance_to(stuck)
	check(crept < 0.2 and truck.wheels.bogged > 0.9, "in deep sand the rig sticks: %.2f m in 5 s at full throttle, bogged %.2f" % [crept, truck.wheels.bogged])
	does.go = 0.0
	# He lays one for each front wheel from ahead of the truck, towards it: its far end goes under the wheel.
	var ahead := truck.global_basis.z
	for i in 2:
		var wheel := truck.wheels.wheels[i]
		stand(me, wheel.ground + ahead * 3.0 + Vector3.UP * 0.2)
		me.yaw = atan2(ahead.x, ahead.z)
		await seconds(0.3)
		var plank := hold(me, &"plank")
		await seconds(0.2)
		hands.perform(&"put_down", plank)
		check(await until(plank.is_laid, 4.0), "put down before a wheel, it is laid")
	stand(me, stuck + truck.global_basis.x * 5.0 + Vector3.UP * 0.2)
	await seconds(0.2)
	var fronts := truck.wheels.wheels.slice(0, 2)
	check(fronts.all(func(wheel: RideWheels.Wheel) -> bool: return wheel.soft == 0.0 and wheel.on_ground), "both front wheels stand firm on them: %s" % [fronts.map(func(wheel: RideWheels.Wheel) -> float: return wheel.soft)])
	does.go = 1.0
	await seconds(5.0)
	print("    [measured] plank: with a plank under each front wheel the bogged rig gains %.2f m in 5 s" % truck.global_position.distance_to(stuck))
	does.go = 0.0
	stuck = truck.global_position
	for i in [2, 3]:
		var wheel := truck.wheels.wheels[i]
		lab.things.put_out(&"plank", Transform3D(ACROSS, wheel.ground + ahead * 1.2 + Vector3.UP * 0.25))
	await seconds(2.5)
	does.go = 1.0
	await seconds(6.0)
	var gained := (truck.global_position - stuck).dot(ahead)
	check(gained > 3.0, "with one under every wheel of the truck it comes away: %.1f m in 6 s" % gained)

