extends Node
## Plays a whole run by itself, on the real road and by the real rules: the scripted driver at the wheel, stops where the crew
## shops and gas is used as a sensible crew would. It writes down how it went (the bad ground it met, what came off, the
## statue, the gas, the day, the buyer's money) and quits.
##   tools/godot.sh --headless --path godot --fixed-fps 120 res://game/trip/playthrough/playthrough.tscn -- --seed=3
##   --top=25   how fast it drives where it can        --floor   the pedal down wherever nothing is in the way
##   --until=2000   only so many metres                --tuning=res://...   other numbers than the rules' own
##   --shops=60  seconds at every stop            --trace=/abs/file.csv  what the engine did, ten times a second
## With a picture (tools/film.sh, or without --headless) it also measures the frames.

const SAMPLE := 500.0                 ## metres between two lines of the log
const POURS_AT := 15.0                ## litres: then the spare can goes in
const LOW := 30.0                     ## and at a stop already then, before it buys the next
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
	_me = _place.players.me()
	_me.local.input.script_intent = PlayerIntent.new()
	_run.ended.connect(_on_ended)
	_run.night_fell.connect(func() -> void: _note("night has fallen"))
	_run.truck_changed.connect(func() -> void: _note("truck: empty %s, coughs %s, parts off %s" % [_run.truck.is_empty(), _run.truck.coughs(), _run.truck.parts_off]))
	_run.person_changed.connect(func(who: String) -> void: _note("he: %s, left behind %s, in a seat %s, %.0f m from the truck" % [
			RunPerson.State.keys()[_run.person(who).state], _run.person(who).is_left, _me.seat != null, _me.global_position.distance_to(_place.truck.global_position)]))
	_place.trailer.crashed.connect(func(speed: float) -> void: _note("the trailer crashes: %.1f m/s" % speed))
	_place.truck.crashed.connect(func(speed: float) -> void: _note("the truck crashes: %.1f m/s" % speed))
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


## As fast as it may, and slower towards the next stop.
func _drive(metres: float) -> void:
	var left := _run.route.stops[_next].metres - metres if _next < _run.route.stops.size() else INF
	var may: float = _args.get("top", "25").to_float()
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
	if _busy:
		_stood = 0.0
		return
	var statue := _run.statue
	var ropes := Lashing.of(_place.cargo)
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
		_place.put_rig(_run.truck.metres + PAST)


## The statue lies on the road: back to it, heave it up, rope it.
func _fetch() -> void:
	_busy = true
	_count("statue fetched")
	await get_tree().create_timer(3.0, false, true).timeout
	_place.put_rig(_run.statue.at + 9.0)
	await get_tree().create_timer(1.5, false, true).timeout
	if not _place.cargo.heave(_me):
		_count("statue put back by the script")
		_place.load_cargo()
	await get_tree().create_timer(FETCHES, false, true).timeout
	var ropes := Lashing.of(_place.cargo)
	while _run.statue.aboard and ropes.count() < _run._tuning.ropes and ropes.tie(_me):
		_count("ropes tied")
	_note("the statue is %s, ropes %d" % ["aboard again" if _run.statue.aboard else "still off", _run.statue.roped])
	_busy = false


## Parts lie on the road: stop, and put each back by hand.
func _mend() -> void:
	_busy = true
	while _place.truck.velocity.length() > 0.3:
		await get_tree().physics_frame
	for id: StringName in _run.truck.parts_off.duplicate():
		await get_tree().create_timer(MENDS, false, true).timeout
		for ride: Ride in [_place.truck, _place.trailer]:
			if ride.parts.find(id) != null:
				ride.parts.fit(id)
		_count("parts fitted")
	_busy = false


## A rope is off: stop, tie it, go on.
func _tie() -> void:
	_busy = true
	while _place.truck.velocity.length() > 0.3:
		await get_tree().physics_frame
	await get_tree().create_timer(TIES, false, true).timeout
	var ropes := Lashing.of(_place.cargo)
	while _run.statue.aboard and ropes.count() < _run._tuning.ropes and ropes.tie(_me):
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
	while _run.buy(stop, &"gas"):
		filled += 1
	_count("fills", int(filled > 0))
	_pour(LOW)
	_can = _can or _run.buy(stop, &"can")
	_gas_before = _run.truck.gas
	await get_tree().create_timer(_args.get("shops", "60").to_float(), false, true).timeout
	_busy = false


func _on_ended(ending: RunEnding) -> void:
	for line: RunEnding.Line in ending.lines:
		print("[run]   %s: %s ($%d)" % [line.label, line.value, line.dollars])
	_finish("%s, $%d: %s" % ["delivered" if ending.is_delivered() else "lost", ending.total, ending.rank])


func _finish(how: String) -> void:
	_gas_used.append(_gas_before - _run.truck.gas)
	_steps.sort()
	_pictures.sort()
	print("[run] seed %d %s at %.0f m of %.0f; %s on the road; %s; load %.2f on average; day %.2f; gas %s; strayed %.1f m" % [
			_place.the_seed, how, _run.truck.metres, _run.route.buyer().metres, RunEnding.clock(_run.road_seconds()), _counts,
			_load_sum / maxf(_load_time, 0.01), _run.day(), _gas_used.map(func(litres: float) -> int: return roundi(litres)), _driver.strayed])
	print("[run] stops: %s" % ", ".join(_run.route.stops.map(func(stop: RunRoute.Place) -> String: return "%s %d" % [stop.kind, roundi(stop.metres)])))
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
