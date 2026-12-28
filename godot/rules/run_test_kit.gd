class_name RunTestKit
## Runs for tests, on round numbers of their own so tuning the game never breaks a test.


static func tuning() -> RunTuning:
	var out := RunTuning.new()
	out.stop_reach = 10.0
	out.event_near = 50.0
	out.tell_seconds = 0.5
	out.max_crew = 4
	out.left_metres = 100.0
	out.caught_up_metres = 20.0
	out.all_dead_seconds = 5.0
	out.tank = 100.0
	out.gas_per_metre = 0.05
	out.gas_per_second = 1.0
	out.can_litres = 40.0
	out.pump_litres = 10.0
	out.coughs_below = 0.1
	out.day_seconds = 1000.0
	out.parts = [&"wheel_fl", &"door_l", &"hood"]
	out.ropes = 2
	out.ropes_most = 4
	out.statue_pieces = [&"statue_arm_point", &"statue_arm_hip", &"statue_head"]
	out.cash = 100
	out.prices = {&"gas": 5, &"can": 20, &"beer": 5, &"pills": 5, &"food": 10}
	out.sells = {
		&"diner": PackedStringArray(["food", "beer", "pills"]),
		&"gas_station": PackedStringArray(["gas", "can"]),
	}
	out.beers_most = 3
	out.beer_seconds = 20.0
	out.beer_tough = 0.5
	out.pill_seconds = 30.0
	out.pills = [&"huge_head", &"upside_down", &"moon_jumps"]
	out.pay_body = 400
	out.pay_piece = 100
	out.pay_daylight = 200
	out.ranks = [0, 300, 600, 900, 1100]
	return out


## Start 0, diner 1000, gas station 2000, bridge 2500, buyer 3000.
static func route() -> RunRoute:
	return RunRoute.new([
		RunRoute.Place.stop(&"pit_stop", "Pit stop", 0.0), RunRoute.Place.stop(&"diner", "Diner", 1000.0),
		RunRoute.Place.stop(&"gas_station", "Gas station", 2000.0), RunRoute.Place.event(&"bridge", "Rickety bridge", 2500.0),
		RunRoute.Place.stop(&"buyer", "Buyer", 3000.0),
	])


## The players are "a", "b", "c", "d".
static func start(crew: int) -> Run:
	var whose: Array[String] = ["a", "b", "c", "d"]
	return Run.start(route(), whose.slice(0, crew), 7, tuning())


## At 100 metres, having just set off.
static func on_road(crew: int) -> Run:
	var run := start(crew)
	run.advance(0.001, 0.0, 100.0)
	return run


## Lets time pass where the truck stands.
static func wait(run: Run, seconds: float, on_foot: Dictionary[String, float] = {}) -> void:
	for i in roundi(seconds * 10.0):
		run.advance(0.1, 0.0, run.truck.metres, on_foot)


## There at once, without gas or time to speak of.
static func jump(run: Run, metres: float) -> void:
	run.advance(0.001, 0.0, metres)
