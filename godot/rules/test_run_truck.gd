extends TestSuite
## Gas, heat and damage.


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
	run.advance(60.0, 1.0, 100.0)
	var hot := run.truck.heat
	check(run.pour_water(0.5), "half a jug")
	near(run.truck.heat, hot - 0.3, "heat")
	check(not run.pour_water(0.0), "nothing is nothing")


func test_hard_driving_boils_it() -> void:
	var run := RunTestKit.on_road(1)
	run.advance(36.0, 1.0, 100.0)
	check(run.truck.is_steaming() and run.truck.engine_runs(), "steam first")
	run.advance(20.0, 1.0, 100.0)
	check(run.truck.boiled and not run.truck.engine_runs(), "then the engine cuts out")
	RunTestKit.wait(run, 30.0)
	check(run.truck.boiled, "a short rest is not enough")
	RunTestKit.wait(run, 25.0)
	check(run.truck.engine_runs(), "a longer one is")


func test_water_cools_at_once() -> void:
	var run := RunTestKit.on_road(1)
	check(not run.pour_water(), "a cold engine needs none")
	run.advance(60.0, 1.0, 100.0)
	check(run.truck.boiled and run.pour_water() and run.truck.engine_runs(), "back at once")
	near(run.truck.heat, 0.4, "heat")


func test_the_day_grows_hotter() -> void:
	var run := RunTestKit.on_road(1)
	var truck := RunTruck.new(run._tuning)
	run._tuning.day_heat = 2.0
	truck.step(10.0, 1.0, 0.0, 0.0)
	near(truck.heat, 0.2, "morning")
	truck.step(10.0, 1.0, 0.0, 1.0)
	near(truck.heat, 0.6, "at its hottest")


func test_blows_cost_parts() -> void:
	var run := RunTestKit.on_road(1)
	check(not run.hit_truck(5.0), "a bump is nothing")
	check(run.hit_truck(20.0), "a crash")
	near(run.truck.damage, 0.3, "damage")
	eq(run.truck.lost_parts(), [&"mirror"] as Array[StringName], "the first part")
	run.hit_truck(30.0)
	eq(run.truck.lost_parts(), [&"mirror", &"door", &"hood"] as Array[StringName], "all of them")
	RunTestKit.jump(run, 2000.0)
	run.buy(2, &"repair")
	eq(run.truck.lost_parts(), [&"mirror", &"door"] as Array[StringName], "one is back on")
