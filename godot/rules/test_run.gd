extends TestSuite
## The way, the crew, money and the ends of a run. The truck and the tiger: test_run_truck.gd, test_run_tiger.gd.

const Stage := Run.Stage
const State := RunPerson.State


func test_a_run_starts_at_the_start_stop() -> void:
	var run := RunTestKit.start(3)
	eq([run.stage, run.cash, run.crew.size(), run.last_stop, run.stop_here()], [Stage.START, 100, 3, 0, 0], "stage, cash, crew, stops")
	RunTestKit.wait(run, 30.0)
	eq([run.stage, run.road_seconds(), run.tiger.hunger], [Stage.START, 0.0, 0.0], "nothing presses before setting off")
	run.advance(0.1, 0.5, 50.0)
	eq(run.stage, Stage.ROAD, "set off")
	RunTestKit.wait(run, 10.0)
	near(run.road_seconds(), 10.0, "the clock runs from there")


func test_stops_come_and_go() -> void:
	var run := RunTestKit.on_road(1)
	var reached: Array[int] = []
	run.stop_reached.connect(func(stop: int) -> void: reached.append(stop))
	RunTestKit.jump(run, 995.0)
	eq([run.stage, run.last_stop], [Stage.STOP, 1], "at the diner")
	RunTestKit.jump(run, 1100.0)
	eq([run.stage, run.last_stop], [Stage.ROAD, 1], "and off again")
	RunTestKit.jump(run, 1000.0)
	eq(run.stage, Stage.STOP, "going back is allowed")
	RunTestKit.jump(run, 2100.0)
	eq([run.stage, run.last_stop, reached], [Stage.ROAD, 2, [1, 2] as Array[int]], "driving past one counts; each once")


func test_a_blow_only_floors_for_a_while() -> void:
	var run := RunTestKit.on_road(1)
	check(run.knock_down("a", 3.0), "down")
	check(not run.knock_down("a", 1.0), "a smaller blow changes nothing")
	check(run.knock_down("a", 4.0), "a longer one does")
	check(not run.person("a").can_act() and not run.drink_beer("a"), "he can do nothing")
	RunTestKit.wait(run, 3.5)
	eq(run.person("a").state, State.DOWN, "still down")
	RunTestKit.wait(run, 1.0)
	eq(run.person("a").state, State.UP, "up")
	check(not run.knock_down("z", 3.0) and not run.knock_down("a", 0.0), "nobody, nothing")


func test_the_dead_are_back_at_the_next_stop() -> void:
	var run := RunTestKit.on_road(2)
	RunTestKit.jump(run, 1000.0)
	var arrived: Array[String] = []
	run.turned_up.connect(func(who: String) -> void: arrived.append(who))
	run.drink_beer("b")
	check(run.die("b") and not run.die("b") and not run.knock_down("b", 1.0), "dead, once")
	eq(run.person("b").beers, 0, "a ghost is sober")
	RunTestKit.wait(run, 20.0)
	RunTestKit.jump(run, 1100.0)
	RunTestKit.jump(run, 1000.0)
	eq(run.person("b").state, State.DEAD, "not at a stop they had already reached")
	RunTestKit.jump(run, 2000.0)
	eq([run.person("b").state, arrived], [State.UP, ["b"] as Array[String]], "back at the next")


func test_left_behind_until_fetched_or_the_next_stop() -> void:
	var run := RunTestKit.on_road(2)
	run.advance(0.1, 0.0, 250.0, {"b": 120.0})
	check(run.person("b").is_left and not run.person("a").is_left, "left behind")
	run.advance(0.1, 0.0, 170.0, {"b": 120.0})
	check(run.person("b").is_left, "not fetched yet")
	run.advance(0.1, 0.0, 130.0, {"b": 120.0})
	check(not run.person("b").is_left, "fetched")
	eq(run.person("b").turned_up, 0, "and nobody moved him")
	run.advance(0.1, 0.0, 1000.0, {"b": 120.0})
	check(not run.person("b").is_left, "they got to the stop without him")
	eq(run.person("b").turned_up, 1, "so he turns up there")


func test_a_crew_dead_to_the_last_man_gets_another_go() -> void:
	var run := RunTestKit.on_road(2)
	run.die("a")
	RunTestKit.wait(run, 10.0)
	run.die("b")
	RunTestKit.wait(run, 4.5)
	eq(run.person("a").state, State.DEAD, "not at once")
	RunTestKit.wait(run, 1.0)
	eq([run.person("a").state, run.person("b").state, run.stage], [State.UP, State.UP, Stage.ROAD], "both are back, on the road")


func test_players_come_and_go_with_their_own_record() -> void:
	var run := RunTestKit.on_road(3)
	run.die("b")
	check(run.leave("b") and not run.leave("b") and not run.leave("z"), "gone, once")
	check(not run.die("b"), "nothing happens to the absent")
	check(run.join("d") and run.person("d").turned_up == 1, "somebody new turns up")
	check(run.join("b") and not run.join("b"), "back, once")
	eq([run.person("b").state, run.crew.size()], [State.DEAD, 4], "to his own record: leaving is no way out")
	check(not run.join("e"), "a fifth doesn't fit")
	run.leave("a")
	check(run.join("e"), "until somebody goes")


func test_when_only_ghosts_stay_they_are_brought_back() -> void:
	var run := RunTestKit.on_road(2)
	run.die("b")
	run.leave("a")
	RunTestKit.wait(run, 6.0)
	eq(run.person("b").state, State.UP, "b")


func test_buying() -> void:
	var run := RunTestKit.on_road(1)
	check(run.buy(1, &"meat"), "on foot, wherever the truck is")
	eq(run.cash, 90, "paid")
	check(not run.buy(2, &"meat") and not run.buy(1, &"can") and not run.buy(9, &"meat") and not run.buy(-1, &"meat"), "only what is sold there")
	run.cash = 9
	check(not run.buy(1, &"meat"), "a dollar short")
	eq(run.cash, 9, "nothing was taken")


func test_the_pump_and_the_mechanic_need_the_truck() -> void:
	var run := RunTestKit.on_road(1)
	run.truck.gas = 85.0
	run.hit_truck(25.0)
	check(not run.buy(2, &"gas") and not run.buy(2, &"repair") and not run.steal(2, &"gas"), "it isn't there")
	RunTestKit.jump(run, 2000.0)
	check(run.buy(2, &"gas") and run.buy(2, &"gas") and not run.buy(2, &"gas"), "until the tank is full")
	near(run.truck.gas, 100.0, "gas")
	check(run.buy(2, &"repair") and run.buy(2, &"repair") and not run.buy(2, &"repair"), "until it is whole")
	eq([run.cash, run.truck.damage], [30, 0.0], "cash, damage")


func test_stealing_angers_that_keeper() -> void:
	var run := RunTestKit.on_road(1)
	RunTestKit.jump(run, 2000.0)
	var angry: Array[int] = []
	run.keeper_angered.connect(func(stop: int) -> void: angry.append(stop))
	run.hit_truck(20.0)
	check(run.steal(1, &"meat") and not run.steal(1, &"can"), "only what is there")
	check(not run.steal(2, &"repair"), "nobody mends for nothing")
	run.truck.gas = 50.0
	check(run.steal(2, &"gas"), "gas")
	eq([run.cash, run.stolen, angry], [100, [0, 10, 5, 0] as Array[int], [1, 2] as Array[int]], "cash, stolen, angry")
	check(run.is_angry(1) and not run.is_angry(0), "each for himself")


func test_beer_stacks_and_wears_off() -> void:
	var run := RunTestKit.on_road(1)
	var who := run.person("a")
	for i in 4:
		check(run.drink_beer("a"), "a beer")
	eq([who.beers, who.toughness(), who.drunk()], [3, 2.5, 1.0], "three at most")
	run.knock_down("a", 5.0)
	near(who.down_until - run.now, 2.0, "down for less")
	RunTestKit.wait(run, 21.0)
	eq(who.beers, 2, "one has worn off")
	RunTestKit.wait(run, 40.0)
	eq([who.beers, who.toughness()], [0, 1.0], "all have")


func test_food_sobers_up() -> void:
	var run := RunTestKit.on_road(1)
	run.drink_beer("a")
	run.swallow_pill("a")
	check(run.eat("a"), "eats")
	eq([run.person("a").beers, run.person("a").pill], [0, &""], "sober")


func test_pills_do_something_else_each_time() -> void:
	var run := RunTestKit.on_road(1)
	var again := RunTestKit.on_road(1)
	var got: Dictionary[StringName, bool] = {}
	for i in 30:
		var before := run.person("a").pill
		check(run.swallow_pill("a") and again.swallow_pill("a"), "swallowed")
		check(run.person("a").pill != before, "never the same twice running")
		eq(again.person("a").pill, run.person("a").pill, "the same seed, the same trip")
		got[run.person("a").pill] = true
	eq(got.size(), 3, "all of them come up")
	RunTestKit.wait(run, 31.0)
	eq(run.person("a").pill, &"", "over")


func test_some_pills_need_a_friend_and_some_are_short() -> void:
	var tuning := RunTestKit.tuning()
	tuning.pills = [&"swapped", &"float"]
	tuning.pills_for_two = [&"swapped"]
	tuning.pill_seconds_of = {&"float": 5.0}
	var run := Run.start(RunTestKit.route(), ["a"], 7, tuning)
	run.swallow_pill("a")
	eq(run.person("a").pill, &"float", "alone, only that one")
	RunTestKit.wait(run, 6.0)
	eq(run.person("a").pill, &"", "over sooner than others")


func test_water_takes_one_beer_away() -> void:
	var run := RunTestKit.on_road(1)
	check(not run.drink_water("a"), "sober already")
	run.drink_beer("a")
	run.drink_beer("a")
	check(run.drink_water("a"), "drinks")
	eq(run.person("a").beers, 1, "one less")


func test_a_good_delivery() -> void:
	var run := RunTestKit.on_road(2)
	var ends: Array[RunEnding] = []
	run.ended.connect(func(ending: RunEnding) -> void: ends.append(ending))
	RunTestKit.wait(run, 20.0)
	RunTestKit.jump(run, 2995.0)
	eq([run.stage, ends.size(), run.ending.is_delivered()], [Stage.DELIVERED, 1, true], "delivered")
	eq(_points(run), [400, 200, 300, 100, 100], "tiger, cage, crew, truck, time")
	eq([run.ending.total, run.ending.rank], [1100, RunEnding.RANKS[4]], "total, rank")
	check(not run.advance(1.0, 1.0, 0.0) and not run.throw_meat() and not run.die("a") and not run.join("c") \
			and not run.buy(1, &"meat") and not run.truck_in_ravine() and not run.leave("a"), "nothing happens after the end")


func test_a_poor_delivery() -> void:
	var run := RunTestKit.on_road(4)
	run.cash = 5000
	run.set_latch(false)
	run.open_door()
	run.hit_truck(30.0)
	RunTestKit.wait(run, 200.0)
	run.die("a")
	run.advance(0.1, 0.0, 3000.0, {"b": 1000.0})
	eq(_points(run), [100, 0, 150, 50, 50], "tiger out, no use for the cage, two of four, half a truck, late; not a cent for cash")
	eq(run.ending.lines[2].value, "2 of 4 made it", "crew")


func test_no_delivery_without_the_cargo() -> void:
	var run := RunTestKit.on_road(1)
	run.drop_cage(2900.0)
	RunTestKit.jump(run, 2900.0)
	RunTestKit.jump(run, 3000.0)
	eq([run.stage, run.last_stop], [Stage.STOP, 3], "at the buyer with nothing")
	run.drop_cage(2992.0)
	RunTestKit.jump(run, 3000.0)
	eq(run.stage, Stage.DELIVERED, "dragged to him is delivered")


func test_each_way_to_fail() -> void:
	var ravine := RunTestKit.on_road(1)
	RunTestKit.jump(ravine, 2520.0)
	check(ravine.cage_in_ravine(), "the cage goes")
	eq(_said(ravine), ["The tiger", "Into the ravine", "Rickety bridge", "0:00", "100% of a truck"], "the tiger in the ravine")
	var left := RunTestKit.on_road(1)
	left.drop_cage(100.0)
	RunTestKit.jump(left, 290.0)
	eq(left.stage, Stage.ROAD, "still time to go back")
	RunTestKit.jump(left, 310.0)
	eq(_said(left), ["The tiger", "Nobody went back for it", "690 m before Diner", "0:00", "100% of a truck"], "left behind")
	var wreck := RunTestKit.on_road(1)
	RunTestKit.wait(wreck, 65.0)
	check(wreck.hit_truck(30.0) and wreck.stage == Stage.ROAD and wreck.hit_truck(30.0), "two big ones")
	eq(_said(wreck), ["The truck", "Driven to pieces", "900 m before Diner", "1:05", "A tiger, no truck"], "wrecked")
	var fell := RunTestKit.on_road(1)
	check(fell.truck_in_ravine() and not fell.truck_in_ravine(), "once")
	eq([fell.ending.loss, fell.ending.total, fell.ending.rank], [RunEnding.Loss.TRUCK_IN_RAVINE, 0, ""], "no score")
	var out := RunTestKit.on_road(1)
	check(not out.tiger_in_ravine(), "not while it is caged")
	out.tiger.in_cage = false
	check(out.cage_in_ravine() and out.stage == Stage.ROAD, "an empty cage is only a pity")
	check(out.tiger_in_ravine() and out.stage == Stage.FAILED, "the tiger alone")


func test_a_route_must_make_sense() -> void:
	check(RunTestKit.route().is_sound(), "this one does")
	var stop := RunRoute.Place.stop
	for bad: Array in [[], [stop.call(&"a", "A", 0.0)], [stop.call(&"a", "A", 5.0), stop.call(&"b", "B", 9.0)],
			[stop.call(&"a", "A", 0.0), stop.call(&"b", "B", 9.0), stop.call(&"c", "C", 3.0)],
			[stop.call(&"a", "A", 0.0), stop.call(&"b", "B", 9.0), RunRoute.Place.event(&"c", "C", 12.0)]]:
		var places: Array[RunRoute.Place] = []
		places.assign(bad)
		check(not RunRoute.new(places).is_sound(), "%d places" % bad.size())


func _points(run: Run) -> Array:
	return run.ending.lines.map(func(line: RunEnding.Line) -> int: return line.points)


func _said(run: Run) -> Array:
	return run.ending.lines.map(func(line: RunEnding.Line) -> String: return line.value)
