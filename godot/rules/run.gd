class_name Run
## One delivery from setting off to the buyer or to disaster: the charter's rules, with no scenes and no physics. The host
## owns it and calls what changes it; the others hold a copy, kept up to date with to_data() and apply_data(), and every
## signal comes on both. A call the rules don't allow returns false and changes nothing.
## Things people carry (meat, cans, bottles) are not kept here: buying says yes, using one is a call of its own.

signal changed                                ## anything at all, also what only creeps (gas, heat, hunger, the way)
signal stage_changed(stage: Stage)
signal stop_reached(stop: int)                ## for the first time
signal truck_changed                          ## empty, steaming, boiled, damaged, repaired
signal mood_changed(mood: RunTiger.Mood)
signal cage_changed                           ## door, latch, straps, damage, off the truck
signal cash_changed(cash: int)
signal keeper_angered(stop: int)              ## something was stolen there
signal person_changed(who: String)            ## his state, his being here, what he drank or swallowed
signal turned_up(who: String)                 ## put his body beside the truck, on his feet
signal ended(ending: RunEnding)

enum Stage { START, ROAD, STOP, DELIVERED, FAILED }

const SERVICES: Array[StringName] = [&"gas", &"repair"]     ## done to the truck, so it must be there; the rest is carried
const NOT_STOLEN: Array[StringName] = [&"repair"]           ## nobody mends a truck unpaid

var route: RunRoute
var stage := Stage.START
var now := 0.0                       ## the run's time in seconds; everything "until" is in it
var set_off_at := 0.0                ## when the truck left the start
var last_stop := 0                   ## the farthest stop reached
var cash := 0
var stolen: Array[int] = []          ## by stop: what the things taken there would have cost
var crew: Array[RunPerson] = []      ## in the order they came, the absent included
var truck: RunTruck
var tiger: RunTiger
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
	run.truck = RunTruck.new(tuning)
	run.tiger = RunTiger.new(tuning)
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


## The stop the truck stands at, or -1.
func stop_here() -> int:
	return route.stop_at(truck.metres, _tuning.stop_reach)


func sells(stop: int, item: StringName) -> bool:
	return stop >= 0 and stop < route.stops.size() \
			and String(item) in _tuning.sells.get(route.stops[stop].kind, PackedStringArray())


func price(item: StringName) -> int:
	return _tuning.prices.get(item, 0)


func is_angry(stop: int) -> bool:
	return stolen[stop] > 0


# --- Time ---

## What the truck and the crew did in the last moment. Call it about ten times a second, not every physics step.
## throttle: 0 to 1. metres: where the truck is along the route. on_foot: who isn't on the truck, and where along the route.
func advance(delta: float, throttle: float, metres: float, on_foot: Dictionary[String, float] = {}) -> bool:
	if is_over() or delta <= 0.0:
		return false
	now += delta
	truck.step(delta, throttle, metres, clampf(road_seconds() / _tuning.day_seconds, 0.0, 1.0))
	if stage != Stage.START:
		tiger.step(now, delta)
	for each: RunPerson in crew:
		each.step(now)
		_judge_left(each, on_foot)
	_judge_way()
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


func pour_water(share := 1.0) -> bool:
	return not is_over() and _did(truck.pour_water(share))


## A crash or a hard landing. speed: the metres a second it took off the truck.
func hit_truck(speed: float) -> bool:
	if is_over() or not truck.hit(speed):
		return false
	if truck.is_wreck():
		_fail(RunEnding.Loss.TRUCK_WRECKED)
	return _did(true)


func truck_in_ravine() -> bool:
	return not is_over() and _fail(RunEnding.Loss.TRUCK_IN_RAVINE) and _did(true)


# --- The tiger and its cage: anybody may do any of it at any time ---

func throw_meat() -> bool:
	return not is_over() and _did(tiger.feed(now))


func open_door() -> bool:
	return not is_over() and _did(tiger.open_door(now))


func shut_door() -> bool:
	return not is_over() and _did(tiger.shut_door())


func set_latch(on: bool) -> bool:
	return not is_over() and _did(tiger.set_latch(on))


func undo_strap() -> bool:
	return not is_over() and _did(tiger.undo_strap())


func fasten_strap() -> bool:
	return not is_over() and _did(tiger.fasten_strap())


func hit_cage(speed: float) -> bool:
	return not is_over() and _did(tiger.hit_cage(speed, now))


## The truck or the trailer ran into something, or fell: a hard one tears a strap.
func jolt_cage(speed: float) -> bool:
	return not is_over() and _did(tiger.crash(speed, now))


## It fell off, or was moved along the road. The straps are off then.
func drop_cage(metres: float) -> bool:
	return not is_over() and _did(tiger.drop_cage(metres))


func load_cage() -> bool:
	return not is_over() and _did(tiger.load_cage())


## Something has put it out of the cage, or into it, without the door: a pill that swaps places.
func move_tiger(into_cage: bool) -> bool:
	return not is_over() and _did(tiger.put(into_cage, now))


## An empty one is only a pity.
func cage_in_ravine() -> bool:
	if is_over() or not tiger.lose_cage():
		return false
	if tiger.in_cage:
		_fail(RunEnding.Loss.TIGER_IN_RAVINE)
	return _did(true)


## While it was out.
func tiger_in_ravine() -> bool:
	return not is_over() and not tiger.in_cage and _fail(RunEnding.Loss.TIGER_IN_RAVINE) and _did(true)


# --- Money ---

## One of something, from whoever keeps that stop. Gas goes into the tank and a repair onto the truck, which must be there.
func buy(stop: int, item: StringName) -> bool:
	if is_over() or not sells(stop, item) or price(item) > cash or not _serve(stop, item):
		return false
	cash -= price(item)
	return _did(true)


## The same without paying. The keeper is angry from then on; what he does about it is up to others.
func steal(stop: int, item: StringName) -> bool:
	if is_over() or not sells(stop, item) or item in NOT_STOLEN or not _serve(stop, item):
		return false
	stolen[stop] += price(item)
	return _did(true)


# --- Copies ---

## The whole run as plain values.
func to_data() -> Dictionary:
	return {
		"route": route.to_data(), "stage": stage, "now": now, "set_off_at": set_off_at, "last_stop": last_stop,
		"cash": cash, "stolen": stolen.duplicate(), "crew": crew.map(func(each: RunPerson) -> Dictionary: return each.to_data()),
		"truck": truck.to_data(), "tiger": tiger.to_data(), "ending": ending.to_data() if ending != null else {},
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
	var new_tiger := RunTiger.from_data(reader.dictionary("tiger"), _tuning)
	var new_stage := reader.whole("stage", 0, Stage.size() - 1) as Stage
	var over := new_stage == Stage.DELIVERED or new_stage == Stage.FAILED
	var new_ending := RunEnding.from_data(reader.dictionary("ending")) if over else null
	if not reader.ok or new_route == null or new_truck == null or new_tiger == null or (over and new_ending == null):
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
	var counts: Array[int] = [reader.amount("cash"), reader.whole("seed", -(1 << 62), 1 << 62), reader.amount("swallowed")]
	if not reader.ok or new_stolen.size() != new_route.stops.size():
		return false
	route = new_route
	truck = new_truck
	tiger = new_tiger
	stage = new_stage
	ending = new_ending
	crew = new_crew
	now = times[0]
	set_off_at = times[1]
	_nobody_until = times[2]
	last_stop = new_last
	stolen = new_stolen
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
	match item:
		&"gas": return truck.fill(_tuning.pump_litres)
		&"repair": return truck.repair()
	return true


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
	if here == route.stops.size() - 1 and _cargo_is_here():
		last_stop = here
		stage = Stage.DELIVERED
		ending = RunEnding.delivered(self, _tuning)
		return
	if tiger.in_cage and tiger.cage == RunTiger.Cage.OFF and absf(truck.metres - tiger.cage_at) > _tuning.cargo_left_metres:
		_fail(RunEnding.Loss.TIGER_LEFT)
		return
	while last_stop + 1 < route.stops.size() and truck.metres >= route.stops[last_stop + 1].metres - _tuning.stop_reach:
		last_stop += 1
		for each: RunPerson in crew:
			if each.is_left or not each.is_alive():
				each.turn_up()


## At the buyer: a cage lying on the road must be near enough.
func _cargo_is_here() -> bool:
	return not tiger.in_cage or tiger.cage == RunTiger.Cage.ABOARD \
			or absf(tiger.cage_at - route.buyer().metres) <= _tuning.stop_reach


## Only the truck or the tiger can lose a run, so a crew that is dead to the last man gets another go.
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
