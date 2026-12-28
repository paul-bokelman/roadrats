extends TestSuite
## The statue, the night and what the buyer pays.

const Stage := Run.Stage
const Loss := RunEnding.Loss


func test_ropes_hold_it_until_they_are_gone() -> void:
	var run := RunTestKit.on_road(1)
	var told := [0]
	run.statue_changed.connect(func() -> void: told[0] += 1)
	eq([run.statue.roped, run.statue.aboard, run.statue.is_loose()], [2, true, false], "roped at the start")
	check(run.statue_roped(1) and not run.statue_roped(1), "one worked loose, once")
	check(run.statue_roped(0) and run.statue.is_loose(), "loose")
	check(run.statue_roped(9), "tied again")
	eq(run.statue.roped, 4, "no more than fit")
	eq(told[0], 3, "told each time")


func test_it_falls_and_is_loaded_again() -> void:
	var run := RunTestKit.on_road(1)
	RunTestKit.jump(run, 500.0)
	check(run.statue_fell(), "off")
	eq([run.statue.aboard, run.statue.roped, run.statue.at], [false, 0, 500.0], "it lies where the truck was, without ropes")
	check(not run.statue_fell() and not run.statue_fell(500.5), "said again, nothing")
	check(run.statue_fell(520.0), "dragged along")
	eq(run.statue.at, 520.0, "there")
	check(not run.statue_roped(2), "no rope holds it on the ground")
	RunTestKit.jump(run, 1500.0)
	check(not run.is_over(), "leaving it behind loses nothing")
	check(run.statue_loaded() and not run.statue_loaded(), "back on, once")
	check(run.statue_roped(1), "and tied")


func test_no_delivery_without_the_statue() -> void:
	var run := RunTestKit.on_road(1)
	run.statue_fell(2900.0)
	RunTestKit.jump(run, 3000.0)
	eq([run.stage, run.last_stop], [Stage.STOP, 3], "at the buyer with nothing")
	run.statue_fell(2992.0)
	RunTestKit.jump(run, 3000.0)
	eq(run.stage, Stage.DELIVERED, "dragged to him is delivered")


func test_pieces_snap_off_and_ride_along() -> void:
	var run := RunTestKit.on_road(1)
	check(run.statue_broke(&"statue_head") and not run.statue_broke(&"statue_head"), "the head, once")
	check(not run.statue_broke(&"statue_nose"), "only what it has")
	check(not run.statue_carries([&"statue_arm_point"]), "a piece that is still on isn't carried")
	check(run.statue_carries([&"statue_head"]) and not run.statue_carries([&"statue_head"]), "on the rig, told once")
	eq(run.statue.pieces_along, [&"statue_head"] as Array[StringName], "along")
	check(run.statue_carries([]), "it fell off the rig")
	eq(run.statue.pieces_along, [] as Array[StringName], "no longer")


func test_the_buyer_pays_for_what_arrives() -> void:
	var run := RunTestKit.on_road(1)
	RunTestKit.wait(run, 249.0)
	run.found_cash(40)
	RunTestKit.jump(run, 2995.0)
	eq(_dollars(run), [400, 100, 100, 100, 150, 140], "body, three pieces, three quarters of the day left, the wad")
	eq(_said(run), ["Delivered", "Still on", "Still on", "Still on", "12:30 to spare", "$140"], "in words")
	eq([run.ending.total, run.ending.rank], [990, RunEnding.RANKS[3]], "total, rank")
	var poor := RunTestKit.on_road(1)
	poor.cash = 0
	for piece: StringName in [&"statue_arm_point", &"statue_arm_hip", &"statue_head"]:
		poor.statue_broke(piece)
	poor.statue_carries([&"statue_head"])
	RunTestKit.wait(poor, 899.0)
	RunTestKit.jump(poor, 2995.0)
	eq(_dollars(poor), [400, 0, 0, 50, 20, 0], "the body, a head in the back, the last light")
	eq(_said(poor).slice(1, 4), ["Left in the desert", "Left in the desert", "Brought along"], "in words")
	eq([poor.ending.total, poor.ending.rank], [470, RunEnding.RANKS[1]], "total, rank")


func test_found_cash_goes_on_the_wad() -> void:
	var run := RunTestKit.on_road(1)
	var heard: Array[int] = []
	run.cash_changed.connect(func(cash: int) -> void: heard.append(cash))
	check(run.found_cash(35) and not run.found_cash(0) and not run.found_cash(-5), "only real money")
	eq([run.cash, heard], [135, [135] as Array[int]], "cash, told")


func test_the_statue_gone_for_good_loses_the_run() -> void:
	var run := RunTestKit.on_road(1)
	RunTestKit.jump(run, 2520.0)
	check(run.statue_lost() and not run.statue_lost(), "once")
	eq([run.stage, run.ending.loss, run.statue.lost, run.ending.total, run.ending.rank], [Stage.FAILED, Loss.STATUE_LOST, true, 0, ""], "lost, nothing paid")
	eq(_said(run), ["The statue", "Gone for good", "Rickety bridge", "0:00"], "what the screen says")
	check(not run.statue_loaded() and not run.statue_roped(1) and not run.part_lost(&"hood") and not run.found_cash(5), "nothing happens after the end")


func test_at_nightfall_the_buyer_has_left() -> void:
	var run := RunTestKit.start(1)
	RunTestKit.wait(run, 1200.0)
	eq([run.stage, run.day()], [Stage.START, 0.0], "the day waits for the truck to set off")
	run.advance(0.1, 0.0, 100.0)
	var heard: Array[String] = []
	run.night_fell.connect(func() -> void: heard.append("night"))
	run.ended.connect(func(_ending: RunEnding) -> void: heard.append("ended"))
	RunTestKit.wait(run, 500.0)
	near(run.day(), 0.5, "half the day")
	RunTestKit.wait(run, 499.0)
	eq(run.stage, Stage.ROAD, "dusk")
	RunTestKit.wait(run, 2.0)
	eq([run.stage, run.ending.loss, heard], [Stage.FAILED, Loss.NIGHT, ["night", "ended"] as Array[String]], "night: lost, told in that order")
	eq(_said(run).slice(0, 2), ["The buyer", "He left at nightfall"], "what the screen says")


func _dollars(run: Run) -> Array:
	return run.ending.lines.map(func(line: RunEnding.Line) -> int: return line.dollars)


func _said(run: Run) -> Array:
	return run.ending.lines.map(func(line: RunEnding.Line) -> String: return line.value)
