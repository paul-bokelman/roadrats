extends Node
## Plays a whole run by itself, on the real road and by the real rules: the scripted driver at the wheel, stops where the crew
## shops and gas is used as a sensible crew would. It writes down how it went (the bad ground it met, what came off, the
## statue, the gas, the day, the buyer's money) and quits.
##   tools/godot.sh --headless --path godot --fixed-fps 120 res://game/trip/playthrough/playthrough.tscn -- --seed=3
##   --top=25   how fast it drives where it can        --floor   the pedal down wherever nothing is in the way
##   --until=2000   only so many metres                --tuning=res://...   other numbers than the rules' own
##   --shops=60  seconds at every stop            --trace=/abs/file.csv  what the engine did, ten times a second
##   --fail=night   the crew dawdles at the first stop until the buyer has left (--day=300: a day of so many seconds)
##   --fail=ledge   at 600 m the statue goes over the side of the ravine (put there; the drop and the rules do the rest)
##   --from=3000 --clock=0.75   only the end: the rig is put at so many metres, at that time of day
##   --no-find      drives past every find (otherwise the first one is walked to, and what lies there is taken)
## With a picture (tools/film.sh, or without --headless) it also measures the frames.

const SAMPLE := 500.0                 ## metres between two lines of the log
const POURS_AT := 15.0                ## litres: then the spare can goes in
const LOW := 30.0                     ## and at a stop already then, before it buys the next
const DEVIL_SPEED := 9.0               ## metres a second past the dust devil
const DEVIL_BEFORE := 160.0           ## metres before its place: there it slows down
const BLOW := 3.0                     ## metres a second lost at once: from here a blow is written down with what was hit
const TOUCHED := 0.5                  ## seconds: what the rig touched that short a while ago is what it hit
const STUCK := 8.0                    ## seconds at a standstill on the road: then the script lifts the rig past it, and counts it
const PAST := 25.0                    ## metres
const MENDS := 12.0                   ## seconds to carry a part back and fit it
const TIES := 8.0                     ## seconds standing to tie a rope that came off
const GIVES_UP := 8                   ## times the statue is fetched before the script gives up
const FETCHES := 30.0                 ## seconds a crew takes to turn round for the statue and rope it again

var _args: Dictionary[String, String] = {}
var _place: TripPlace
var _run: Run
var _driver := RoadDriver.new()
var _me: Player
var _next := 1                        ## the stop ahead
var _busy := false
var _counts: Dictionary[String, int] = {}
var _next_line := 0.0
var _steps := PackedFloat32Array()    ## ms of physics
var _pictures := PackedFloat32Array() ## ms
var _began := 0
var _load_sum := 0.0
var _load_time := 0.0
var _clock := Time.get_ticks_usec()
var _can := true                     ## a full one is on the truck: the spare rides along from the start
var _gas_used: Array[float] = []
var _gas_before := 100.0
var _trace: FileAccess = null
var _trouble: RoadTrouble = null       ## the bad ground it is on
var _stood := 0.0                     ## seconds at a standstill
var _seconds := 0.0                   ## of the physics, since the start
var _touched: Dictionary[Ride, Dictionary] = {}   ## by ride: what it touched (path, class, groups), and when
var _just_put := 0.0                  ## seconds left in which a blow is the script's own doing: it has just set the rig down
var _found := false                   ## a find has been visited
var _failed := false                  ## the failure asked for has been set going


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1) if "=" in arg else ""
	App.begin()
	App.game.next_seed = _args.get("seed", "1").to_int()
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	_place = App.game.here as TripPlace
	_run = _place.run
	if _args.has("tuning"):
		_run._tuning = load(_args["tuning"]) as RunTuning
		_run.truck._tuning = _run._tuning
		_run.statue._tuning = _run._tuning
	if _args.has("day"):                                 # (a shorter day, for the end by nightfall)
		_run._tuning = _run._tuning.duplicate() as RunTuning
		_run._tuning.day_seconds = _args["day"].to_float()
		_run.truck._tuning = _run._tuning
		_run.statue._tuning = _run._tuning
	_me = _place.players.me()
	_me.local.input.script_intent = PlayerIntent.new()
	_run.ended.connect(_on_ended)
	_run.night_fell.connect(func() -> void: _note("night has fallen"))
	_run.truck_changed.connect(func() -> void: _note("truck: empty %s, coughs %s, parts off %s" % [_run.truck.is_empty(), _run.truck.coughs(), _run.truck.parts_off]))
	_run.person_changed.connect(func(who: String) -> void: _note("he: %s, left behind %s, in a seat %s, %.0f m from the truck" % [
			RunPerson.State.keys()[_run.person(who).state], _run.person(who).is_left, _me.seat != null, _me.global_position.distance_to(_place.truck.global_position)]))
	_place.trailer.crashed.connect(_blow.bind(_place.trailer))
	_place.truck.crashed.connect(_blow.bind(_place.truck))
	_run.statue_changed.connect(func() -> void: _note("statue: ropes %d, %s, pieces off %s, along %s" % [
			_run.statue.roped, "aboard" if _run.statue.aboard else "off at %.0f m" % _run.statue.at, _run.statue.pieces_off, _run.statue.pieces_along]))
	await get_tree().create_timer(2.0, false, true).timeout
	_driver.process_physics_priority = -2      # (then this script, then the engine's)
	process_physics_priority = -1
	add_child(_driver)
	if _args.has("trace"):
		_trace = FileAccess.open(_args["trace"], FileAccess.WRITE)
	_driver.setup(_place.truck, _place.trailer, _place.way.road, _place.way.road.slot(&"start").metres)
	_ride_along()
	if _args.has("from"):                                # (only the end of a run: from so many metres, at that time of day)
		var from := _args["from"].to_float()
		_place.put_rig(from)
		_just_put = 3.0
		while _next < _run.route.stops.size() - 1 and _run.route.stops[_next].metres < from + 50.0:
			_next += 1
		await get_tree().create_timer(1.0, false, true).timeout
		_run.set_off_at = _run.now - _args.get("clock", "0").to_float() * _run._tuning.day_seconds
		_found = true
	_began = Time.get_ticks_msec()


func _ride_along() -> void:
	_place.truck.seats.sit(0, _me)


func _physics_process(delta: float) -> void:
	if _run == null or _began == 0 or _run.is_over():
		return
	var metres := _place.way.metres(_place.truck.global_position)
	var clock := Time.get_ticks_usec()
	_steps.append((clock - _clock) * 0.001)
	_clock = clock
	_load_sum += _place.truck.load * delta
	_load_time += delta
	if metres > _next_line:
		_next_line += SAMPLE
		_note("gas %.0f day %.2f cash %d load %.2f" % [_run.truck.gas, _run.day(), _run.cash, _place.truck.load])
	if metres > _args.get("until", "1e9").to_float() or _run.now > 3600.0 or _driver.tipped:
		_finish("tipped over" if _driver.tipped else "stopped")
		return
	var trouble := _place.way.road.trouble_at(_place.way.road.nearest(_place.truck.global_position))
	if trouble != _trouble:
		_trouble = trouble
		if trouble != null:
			_count(String(trouble.kind))
			_note("on %s for %.0f m, hard %.1f" % [trouble.kind, trouble.to - trouble.from, trouble.hard])
	_drive(metres)
	if _trace != null and Engine.get_physics_frames() % 12 == 0:
		_trace.store_line("%.2f,%.1f,%.2f,%.3f,%.3f,%d" % [_run.now, metres, _place.truck.forward_speed(), _driver._controls.go, _place.truck.load, int(_busy)])
	_care()


## A blow of BLOW metres a second or more: what the rig touches at that moment (node path, groups), where along the road,
## and which bad ground or event is there, so that it is somebody's at once.
func _blow(speed: float, ride: Ride) -> void:
	if speed < BLOW or _just_put > 0.0:
		return
	var road := _place.way.road
	var along := road.nearest(ride.global_position)
	var hit: Array[String] = []
	var touched: Dictionary = _touched.get(ride, {})
	for what: String in touched:
		if _seconds - touched[what] < TOUCHED:
			hit.append(what)
	var there: Array[String] = []
	var trouble := road.trouble_at(along)
	if trouble == null:
		trouble = road.trouble_at(along + 25.0)          # (the edge of what begins just ahead)
	if trouble != null:
		there.append("%s (hard %.1f, %.0f to %.0f)" % [trouble.kind, trouble.hard, trouble.from, trouble.to])
	for event: RoadSlot in road.events:
		if absf(event.metres - along) < 120.0:
			there.append("%s %.0f m %s" % [event.id, absf(event.metres - along), "ahead" if event.metres > along else "behind"])
	for stop: RoadSlot in _place.way.slots:
		if absf(stop.metres - along) < 60.0:
			there.append("the stop %s" % stop.id)
	_count("blows")
	_note("BLOW %s loses %.1f m/s at road metre %.0f, going %.1f; touching %s; there: %s" % [ride.name, speed, along, ride.velocity.length(),
			hit if not hit.is_empty() else ["nothing it still touches"], there if not there.is_empty() else ["open road"]])


## As fast as it may, and slower towards the next stop.
func _drive(metres: float) -> void:
	var left := _run.route.stops[_next].metres - metres if _next < _run.route.stops.size() else INF
	var may: float = _args.get("top", "25").to_float()
	for event: RunRoute.Place in _run.route.events:      # (a crew sees the dust devil ahead and takes it slowly)
		if event.kind == &"dust_devil" and metres > event.metres - DEVIL_BEFORE and metres < event.metres + 40.0:
			may = minf(may, DEVIL_SPEED)
	if _busy:
		may = 0.0
	elif left < 200.0:
		may = minf(may, sqrt(maxf(left, 0.0) * 2.0 * 2.5))
	_driver.top = may
	_driver._controls.handbrake = _busy
	if _busy:
		_driver._controls.go = 0.0
	if _args.has("floor") and _driver._controls.go > 0.0 and not _busy and left > 60.0:
		_driver._controls.go = 1.0
	if left < 6.0 and _place.truck.velocity.length() < 0.8 and not _busy and _next < _run.route.stops.size() - 1:
		_shop(_next)


func _process(delta: float) -> void:
	if _began != 0 and DisplayServer.get_name() != "headless":
		_pictures.append(delta * 1000.0)


## On the way: the spare can when the tank is low, a rope that came off, the statue when it fell off, and a truck that
## hangs on something.
func _care() -> void:
	_pour(POURS_AT)
	_just_put = maxf(_just_put - get_physics_process_delta_time(), 0.0)
	_seconds += get_physics_process_delta_time()
	for ride: Ride in [_place.truck, _place.trailer]:    # (what each touches, kept a moment: a blow is told a step or two later)
		for body: Node3D in ride.get_colliding_bodies():
			if body is not Ride:
				var groups := body.get_groups().filter(func(group: StringName) -> bool: return not String(group).begins_with("_"))
				var path := _place.get_path_to(body) if _place.is_ancestor_of(body) else body.get_path()
				(_touched.get_or_add(ride, {}) as Dictionary)["%s %s %s" % [path, body.get_class(), groups]] = _seconds
	if _busy:
		_stood = 0.0
		return
	var statue := _run.statue
	var ropes := Lashing.of(_place.cargo)
	if _args.get("fail", "") == "ledge" and not _failed and _run.truck.metres > 600.0:
		_failed = true
		_over_the_side()
		return
	if not _found and not _args.has("no-find") and _visits():
		return
	if not statue.aboard and not statue.lost:
		if _counts.get("statue fetched", 0) >= GIVES_UP:
			_finish("the statue would not stay on")
			return
		_fetch()
	elif statue.aboard and ropes != null and ropes.count() < _run._tuning.ropes:
		_tie()
	elif not _run.truck.parts_off.is_empty():
		_mend()
	_stood = _stood + get_physics_process_delta_time() if _place.truck.velocity.length() < 0.5 and _run.truck.engine_runs() else 0.0
	if _stood > STUCK:
		_stood = 0.0
		_count("stuck")
		_note("stuck: the script lifts the rig %.0f m on" % PAST)
		_just_put = 3.0
		_place.put_rig(_run.truck.metres + PAST)


## The first find the truck comes past: stop, walk over, take the gas can and the cash that lie there, walk back.
func _visits() -> bool:
	var road := _place.way.road
	var along := road.nearest(_place.truck.global_position)
	var finds := road.finds()
	for i in finds.size():
		if absf(finds[i].metres - along) < 15.0:
			_found = true
			_visit(i)
			return true
	return false


func _visit(number: int) -> void:
	_busy = true
	await _stand()
	var find := _place.finds.all()[number]
	var away := find.global_position.distance_to(_place.truck.global_position)
	_place.truck.seats.empty(_me)
	await get_tree().create_timer(away / 4.0, false, true).timeout          # (the walk there)
	_me.put_at(Transform3D(Basis.IDENTITY, find.global_position + find.global_basis.z * 6.5 + Vector3.UP * 0.3))
	_me.yaw = find.global_rotation.y                 # (he looks at it)
	await get_tree().create_timer(3.0, false, true).timeout
	var lies: Array[StringName] = []
	for thing: Thing in Thing.all.duplicate():
		if thing.ride != null or thing.global_position.distance_to(find.global_position) > 12.0:
			continue
		lies.append(thing.kind)
		if thing.def.money > 0:
			_place.things.pocket(thing, _me)
		elif thing.kind == &"gas_can" and not _can:
			_can = true
			_place.things.take_away(thing)
			_count("cans found")
	_count("finds visited")
	_note("at the find '%s' (%s), %.0f m from the truck: %s lie there; the wad is $%d" % [find.id, road_kind(number), away, lies, _run.cash])
	await get_tree().create_timer(away / 4.0, false, true).timeout          # (and back)
	_place.truck.seats.sit(0, _me)
	_busy = false


func road_kind(number: int) -> StringName:
	return _place.way.road.finds()[number].kind


## The statue goes over the side at the ravine: it is put in the air beside the bridge, and falls where nobody comes.
func _over_the_side() -> void:
	_busy = true
	var bridge := _place.way.road.slot(&"ravine").place.origin
	var beside := bridge
	var nearest := INF
	for drop: Node in get_tree().get_nodes_in_group(Drop.GROUP):      # (the nearest part of a drop that is open to the sky)
		for part: Node in drop.get_children():
			var shape := part as CollisionShape3D
			if shape == null:
				continue
			var at := shape.global_position
			var top := at.y + (shape.shape as BoxShape3D).size.y * 0.5
			var away := Vector2(at.x - bridge.x, at.z - bridge.z).length()
			if top > _place.desert.height(at.x, at.z) + 1.5 and away < nearest:
				nearest = away
				beside = Vector3(at.x, top + 2.0, at.z)
	_note("the statue goes over the side, %.0f m from the bridge: put at %s, the ground there is at %.1f, the bridge at %.1f" % [nearest, beside, _place.desert.height(beside.x, beside.z), bridge.y])
	_place.untie_cargo()
	_place.desert.prepare_solid(beside)
	_place.cargo.put_at(Transform3D(Basis.IDENTITY, beside))
	await get_tree().create_timer(20.0, false, true).timeout
	if not _run.is_over():
		_finish("the statue was put over the side and the run did not end: it lies at %s, lost %s" % [_place.cargo.global_position, _run.statue.lost])


## The statue lies on the road: back to it, heave it up, rope it.
func _fetch() -> void:
	_busy = true
	_count("statue fetched")
	await get_tree().create_timer(3.0, false, true).timeout
	_just_put = 3.0
	_place.put_rig(_run.statue.at + 9.0)
	await get_tree().create_timer(1.5, false, true).timeout
	if not _place.cargo.heave(_me):
		_count("statue put back by the script")
		_place.load_cargo()
	await get_tree().create_timer(FETCHES, false, true).timeout
	var ropes := Lashing.of(_place.cargo)
	for rope in _run._tuning.ropes:                      # (so many at most: a rope that says yes and doesn't hold is not tried for ever)
		if not _run.statue.aboard or ropes.count() >= _run._tuning.ropes or not ropes.tie(_me):
			break
		_count("ropes tied")
	_note("the statue is %s, ropes %d" % ["aboard again" if _run.statue.aboard else "still off", _run.statue.roped])
	_busy = false


## Parts lie on the road: stop, and put each back by hand.
func _mend() -> void:
	_busy = true
	await _stand()
	for id: StringName in _run.truck.parts_off.duplicate():
		await get_tree().create_timer(MENDS, false, true).timeout
		for ride: Ride in [_place.truck, _place.trailer]:
			if ride.parts.find(id) != null:
				ride.parts.fit(id)
		_count("parts fitted")
	_busy = false


## Until the truck stands, or as good as: on bad ground and in the dust devil it never quite does.
func _stand() -> void:
	var waited := 0.0
	while _place.truck.velocity.length() > 0.3 and waited < 6.0:
		await get_tree().physics_frame
		waited += get_physics_process_delta_time()


## A rope is off: stop, tie it, go on.
func _tie() -> void:
	_busy = true
	await _stand()
	await get_tree().create_timer(TIES, false, true).timeout
	var ropes := Lashing.of(_place.cargo)
	if _run.statue.aboard and not ropes.holds() and not ropes.can_tie():     # (it lies on the deck: it is stood up first)
		_count("statue stood up")
		if not _place.cargo.heave(_me):
			_count("statue put back by the script")
			_place.load_cargo()
		await get_tree().create_timer(FETCHES, false, true).timeout
	for rope in _run._tuning.ropes:                      # (so many at most: a rope that says yes and doesn't hold is not tried for ever)
		if not _run.statue.aboard or ropes.count() >= _run._tuning.ropes or not ropes.tie(_me):
			break
		_count("ropes tied")
	_busy = false


func _pour(below: float) -> void:
	if _can and _run.truck.gas < below and _run.pour_can():
		_can = false
		_count("fills")
		_gas_before += _run._tuning.can_litres


func _shop(stop: int) -> void:
	_busy = true
	_next += 1
	_gas_used.append(_gas_before - _run.truck.gas)
	_note("at %s, %.1f l used since the last" % [_run.route.stops[stop].title, _gas_used[-1]])
	var filled := 0
	while _run.buy(stop, &"gas"):                        # (a pump that blew up sells none: the rules refuse)
		filled += 1
	_count("fills", int(filled > 0))
	_pour(LOW)
	_can = _can or _run.buy(stop, &"can")
	_gas_before = _run.truck.gas
	if _args.get("fail", "") == "night":
		_note("the crew dawdles here until dark")
		return                                           # (busy for good: the day runs out)
	await get_tree().create_timer(_args.get("shops", "60").to_float(), false, true).timeout
	_busy = false


func _on_ended(ending: RunEnding) -> void:
	for line: RunEnding.Line in ending.lines:
		print("[run]   %s: %s ($%d)" % [line.label, line.value, line.dollars])
	var waited := 0.0
	while _place.ending.board == null and waited < 30.0:
		await get_tree().physics_frame
		waited += get_physics_process_delta_time()
	var board := _place.ending.board
	if board == null:
		print("[run] no receipt came within 30 s")
	else:
		await get_tree().create_timer(6.0, true, true).timeout
		print("[run] the receipt after %.1f s: '%s', stamped %s, total %s, rank '%s'" % [waited, (board.get_node("%Title") as Label).text,
				(board.get_node("%Stamp") as Label).text, (board.get_node("%Total") as Label).text, (board.get_node("%Rank") as Label).text if (board.get_node("%Rank") as Label).visible else ""])
	_finish("%s, $%d: %s" % ["delivered" if ending.is_delivered() else "lost (%s)" % RunEnding.Loss.keys()[ending.loss], ending.total, ending.rank])


func _finish(how: String) -> void:
	_gas_used.append(_gas_before - _run.truck.gas)
	_steps.sort()
	_pictures.sort()
	print("[run] seed %d %s at %.0f m of %.0f; %s on the road; %s; load %.2f on average; day %.2f; gas %s; strayed %.1f m" % [
			_place.the_seed, how, _run.truck.metres, _run.route.buyer().metres, RunEnding.clock(_run.road_seconds()), _counts,
			_load_sum / maxf(_load_time, 0.01), _run.day(), _gas_used.map(func(litres: float) -> int: return roundi(litres)), _driver.strayed])
	print("[run] stops: %s" % ", ".join(_run.route.stops.map(func(stop: RunRoute.Place) -> String: return "%s %d" % [stop.kind, roundi(stop.metres)])))
	print("[run] events: %s; finds at %s" % [", ".join(_run.route.events.map(func(event: RunRoute.Place) -> String: return "%s %d" % [event.kind, roundi(event.metres)])),
			_place.way.road.finds().map(func(find: RoadSlot) -> int: return roundi(find.metres - _place.way.road.slot(&"start").metres))])
	print("[run] the hardest knock by ground (m/s lost): %s; parts off %s; statue: ropes %d, pieces off %s; finds with loot %d of %d" % [
			_driver.hardest, _run.truck.parts_off, _run.statue.roped, _run.statue.pieces_off, _place.loot.laid.size(), _place.finds.all().size()])
	print("[run] ms from one step to the next: %s; pictures ms: %s; it took %d s" % [_spread(_steps), _spread(_pictures), (Time.get_ticks_msec() - _began) / 1000])
	get_tree().quit()


func _spread(sorted: PackedFloat32Array) -> String:
	if sorted.is_empty():
		return "none"
	return "%.2f half, %.2f in 95 of 100, %.2f in 99, %.2f at worst" % [sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.95)], sorted[int(sorted.size() * 0.99)], sorted[-1]]


func _count(what: String, more := 1) -> void:
	_counts[what] = _counts.get(what, 0) + more


func _note(what: String) -> void:
	print("[run] %s %6.0f m  %4.1f m/s  %s" % [RunEnding.clock(_run.now), _run.truck.metres, _place.truck.forward_speed(), what])
