extends TripSuite
## A run joined up, seam by seam, in the real desert of one seed.


func test_the_start_stands() -> void:
	eq(run.route.stops.size(), 6, "stops")
	eq(run.route.stops[0].metres, 0.0, "the rules begin at the start")
	eq(run.route.events.size(), 3, "events")
	await seconds(3.0)
	eq(run.stage, Run.Stage.START, "nobody has left")
	check(place.cargo.ride == place.trailer, "the cargo is on the trailer")
	check(place.trailer.truck == place.truck, "which is hitched")
	check(not place.truck.is_tipped() and place.truck.velocity.length() < 0.05, "and it stands still")
	check(me.global_position.distance_to(place.truck.global_position) < 10.0, "he is beside it: %.1f m" % me.global_position.distance_to(place.truck.global_position))
	check(absf(me.global_position.y - place.stops[0].global_position.y) < 0.2, "on the ground")
	eq(run.truck.damage, 0.0, "nothing has knocked it")
	eq(run.crew.size(), 1, "crew")


func test_getting_in_and_driving_off_begins_it() -> void:
	(place.truck.seats._seats[0] as Seat).door.use(me)
	await steps(4)
	check(me.seat != null, "he sits")
	wants.move = Vector2(0, -1)
	await seconds(2.0)
	check(place.truck.forward_speed() > 3.0, "it goes: %.1f" % place.truck.forward_speed())
	check(place.engine.load_now > 0.3, "the engine works: %.2f" % place.engine.load_now)
	check(run.truck.gas < 100.0 and run.truck.heat > 0.0, "gas and heat")


func test_an_empty_tank_stops_it_and_people_push_it() -> void:
	await rig_to(1)
	place.put_rig(300.0)
	place.truck.handbrake_on = false
	run.truck.gas = 0.0
	var controls := TruckControls.new()
	controls.go = 1.0
	place.truck.script_controls = controls
	await seconds(1.5)
	check(absf(place.truck.forward_speed()) < 0.4, "the pedal does nothing: %.2f" % place.truck.forward_speed())
	place.truck.script_controls = null
	place.truck.handbrake_on = true
	var behind := place.trailer.global_transform * Vector3(0.0, 0.3, -2.75)
	me.put_at(Transform3D(Basis.IDENTITY, behind))
	me.yaw = place.trailer.global_rotation.y + PI
	wants.move = Vector2(0, -1)
	var from := place.truck.global_position
	await seconds(6.0)
	eq(place.push.strength, 1, "one pushes")
	var moved := place.truck.global_position.distance_to(from)
	check(moved > 2.0 and moved < 8.0, "and it moves: %.1f m in 6 s" % moved)
	wants.move = Vector2.ZERO
	await seconds(2.0)
	eq(place.push.strength, 0, "he stops")
	check(place.truck.velocity.length() < 0.1, "and so does it")


func test_a_can_and_water_go_in_at_the_hood() -> void:
	await rig_to(1)
	run.truck.gas = 10.0
	run.truck.heat = 1.0
	run.truck.boiled = true
	var cash := run.cash
	await use(goods(1, &"can"))
	eq(place.hands.item(me), &"can", "he has it")
	eq(run.cash, cash - run.price(&"can"), "paid")
	var hood := place.hood._use
	eq(hood.prompt, "Pour in the gas", "what he may do")
	await use(hood)
	near(run.truck.gas, 60.0, "in the tank", 0.5)
	eq(place.hands.item(me), &"", "used up")
	await use(goods(1, GoodsSpot.WATER))
	eq(place.hands.item(me), &"water", "water is free")
	await use(hood)
	check(run.truck.engine_runs(), "cool enough")


func test_paying_stealing_and_no_more_than_there_is() -> void:
	await rig_to(1)
	run.truck.gas = 50.0
	await use(goods(1, &"gas"))
	near(run.truck.gas, 60.0, "one unit from the pump", 0.5)
	var cash := run.cash
	var meat := goods(1, &"meat")
	await use(meat, true)
	eq(run.cash, cash, "stolen")
	check(run.is_angry(1), "and the keeper knows")
	check(goods(1, &"meat") != meat, "it is gone from the shelf")
	await use(goods(1, &"can"))
	eq(place.hands.item(me), &"meat", "his hands are full")
	eq(run.cash, cash, "so nothing is paid")


func test_the_button_itself_buys() -> void:
	await rig_to(1)
	await use(goods(1, GoodsSpot.WATER))
	place.hands.take(me)
	var meat := goods(1, &"meat")
	var at := place.shops.goods_of(meat).global_position
	var front := -place.stops[1].global_basis.z        # (the shop's side of it)
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(at.x, place.stops[1].global_position.y + 0.1, at.z) + front * 0.95))
	await seconds(0.3)
	var to := at + Vector3.UP * 0.05 - me.eyes()
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await steps(3)
	check(place.uses.looked_at != null and place.shops.goods_of(place.uses.looked_at).item == &"meat", "he looks at it: %s of %s" % [me.local.reach.hit, me.local.reach.hit.get_parent() if me.local.reach.hit != null else null])
	wants.use = true
	await steps(3)
	eq(place.hands.item(me), &"meat", "and has it")


func test_dead_until_the_next_stop() -> void:
	run.advance(0.1, 0.0, 300.0)
	place.put_rig(300.0)
	await seconds(0.5)
	place.people.kill(me)
	await seconds(0.2)
	check(not me.look.visible, "nobody sees him")
	check(me.global_position.distance_to(place.truck.global_position) < 9.0, "he floats by the truck")
	run.join("1")                                   # (somebody is alive, so it isn't over at once)
	await rig_to(1)
	check(await until(func() -> bool: return run.person("0").is_alive(), 2.0), "back at the next stop")
	await seconds(0.5)
	check(me.look.visible, "seen again")
	check(me.global_position.distance_to(place.stops[1].global_position) < 16.0, "in the stop: %.1f m" % me.global_position.distance_to(place.stops[1].global_position))
	check(me.global_position.y > place.stops[1].global_position.y - 0.3, "on the ground")


func test_everybody_dead_is_another_go() -> void:
	place.people.kill(me)
	await seconds(0.3)
	check(not run.person("0").is_alive(), "dead")
	check(await until(func() -> bool: return run.person("0").is_alive(), 12.0), "and back")
	await seconds(1.0)
	check(me.global_position.distance_to(place.truck.global_position) < 6.0, "beside the truck")


func test_left_behind_and_down() -> void:
	me.put_at(Transform3D(Basis.IDENTITY, place.stops[0].global_transform * Vector3(-3.0, 0.1, 9.0)))
	place.people.knock_down(me, 2.0)
	await steps(4)
	eq(run.person("0").state, RunPerson.State.DOWN, "down")
	check(me.down, "on his back")
	place.put_rig(400.0)
	check(await until(func() -> bool: return run.person("0").is_left, 1.0), "left behind")
	await rig_to(1)
	check(await until(func() -> bool: return not run.person("0").is_left, 1.0), "he turns up at the next stop")
	await seconds(0.3)
	check(me.global_position.distance_to(place.stops[1].global_position) < 16.0, "really")


func test_the_cage_holds_comes_loose_and_is_put_back() -> void:
	place.put_rig(300.0)
	place.truck.handbrake_on = true
	await seconds(1.0)
	var cage := place.cargo
	check(cage.is_held() and cage.ride == place.trailer and place.tiger.inside, "strapped down, the tiger in it")
	while run.undo_strap():
		pass
	eq(run.tiger.straps, 0, "all undone")
	check(not cage.is_held(), "loose")
	cage.put_at(Transform3D(Basis.IDENTITY, place.trailer.global_transform * Vector3(2.6, 0.6, 0.0)))
	await seconds(2.0)
	eq(run.tiger.cage, RunTiger.Cage.OFF, "it lies on the road")
	cage.handled.emit(&"heave", me)
	await seconds(2.0)
	eq(run.tiger.cage, RunTiger.Cage.ABOARD, "back on")
	cage.handled.emit(&"strap", me)
	check(cage.is_held(), "and a strap holds it")


func test_meat_is_thrown_taken_and_eaten() -> void:
	place.put_rig(300.0)
	place.truck.handbrake_on = true
	await seconds(0.5)
	place.hands.give(me, &"meat")
	me.put_at(Transform3D(Basis.IDENTITY, place.trailer.global_transform * Vector3(4.0, 0.3, 0.0)))
	await seconds(0.3)
	me.yaw = place.trailer.global_rotation.y + PI * 0.5 + PI
	me.pitch = -0.6
	await steps(3)
	check(place.load_.throws(), "he would throw it")
	wants.use = true
	await seconds(1.5)
	eq([place.hands.item(me), Meat.all.size()], [&"", 1], "thrown")
	ask(Meat.all[0].get_node("Use") as Interactable)
	await seconds(0.2)
	eq([place.hands.item(me), Meat.all.size()], [&"meat", 0], "picked up")
	run.tiger.hunger = 0.6
	place.cargo.set_hatch(true)
	me.put_on(place.trailer, Transform3D(Basis.IDENTITY, place.trailer.global_transform.affine_inverse() * (place.cargo.global_transform * Vector3(0.0, 1.25, 0.39))))
	await seconds(0.3)
	place.load_._cargo.throw_meat(place.cargo.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.3, 0.39)), Vector3.DOWN)
	check(await until(func() -> bool: return run.tiger.hunger < 0.3, 4.0), "through the hatch, and eaten: %.2f" % run.tiger.hunger)


func test_it_kills_and_only_whom_the_rules_let_it() -> void:
	check(place.tiger.hunts.call(me) as bool, "alive: prey")
	place.tiger.knock.call(me, 2.0, Vector3.RIGHT)
	await steps(3)
	eq(run.person("0").state, RunPerson.State.DOWN, "swiped, and the rules know")
	place.tiger.killed.emit(me)
	eq(run.person("0").state, RunPerson.State.DEAD, "killed")
	check(not (place.tiger.hunts.call(me) as bool), "a ghost isn't")


func test_a_crash_hurts_it() -> void:
	place.put_rig(300.0)
	await seconds(1.0)
	eq(run.truck.damage, 0.0, "whole")
	place.truck.handbrake_on = false
	_set_off(12.0)
	await seconds(0.5)
	eq(run.truck.damage, 0.0, "setting off isn't a crash")
	_set_off(0.0)
	await seconds(0.5)
	check(run.truck.damage > 0.05, "a wall is: %.2f" % run.truck.damage)


## The trailer with it: alone, the one would jerk the other.
func _set_off(speed: float) -> void:
	place.truck.set_off(place.truck.global_basis.z * speed)
	place.trailer.set_off(place.trailer.global_basis.z * speed)


func test_delivered_then_again() -> void:
	await rig_to(5)
	check(await until(func() -> bool: return run.is_over(), 3.0), "it is over once it stands there")
	check(run.ending != null and run.ending.is_delivered(), "delivered")
	check(await until(func() -> bool: return place.ending.board != null, 3.0), "the board")
	check(UiScreen.any_open(), "is open")
	App.drive_again()
	check(App.game.here != place and App.run != run and App.run.stage == Run.Stage.START, "and off again")


func test_the_truck_in_the_ravine_is_the_end() -> void:
	var ravine := place.way.road.slot(&"ravine")
	var rim := ravine.place.origin + ravine.place.basis.x * 12.0
	place.desert.prepare_solid(rim)
	place.truck.seats.empty(me)
	place.truck.put_at(Transform3D(Basis.IDENTITY, rim + Vector3.DOWN * 5.0))
	place.trailer.put_behind(place.truck)
	check(await until(func() -> bool: return run.is_over(), 8.0), "over")
	eq(run.stage, Run.Stage.FAILED, "lost")


func test_what_is_sent_makes_the_same_run() -> void:
	run.advance(0.1, 0.5, 200.0)
	run.steal(1, &"meat")
	var copy := Run.start(place.way.route(), [], 1, RunTuning.standard())
	check(copy.apply_data(bytes_to_var(var_to_bytes(run.to_data()))), "it arrives")
	eq(copy.to_data(), run.to_data(), "the same")
