extends TestSuite
## Gas and parts.


func test_gas_burns_with_the_way_and_the_pedal() -> void:
	var run := RunTestKit.on_road(1)
	run.advance(10.0, 0.5, 300.0)
	near(run.truck.gas, 100.0 - 10.0 - 2.5, "200 metres and ten seconds at half throttle")
	run.advance(10.0, 0.0, 400.0)
	near(run.truck.gas, 87.5, "rolling is free")


func test_an_empty_truck_is_pushed_until_somebody_brings_a_can() -> void:
	var run := RunTestKit.on_road(1)
	run.truck.gas = 1.0
	run.advance(1.0, 1.0, 120.0)
	check(run.truck.is_empty() and not run.truck.engine_runs(), "empty")
	run.advance(1.0, 1.0, 125.0)
	eq([run.truck.gas, run.truck.metres], [0.0, 125.0], "it still moves when pushed")
	check(run.pour_can(), "a can")
	near(run.truck.gas, 40.0, "gas")
	check(run.truck.engine_runs(), "it runs")
	run.pour_can()
	run.pour_can()
	eq(run.truck.gas, 100.0, "no more than a tank")
	check(not run.pour_can(), "a full tank takes nothing, and the can stays full")


func test_part_of_a_can_is_part_of_the_litres() -> void:
	var run := RunTestKit.on_road(1)
	run.advance(1.0, 1.0, 100.0)
	run.truck.gas = 10.0
	check(run.pour_can(0.25), "a quarter")
	near(run.truck.gas, 20.0, "gas")
	check(not run.pour_can(0.0), "nothing is nothing")


func test_it_coughs_before_it_runs_dry() -> void:
	var run := RunTestKit.on_road(1)
	var told := [0]
	run.truck_changed.connect(func() -> void: told[0] += 1)
	run.truck.gas = 12.0
	run.advance(1.0, 1.0, 110.0)
	check(not run.truck.coughs(), "not yet: %.1f" % run.truck.gas)
	run.advance(1.0, 1.0, 120.0)
	check(run.truck.coughs() and run.truck.engine_runs(), "it coughs and still runs: %.1f" % run.truck.gas)
	eq(told[0], 1, "told once")
	run.truck.gas = 0.5
	run.advance(1.0, 1.0, 130.0)
	check(run.truck.is_empty() and not run.truck.coughs(), "empty: no cough")
	eq(told[0], 2, "and told")


func test_parts_come_off_and_go_back_on() -> void:
	var run := RunTestKit.on_road(1)
	var told := [0]
	run.truck_changed.connect(func() -> void: told[0] += 1)
	check(run.part_lost(&"door_l") and not run.part_lost(&"door_l"), "off, once")
	check(not run.part_lost(&"chimney"), "only what it has")
	check(run.part_lost(&"hood"), "another")
	eq(run.truck.parts_off, [&"door_l", &"hood"] as Array[StringName], "off, in order")
	check(not run.part_fitted(&"wheel_fl"), "what is on can't be fitted")
	check(run.part_fitted(&"door_l"), "back on")
	eq(run.truck.parts_off, [&"hood"] as Array[StringName], "the rest")
	eq(told[0], 3, "told each time")
	check(run.truck.engine_runs(), "and it still runs")
