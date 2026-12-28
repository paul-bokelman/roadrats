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
	near(middle.z, YARD.z - 0.4 - 1.5, "ahead of him: %.2f" % (YARD.z - middle.z), 0.15)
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
	var broke: Array[Thing] = []
	lab.things.broke.connect(func(thing: Thing, _by: Player) -> void: broke.append(thing))
	var does := TruckControls.new()
	truck.script_controls = does
	truck.handbrake_on = false
	var fastest := 0.0
	var lowest := INF
	for i in 1800:
		does.go = clampf((3.0 - truck.forward_speed()) * 0.6, -1.0, 1.0)
		fastest = maxf(fastest, truck.forward_speed())
		lowest = minf(lowest, minf(truck.global_position.y, lab.track.trailer.global_position.y))
		if truck.global_position.z > gap.z + 11.0:
			break
		await steps(1)
	check(truck.global_position.z > gap.z + 11.0, "the truck is across: %.1f m past the gap" % (truck.global_position.z - gap.z))
	check(lab.track.trailer.global_position.z > gap.z + 1.5, "and its trailer: %.1f" % (lab.track.trailer.global_position.z - gap.z))
	check(lowest > 0.6, "nothing fell in: lowest %.2f" % lowest)
	check(fastest < 4.5, "at a crawl: %.1f m/s" % fastest)
	check(broke.is_empty() and planks[0].is_laid() and planks[1].is_laid(), "the planks held and lie where they lay")
	lab.dig_ditch(7.0)
	truck.set_off(Vector3(0, 0, 9.0))
	lab.track.trailer.set_off(Vector3(0, 0, 9.0))
	does.go = 1.0
	check(await until(func() -> bool: return not broke.is_empty(), 3.0), "rushed at 9 m/s, one snaps")
	await seconds(0.3)
	var halves := Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == &"plank_half")
	check(halves.size() >= 2, "and leaves two halves: %d" % halves.size())
