extends ThingsSuite
## Eating and drinking by hand, money picked up, and things thrown at things.


func test_a_jug_is_drunk_in_gulps_and_stays_in_his_hands() -> void:
	var jug := hold(me, &"water_jug")
	var gulps: Array[float] = []
	lab.things.used_up.connect(func(thing: Thing, by: Player) -> void: gulps.append(thing.def.food if by == me else -1.0))
	await seconds(0.4)
	await press("punch", Hands.TUNING.drink_seconds * 2.0 + 0.3)
	eq(gulps, [0.2, 0.2], "two gulps, each gives strength")
	near(jug.contents.left, 4.0, "four are left")
	for i in 4:
		lab.things.consume(jug, me)
	check(is_instance_valid(jug) and hands.main() != null and hands.main().thing == jug, "empty, he still has it")
	eq([gulps.size(), jug.work()], [6, ThingDef.Work.NOTHING], "six in all, and no more")
	await press("punch", 0.3)


func test_food_is_eaten_bite_by_bite_and_is_gone() -> void:
	for kind: StringName in [&"beans", &"sandwich", &"melon"]:
		var def := Content.find(&"thing", kind) as ThingDef
		var food := hold(me, kind)
		var bites: Array[int] = [0]
		var hears := func(_thing: Thing, _by: Player) -> void: bites[0] += 1
		lab.things.used_up.connect(hears)
		await seconds(0.4)
		await press("punch", Hands.TUNING.bites + 0.2)
		eq(bites[0], 1, "%s: one bite" % kind)
		check(is_instance_valid(food) and food.held_by == hands, "%s: the rest is in his hands" % kind)
		var whole := int(def.amount / def.gulp)
		for i in whole - 1:
			lab.things.consume(food, me)
		await steps(3)
		lab.things.used_up.disconnect(hears)
		eq(bites[0], whole, "%s: %d bites" % [kind, whole])
		check(not is_instance_valid(food) and hands.is_empty(), "%s: eaten up" % kind)
		check(def.food * whole >= 0.3 and def.food * whole <= 1.0, "%s gives back %.2f in all" % [kind, def.food * whole])


func test_beer_goes_down_in_one() -> void:
	var beer := hold(me, &"beer")
	var used: Array[Thing] = []
	lab.things.used_up.connect(func(thing: Thing, _by: Player) -> void: used.append(thing))
	lab.things.consume(beer, me)
	check(used == [beer] and beer.contents.is_empty() and beer.held_by == hands, "an empty bottle is left in his hand")


func test_cash_picked_up_is_money() -> void:
	var cash := put(&"cash", YARD + Vector3(0, 0.1, -0.7))
	var found: Array = []
	lab.things.cash_found.connect(func(amount: int, by: Player) -> void: found.append([amount, by]))
	await seconds(0.5)
	hands.perform(&"pick_up", cash)
	await steps(4)
	eq(found, [[(Content.find(&"thing", &"cash") as ThingDef).money, me]], "the crew has it")
	check(not is_instance_valid(cash) and hands.is_empty(), "and the roll is gone")


func test_a_thrown_rock_breaks_the_bottle_and_knocks_the_crate() -> void:
	var crate := put(&"crate", Vector3(5, 0.05, 10))
	await seconds(1.2)
	var top := crate.global_position.y + HoldPose.box(crate.solid).end.y
	var bottle := put(&"beer", Vector3(5, top + 0.02, 10))
	await seconds(1.0)
	var broke: Array = []
	lab.things.broke.connect(func(thing: Thing, by: Player) -> void: broke.append([thing.kind, by]))
	put(&"rock", Vector3(5, top + 0.1, 12.5), Vector3(0, 1.2, -13)).thrown_by = me
	await seconds(0.8)
	check([&"beer", me] in broke and not is_instance_valid(bottle), "the bottle on it breaks, and it was me: %s" % [broke])
	var was := crate.global_position
	put(&"rock", Vector3(5, 0.3, 12.5), Vector3(0, 1.0, -13))
	await seconds(1.0)
	check(crate.global_position.distance_to(was) > 0.05, "the crate is knocked %.2f m" % crate.global_position.distance_to(was))


func test_a_thrown_melon_splats() -> void:
	var melon := put(&"melon", Vector3(5, 1.2, 10), Vector3(0, -3, -10))
	var broke: Array[Thing] = []
	lab.things.broke.connect(func(thing: Thing, _by: Player) -> void: broke.append(thing))
	check(await until(func() -> bool: return broke.size() == 1, 1.5), "it bursts")
	await steps(5)
	check(not is_instance_valid(melon), "it is gone")
	check(not get_tree().current_scene.find_children("*", "ThingRemains", true, false).is_empty() or not lab.find_children("*", "ThingRemains", true, false).is_empty(), "and leaves a splat")
