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
	check(place.truck.load > 0.3, "the engine works: %.2f" % place.truck.load)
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
	var behind := place.trailer.global_transform * Vector3(0.0, 0.3, -2.75)
	me.put_at(Transform3D(Basis.IDENTITY, behind))
	me.yaw = place.trailer.global_rotation.y + PI
	wants.move = Vector2(0, -1)
	var from := place.truck.global_position
	await seconds(6.0)
	eq(place.truck.push.strength, 1, "one pushes")
	var moved := place.truck.global_position.distance_to(from)
	check(moved > 2.0 and moved < 8.0, "and it moves: %.1f m in 6 s" % moved)
	wants.move = Vector2.ZERO
	place.truck.handbrake_on = true
	await seconds(2.0)
	eq(place.truck.push.strength, 0, "he stops")
	check(place.truck.velocity.length() < 0.1, "and so does it")


func test_a_can_and_water_go_in() -> void:
	await rig_to(1)
	run.truck.gas = 10.0
	run.truck.heat = 1.0
	run.truck.boiled = true
	var cash := run.cash
	await use(goods(1, &"can"))
	eq(held(), [&"gas_can"], "he has it")
	eq(run.cash, cash - run.price(&"can"), "paid")
	await _pour(place.hood.filler, 9.5)
	near(run.truck.gas, 60.0, "a whole can in the tank", 1.0)
	empty_hands()
	var jug := Thing.all.filter(func(each: Thing) -> bool: return each.kind == &"water_jug")
	eq(jug.size(), 1, "a jug stands at the barrel")
	check((jug[0] as Thing).global_position.y > place.stops[1].global_position.y - 0.1, "on the ground")
	(jug[0] as Thing).contents.left = 0.0
	me.put_at(Transform3D(Basis.IDENTITY, (jug[0] as Thing).global_position + Vector3(0.6, 0.1, 0.0)))
	await steps(3)
	Hands.of(me).perform(&"pick_up", jug[0] as Node)
	eq(held(), [&"water_jug"], "he takes it")
	await use(place.shops._offers_water[1])
	eq((jug[0] as Thing).contents.left, 10.0, "filled")
	await _pour(place.hood.radiator, 8.0)
	check(run.truck.engine_runs() and run.truck.heat < 0.45, "cool enough: %.2f" % run.truck.heat)


## He stands before it, looks at it and holds the button.
func _pour(into: Socket, time: float) -> void:
	var out := into.global_position - place.truck.global_position
	out.y = 0.0
	var side := place.truck.global_basis.x * signf(out.dot(place.truck.global_basis.x)) if absf(into.position.x) > 0.5 else place.truck.global_basis.z
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(into.global_position.x, place.truck.global_position.y + 0.1, into.global_position.z) + side * 1.1))
	await seconds(0.3)
	_look_at(into.global_position)
	await steps(20)
	wants.punch_held = true
	await seconds(time)
	wants.punch_held = false
	await steps(3)


func _look_at(at: Vector3) -> void:
	var to := at - me.eyes()
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())


func test_paying_stealing_and_no_more_than_there_is() -> void:
	await rig_to(1)
	run.truck.gas = 50.0
	await use(goods(1, &"gas"))
	near(run.truck.gas, 60.0, "one unit from the pump", 0.5)
	await use(goods(1, &"beer"))
	await use(goods(1, &"beer"))
	var cash := run.cash
	eq(held().size(), 2, "one in each")
	await use(goods(1, &"can"))
	eq(run.cash, cash, "his hands are full, so nothing is paid")
	empty_hands()
	var meat := goods(1, &"meat")
	await use(meat, true)
	eq(run.cash, cash, "stolen")
	check(run.is_angry(1), "and the keeper knows")
	check(goods(1, &"meat") != meat, "it is gone from the shelf")
	eq(held(), [&"meat"], "in his hand")
	empty_hands()
	await use(goods(1, &"can"))
	eq(run.cash, cash, "he sells nothing now")
	eq(held(), [], "not a thing")


func test_food_beer_and_pills_reach_the_rules() -> void:
	await rig_to(1)
	place.things.used_up.emit(give(&"beer"), me)
	eq(run.person("0").beers, 1, "drunk")
	empty_hands()
	place.things.used_up.emit(give(&"pills"), me)
	check(run.person("0").pill != &"", "swallowed")
	await seconds(0.5)
	await rig_to(3)
	await use(goods(3, &"food"))
	eq(run.person("0").beers, 0, "a plate sobers him up")


func test_the_button_itself_buys() -> void:
	await rig_to(1)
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
	eq(held(), [&"meat"], "and has it")


func test_dead_until_the_next_stop() -> void:
	run.advance(0.1, 0.0, 300.0)
	place.put_rig(300.0)
	await seconds(0.5)
	place.people.kill(me)
	await seconds(0.2)
	check(me.ghost, "a ghost")
	check(me.global_position.distance_to(place.truck.global_position) < 9.0, "he floats by the truck")
	run.join("1")                                   # (somebody is alive, so it isn't over at once)
	await rig_to(1)
	check(await until(func() -> bool: return run.person("0").is_alive(), 2.0), "back at the next stop")
	await seconds(0.5)
	check(not me.ghost, "with a body")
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


func test_meat_through_the_hatch() -> void:
	place.put_rig(300.0)
	place.truck.handbrake_on = true
	await seconds(0.5)
	run.tiger.hunger = 0.65
	give(&"meat")
	eq(held(), [&"meat"], "he has some")
	check(not place.load_.hatch.fits(Hands.of(me).main().thing), "the hatch is shut")
	place.cargo.set_hatch(true)
	await seconds(0.2)
	place.load_.hatch.fill(Hands.of(me).main().thing, me)
	await seconds(0.1)
	eq(held(), [], "in it goes")
	check(await until(func() -> bool: return run.tiger.hunger < 0.3, 4.0), "and is eaten: %.2f" % run.tiger.hunger)
	check(await until(func() -> bool: return not Thing.all.any(func(each: Thing) -> bool: return each.kind == &"meat"), 15.0), "all of it")


func test_the_tiger_put_elsewhere_is_out() -> void:
	place.put_rig(300.0)
	place.truck.handbrake_on = true
	await seconds(0.5)
	place.tiger.change_cage(false)
	place.tiger.put_at(place.trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(6.0, 0.3, 0.0)))
	await seconds(0.3)
	check(not run.tiger.in_cage and not run.tiger.door_open, "the rules know, and the door is still shut")
	eq(run.tiger.mood(), RunTiger.Mood.OUT, "it rampages")
	place.tiger.put_in_cage()
	await seconds(0.3)
	check(run.tiger.in_cage, "and back")


func test_it_kills_and_only_whom_the_rules_let_it() -> void:
	check(place.tiger.hunts.call(me) as bool, "alive: prey")
	place.tiger.knock.call(me, 2.0, Vector3.RIGHT)
	await steps(3)
	check(me.down, "swiped")
	check(await until(func() -> bool: return run.person("0").state == RunPerson.State.DOWN, 1.0), "and the rules know")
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
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(8.0, 6.0, 1.0)
	wall.add_child(shape)
	place.add_child(wall)
	wall.global_transform = place.truck.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 8.0))
	_set_off(12.0)
	await seconds(1.5)
	check(run.truck.damage > 0.05, "a wall is: %.2f" % run.truck.damage)


## The trailer with it: alone, the one would jerk the other.
func _set_off(speed: float) -> void:
	place.truck.set_off(place.truck.global_basis.z * speed)
	place.trailer.set_off(place.trailer.global_basis.z * speed)


func test_delivered_then_again() -> void:
	await rig_to(5)
	check(await until(func() -> bool: return run.is_over(), 3.0), "it is over once it stands there")
	check(run.ending != null and run.ending.is_delivered(), "delivered")
	check(await until(func() -> bool: return place.ending.board != null, 13.0), "the board, once the buyer has looked at the tiger")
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


func test_a_hard_crash_tears_a_strap() -> void:
	place.put_rig(300.0)
	await seconds(0.5)
	place.trailer.crashed.emit(3.0)
	eq(run.tiger.straps, 2, "a bump doesn't")
	place.trailer.crashed.emit(9.0)
	place.truck.crashed.emit(9.0)
	eq(run.tiger.straps, 1, "one, for the truck and the trailer together")
	check(place.cargo.is_held(), "the other one holds")


func test_a_crew_that_was_all_dead_finds_the_tiger_caged() -> void:
	place.put_rig(300.0)
	place.truck.handbrake_on = true
	await seconds(0.5)
	run.set_latch(false)
	run.open_door()
	run.move_tiger(false)
	place.people.kill(me)
	check(not run.tiger.in_cage, "it is out")
	check(await until(func() -> bool: return run.person("0").is_alive(), 12.0), "he is back")
	check(run.tiger.in_cage and run.tiger.latched and place.tiger.inside, "and it is shut in")


func test_water_without_a_jug_sobers() -> void:
	await rig_to(1)
	empty_hands()
	run.drink_beer("0")
	run.drink_beer("0")
	place.shops._draw_water(me)
	eq(run.person("0").beers, 1, "one beer less")


func test_a_friend_isnt_called_what_was_looked_at_before() -> void:
	var prompt := TripPrompt.new(place)
	prompt._use(goods(1, &"meat"), false)
	check(prompt.title != "" and prompt.worth > 0, "goods have a name and a price")
	me.pitch = 1.4
	prompt.look(me)
	check(prompt.names == null and prompt.title == "" and prompt.worth == 0, "nothing of it is left")


## The whole of it on the real road: up the climb with no strap on, stop, back up, heave, tie down, and on to the buyer.
func test_a_loose_cage_slides_off_on_the_climb_and_the_run_goes_on() -> void:
	var road := place.way.road
	var from := 60.0
	while not (road.kind_at(from) == RoadStretch.Kind.CLIMB and road.at(from + 10.0).origin.y - road.at(from).origin.y > 0.8):
		from += 10.0
	place.put_rig(place.way.metres(road.at(from).origin))
	await seconds(0.5)
	while run.undo_strap():
		pass
	var driver := RoadDriver.new()
	add_child(driver)
	driver.setup(place.truck, place.trailer, road, from)
	check(await until(func() -> bool: return run.tiger.cage == RunTiger.Cage.OFF, 25.0), "it slides off by itself")
	check(place.hud.hud._notice._words.text.begins_with("The cage slid off!"), "the crew is told")
	print("    off after %.0f m, at %.1f m/s" % [road.nearest(place.truck.global_position) - from, place.truck.forward_speed()])
	driver.queue_free()
	var controls := TruckControls.new()
	controls.handbrake = true
	place.truck.script_controls = controls
	await until(func() -> bool: return place.truck.velocity.length() < 0.3, 8.0)
	controls.handbrake = place.cargo.can_heave()
	controls.go = 0.0 if place.cargo.can_heave() else -0.6
	check(await until(place.cargo.can_heave, 20.0), "near enough again: %.1f m" % place.cargo.global_position.distance_to(place.trailer.global_position))
	controls.go = 0.0
	controls.handbrake = true
	place.cargo.handled.emit(&"heave", me, -1)
	check(await until(func() -> bool: return run.tiger.cage == RunTiger.Cage.ABOARD, 4.0), "heaved back on")
	await seconds(2.0)
	place.cargo.handled.emit(&"strap", me, 0)
	place.cargo.handled.emit(&"strap", me, 1)
	eq(run.tiger.straps, 2, "tied down")
	await rig_to(5)
	check(await until(func() -> bool: return run.stage == Run.Stage.DELIVERED, 3.0), "and delivered")
	check(run.tiger.in_cage and place.cargo.ride == place.trailer, "with the tiger on the trailer")


func test_the_mute_key_switches_the_microphone_and_the_screen_says_so() -> void:
	await steps(2)                      # (the greeting comes first)
	_mute_key()
	await steps(TripHud.LOOKS_EVERY + 1)
	check(Net.voice.muted, "off")
	eq(place.hud.hud._notice._words.text, "Your microphone is off.", "it is said")
	place.hud._since = TripHeld.SHOWS + 1.0
	await steps(TripHud.LOOKS_EVERY + 1)
	check(_muted_sign(), "and stays in the corner")
	_mute_key()
	await steps(TripHud.LOOKS_EVERY + 1)
	check(not Net.voice.muted and not _muted_sign(), "on again")


func _muted_sign() -> bool:
	var keys := place.hud.hud._carry.get_node("%Keys") as UiKeyList
	return keys.lines.any(func(line: UiKeyLine) -> bool: return line.action == &"mute_mic")


func _mute_key() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KeyBindings.code_of(&"mute_mic").to_int() as Key
		key.pressed = down
		get_viewport().push_input(key)


func test_the_screen_says_where_to_and_what_the_buttons_do() -> void:
	eq(TripHud._where_to(run)[0], "Next: Last Drop", "the first stop")
	(place.truck.seats._seats[0] as Seat).door.use(me)
	await steps(10)
	var says := func() -> Array: return TripHeld.lines(place, me, 0.0).map(func(line: UiKeyLine) -> String: return line.words)
	check("Drive" in says.call() and "Get out" in says.call(), "at the wheel: %s" % [says.call()])
	place.truck.seats.empty(me)
	await steps(4)
	give(&"beer")
	eq(says.call(), ["Drink", "Put down"], "with a beer")
	eq(TripHeld.lines(place, me, 60.0).size(), 0, "not for ever")
	run.tiger.cage = RunTiger.Cage.OFF
	eq(TripHud._where_to(run)[0], "Go back for the cage", "before any stop")
	run.tiger.cage = RunTiger.Cage.ABOARD
	run.truck.metres = run.route.buyer().metres - 5.0
	eq(TripHud._where_to(run)[0], "Stop here: the buyer", "there")
	run.truck.metres = run.route.buyer().metres - 500.0
	eq(TripHud._where_to(run)[0], "The buyer", "the last leg")
	place.people.kill(me)
	eq(says.call(), ["Back in a moment"], "dead, alone")
