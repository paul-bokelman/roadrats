extends TestSuite
## Plays the whole run at the game's own numbers with a simple crew, to see that it can be won but not without thinking.
## The way and what the engine does on it are recorded from the real rig on three real roads (recorded_drives.json).
## (The same drives by the real rules, with the events on the way, at up to 25 m/s and with a minute at every stop: seed 1 in 14:27,
## seed 3 in 15:45, seed 7 in 15:48; three fills each, one rest or two.)
## When the road, the truck or how it pulls changes much, record them again (how is written in the file).

const DRIVES := "res://rules/recorded_drives.json"
const KINDS: Array[StringName] = [&"pit_stop", &"gas_station", &"scrapyard", &"diner", &"stall", &"buyer"]
const STEP := 0.1
const RESTS_TO := 0.35
const POURS_AT := 15.0         ## litres: when the gauge is that low it stops and pours its spare can
const LOW := 30.0              ## and at a stop already then, before it buys the next
const HALF := 50.0


## What the crew bothers to do.
class Crew:
	var refuels := true
	var feeds := true
	var cools := true            ## rests when it steams badly
	var plans := true            ## keeps a full can on the truck; or else buys one only for a tank that is half empty
	var dawdles := 1.0           ## times the pull it needs: lines missed, stops on a slope
	var shops := 60.0            ## seconds at each stop
	var can := false             ## a full one is on the truck
	var fills := 0               ## what it had to do
	var meals := 0
	var rests := 0
	var stuck := ""
	var most_mood := 0


func test_a_sensible_crew_delivers() -> void:
	for drive: Dictionary in _drives():
		var crew := Crew.new()
		var run := _play(crew, drive)
		var here := "seed %d: " % (drive["seed"] as int)
		eq(run.stage, Run.Stage.DELIVERED, here + "delivered (%s)" % crew.stuck)
		if run.ending == null:
			continue
		check(run.road_seconds() > 600.0 and run.road_seconds() < 1080.0, here + "in 10 to 18 minutes: %s" % RunEnding.clock(run.road_seconds()))
		check(crew.fills >= 2 and crew.fills <= 3, here + "it had to fill up %d times" % crew.fills)
		check(crew.meals >= 2 and crew.meals <= 4, here + "and feed the tiger %d times" % crew.meals)
		check(crew.rests >= 1 and crew.rests <= 2, here + "and let the engine cool %d times" % crew.rests)
		check(run.cash >= 0 and run.cash < 150, here + "with less than half of the wad: %d" % run.cash)
		check(run.ending.total >= run._tuning.ranks[3], here + "well: %d" % run.ending.total)


func test_skipping_the_gas_station_runs_dry() -> void:
	for drive: Dictionary in _drives():
		var crew := Crew.new()
		crew.refuels = false
		var run := _play(crew, drive)
		var stops := drive["stops"] as Array
		eq(crew.stuck, "gas", "out of gas")
		check(run.truck.metres > (stops[1] as float) + 500.0 and run.truck.metres < (stops[3] as float), "well after it, and before the diner: %d m" % roundi(run.truck.metres))


func test_without_a_spare_can_it_sometimes_runs_dry() -> void:
	var dry := 0
	for drive: Dictionary in _drives():
		var crew := Crew.new()
		crew.plans = false
		crew.dawdles = 1.2
		_play(crew, drive)
		dry += int(crew.stuck == "gas")
	check(dry >= 1 and dry <= 2, "somewhere it has to push, but not everywhere: on %d of 3 roads" % dry)


func test_an_unfed_tiger_gets_out() -> void:
	for drive: Dictionary in _drives():
		var crew := Crew.new()
		crew.feeds = false
		var run := _play(crew, drive)
		eq(crew.most_mood, RunTiger.Mood.OUT, "out")
		check(run.ending != null and run.ending.total < run._tuning.ranks[3], "and it costs the good ranks")


func test_the_long_climb_boils_whoever_does_nothing() -> void:
	for drive: Dictionary in _drives():
		var crew := Crew.new()
		crew.cools = false
		_play(crew, drive)
		eq(crew.stuck, "heat", "boiled")


static func _drives() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string(DRIVES)) as Dictionary)["drives"] as Array


func _play(crew: Crew, drive: Dictionary) -> Run:
	var stops := drive["stops"] as Array
	var places: Array[RunRoute.Place] = []
	for i in KINDS.size():
		places.append(RunRoute.Place.stop(KINDS[i], String(KINDS[i]), stops[i] as float))
	var run := Run.start(RunRoute.new(places), ["a", "b"], 1, RunTuning.standard())
	var meat := 0
	var legs := drive["legs"] as Array
	for leg in legs.size():
		if leg > 0:
			meat += _shop(run, crew, leg, meat)
		var to := stops[leg + 1] as float
		for piece: Array in legs[leg] as Array:
			for pulls: bool in [true, false]:
				var seconds := (piece[0] if pulls else piece[3]) as float
				var metres := (piece[1] if pulls else piece[4]) as float
				var load := piece[2] as float if pulls else 0.0
				if pulls:
					seconds *= crew.dawdles
				var steps := ceili(seconds / STEP)
				for i in steps:
					run.advance(seconds / steps, load, minf(run.truck.metres + metres / steps, to))
					meat -= _care(run, crew, meat)
					if not run.truck.engine_runs():
						crew.stuck = "gas" if run.truck.is_empty() else "heat"
						return run
		run.advance(STEP, 0.0, to)
	return run


## Returns the meat used.
func _care(run: Run, crew: Crew, meat: int) -> int:
	crew.most_mood = maxi(crew.most_mood, run.tiger.mood())
	if crew.cools and run.truck.heat > 0.92:
		crew.rests += 1
		while run.truck.heat > RESTS_TO:
			RunTestKit.wait(run, 1.0)
	_pour(run, crew, POURS_AT)
	if meat > 0 and run.tiger.mood() == RunTiger.Mood.ANGRY and run.throw_meat():
		crew.meals += 1
		return 1
	return 0


func _pour(run: Run, crew: Crew, below: float) -> void:
	if crew.can and run.truck.gas < below and run.pour_can():
		crew.can = false
		crew.fills += 1


## At a stop. It buys what it thinks it needs. Returns the meat bought.
func _shop(run: Run, crew: Crew, stop: int, had: int) -> int:
	if crew.refuels:
		var before := run.truck.gas
		while run.sells(stop, &"gas") and run.buy(stop, &"gas"):
			pass
		crew.fills += int(run.truck.gas > before)
		if not crew.plans and run.truck.gas < HALF and run.buy(stop, &"can"):
			run.pour_can()
			crew.fills += 1
		elif crew.plans:
			_pour(run, crew, LOW)
			crew.can = crew.can or run.buy(stop, &"can")
	var bought := 0
	while crew.feeds and had + bought < 2 and run.buy(stop, &"meat"):
		bought += 1
	RunTestKit.wait(run, crew.shops)
	return bought
