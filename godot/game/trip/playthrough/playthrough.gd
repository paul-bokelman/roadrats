extends Node
## Plays a whole run by itself, on the real road and by the real rules: the scripted driver at the wheel, stops where the crew
## shops, meat and gas and water used as a sensible crew would. It writes down how it went and quits.
##   tools/godot.sh --headless --path godot --fixed-fps 120 res://game/trip/playthrough/playthrough.tscn -- --seed=3
##   --top=25   how fast it drives where it can        --floor   the pedal down wherever nothing is in the way
##   --until=2000   only so many metres                --tuning=res://...   other numbers than the rules' own
##   --shops=60  seconds at every stop            --trace=/abs/file.csv  what the engine did, ten times a second
## With a picture (tools/film.sh, or without --headless) it also measures the frames.

const SAMPLE := 500.0                 ## metres between two lines of the log
const POURS_AT := 15.0                ## litres: then the spare can goes in
const LOW := 30.0                     ## and at a stop already then, before it buys the next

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
var _heat_most := 0.0
var _meat := 0                       ## pieces the crew has with it
var _can := false                    ## a full one is on the truck
var _gas_used: Array[float] = []
var _gas_before := 100.0
var _trace: FileAccess = null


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
		_run.tiger._tuning = _run._tuning
	_me = _place.players.me()
	_me.local.input.script_intent = PlayerIntent.new()
	_run.ended.connect(_on_ended)
	_run.mood_changed.connect(func(mood: RunTiger.Mood) -> void: _note("mood %s" % RunTiger.Mood.keys()[mood]))
	_run.truck_changed.connect(func() -> void: _note("truck: empty %s, steams %s, boiled %s, damage %.2f" % [_run.truck.is_empty(), _run.truck.is_steaming(), _run.truck.boiled, _run.truck.damage]))
	_run.person_changed.connect(func(who: String) -> void: _note("he: %s, left behind %s, in a seat %s, %.0f m from the truck" % [
			RunPerson.State.keys()[_run.person(who).state], _run.person(who).is_left, _me.seat != null, _me.global_position.distance_to(_place.truck.global_position)]))
	(_place.get_node(^"Events") as RoadEvents).cargo_battered.connect(func(speed: float) -> void: _note("the trailer is battered: %.1f m/s" % speed))
	_place.trailer.crashed.connect(func(speed: float) -> void: _note("the trailer crashes: %.1f m/s" % speed))
	_place.truck.crashed.connect(func(speed: float) -> void: _note("the truck crashes: %.1f m/s" % speed))
	_run.cage_changed.connect(func() -> void: _note("cage: straps %d, %s, damage %.2f" % [_run.tiger.straps, RunTiger.Cage.keys()[_run.tiger.cage], _run.tiger.damage]))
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
	_heat_most = maxf(_heat_most, _run.truck.heat)
	if metres > _next_line:
		_next_line += SAMPLE
		_note("gas %.0f heat %.2f hunger %.2f cash %d load %.2f" % [_run.truck.gas, _run.truck.heat, _run.tiger.hunger, _run.cash, _place.truck.load])
	if metres > _args.get("until", "1e9").to_float() or _run.now > 3600.0 or _driver.tipped:
		_finish("tipped over" if _driver.tipped else "stopped")
		return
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


## On the way: water or a rest when it steams, meat when it is angry, straps that came off.
func _care() -> void:
	if not _busy and (_run.truck.boiled or _run.truck.heat > 0.92):
		_rest()
	_pour(POURS_AT)
	if _run.tiger.mood() == RunTiger.Mood.ANGRY and _meat > 0 and _run.throw_meat():
		_meat -= 1
		_count("meals")
	if _run.tiger.straps < _run._tuning.straps and _run.tiger.mood() < RunTiger.Mood.ANGRY and _run.tiger.cage == RunTiger.Cage.ABOARD:
		_run.fasten_strap()
		_count("straps fastened")


func _pour(below: float) -> void:
	if _can and _run.truck.gas < below and _run.pour_can():
		_can = false
		_count("fills")
		_gas_before += 50.0


func _rest() -> void:
	_busy = true
	_count("rests")
	var from := _run.now
	while _run.truck.heat > 0.35 and not _run.is_over():
		await get_tree().physics_frame
	_note("rested %.0f s" % (_run.now - from))
	_busy = false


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
	while _meat < 2 and _run.buy(stop, &"meat"):
		_meat += 1
		_count("meat bought")
	_run.pour_water()
	_gas_before = _run.truck.gas
	await get_tree().create_timer(_args.get("shops", "60").to_float(), false, true).timeout
	_busy = false


func _on_ended(ending: RunEnding) -> void:
	for line: RunEnding.Line in ending.lines:
		print("[run]   %s: %s (%d)" % [line.label, line.value, line.points])
	_finish("%s, %d points: %s" % ["delivered" if ending.is_delivered() else "lost", ending.total, ending.rank])


func _finish(how: String) -> void:
	_gas_used.append(_gas_before - _run.truck.gas)
	_steps.sort()
	_pictures.sort()
	print("[run] seed %d %s at %.0f m of %.0f; %s on the road; %s; load %.2f on average; most heat %.2f; gas %s; strayed %.1f m" % [
			_place.the_seed, how, _run.truck.metres, _run.route.buyer().metres, RunEnding.clock(_run.road_seconds()), _counts,
			_load_sum / maxf(_load_time, 0.01), _heat_most, _gas_used.map(func(litres: float) -> int: return roundi(litres)), _driver.strayed])
	print("[run] stops at %s" % [_run.route.stops.map(func(stop: RunRoute.Place) -> int: return roundi(stop.metres))])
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
