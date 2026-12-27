extends TestSuite
## Copies for the other machines.


func test_a_copy_is_exact() -> void:
	var run := _busy_run()
	var data := run.to_data()
	eq(bytes_to_var(var_to_bytes(data)), data, "plain values, as they travel")
	var copy := Run.from_data(bytes_to_var(var_to_bytes(data)), RunTestKit.tuning())
	eq(copy.to_data(), data, "read back")
	run.advance(0.7, 0.8, 1300.0)
	copy.advance(0.7, 0.8, 1300.0)
	run.swallow_pill("b")
	copy.swallow_pill("b")
	eq(copy.to_data(), run.to_data(), "and it would go on the same")
	copy.stolen[1] = 99
	copy.person("a").beers = 0
	check(run.stolen[1] != 99 and run.person("a").beers != 0, "changing the copy leaves the original alone")


func test_an_ending_travels() -> void:
	var lost := RunTestKit.on_road(2)
	lost.truck_in_ravine()
	eq(Run.from_data(lost.to_data(), RunTestKit.tuning()).to_data(), lost.to_data(), "failed")
	var done := RunTestKit.on_road(2)
	RunTestKit.jump(done, 3000.0)
	eq(Run.from_data(done.to_data(), RunTestKit.tuning()).ending.to_data(), done.ending.to_data(), "delivered")


func test_bad_data_changes_nothing() -> void:
	var run := _busy_run()
	var good := run.to_data()
	var bad: Array = [null, [], {}, "run"]
	for change: Array in [["stage", 9], ["stage", 3], ["now", "late"], ["now", NAN], ["cash", -1], ["cash", 1.5], ["last_stop", 4],
			["stolen", [1]], ["crew", [{}]], ["crew", null], ["truck", {}], ["tiger", null], ["route", []], ["route", [3]], ["seed", null]]:
		var data := good.duplicate(true)
		data[change[0]] = change[1]
		bad.append(data)
	for data: Variant in bad:
		check(not run.apply_data(data), "refused: %s" % str(data).left(80))
	eq(run.to_data(), good, "the run")


func test_a_copy_gives_the_same_signals() -> void:
	var host := RunTestKit.on_road(2)
	var copy := Run.from_data(host.to_data(), RunTestKit.tuning())
	var on_host := _listen(host)
	var on_copy := _listen(copy)
	host.changed.connect(func() -> void: copy.apply_data(host.to_data()))
	host.set_latch(false)
	host.drink_beer("a")
	host.die("b")
	host.buy(1, &"meat")
	host.steal(1, &"meat")
	host.advance(36.0, 1.0, 150.0)
	RunTestKit.jump(host, 1000.0)
	RunTestKit.wait(host, 10.0)
	host.truck_in_ravine()
	eq(on_copy, on_host, "the same, in the same order")
	for name: String in ["stage", "stop", "truck", "mood", "cage", "cash", "keeper", "person", "turned_up", "ended"]:
		check(name in on_host, "%s was told" % name)
	eq(on_host.count("ended"), 1, "ended once")


func test_what_only_creeps_is_told_now_and_then() -> void:
	var run := RunTestKit.on_road(1)
	var count := [0]
	run.changed.connect(func() -> void: count[0] += 1)
	RunTestKit.wait(run, 10.0)
	check(count[0] >= 15 and count[0] <= 21, "about twice a second: %d in ten" % count[0])


func _listen(run: Run) -> Array[String]:
	var heard: Array[String] = []
	run.stage_changed.connect(func(_stage: Run.Stage) -> void: heard.append("stage"))
	run.stop_reached.connect(func(_stop: int) -> void: heard.append("stop"))
	run.truck_changed.connect(func() -> void: heard.append("truck"))
	run.mood_changed.connect(func(_mood: RunTiger.Mood) -> void: heard.append("mood"))
	run.cage_changed.connect(func() -> void: heard.append("cage"))
	run.cash_changed.connect(func(_cash: int) -> void: heard.append("cash"))
	run.keeper_angered.connect(func(_stop: int) -> void: heard.append("keeper"))
	run.person_changed.connect(func(_who: String) -> void: heard.append("person"))
	run.turned_up.connect(func(_who: String) -> void: heard.append("turned_up"))
	run.ended.connect(func(_ending: RunEnding) -> void: heard.append("ended"))
	return heard


## Something of everything, with crooked numbers.
func _busy_run() -> Run:
	var run := RunTestKit.on_road(4)
	run.advance(12.3, 0.77, 991.7)
	run.drink_beer("a")
	run.swallow_pill("a")
	run.die("b")
	run.knock_down("c", 3.3)
	run.leave("d")
	run.steal(1, &"meat")
	run.buy(1, &"beer")
	run.hit_truck(17.7)
	run.hit_cage(3.1)
	run.drop_cage(1000.1)
	run.advance(0.3, 0.4, 1093.3, {"a": 950.0})
	return run
