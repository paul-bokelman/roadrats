extends KeeperSuite
## The keepers: calm, paid, robbed, at the edge of their lot, knocked about, and the buyer.


func test_one_at_every_stop_but_the_start() -> void:
	eq(keepers.of_stop.size(), 5, "keepers")
	check(not keepers.of_stop.has(0), "none at the start")


func test_calm_he_looks_at_whoever_comes_and_talks() -> void:
	var stop := await come_to(&"stall")
	var said: Array[Keeper] = []
	keepers.mumbled.connect(func(who: Keeper, _angry: bool) -> void: said.append(who))
	await stand(Vector3(-0.6, 0.1, -1.4), stop)
	await seconds(3.0)
	var to := me.global_position - keeper.global_position
	check(absf(angle_difference(keeper.yaw, atan2(-to.x, -to.z))) < 0.1, "he looks at me")
	eq(said.slice(0, 1), [keeper] as Array[Keeper], "and says something")
	check(keeper.global_position.distance_to(keeper.post.origin) < 0.1, "at his post")


func test_paid_he_points_and_nods() -> void:
	var stop := await come_to(&"gas_station")
	await stand(Vector3(-0.6, 0.1, -6.6), stop)
	check(run.buy(stop, &"can"), "bought")
	await steps(3)
	eq(keeper.show._sign, Keeper.Sign.POINTS, "at what I bought")
	await seconds(1.2)
	eq(keeper.show._sign, Keeper.Sign.NODS, "then nods")
	eq(keeper.doing, Keeper.Doing.STANDS, "and stays where he is")
	check(keepers.of_stop.values().filter(func(each: Keeper) -> bool: return each.show._sign >= 0).size() == 1, "nobody else does")


func test_paid_at_the_pump_he_waves() -> void:
	var stop := await come_to(&"gas_station")
	run.truck.gas = 40.0
	await stand(Vector3(0.7, 0.1, -1.7), stop)
	check(run.buy(stop, &"gas"), "bought")
	await steps(3)
	eq(keeper.show._sign, Keeper.Sign.WAVES, "from behind his window")
	await seconds(1.8)
	eq(keeper.show._sign, Keeper.Sign.NODS, "then nods")


func test_robbed_and_asked_to_sell_he_shakes_his_head() -> void:
	var stop := await come_to(&"stall")
	keepers.refused(stop, me)
	await steps(2)
	eq(keeper.show._sign, Keeper.Sign.REFUSES, "no")


func test_robbed_he_comes_out_of_every_shop_and_floors_the_thief() -> void:
	for kind: StringName in [&"gas_station", &"scrapyard", &"diner", &"stall"]:
		var stop := await come_to(kind)
		await stand(Vector3(-1.0, 0.1, 7.0), stop)
		rob(stop)
		var began := Engine.get_physics_frames()
		var hit := await until(func() -> bool: return me.down, 12.0)
		check(hit, "%s: he got me; he is at %s, %s" % [kind, here(stop), Keeper.Doing.keys()[keeper.doing]])
		print("    keepers: %s: floored after %.1f s" % [kind, (Engine.get_physics_frames() - began) / 120.0])
		check(not me.ghost and run.person("0").is_alive(), "knocked down, no more")
		check(await until(func() -> bool: return keeper.doing == Keeper.Doing.STANDS and not keeper.is_cross, 60.0), "%s: back at his post in the end: %s" % [kind, here(stop)])
		check(keeper.global_position.distance_to(keeper.post.origin) < 0.4, "%s: exactly there" % kind)
		await until(func() -> bool: return not me.down, 10.0)


func test_he_stops_at_the_edge_of_his_lot() -> void:
	var stop := await come_to(&"stall")
	rob(stop)
	var most := 0.0
	for i in 60:
		await stand(Vector3(-24.0, 0.3, 4.0), stop)
		await steps(24)
		most = maxf(most, -here(stop).x)
	check(most > 16.5 and most <= 18.0, "he comes as far as the edge: %.1f" % most)
	check(keeper.doing in [Keeper.Doing.SHAKES, Keeper.Doing.CHASES] and not me.down, "and shakes his broom: %s" % Keeper.Doing.keys()[keeper.doing])


func test_the_truck_leaves_and_he_gives_up() -> void:
	var stop := await come_to(&"stall")
	rob(stop)
	await seconds(1.5)
	eq(keeper.doing, Keeper.Doing.CHASES, "he is after me")
	place.put_rig(run.route.stops[stop].metres + 120.0)
	await seconds(1.0)
	check(not keeper.is_cross and keeper.doing in [Keeper.Doing.WALKS, Keeper.Doing.STANDS], "the truck is gone: home")


func test_a_rock_floors_him_and_he_gets_up_angrier() -> void:
	var stop := await come_to(&"stall")
	rob(stop)
	await until(func() -> bool: return here(stop).z > 0.0, 6.0)
	var rock := place.things.put_out(&"rock", Transform3D(Basis.IDENTITY, keeper.global_position + Vector3(0, 0.9, 1.4)), Vector3(0, 1.0, -13.0))
	check(rock != null, "a rock")
	await until(func() -> bool: return keeper.doing == Keeper.Doing.LIES, 1.0)
	eq(keeper.doing, Keeper.Doing.LIES, "he is floored; the rock is at %s" % (rock.middle() - keeper.global_position))
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.CHASES, 5.0), "and up again")
	check(keeper.mind.fury == 1 and keeper.mind.anger > 15.0, "angrier")


func test_shoved_he_staggers() -> void:
	var stop := await come_to(&"stall")
	await stand(Vector3(-0.6, 0.1, -3.0), stop)
	var was := keeper.global_position
	Hits.strike(keeper, Vector3(40, 0, 0), me)
	await seconds(0.6)
	check(keeper.global_position.distance_to(was) > 0.3, "pushed aside")
	check(keeper.doing != Keeper.Doing.LIES and not keeper.is_cross, "on his feet, and not angry")


func test_the_truck_knocks_him_over() -> void:
	var stop := await come_to(&"stall")
	rob(stop)
	await until(func() -> bool: return here(stop).z > 0.0, 6.0)
	var side := place.truck.global_basis.x
	place.truck.put_at(Transform3D(place.truck.global_basis, keeper.global_position - side * 0.6 - place.truck.global_basis.z * 4.5 + Vector3.UP * 0.05))
	place.truck.handbrake_on = false
	place.truck.set_off(place.truck.global_basis.z * 9.0)
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.LIES, 2.0), "down he goes")


func test_the_buyer_peers_at_the_cargo_and_steps_aside() -> void:
	var stop := await come_to(&"buyer")
	run.last_stop = stop - 1
	var told: Array[int] = []
	keepers.buyer_content.connect(func() -> void: told.append(1))
	check(await until(func() -> bool: return run.stage == Run.Stage.DELIVERED, 5.0), "delivered")
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.PEERS, 12.0), "he walks to it: %s" % here(stop))
	check(keeper.global_position.distance_to(place.cargo.global_position) < 3.0, "near the cargo: %.1f" % keeper.global_position.distance_to(place.cargo.global_position))
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.STANDS and here(stop).z > -1.0, 25.0), "then beside the photo: %s" % here(stop))
	eq(told.size(), 1, "and said so, once")
	near(here(stop).x, 5.5, "just beside the last of the crew, who stands at 4.07", 0.5)
