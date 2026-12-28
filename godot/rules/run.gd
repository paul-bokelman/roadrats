class_name Run
## One delivery from setting off to the buyer or to disaster: the charter's rules, with no scenes and no physics. The host
## owns it and calls what changes it; the others hold a copy, kept up to date with to_data() and apply_data(), and every
## signal comes on both. A call the rules don't allow returns false and changes nothing.
## Things people carry (cans, bottles, ropes) are not kept here: buying says yes, using one is a call of its own.

signal changed                                ## anything at all, also what only creeps (gas, the day, the way)
signal stage_changed(stage: Stage)
signal stop_reached(stop: int)                ## for the first time
signal truck_changed                          ## empty, coughing, a part off or on
signal statue_changed                         ## its ropes, off the rig or on, a piece off, a piece brought along
signal cash_changed(cash: int)
signal keeper_angered(stop: int)              ## anger(stop): he saw a theft, was hit, had his things broken
signal person_changed(who: String)            ## his state, his being here, what he drank or swallowed
signal turned_up(who: String)                 ## put his body beside the truck, on his feet
signal night_fell                             ## the buyer has left: the run is lost, and ended comes next
signal ended(ending: RunEnding)

enum Stage { START, ROAD, STOP, DELIVERED, FAILED }

const SERVICES: Array[StringName] = [&"gas"]                ## done to the truck, so it must be there; the rest is carried
const NOT_STOLEN: Array[StringName] = []                    ## what nobody gets unpaid

var route: RunRoute
var stage := Stage.START
var now := 0.0                       ## the run's time in seconds; everything "until" is in it
var set_off_at := 0.0                ## when the truck left the start
var last_stop := 0                   ## the farthest stop reached
var cash := 0
var stolen: Array[int] = []          ## by stop: what the things taken there would have cost
var angry: Array[int] = []           ## by stop: 1 once its keeper is angry (anger)
var pumpless: Array[int] = []        ## by stop: 1 once its gas pump is gone (pump_gone)
var crew: Array[RunPerson] = []      ## in the order they came, the absent included
var truck: RunTruck
var statue: RunStatue
var ending: RunEnding                ## null until it is over

var _tuning: RunTuning
var _seed := 0
var _swallowed := 0                  ## pills so far, by anybody: with the seed it decides what the next one does
var _nobody_until := -1.0            ## when a crew that is dead to the last man is back; -1: somebody is alive
var _told_at := 0.0
var _news: RunNews


## whose: the players' ids. chance decides what the pills do.
static func start(the_route: RunRoute, whose: Array[String], chance: int, tuning: RunTuning) -> Run:
	assert(the_route.is_sound(), "a route starts at 0 and ends at the buyer, in order")
	var run := Run.new()
	run._tuning = tuning
	run._seed = chance
	run.route = the_route
	run.cash = tuning.cash
	run.stolen.resize(the_route.stops.size())
	run.angry.resize(the_route.stops.size())
	run.pumpless.resize(the_route.stops.size())
	run.truck = RunTruck.new(tuning)
	run.statue = RunStatue.new(tuning)
	for who: String in whose:
		run.crew.append(RunPerson.new(who, tuning))
	run._news = RunNews.new(run)
	return run


# --- Asking ---

func person(who: String) -> RunPerson:
	for each: RunPerson in crew:
		if each.who == who:
			return each
	return null


func is_over() -> bool:
	return stage == Stage.DELIVERED or stage == Stage.FAILED


## Since setting off; 0 before.
func road_seconds() -> float:
	return 0.0 if stage == Stage.START else now - set_off_at


## How far the day has got: 0 at midday, when the truck sets off, 1 at nightfall, when the buyer leaves.
func day() -> float:
	return clampf(road_seconds() / _tuning.day_seconds, 0.0, 1.0)


## The stop the truck stands at, or -1.
func stop_here() -> int:
	return route.stop_at(truck.metres, _tuning.stop_reach)


func sells(stop: int, item: StringName) -> bool:
	return stop >= 0 and stop < route.stops.size() and not (item == &"gas" and pumpless[stop] > 0) \
			and String(item) in _tuning.sells.get(route.stops[stop].kind, PackedStringArray())


func price(item: StringName) -> int:
	return _tuning.prices.get(item, 0)


func is_angry(stop: int) -> bool:
	return angry[stop] > 0


# --- Time ---

## What the truck and the crew did in the last moment. Call it about ten times a second, not every physics step.
## throttle: 0 to 1. metres: where the truck is along the route. on_foot: who isn't on the truck, and where along the route.
func advance(delta: float, throttle: float, metres: float, on_foot: Dictionary[String, float] = {}) -> bool:
	if is_over() or delta <= 0.0:
		return false
	now += delta
	truck.step(delta, throttle, metres)
	for each: RunPerson in crew:
		each.step(now)
		_judge_left(each, on_foot)
	_judge_way()
	_judge_night()
	_judge_nobody()
	if _news.is_due() or now - _told_at >= _tuning.tell_seconds:
		_tell()
	return true


# --- The crew ---

## Somebody new, who turns up beside the truck, or somebody back to his own record: the dead stay dead.
func join(who: String) -> bool:
	var there := person(who)
	var present := crew.filter(func(each: RunPerson) -> bool: return each.here).size()
	if is_over() or present >= _tuning.max_crew or (there != null and there.here):
		return false
	if there == null:
		there = RunPerson.new(who, _tuning)
		crew.append(there)
	there.here = true
	if there.is_alive():
		there.turn_up()
	return _did(true)


func leave(who: String) -> bool:
	var there := person(who)
	if is_over() or there == null or not there.here:
		return false
	there.here = false
	return _did(true)


## seconds: for somebody sober. Beer makes it shorter.
func knock_down(who: String, seconds: float) -> bool:
	return _is_playing(who) and _did(person(who).knock_down(now, seconds))


func die(who: String) -> bool:
	return _is_playing(who) and _did(person(who).die())


func drink_beer(who: String) -> bool:
	if not _can_act(who):
		return false
	person(who).drink(now)
	return _did(true)


func swallow_pill(who: String) -> bool:
	if not _can_act(who):
		return false
	var alone := crew.all(func(each: RunPerson) -> bool: return each.who == who or not each.here or not each.is_alive())
	person(who).swallow(now, hash([_seed, _swallowed]), alone)
	_swallowed += 1
	return _did(true)


## A cup of water: one beer less.
func drink_water(who: String) -> bool:
	return _can_act(who) and _did(person(who).water_down())


## A plate of food sobers him up at once.
func eat(who: String) -> bool:
	if not _can_act(who):
		return false
	person(who).sober_up()
	return _did(true)


# --- The truck ---

## share: how much of a full can.
func pour_can(share := 1.0) -> bool:
	return not is_over() and _did(truck.fill(_tuning.can_litres * share))


## It came off, in a crash or over a jolt. part: one of RunTuning.parts.
func part_lost(part: StringName) -> bool:
	return not is_over() and _did(truck.lose(part))


## Somebody put it back on.
func part_fitted(part: StringName) -> bool:
	return not is_over() and _did(truck.fit(part))


## The truck is at the bottom of it, for good.
func truck_in_ravine() -> bool:
	return not is_over() and _fail(RunEnding.Loss.TRUCK_IN_RAVINE) and _did(true)


# --- The statue: anybody may do any of it at any time ---

## count: the ropes that hold it now. Jolts work them loose, anybody can undo or tie one.
func statue_roped(count: int) -> bool:
	return not is_over() and _did(statue.rope(count))


## It is off the rig, and its ropes with it. metres: where it lies along the route; left out: where the truck is. Said again
## while it is off, it has been dragged there.
func statue_fell(metres := -1.0) -> bool:
	return not is_over() and _did(statue.fall(truck.metres if metres < 0.0 else metres))


## It stands on the rig again.
func statue_loaded() -> bool:
	return not is_over() and _did(statue.load_up())


## piece: one of RunTuning.statue_pieces has snapped off.
func statue_broke(piece: StringName) -> bool:
	return not is_over() and _did(statue.snap(piece))


## Which of the pieces that are off ride on the rig now: the buyer pays half for those.
func statue_carries(pieces: Array[StringName]) -> bool:
	return not is_over() and _did(statue.carry(pieces))


## Gone for good: at the bottom of the ravine.
func statue_lost() -> bool:
	if is_over() or statue.lost:
		return false
	if statue.aboard:
		statue.at = truck.metres                     # (it went with the rig, there)
	return statue.lose() and _fail(RunEnding.Loss.STATUE_LOST) and _did(true)


# --- Money ---

## One of something, from whoever keeps that stop. Gas goes into the tank of the truck, which must be there.
func buy(stop: int, item: StringName) -> bool:
	if is_over() or not sells(stop, item) or price(item) > cash or not _serve(stop, item):
		return false
	cash -= price(item)
	return _did(true)


## The same without paying. Whether the keeper saw it, and is angry from then on, is his own system's to say (anger).
func steal(stop: int, item: StringName) -> bool:
	if is_over() or not sells(stop, item) or item in NOT_STOLEN or not _serve(stop, item):
		return false
	stolen[stop] += price(item)
	return _did(true)


## A roll of notes from beside the road goes on the wad.
func found_cash(amount: int) -> bool:
	if is_over() or amount <= 0:
		return false
	cash += amount
	return _did(true)


## The keeper there saw a theft, was hit, had something thrown at him or broken: he is angry for the rest of the run. Whether
## he saw it is his own system's to say: stealing alone angers nobody. False if he was angry already.
func anger(stop: int) -> bool:
	if is_over() or stop < 0 or stop >= angry.size() or angry[stop] > 0:
		return false
	angry[stop] = 1
	return _did(true)


## The gas pump there blew up: nobody fills up at that stop any more, bought or stolen. False if it was gone already.
func pump_gone(stop: int) -> bool:
	if is_over() or stop < 0 or stop >= pumpless.size() or pumpless[stop] > 0:
		return false
	pumpless[stop] = 1
	return _did(true)


# --- Copies ---

## The whole run as plain values.
func to_data() -> Dictionary:
	return {
		"route": route.to_data(), "stage": stage, "now": now, "set_off_at": set_off_at, "last_stop": last_stop,
		"cash": cash, "stolen": stolen.duplicate(), "angry": angry.duplicate(), "pumpless": pumpless.duplicate(), "crew": crew.map(func(each: RunPerson) -> Dictionary: return each.to_data()),
		"truck": truck.to_data(), "statue": statue.to_data(), "ending": ending.to_data() if ending != null else {},
		"seed": _seed, "swallowed": _swallowed, "nobody_until": _nobody_until,
	}


## null if the data is no good.
static func from_data(data: Variant, tuning: RunTuning) -> Run:
	var run := Run.new()
	run._tuning = tuning
	return run if run.apply_data(data) else null


## Becomes a copy of another run, keeping whoever listens to this one. Bad data changes nothing.
func apply_data(data: Variant) -> bool:
	var reader := PlainReader.new(data)
	var new_route := RunRoute.from_data(reader.list("route"))
	var new_truck := RunTruck.from_data(reader.dictionary("truck"), _tuning)
	var new_statue := RunStatue.from_data(reader.dictionary("statue"), _tuning)
	var new_stage := reader.whole("stage", 0, Stage.size() - 1) as Stage
	var over := new_stage == Stage.DELIVERED or new_stage == Stage.FAILED
	var new_ending := RunEnding.from_data(reader.dictionary("ending")) if over else null
	if not reader.ok or new_route == null or new_truck == null or new_statue == null or (over and new_ending == null):
		return false
	var new_crew: Array[RunPerson] = []
	for each: Variant in reader.list("crew"):
		var who := RunPerson.from_data(each, _tuning)
		if who == null:
			return false
		new_crew.append(who)
	var times: Array[float] = [reader.number("now"), reader.number("set_off_at"), reader.number("nobody_until")]
	var new_last := reader.whole("last_stop", 0, new_route.stops.size() - 1)
	var new_stolen := reader.wholes("stolen")
	var new_angry := reader.wholes("angry")
	var new_pumpless := reader.wholes("pumpless")
	var counts: Array[int] = [reader.amount("cash"), reader.whole("seed", -(1 << 62), 1 << 62), reader.amount("swallowed")]
	if not reader.ok or new_stolen.size() != new_route.stops.size() or new_angry.size() != new_stolen.size() \
			or new_pumpless.size() != new_stolen.size():
		return false
	route = new_route
	truck = new_truck
	statue = new_statue
	stage = new_stage
	ending = new_ending
	crew = new_crew
	now = times[0]
	set_off_at = times[1]
	_nobody_until = times[2]
	last_stop = new_last
	stolen = new_stolen
	angry = new_angry
	pumpless = new_pumpless
	cash = counts[0]
	_seed = counts[1]
	_swallowed = counts[2]
	if _news == null:
		_news = RunNews.new(self)
	_tell()
	return true


# --- Inside ---

func _did(yes: bool) -> bool:
	if yes:
		_tell()
	return yes


func _tell() -> void:
	_told_at = now
	_news.tell()


func _is_playing(who: String) -> bool:
	return not is_over() and person(who) != null and person(who).here


func _can_act(who: String) -> bool:
	return _is_playing(who) and person(who).can_act()


func _serve(stop: int, item: StringName) -> bool:
	if item in SERVICES and stop_here() != stop:
		return false
	return truck.fill(_tuning.pump_litres) if item == &"gas" else true


func _judge_left(each: RunPerson, on_foot: Dictionary[String, float]) -> void:
	if not each.here or not each.is_alive():
		return
	var away := absf(on_foot.get(each.who, truck.metres) - truck.metres)
	if away > _tuning.left_metres:
		each.is_left = true
	elif away < _tuning.caught_up_metres:
		each.is_left = false


func _judge_way() -> void:
	var here := stop_here()
	if stage == Stage.START:
		if here == 0:
			return
		set_off_at = now
	stage = Stage.ROAD if here < 0 else Stage.STOP
	if here == route.stops.size() - 1 and _statue_is_here():
		last_stop = here
		stage = Stage.DELIVERED
		ending = RunEnding.delivered(self, _tuning)
		return
	while last_stop + 1 < route.stops.size() and truck.metres >= route.stops[last_stop + 1].metres - _tuning.stop_reach:
		last_stop += 1
		for each: RunPerson in crew:
			if each.is_left or not each.is_alive():
				each.turn_up()


## At the buyer: a statue lying on the ground must be near enough. Left behind, it only waits to be fetched.
func _statue_is_here() -> bool:
	return statue.aboard or absf(statue.at - route.buyer().metres) <= _tuning.stop_reach


## The buyer's plane leaves at nightfall.
func _judge_night() -> void:
	if not is_over() and day() >= 1.0:
		_fail(RunEnding.Loss.NIGHT)


## Only the statue, the truck or the night can lose a run, so a crew that is dead to the last man gets another go.
func _judge_nobody() -> void:
	if is_over() or crew.any(func(each: RunPerson) -> bool: return each.here and each.is_alive()):
		_nobody_until = -1.0
	elif _nobody_until < 0.0:
		_nobody_until = now + _tuning.all_dead_seconds
	elif now >= _nobody_until:
		_nobody_until = -1.0
		for each: RunPerson in crew:
			if each.here:
				each.turn_up()


func _fail(how: RunEnding.Loss) -> bool:
	ending = RunEnding.failed(self, how, _tuning)
	stage = Stage.FAILED
	return true
