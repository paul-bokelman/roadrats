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
	out.heat_per_second = 0.02
	out.day_heat = 1.0
	out.day_seconds = 1000.0
	out.cool_driving = 0.0
	out.cool_resting = 0.01
	out.steams_at = 0.7
	out.restarts_at = 0.5
	out.water_cools = 0.6
	out.hit_free = 5.0
	out.hit_damage = 0.02
	out.repair_share = 0.25
	out.parts = [&"mirror", &"door", &"hood"]
	out.hunger_at_start = 0.0
	out.hunger_per_second = 0.01
	out.meat_feeds = 0.5
	out.restless_at = 0.4
	out.angry_at = 0.7
	out.stays_seconds = 10.0
	out.notices_seconds = 4.0
	out.straps = 2
	out.strap_seconds = 5.0
	out.strap_crash = 6.0
	out.strap_batter = 3.0
	out.strap_spared = 3.0
	out.blow_angers = 0.1
	out.cage_hit_free = 2.0
	out.cage_hit_damage = 0.1
	out.break_damage = 0.4
	out.damage_weakens = 0.2
	out.cargo_left_metres = 200.0
	out.cash = 100
	out.prices = {&"gas": 5, &"can": 20, &"meat": 10, &"beer": 5, &"pills": 5, &"food": 10, &"repair": 30}
	out.sells = {
		&"diner": PackedStringArray(["meat", "food", "beer", "pills"]),
		&"gas_station": PackedStringArray(["gas", "can", "repair"]),
	}
	out.beers_most = 3
	out.beer_seconds = 20.0
	out.beer_tough = 0.5
	out.pill_seconds = 30.0
	out.pills = [&"huge_head", &"upside_down", &"moon_jumps"]
	out.points_mood = [400, 300, 200, 100]
	out.points_cage = 200
	out.points_crew = 300
	out.points_truck = 100
	out.points_time = 100
	out.fast_seconds = 100.0
	out.slow_seconds = 300.0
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
