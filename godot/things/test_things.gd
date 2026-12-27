extends ThingsSuite
## What each kind of thing is like, thrown about.


func test_every_kind_lies_still_and_sleeps() -> void:
	var all: Array[Thing] = []
	var i := 0
	for kind: StringName in Content.ids(&"thing"):
		all.append(put(kind, Vector3(6.0 + (i % 5) * 1.3, 0.4, 14.0 - floorf(i / 5.0) * 1.3)))
		i += 1
	await seconds(6.0)
	for thing: Thing in all:
		check(is_instance_valid(thing) and thing.solid.sleeping, "%s sleeps" % thing.kind)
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
	var tyre := put(&"spare_tyre", Vector3(5, 0.45, 20))
	tyre.put_at(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(5, 0.42, 20)))
	tyre.fly(Vector3(0, 0, -4), Vector3(-10, 0, 0), null)
	var crate := put(&"crate", Vector3(7, 0.05, 20), Vector3(0, 0, -4))
	await seconds(3.0)
	check(tyre.global_position.z < 14.0, "the tyre rolls: %.1f m" % (20.0 - tyre.global_position.z))
	check(crate.global_position.z > 17.0, "the crate slides: %.1f m" % (20.0 - crate.global_position.z))


func test_cash_blows_away_at_speed() -> void:
	var cash := put(&"cash", Vector3(0, truck.deck_height + 0.1, -1.0), Vector3.ZERO, truck)
	await seconds(1.5)
	near(cash.contents.left, 100.0, "standing still it all stays")
	truck.handbrake_on = false
	truck.set_off(truck.global_basis.z * 15.0)
	await seconds(2.0)
	check(cash.contents.left < 95.0, "notes fly: %.0f left" % cash.contents.left)


func test_a_can_on_its_side_spills() -> void:
	var can := put(&"gas_can", Vector3(5, 0.1, 10))
	var other := put(&"gas_can", Vector3(7, 0.3, 10))
	other.put_at(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(7, 0.2, 10)))
	await seconds(2.0)
	near(can.contents.left, 20.0, "upright")
	check(other.contents.left < 19.6, "on its side: %.2f" % other.contents.left)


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
	hatch.takes = [&"meat"]
	hatch.position = Vector3(5, 0.8, 10)
	lab.add_child(hatch)
	var got: Array[StringName] = []
	hatch.filled.connect(func(thing: Thing, _by: Player) -> void: got.append(thing.kind))
	put(&"beer", Vector3(5, 0.8, 11), Vector3(0, 1, -4)).thrown_by = me
	put(&"meat", Vector3(5, 0.8, 11.2), Vector3(0, 1, -4)).thrown_by = me
	await seconds(1.0)
	eq(got, [&"meat"] as Array[StringName], "what went in")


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
