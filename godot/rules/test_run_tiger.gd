extends TestSuite
## Hunger, the cage, and what friends do to it.

const Mood := RunTiger.Mood


func test_hunger_goes_through_its_moods() -> void:
	var run := RunTestKit.on_road(1)
	var moods: Array[RunTiger.Mood] = []
	run.mood_changed.connect(func(mood: RunTiger.Mood) -> void: moods.append(mood))
	RunTestKit.wait(run, 39.0)
	eq(run.tiger.mood(), Mood.CALM, "calm")
	RunTestKit.wait(run, 62.0)
	eq(moods, [Mood.RESTLESS, Mood.ANGRY, Mood.OUT] as Array[RunTiger.Mood], "growls, shakes, breaks out")
	check(run.tiger.door_open and not run.tiger.latched, "the door is open")
	near(run.tiger.damage, 0.4, "and the worse for it")


func test_meat_keeps_it_calm() -> void:
	var run := RunTestKit.on_road(1)
	RunTestKit.wait(run, 75.0)
	check(run.throw_meat(), "fed")
	near(run.tiger.hunger, 0.25, "hunger")
	eq(run.tiger.mood(), Mood.CALM, "mood")


func test_meat_lures_it_back_and_then_the_door_must_be_shut() -> void:
	var run := RunTestKit.on_road(1)
	RunTestKit.wait(run, 101.0)
	check(run.shut_door() and not run.throw_meat(), "it can't get in through a shut door")
	check(run.open_door() and run.throw_meat(), "lured")
	check(run.tiger.in_cage, "in")
	RunTestKit.wait(run, 11.0)
	check(not run.tiger.in_cage, "it has eaten, and nobody shut the door")
	check(run.throw_meat() and run.shut_door() and run.set_latch(true), "again, and shut")
	RunTestKit.wait(run, 11.0)
	check(run.tiger.in_cage, "it stays")


func test_friends_can_let_it_out() -> void:
	var run := RunTestKit.on_road(1)
	check(not run.open_door() and not run.shut_door(), "latched, and shut")
	check(run.set_latch(false) and not run.set_latch(false) and run.open_door() and not run.open_door(), "undone")
	check(not run.set_latch(true), "an open door doesn't latch")
	RunTestKit.wait(run, 3.0)
	check(run.tiger.in_cage, "it takes a moment to notice")
	RunTestKit.wait(run, 1.5)
	eq(run.tiger.mood(), Mood.OUT, "even a calm one walks out")


func test_a_door_without_its_latch_holds_only_a_calm_tiger() -> void:
	var run := RunTestKit.on_road(1)
	run.set_latch(false)
	RunTestKit.wait(run, 69.0)
	check(run.tiger.in_cage, "restless")
	RunTestKit.wait(run, 1.5)
	check(not run.tiger.in_cage, "angry")


func test_a_battered_cage_breaks_sooner() -> void:
	var run := RunTestKit.on_road(1)
	check(not run.hit_cage(2.0) and run.hit_cage(12.0), "only a real knock counts")
	near(run.tiger.damage, 1.0, "damage")
	near(run.tiger.breaks_at(), 0.8, "hunger")
	RunTestKit.wait(run, 81.0)
	eq(run.tiger.mood(), Mood.OUT, "out")


func test_shaking_undoes_the_straps() -> void:
	var run := RunTestKit.on_road(1)
	RunTestKit.wait(run, 76.0)
	eq(run.tiger.straps, 1, "one")
	check(run.fasten_strap() and not run.fasten_strap(), "done up again")
	RunTestKit.wait(run, 11.0)
	eq(run.tiger.straps, 0, "both")
	check(not run.undo_strap(), "none left")


func test_a_cage_on_the_road() -> void:
	var run := RunTestKit.on_road(1)
	check(not run.load_cage(), "it is aboard")
	check(run.drop_cage(110.0) and not run.drop_cage(110.0), "off")
	eq([run.tiger.straps, run.tiger.cage], [0, RunTiger.Cage.OFF], "straps, cage")
	check(not run.fasten_strap() and run.throw_meat(), "it can be fed there, not strapped")
	run.set_latch(false)
	run.open_door()
	RunTestKit.wait(run, 11.0)
	check(not run.tiger.in_cage and not run.throw_meat(), "out: the cage must be on the truck to lure it")
	RunTestKit.jump(run, 900.0)
	check(not run.is_over(), "leaving an empty cage behind loses nothing")
	check(run.load_cage() and run.throw_meat() and run.fasten_strap(), "all as before")
	run.tiger.in_cage = false
	check(run.cage_in_ravine() and not run.cage_in_ravine(), "gone for good")
	check(not run.throw_meat() and not run.load_cage() and not run.drop_cage(1.0) and not run.shut_door() and not run.hit_cage(20.0), "nothing to be done with it")


func test_it_can_be_put_elsewhere_without_the_door() -> void:
	var run := RunTestKit.on_road(1)
	check(not run.move_tiger(true), "it is in there already")
	check(run.move_tiger(false) and not run.tiger.in_cage and not run.tiger.door_open, "out, and the door still shut")
	check(run.move_tiger(true) and run.tiger.in_cage, "and back in")


func test_a_hard_blow_tears_one_strap() -> void:
	var run := RunTestKit.on_road(1)
	var before := run.tiger.hunger
	check(not run.jolt_cage(5.0), "a bump tears none")
	check(run.jolt_cage(8.0) and not run.jolt_cage(8.0), "a crash tears one, however many blows it is")
	eq(run.tiger.straps, 1, "one left")
	near(run.tiger.hunger, before + 0.1, "and it is angrier")
	RunTestKit.wait(run, 4.0)
	check(run.hit_cage(3.0), "cattle run into it")
	eq(run.tiger.straps, 0, "the other one")
	run.tiger.hunger = 0.75
	run.drop_cage(110.0)
	near(run.tiger.hunger, 0.75, "one that is angry already doesn't break out for it")
