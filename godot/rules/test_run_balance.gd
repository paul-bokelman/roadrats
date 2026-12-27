extends TestSuite
## Plays the whole run at the game's own numbers with a simple crew, to see that it can be won but not without thinking.
## The road is a stand-in: five stretches of 1,500 metres, a third of each a climb with the pedal down.

const LEG := 1500.0
const STEP := 0.1


## What the crew bothers to do.
class Crew:
	var refuels := true
	var feeds := true
	var cools := true            ## rests when it steams
	var pedal := 0.7             ## on the flat; climbs take it all
	var fills := 0               ## what it had to do
	var meals := 0
	var rests := 0
	var stuck := ""
	var most_mood := 0


func test_a_sensible_crew_delivers() -> void:
	var crew := Crew.new()
	var run := _play(crew)
	eq(run.stage, Run.Stage.DELIVERED, "delivered (%s)" % crew.stuck)
	check(run.road_seconds() > 600.0 and run.road_seconds() < 1080.0, "in 10 to 18 minutes: %s" % RunEnding.clock(run.road_seconds()))
	check(crew.fills >= 2, "it had to fill up %d times" % crew.fills)
	check(crew.meals >= 2 and crew.meals <= 4, "and feed the tiger %d times" % crew.meals)
	check(crew.rests >= 1 and crew.rests <= 3, "and let the engine cool %d times" % crew.rests)
	check(run.cash >= 0 and run.cash < 100, "with little left of the wad: %d" % run.cash)
	check(run.ending.total >= run._tuning.ranks[3], "well: %d" % run.ending.total)


func test_nobody_gets_there_without_gas() -> void:
	var crew := Crew.new()
	crew.refuels = false
	var run := _play(crew)
	eq(crew.stuck, "gas", "out of gas")
	check(run.truck.metres > LEG * 1.2 and run.truck.metres < LEG * 2.0, "skipping one stop is a gamble: %d m" % roundi(run.truck.metres))


func test_an_unfed_tiger_gets_out() -> void:
	var crew := Crew.new()
	crew.feeds = false
	var run := _play(crew)
	eq(crew.most_mood, RunTiger.Mood.OUT, "out")
	check(run.ending != null and run.ending.total < 950, "and it costs the good ranks")


func test_the_pedal_down_all_the_way_boils() -> void:
	var crew := Crew.new()
	crew.pedal = 1.0
	crew.cools = false
	_play(crew)
	eq(crew.stuck, "heat", "boiled")
	var careful := Crew.new()
	careful.pedal = 1.0
	var run := _play(careful)
	check(run.stage == Run.Stage.DELIVERED and careful.rests >= 1, "with a rest it goes: %d" % careful.rests)


func _play(crew: Crew) -> Run:
	var tuning := RunTuning.standard()
	var kinds: Array[StringName] = [&"pit_stop", &"gas_station", &"scrapyard", &"diner", &"stall", &"buyer"]
	var places: Array[RunRoute.Place] = []
	for i in kinds.size():
		places.append(RunRoute.Place.stop(kinds[i], String(kinds[i]), i * LEG))
	var run := Run.start(RunRoute.new(places), ["a", "b"], 1, tuning)
	var meat := 0
	for stop in kinds.size() - 1:
		if stop > 0:
			meat += _shop(run, crew, stop, meat)
		while run.stop_here() != stop + 1:
			var steep := fmod(run.truck.metres, LEG) > LEG * 0.4 and fmod(run.truck.metres, LEG) < LEG * 0.73
			run.advance(STEP, 1.0 if steep else crew.pedal, run.truck.metres + (13.0 if steep else 23.0 * crew.pedal) * STEP)
			crew.most_mood = maxi(crew.most_mood, run.tiger.mood())
			if not run.truck.engine_runs():
				crew.stuck = "gas" if run.truck.is_empty() else "heat"
				return run
			if crew.cools and run.truck.heat > 0.9:
				crew.rests += 1
				RunTestKit.wait(run, 30.0)
			if meat > 0 and run.tiger.mood() == RunTiger.Mood.ANGRY and run.throw_meat():
				meat -= 1
				crew.meals += 1
	return run


## A minute at the stop. Returns the meat bought.
func _shop(run: Run, crew: Crew, stop: int, had: int) -> int:
	if crew.refuels:
		var before := run.truck.gas
		if run.sells(stop, &"gas"):
			while run.buy(stop, &"gas"):
				pass
		else:
			while run.truck.gas < 80.0 and run.buy(stop, &"can"):
				run.pour_can()
		crew.fills += int(run.truck.gas > before)
	var bought := 0
	while crew.feeds and had + bought < 1 and run.buy(stop, &"meat"):
		bought += 1
	RunTestKit.wait(run, 60.0)
	return bought
