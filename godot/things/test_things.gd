extends ThingsSuite
## What each kind of thing is like, thrown about.


func test_every_kind_lies_still_and_sleeps() -> void:
	var all: Array[Thing] = []
	var i := 0
	var long := 0
	for kind: StringName in Content.ids(&"thing"):
		if kind in [&"plank", &"plank_half"]:           # (longer than the rows are apart: a row of their own)
			all.append(put(kind, Vector3(16.0, 0.12, 14.0 - long * 1.2)))
			long += 1
			continue
		all.append(put(kind, Vector3(6.0 + (i % 5) * 1.3, 0.12, 14.0 - floorf(i / 5.0) * 1.3)))
		i += 1
	await seconds(6.0)
	for thing: Thing in all:
		check(is_instance_valid(thing) and thing.is_resting(), "%s sleeps" % thing.kind)
		check(not thing.is_physics_processing() and not thing.is_processing(), "%s costs nothing" % thing.kind)
		check(thing.global_position.y > -0.05 and thing.global_position.y < 0.45, "%s lies on the ground: %.2f" % [thing.kind, thing.global_position.y])


func test_a_bottle_breaks_and_leaves_its_neck() -> void:
	var bottle := put(&"beer", Vector3(5, 1.2, 10), Vector3(0, -4, -9))
	var broke: Array[Thing] = []
	lab.things.broke.connect(func(thing: Thing, _by: Player) -> void: broke.append(thing))
	check(await until(func() -> bool: return broke.size() == 1, 1.0), "it breaks")
	await seconds(0.3)
	check(not is_instance_valid(bottle), "it is gone")
	check(Thing.all.any(func(thing: Thing) -> bool: return thing.kind == &"bottle_neck"), "its neck is there")


func test_put_down_gently_nothing_breaks() -> void:
	for kind: StringName in [&"beer", &"crate"]:
		var thing := put(kind, Vector3(5, 0.7, 10))
		await seconds(1.5)
		check(is_instance_valid(thing), "%s is whole" % kind)


func test_a_tyre_rolls_a_crate_does_not() -> void:
	var tyre := put(&"spare_tyre", Vector3(5, 0.55, 20))
	tyre.put_at(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(5, 0.51, 20)))
	tyre.fly(Vector3(0, 0, -4), Vector3(-10, 0, 0), null)
	var crate := put(&"crate", Vector3(7, 0.05, 20), Vector3(0, 0, -4))
	await seconds(3.0)
	check(tyre.global_position.z < 14.0, "the tyre rolls: %.1f m" % (20.0 - tyre.global_position.z))
	check(crate.global_position.z > 17.0, "the crate slides: %.1f m" % (20.0 - crate.global_position.z))


func test_a_can_on_its_side_keeps_what_is_in_it_until_its_cap_is_off() -> void:
	var can := put(&"gas_can", Vector3(7, 0.3, 10))
	can.put_at(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(7, 0.2, 10)))
	await seconds(2.0)
	near(can.contents.left, 20.0, "full, with its cap on, it keeps it")
	check(not can.contents.running, "and nothing runs")
	check(await until(can.is_resting, 3.0), "so it sleeps")
	can.contents.take(1.0)                # (poured from: its cap is off)
	can.stir()
	await seconds(2.0)
	check(can.contents.running and can.contents.left < 18.6, "poured from and on its side, it runs out: %.2f" % can.contents.left)


func test_the_cooler_keeps_what_is_in_it() -> void:
	var cooler := put(&"cooler", Vector3(5, 0.05, 10))
	cooler.lid.turn(true)
	await seconds(0.5)
	var beer := put(&"beer", Vector3(5, 0.15, 10))
	await seconds(0.8)
	cooler.lid.turn(false)
	check(not beer.visible, "shut in")
	cooler.put_at(Transform3D(Basis(Vector3.UP, 1.0), Vector3(8, 0.05, 10)))
	await seconds(0.3)
	cooler.lid.turn(true)
	await seconds(0.5)
	check(beer.visible and beer.global_position.distance_to(cooler.global_position) < 0.5, "and out again, where the cooler is")


func test_things_ride_and_slide_when_it_brakes() -> void:
	var bale := put(&"hay_bale", Vector3(0, truck.deck_height + 0.02, -2.4), Vector3.ZERO, truck)
	var does := TruckControls.new()
	truck.script_controls = does
	truck.handbrake_on = false
	does.go = 0.5
	await seconds(6.0)
	check(bale.ride == truck, "it rides")
	var was := bale.in_frame().origin.z
	does.go = -1.0
	await seconds(1.5)
	check(bale.ride == truck, "still aboard")
	print("    things: a bale slides %.2f m under full brakes" % (bale.in_frame().origin.z - was))


func test_a_socket_takes_what_fits_and_nothing_else() -> void:
	var hatch := Socket.new()
	hatch.name = "Hatch"
	hatch.takes = [&"rope"]
	hatch.position = Vector3(5, 0.8, 10)
	lab.add_child(hatch)
	var got: Array[StringName] = []
	hatch.filled.connect(func(thing: Thing, _by: Player) -> void: got.append(thing.kind))
	put(&"beer", Vector3(5, 0.8, 11), Vector3(0, 1, -4)).thrown_by = me
	put(&"rope", Vector3(5, 0.8, 11.2), Vector3(0, 1, -4)).thrown_by = me
	await seconds(1.0)
	eq(got, [&"rope"] as Array[StringName], "what went in")


func test_a_kept_spare_sits_in_its_bracket() -> void:
	var bracket := Socket.new()
	bracket.name = "Bracket"
	bracket.takes = [&"rope"]
	bracket.keeps = true
	bracket.position = Vector3(0, truck.deck_height + 0.4, 1.0)
	truck.add_child(bracket)
	var rope := put(&"rope", Vector3(5, 0.5, 10))
	bracket.fill(rope, me)
	truck.handbrake_on = false
	truck.set_off(truck.global_basis.z * 10.0)
	await seconds(1.0)
	check(rope.in_frame().origin.distance_to(bracket.position) < 0.01 and rope.ride == truck, "it goes with the truck")
	rope.leave_socket()
	check(bracket.kept == null and not rope.solid.freeze, "and comes out")


func test_he_kicks_what_is_small() -> void:
	var beer := put(&"beer", YARD + Vector3(0, 0.02, -1.0))
	var crate := put(&"crate", YARD + Vector3(1.5, 0.02, -1.0))
	await seconds(1.5)
	wants.move = Vector2(0, -1)
	wants.run = true
	await seconds(0.6)
	check(is_instance_valid(beer), "the bottle is whole")
	check(not is_instance_valid(beer) or YARD.z - beer.global_position.z > 1.6, "the bottle goes along: %.2f" % (YARD.z - beer.global_position.z if is_instance_valid(beer) else 0.0))
	near(crate.global_position.z, YARD.z - 1.0, "what he doesn't meet stays", 0.05)


func test_what_is_hit_wakes_up() -> void:
	var crate := put(&"crate", YARD + Vector3(2, 0.02, 0))
	await seconds(3.0)
	check(not crate.is_physics_processing(), "asleep")
	put(&"hay_bale", YARD + Vector3(2, 0.2, 2), Vector3(0, 0, -7))
	await seconds(1.5)
	check(crate.global_position.z < YARD.z - 0.2, "and shoved: %.2f" % (YARD.z - crate.global_position.z))
	near(crate.global_position.distance_to(crate.solid.global_position), 0.0, "it is where its body is", 0.05)


func test_what_falls_on_him_hits_him() -> void:
	put(&"crate", YARD + Vector3(0, 6.0, 0))
	check(await until(func() -> bool: return me.down, 2.0), "a crate from above")


func test_sixty_asleep_cost_nothing() -> void:
	var all: Array[Thing] = []
	for i in 60:
		all.append(put([&"crate", &"rock", &"hay_bale"][i % 3] as StringName, Vector3(6 + (i % 10) * 1.3, 0.1, 30 - floorf(i / 10.0) * 1.3)))
	await seconds(4.0)
	eq(all.filter(func(thing: Thing) -> bool: return thing.is_physics_processing() or thing.is_processing()).size(), 0, "still awake")


func _of(kind: StringName) -> Array[Thing]:
	return Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == kind and not thing.is_queued_for_deletion())


func test_the_jar_shows_how_full_it_is() -> void:
	var jar := put(&"fun_pills", Vector3(5, 0.02, 10))
	var seen := func() -> Array: return ["pills_full", "pills_half", "pills_low", "lid"].filter(func(part: String) -> bool: return (jar.look.find_child(part, true, false) as Node3D).visible)
	eq(seen.call(), ["pills_full", "lid"], "full, its lid on")
	jar.contents.take(1.0)
	eq(seen.call(), ["pills_full"], "one out: the lid is off")
	jar.contents.left = 6.0
	eq(seen.call(), ["pills_half"], "half")
	jar.contents.left = 0.0
	eq(seen.call(), [], "empty")


func test_a_jar_on_its_side_spills_only_when_it_is_open() -> void:
	var lies := Basis(Vector3.RIGHT, PI * 0.5)
	var shut := put(&"fun_pills", Vector3(5, 0.1, 10))
	var open := put(&"fun_pills", Vector3(8, 0.1, 10))
	open.contents.take(1.0)
	shut.put_at(Transform3D(lies, Vector3(5, 0.06, 10)))
	open.put_at(Transform3D(lies, Vector3(8, 0.06, 10)))
	await seconds(4.0)
	eq(shut.contents.left, 12.0, "shut")
	eq(open.contents.left, 0.0, "open")
	eq(_of(&"pills").size(), 11, "they lie about")
	for pill: Thing in _of(&"pills"):
		check(pill.global_position.y > -0.03 and pill.global_position.y < 0.1, "on the ground: %.3f" % pill.global_position.y)


func test_a_jar_that_breaks_scatters_them() -> void:
	put(&"fun_pills", Vector3(5, 1.2, 10), Vector3(0, -6, -10))
	check(await until(func() -> bool: return _of(&"fun_pills").is_empty(), 1.0), "it breaks")
	await seconds(2.0)
	eq(_of(&"pills").size(), 12, "all twelve")


func test_pills_do_not_all_look_the_same() -> void:
	var looks := {}
	for i in 24:
		var pill := put(&"pills", Vector3(5 + i * 0.1, 0.02, 10))
		looks[pill.look.get_child(0).scene_file_path if pill.look.get_child_count() > 0 else ""] = true
	check(looks.size() > 4 and not looks.has(""), "%d kinds" % looks.size())


func test_loose_pills_blow_along_the_truck_but_not_out_of_the_jar() -> void:
	var pill := put(&"pills", Vector3(0, truck.deck_height + 0.02, -3.0), Vector3.ZERO, truck)
	var jar := put(&"fun_pills", Vector3(0.3, truck.deck_height + 0.02, -1.0), Vector3.ZERO, truck)
	await seconds(1.0)
	truck.handbrake_on = false
	truck.set_off(truck.global_basis.z * 18.0)
	await seconds(3.0)
	check(pill.ride != truck or pill.in_frame().origin.z < -3.3, "the wind takes it: off, or back against the tailgate (%.2f)" % pill.in_frame().origin.z)
	check(jar.ride == truck and jar.contents.left == 12.0, "the jar stays")


func test_the_jar_stays_on_the_dash_when_it_brakes() -> void:
	var at := spot("spot_pills")
	var jar := lab.things.put_out(&"fun_pills", at.translated(Vector3.UP * 0.01), Vector3.ZERO, truck)
	var does := TruckControls.new()
	truck.script_controls = does
	truck.handbrake_on = false
	does.go = 1.0
	await seconds(4.0)
	does.steer = 0.6
	await seconds(1.0)
	does.steer = 0.0
	does.go = -1.0
	await seconds(1.5)
	var off := jar.in_frame().origin.distance_to(at.origin)
	print("    things: the jar slid %.2f m on the dash" % off)
	check(off < 0.12 and jar.in_frame().basis.y.y > 0.9, "it stands where it stood: %.2f m" % off)


func test_an_egg_breaks_and_a_dropped_crate_of_them_spills() -> void:
	put(&"egg", Vector3(5, 1.0, 10))
	var crate := put(&"egg_crate", Vector3(8, 0.1, 10))
	crate.put_at(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(8, 0.3, 10)))
	await seconds(3.0)
	check(_of(&"egg").size() <= 4, "the first is broken")
	eq(crate.contents.left, 0.0, "and the crate is empty")


func test_an_empty_bottle_looks_empty_and_leaves_shards() -> void:
	var beer := put(&"beer", Vector3(5, 0.02, 10))
	await seconds(0.5)
	var bottles := beer.look.get_children()
	eq(beer.title(), "Beer", "full")
	beer.contents.left = 0.0
	eq(beer.title(), "Empty bottle", "and drunk")
	check(not (bottles[0] as Node3D).visible and (bottles[-1] as Node3D).visible, "the other bottle")
	lab.things.break_up(beer)
	await steps(3)
	var left := get_tree().current_scene.find_children("*", "ThingRemains", false, false)
	eq(left.size(), 1, "shards")
	if left.size() == 1:
		near((left[0] as Node3D).global_position.y, 0.0, "on the ground", 0.03)


func test_pills_out_of_a_broken_jar_lie_close_by() -> void:
	var jar := put(&"fun_pills", Vector3(5, 0.05, 10))
	await seconds(0.3)
	lab.things.break_up(jar)
	await seconds(3.0)
	var far := 0.0
	for pill: Thing in _of(&"pills"):
		far = maxf(far, Vector2(pill.global_position.x - 5.0, pill.global_position.z - 10.0).length())
	eq(_of(&"pills").size(), 12, "all twelve")
	check(far < 2.0, "within two metres: %.2f" % far)
	print("    things: the farthest pill lies %.2f m from the jar" % far)


func test_a_tyre_sent_rolling_comes_to_rest() -> void:
	var tyre := put(&"spare_tyre", Vector3(6, 0.1, 0))
	await steps(5)
	tyre.put_at(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(6.0, 0.55, 0)))
	tyre.fly(Vector3(0, 0, -12), Vector3(-24, 0, 0), null)
	var from := tyre.global_position
	var time := 0.0
	while not tyre.solid.sleeping and time < 25.0:
		await seconds(0.5)
		time += 0.5
	var far := tyre.global_position.distance_to(from)
	print("    things: a tyre sent off at 12 m/s rolls %.0f m in %.0f s" % [far, time])
	check(tyre.solid.sleeping and far > 8.0 and far < 80.0, "it rolls %.0f m and lies still" % far)


func test_what_is_round_does_not_creep_on_for_ever() -> void:
	var all: Array[Thing] = []
	for i in 3:
		var kind := [&"lantern", &"bottle_neck", &"beer"][i] as StringName
		var thing := put(kind, Vector3(6.0 + i, 0.1, 10))
		thing.put_at(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(6.0 + i, 0.1, 10)))
		thing.fly(Vector3(1.0, 0, 0), Vector3(0, 0, -8), null)
		all.append(thing)
	await seconds(12.0)
	for thing: Thing in all:
		check(thing.is_resting(), "%s lies still, not %.2f m/s" % [thing.kind, thing.solid.linear_velocity.length()])


func test_what_lies_in_the_cab_stays_in_it() -> void:
	var does := TruckControls.new()
	truck.script_controls = does
	var small: Array[Thing] = []
	for kind: StringName in [&"beer", &"rock", &"pills", &"cash"]:
		small.append(put(kind, Vector3(-0.45 + 0.3 * small.size(), 0.85, 2.0), Vector3.ZERO, truck))
	await seconds(0.5)
	for turn: float in [1.0, -1.0]:
		does.go = 1.0
		does.steer = turn * 0.6
		await seconds(2.5)
		does.go = -1.0
		does.steer = 0.0
		await seconds(2.0)
	for thing: Thing in small:
		check(is_instance_valid(thing) and thing.ride == truck, "%s is still in it" % (thing.def.title if is_instance_valid(thing) else "something broken"))
