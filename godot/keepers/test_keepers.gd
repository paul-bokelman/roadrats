extends KeeperSuite
## The keepers: calm, paid, robbed before their eyes and behind their backs, hit, at the edge of their lot, and the buyer.


func test_one_at_every_stop_but_the_start() -> void:
	eq(keepers.of_stop.size(), run.route.stops.size() - 1, "keepers")
	check(not keepers.of_stop.has(0), "none at the start")


func test_calm_he_looks_at_whoever_comes_and_talks() -> void:
	var stop := await come_to(&"stall")
	var said: Array[Keeper] = []
	keepers.mumbled.connect(func(who: Keeper, _angry: bool) -> void: said.append(who))
	await stand_before(2.2)
	await he_watches(true)
	await seconds(2.0)
	var to := me.global_position - keeper.global_position
	check(absf(angle_difference(keeper.yaw, atan2(-to.x, -to.z))) < 0.1, "he looks at me")
	eq(said.slice(0, 1), [keeper] as Array[Keeper], "and says something")
	check(keeper.global_position.distance_to(keeper.post.origin) < 0.1, "at his post")


func test_paid_he_points_and_nods() -> void:
	var stop := await come_to(&"gas_station")
	await stand_before(2.0)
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


func test_he_watches_and_then_turns_to_his_work_by_turns() -> void:
	var stop := await come_to(&"stall")
	await stand_before(2.2)
	var turned := 0
	var was := keeper.mind.sees(me)
	var began := Engine.get_physics_frames()
	for i in 14 * 4:
		await steps(30)
		if keeper.mind.sees(me) != was:
			was = not was
			turned += 1
	check(turned >= 2 and turned <= 8, "he saw me, then not, then again, in 14 s: %d turns" % turned)
	eq(keeper.doing, Keeper.Doing.STANDS, "and nothing came of it")
	print("    keepers: %d turns in %.0f s" % [turned, (Engine.get_physics_frames() - began) / 120.0])
	check(stop >= 0, "")


func test_taken_before_his_eyes_he_shouts_and_then_comes() -> void:
	var stop := await come_to(&"stall")
	await stand_before(2.2)
	await he_watches(true)
	check(keepers.saw(stop, me), "he sees me")
	await take(stop)
	eq(keeper.doing, Keeper.Doing.SHOUTS, "he shouts first")
	eq(keeper.show._sign, Keeper.Sign.POINTS, "and points at me")
	check(not keeper.is_cross, "the broom comes after")
	check(not keepers.sells(stop), "and he sells nothing any more")
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.CHASES and keeper.is_cross, 1.5), "then he comes")
	eq(keeper.mind.target, me, "after me")


func test_taken_behind_his_back_he_minds_when_he_sees_it_in_my_hands() -> void:
	var stop := await come_to(&"stall")
	await stand_before(2.2)
	await he_watches(false)
	check(not keepers.saw(stop, me), "he has his back to me")
	var beer := await take(stop)
	await seconds(1.0)
	check(keeper.doing == Keeper.Doing.STANDS and not keeper.is_cross and keepers.sells(stop), "he knows nothing: %s" % Keeper.Doing.keys()[keeper.doing])
	eq(keeper.mind.eyes.loot.keys(), [beer.get_instance_id()], "but it is his beer")
	keeper.mind._works = false
	keeper.mind._glance = 0.0
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.SHOUTS, 3.0), "he turns round, and there I stand with it")
	check(not keepers.sells(stop), "that was that")


func test_taken_behind_his_back_and_put_away_he_never_knows() -> void:
	var stop := await come_to(&"stall")
	await stand_before(2.2)
	await he_watches(false)
	var beer := await take(stop)
	place.things.take_away(beer)
	await he_watches(true)
	await seconds(1.0)
	check(not keeper.is_cross and keepers.sells(stop), "no beer, no thief")


func test_a_fist_floors_him_and_he_comes_for_whoever_it_was() -> void:
	var stop := await come_to(&"stall")
	await stand_before(1.6)
	Hits.strike(keeper, (keeper.global_position - me.global_position).normalized() * 62.0, me)
	await steps(3)
	eq(keeper.doing, Keeper.Doing.LIES, "down he goes")
	check(not keepers.sells(stop) and run.is_angry(stop), "and sells nothing any more, as the rules know")
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.CHASES and keeper.is_cross, 5.0), "up again, with the broom")
	eq([keeper.mind.target, keeper.mind.fury], [me, 1], "after me, and angrier")


func test_a_bottle_thrown_at_him_angers_him() -> void:
	var stop := await come_to(&"stall")
	await stand_before(4.0)
	var way := (keeper.global_position - me.global_position).normalized()
	var beer := place.things.put_out(&"beer", Transform3D(Basis.IDENTITY, keeper.global_position + Vector3.UP * 1.25 - way * 0.95), way * 12.0 + Vector3.UP * 0.5)
	beer.thrown_by = me
	var minds := await until(func() -> bool: return keeper.doing in [Keeper.Doing.SHOUTS, Keeper.Doing.LIES], 1.0)
	check(minds, "it hits him, and he minds: %s, the bottle is at %s" % [Keeper.Doing.keys()[keeper.doing], (beer.middle() - keeper.global_position) if is_instance_valid(beer) else Vector3.INF])
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.CHASES, 5.0), "then he comes")
	eq(keeper.mind.target, me, "after me")
	check(not keepers.sells(stop), "and he sells nothing any more")


func test_his_things_broken_or_carried_off_anger_him() -> void:
	var stop := await come_to(&"stall")
	await stand_before(3.0)
	await he_watches(true)
	var cone := place.things.put_out(&"traffic_cone", Transform3D(Basis.IDENTITY, me.global_position + Vector3(0.6, 0.3, 0.0)))
	keeper.mind.eyes.his[cone.get_instance_id()] = cone.global_position
	Hands.of(me).perform(&"pick_up", cone)
	await seconds(0.6)
	check(not keeper.is_cross and keeper.doing == Keeper.Doing.STANDS, "to pick it up is nothing")
	keeper.mind.eyes.his[cone.get_instance_id()] = cone.global_position + Vector3(0.0, 0.0, 30.0)
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.SHOUTS, 1.0), "to walk off with it is")
	eq(keeper.mind.target, me, "he saw who")
	var other := await come_to(&"diner")
	await stand_before(3.0)
	var bottle := place.things.put_out(&"beer", Transform3D(Basis.IDENTITY, me.global_position + Vector3(0.6, 0.3, 0.0)))
	keeper.mind.eyes.his[bottle.get_instance_id()] = bottle.global_position
	await he_watches(false)
	place.things.broke.emit(bottle, me)
	check(keeper.doing == Keeper.Doing.SHOUTS and not keepers.sells(other), "what breaks he hears, looking or not")
	check(stop != other, "")


func test_his_pump_blown_up_he_is_furious_for_as_long_as_we_stay() -> void:
	var stop := await come_to(&"gas_station")
	await stand(Vector3(-1.0, 0.1, 7.0), stop)
	place.stops[stop].pump_blew.emit(place.stops[stop].global_position)
	check(keeper.mind.furious and not keepers.sells(stop), "furious")
	var hit := await until(func() -> bool: return me.down, 14.0)
	check(hit, "he got me: %s" % here(stop))
	await until(func() -> bool: return not me.down, 10.0)
	await seconds(3.0)
	check(keeper.mind.anger >= Keeper.TUNING.angry_for - 0.1 and keeper.is_cross, "and it doesn't pass: %.1f" % keeper.mind.anger)


func test_robbed_and_asked_to_sell_he_shakes_his_head() -> void:
	var stop := await come_to(&"stall")
	keepers.refused(stop, me)
	await steps(2)
	eq(keeper.show._sign, Keeper.Sign.REFUSES, "no")


func test_angry_he_comes_out_of_every_shop_and_floors_whoever_it_was() -> void:
	for kind: StringName in [&"gas_station", &"scrapyard", &"diner", &"stall"]:
		if stop_of(kind) < 0:
			continue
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
	await seconds(1.8)
	eq(keeper.doing, Keeper.Doing.CHASES, "he is after me")
	place.put_rig(run.route.stops[stop].metres + 120.0)
	await seconds(1.0)
	check(not keeper.is_cross and keeper.doing in [Keeper.Doing.WALKS, Keeper.Doing.STANDS], "the truck is gone: home")


func test_a_rock_floors_him_and_he_gets_up_angrier() -> void:
	var stop := await come_to(&"stall")
	rob(stop)
	await until(func() -> bool: return here(stop).z > 0.0, 6.0)
	var rock := place.things.put_out(&"rock", Transform3D(Basis.IDENTITY, keeper.global_position + Vector3(0, 0.9, 1.0)), Vector3(0, 1.0, -13.0) + keeper.velocity)     # (he runs: it goes along with him)
	check(rock != null, "a rock")
	await until(func() -> bool: return keeper.doing == Keeper.Doing.LIES, 1.0)
	eq(keeper.doing, Keeper.Doing.LIES, "he is floored; the rock is at %s" % (rock.middle() - keeper.global_position))
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.CHASES, 5.0), "and up again")
	check(keeper.mind.fury == 1 and keeper.mind.anger > 15.0, "angrier")


func test_shoved_he_staggers() -> void:
	await come_to(&"stall")
	await stand_before(1.6)
	var was := keeper.global_position
	Hits.strike(keeper, Vector3(40, 0, 0), me)
	await seconds(0.6)
	check(keeper.global_position.distance_to(was) > 0.3, "pushed aside")
	check(keeper.doing != Keeper.Doing.LIES and not keeper.is_cross, "on his feet, and not angry")


func test_the_truck_knocks_him_over_and_he_minds() -> void:
	var stop := await come_to(&"stall")
	var ground := place.stops[stop].global_transform          # (before the stop, where nothing stands)
	await stand(Vector3(12.0, 0.1, 10.0), stop)
	keeper.global_position = ground * Vector3(2.0, 0.1, 10.0)
	place.truck.put_at(Transform3D(ground.basis * Basis(Vector3.UP, PI * 0.5), ground * Vector3(-4.5, 0.05, 10.0)))
	place.trailer.put_behind(place.truck)
	place.truck.handbrake_on = false
	place.truck.set_off(place.truck.global_basis.z * 9.0)
	var down := await until(func() -> bool: return keeper.doing == Keeper.Doing.LIES, 2.0)
	check(down, "down he goes: the truck does %.1f m/s, %s from him" % [place.truck.velocity.length(), place.truck.global_transform.affine_inverse() * keeper.global_position])
	check(not keepers.sells(stop), "and sells nothing any more")


func test_the_buyer_peers_at_the_cargo_and_steps_aside() -> void:
	var stop := await come_to(&"buyer")
	run.last_stop = stop - 1
	var told: Array[int] = []
	keepers.buyer_content.connect(func() -> void: told.append(1))
	check(await until(func() -> bool: return run.stage == Run.Stage.DELIVERED, 5.0), "delivered")
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.PEERS, 12.0), "he walks to it: %s" % here(stop))
	var cargo := place.cargo.global_position
	check(Vector2(keeper.global_position.x - cargo.x, keeper.global_position.z - cargo.z).length() < 3.0, "near the cargo: %s from it" % (keeper.global_position - cargo))
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.STANDS and here(stop).z > -1.0, 25.0), "then beside the photo: %s" % here(stop))
	eq(told.size(), 1, "and said so, once")
	near(here(stop).x, 5.5, "just beside the last of the crew, who stands at 4.07", 0.5)


## A shop's window is no wall to his eyes: glass and wire are bodies in the group see_through.
func test_he_sees_through_a_pane_and_not_through_a_wall() -> void:
	var stop := await come_to(&"stall")
	await stand_before(3.0)
	check(await until(func() -> bool: return keepers.saw(stop, me), 12.0), "he looks my way")
	var pane := StaticBody3D.new()
	pane.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 4.0, 0.06)
	shape.shape = box
	pane.add_child(shape)
	pane.add_to_group(Kit.SEE_THROUGH)
	add_child(pane)
	pane.global_transform = keeper.post * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -1.5))
	await steps(3)
	check(keepers.saw(stop, me), "through a pane he sees me still")
	pane.remove_from_group(Kit.SEE_THROUGH)
	check(not keepers.saw(stop, me), "through a wall he does not")
	pane.queue_free()


func test_the_bell_on_his_counter_turns_him_round() -> void:
	var stop := await come_to(&"stall")
	await stand_before(2.0)
	he_watches(false)
	await seconds(1.5)
	check(not keepers.saw(stop, me), "his back is turned")
	place.stops[stop].bell_rang.emit(keeper.global_position)
	check(await until(func() -> bool: return keepers.saw(stop, me), 3.0), "the bell brings him round")

