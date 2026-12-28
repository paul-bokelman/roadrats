class_name RunNews
## Says what is new in a run, by comparing it with what was told last. So the host and every copy give the same signals,
## whichever way the change came.

var _run: WeakRef                    ## (the run holds this)
var _told: Dictionary[StringName, Variant] = {}
var _people: Dictionary[String, Array] = {}
var _turned_up: Dictionary[String, int] = {}


func _init(run: Run) -> void:
	_run = weakref(run)
	_told = _things(run)
	_people = _crew(run)
	_turned_up = _arrivals(run)


## Whether there is more to tell than what creeps.
func is_due() -> bool:
	var run := _run.get_ref() as Run
	return _told != _things(run) or _people != _crew(run) or _turned_up != _arrivals(run)


func tell() -> void:
	var run := _run.get_ref() as Run
	var was := _told
	var were := _people
	var had := _turned_up
	_told = _things(run)          # (first, so a listener may change the run again)
	_people = _crew(run)
	_turned_up = _arrivals(run)
	var things := _told
	var people := _people
	var arrivals := _turned_up
	run.changed.emit()
	if things[&"stage"] != was[&"stage"]:
		run.stage_changed.emit(things[&"stage"])
	for stop: int in range(int(was[&"last_stop"]) + 1, int(things[&"last_stop"]) + 1):
		run.stop_reached.emit(stop)
	if things[&"truck"] != was[&"truck"]:
		run.truck_changed.emit()
	if things[&"statue"] != was[&"statue"]:
		run.statue_changed.emit()
	if things[&"cash"] != was[&"cash"]:
		run.cash_changed.emit(things[&"cash"])
	for stop: int in (things[&"angry"] as Array).size():
		if things[&"angry"][stop] > was[&"angry"][stop]:
			run.keeper_angered.emit(stop)
	for who: String in people:
		if people[who] != were.get(who):
			run.person_changed.emit(who)
		if arrivals[who] > int(had.get(who, 0)):
			run.turned_up.emit(who)
	if things[&"over"] and not was[&"over"]:
		if run.ending.loss == RunEnding.Loss.NIGHT:
			run.night_fell.emit()
		run.ended.emit(run.ending)


static func _things(run: Run) -> Dictionary[StringName, Variant]:
	var truck := run.truck
	var statue := run.statue
	return {
		&"stage": run.stage, &"over": run.is_over(), &"last_stop": run.last_stop, &"cash": run.cash, &"stolen": run.stolen.duplicate(), &"angry": run.angry.duplicate(),
		&"truck": [truck.is_empty(), truck.coughs(), truck.parts_off.duplicate()],
		&"statue": [statue.roped, statue.aboard, statue.at, statue.pieces_off.duplicate(), statue.pieces_along.duplicate(), statue.lost],
	}


static func _crew(run: Run) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for each: RunPerson in run.crew:
		out[each.who] = [each.here, each.state, each.is_left, each.beers, each.pill, each.pill_until]
	return out


static func _arrivals(run: Run) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for each: RunPerson in run.crew:
		out[each.who] = each.turned_up
	return out
