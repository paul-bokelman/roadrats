class_name PerfRun
extends Node
## Measures the game at its heaviest against the budget (docs/ARCHITECTURE.md, Performance): tools/perf.sh [seed] [--basic]
## A real run with four on the rig, the tiger out, twenty loose things and the radio on: a stop with its keeper, then the road
## through the stampede. The camera looks all round from above the cargo, so that crew, tiger, herd and stop all come into view. Between the two,
## at the stop, what each part costs.
## Nothing is shown and nothing waits for a screen: pictures come as fast as the machine can make them.

const STOP := &"diner"
const LOOSE: Array[StringName] = [&"crate", &"hay_bale", &"beer", &"cooler", &"rock"]
const WARMS := 3.0                   ## seconds not measured after every cut: shaders, loading, things that settle
const STOPS_FOR := 20.0
const DRIVES_FOR := 65.0
const BEFORE := 330.0                ## metres before the stampede's middle
const TOP := 11.0                    ## metres a second
const TURNS := TAU / 16.0            ## of the head, a second
const PARTS_FROM := Vector3(-9.0, 3.5, 14.0)       ## of the stop's middle: all of it, the rig and the crew in view
const TRIES := 6                     ## for each part of the costs: with it and without it, in turn
const TRY_FRAMES := 40

const FRAME_MS := 16.6               ## the budget, at the 99th percentile: the graphics card, and the picture
const PROCESSOR_MS := 8.0            ## scripts, two steps and preparing the picture
const STEP_MS := 1.5
const SCRIPTS_MS := 3.0
const DRAWS := 1000.0
const TRIANGLES := 2.5
const PAUSE_MS := 33.0               ## a picture that takes longer is felt: told one by one

var _place: TripPlace
var _stop: Stop
var _me: Player
var _friends: Array[Player] = []
var _loose: Array[Thing] = []
var _camera := Camera3D.new()
var _yaw := 0.0
var _measures := false
var _turns := false
var _samples: Dictionary[String, PackedFloat64Array] = {}
var _steps := PackedFloat64Array()
var _frame_began := 0
var _step_began := 0
var _last := 0
var _scripts := 0.0
var _own := 0
var _pauses: Array[String] = []
var _since := 0.0
var _in_steps := 0.0                 ## ms, in this picture
var _steps_took := 0.0
var _pictures := ""                  ## --pictures=/abs/dir: what was measured, to look at. The numbers are worth nothing then
var _next_picture := 0.0
var _called := ""


func _ready() -> void:
	process_priority = 1000                    # (after everything else: the picture is drawn from here)
	set_process(false)
	Settings.graphics = Settings.Graphics.LOW if "--basic" in OS.get_cmdline_user_args() else Settings.Graphics.MEDIUM
	App.begin()
	var args := OS.get_cmdline_user_args()
	App.game.next_seed = args[0].to_int() if not args.is_empty() else 1
	for arg: String in args:
		if arg.begins_with("--pictures="):
			_pictures = arg.get_slice("=", 1)
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	_place = App.game.here as TripPlace
	_me = _place.players.me()
	_me.local.input.script_intent = PlayerIntent.new()
	_listen()
	await _at_the_stop()
	await _parts()
	await _through_the_herd()
	get_tree().quit()


## The engine's own monitors won't do: its script time counts waiting for the screen, its physics time is each second's worst.
func _listen() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_tree().physics_frame.connect(func() -> void:
		_close_step()
		_step_began = Time.get_ticks_usec())
	get_tree().process_frame.connect(func() -> void:
		_close_step()
		_steps_took = _in_steps
		_in_steps = 0.0
		_frame_began = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _scripts = (Time.get_ticks_usec() - _frame_began - _own) * 0.001)
	RenderingServer.render_loop_enabled = false
	set_process(true)


func _close_step() -> void:
	if _step_began > 0:
		var took := (Time.get_ticks_usec() - _step_began) * 0.001
		_in_steps += took
		if _measures:
			_steps.append(took)
	_step_began = 0


func _process(delta: float) -> void:
	var began := Time.get_ticks_usec()
	if _turns:
		_yaw = wrapf(_yaw + TURNS * delta, -PI, PI)
		_camera.global_transform = _place.truck.shown_transform() * Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -0.2), Vector3(0.0, _place.truck.deck_height + 2.6, -1.8))
	if _measures and _last > 0:
		_sample((began - _last) * 0.001)
	_last = began
	_own = Time.get_ticks_usec() - began
	RenderingServer.force_draw(false, delta)
	if _pictures != "" and _measures and _since > _next_picture:
		_next_picture = _since + 6.0
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_pictures, _called, roundi(_since)])


func _sample(picture: float) -> void:
	var view := get_viewport().get_viewport_rid()
	var drawing := RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
	_since += picture * 0.001
	if picture > PAUSE_MS:
		_pauses.append("%.1f s in: %.0f ms (steps %.0f, the scripts of the picture before %.0f, its drawing %.0f)" % [_since, picture, _steps_took, _scripts, drawing])
	_add("picture", picture)
	_add("card", RenderingServer.viewport_get_measured_render_time_gpu(view))
	_add("scripts", _scripts)
	_add("drawing", drawing)
	_add("draws", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_add("triangles", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6)


func _add(what: String, value: float) -> void:
	if not _samples.has(what):
		_samples[what] = PackedFloat64Array()
	_samples[what].append(value)


# --- What happens -------------------------------------------------------------------------------------------------------

func _at_the_stop() -> void:
	_stop = _place.get_node(NodePath(TripWay.STOPS.find_key(STOP) as StringName)) as Stop
	_place.desert.prepare_solid(_stop.global_position)
	_place.truck.put_at(_stop.parked(RigWay.nose_of(_place.truck)).translated_local(Vector3.UP * 0.05))
	_place.trailer.put_behind(_place.truck)
	_place.truck.handbrake_on = true
	_man_the_rig()
	_place.music.radio.play_quietly()
	await _wait(WARMS)
	_let_it_out()
	_turns = true
	await _wait(WARMS)
	await _measure("At the stop (%s)" % STOP, STOPS_FOR)


func _man_the_rig() -> void:
	for slot in range(1, 4):
		var friend := Player.create(slot, Net.HOST)      # (all four are this machine's, or the one at the wheel takes the truck away)
		_place.add_child(friend)
		friend.local.input.script_intent = PlayerIntent.new()
		(friend.look as PlayerFigure).figure.set_own(false)          # (seen by somebody else: with a head)
		_place.desert.follow(friend)
		_friends.append(friend)
	var truck := _place.truck
	truck.seats.sit(0, _friends[0])
	truck.seats.sit(1, _friends[1])
	_friends[2].put_on(truck, Transform3D(Basis.IDENTITY, Vector3(-0.6, truck.deck_height + 0.02, -0.5)))
	_me.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.5, truck.deck_height + 0.02, -1.6)))
	(_me.look as PlayerFigure).figure.set_own(false)
	_camera.fov = 75.0
	_camera.far = Desert.SIGHT
	add_child(_camera)
	_camera.make_current()
	for i in 20:
		var at := Vector3(-0.75 + (i % 4) * 0.5, truck.deck_height + 0.1 + floorf(i / 8.0) * 0.55, -2.6 - (floori(i / 4.0) % 2) * 0.6)
		_loose.append(_place.things.put_out(LOOSE[i % LOOSE.size()], Transform3D(Basis.IDENTITY, at), Vector3.ZERO, truck))


## On the trailer beside its cage, awake; it hunts nobody, so that every measurement has all four.
func _let_it_out() -> void:
	_place.run.set_latch(false)
	_place.run.open_door()
	_place.tiger.hunts = func(_who: Player) -> bool: return false
	_place.tiger.put_on(_place.trailer, Transform3D(Basis(Vector3.UP, 0.0), Vector3(0.0, _place.trailer.deck_height + 0.05, 1.2)))


func _through_the_herd() -> void:
	var road := _place.way.road
	var from := road.slot(&"stampede").metres - BEFORE
	_place.desert.prepare_solid(road.at(from).origin)
	_place.truck.handbrake_on = false
	var driver := RoadDriver.new()
	add_child(driver)
	driver.top = TOP
	driver.setup(_place.truck, _place.trailer, road, from)
	await _wait(0.5)
	_place.run.truck.gas = RunTuning.standard().tank          # (the rules think it drove all the way here)
	_place.run.truck.heat = 0.0
	await _wait(WARMS)
	await _measure("On the road, through the stampede", DRIVES_FOR)
	print("  (went %.0f m; the herd %s; %d of 3 friends, %d of 20 things and the tiger %s aboard)" % [driver.along - from,
			"came" if _place.get_node(^"Events/Stampede").seconds > 0.0 else "DID NOT COME",
			_friends.filter(func(each: Player) -> bool: return each.ride != null).size(),
			_loose.filter(func(each: Thing) -> bool: return is_instance_valid(each) and each.ride != null).size(),
			"still" if _place.tiger.ride != null else "no longer"])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout


# --- What it says -------------------------------------------------------------------------------------------------------

func _measure(what: String, seconds: float) -> void:
	_samples.clear()
	_steps.clear()
	_pauses.clear()
	_since = 0.0
	_next_picture = 0.0
	_called = what.get_slice(" ", 0) + what.get_slice(" ", 1)
	_last = 0
	_measures = true
	await _wait(seconds)
	_measures = false
	print("\n%s: %d pictures, %d steps; %s, %s, graphics %s, %s" % [what, _samples["picture"].size(), _steps.size(), RenderingServer.get_video_adapter_name(),
			RenderingServer.get_current_rendering_method(), Settings.Graphics.find_key(Settings.graphics), get_window().size])
	print("%-46s %8s %8s %8s %8s" % ["", "average", "99%", "worst", "budget"])
	var whole := PackedFloat64Array()
	var step := _average(_steps)
	for i in _samples["scripts"].size():
		whole.append(_samples["scripts"][i] + _samples["drawing"][i] + 2.0 * step)
	_line("a picture, as fast as it can (ms)", _samples["picture"], FRAME_MS)
	_line("graphics card (ms)", _samples["card"], FRAME_MS)
	_line("processor, at 60 pictures a second (ms)", whole, PROCESSOR_MS)
	_line("  a physics step, its scripts included (ms)", _steps, STEP_MS)
	_line("  scripts of a picture (ms)", _samples["scripts"], SCRIPTS_MS)
	_line("  preparing the drawing (ms)", _samples["drawing"])
	_line("draw calls", _samples["draws"], DRAWS)
	_line("triangles (million)", _samples["triangles"], TRIANGLES)
	print("%-46s %8.0f %s" % ["memory (MB)", Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			"and %.0f on the graphics card" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	print("%d pauses over %.0f ms%s" % [_pauses.size(), PAUSE_MS, "" if _pauses.is_empty() else ":"])
	for pause: String in _pauses.slice(0, 12):
		print("  " + pause)


func _average(values: PackedFloat64Array) -> float:
	var sum := 0.0
	for value: float in values:
		sum += value
	return sum / maxi(values.size(), 1)


func _line(title: String, values: PackedFloat64Array, budget := 0.0) -> void:
	var sorted := values.duplicate()
	sorted.sort()
	var high := sorted[int((sorted.size() - 1) * 0.99)]
	print("%-46s %8.2f %8.2f %8.2f %8s%s" % [title, _average(values), high, sorted[-1], str(budget) if budget > 0.0 else "",
			"  OVER" if budget > 0.0 and high > budget else ""])


# --- What each part costs -----------------------------------------------------------------------------------------------

## Standing at the stop and looking at the same thing: with a part and without it, in turn. Hidden and still.
func _parts() -> void:
	_turns = false
	_camera.look_at_from_position(_stop.global_transform * PARTS_FROM, _place.truck.global_position.lerp(_place.trailer.global_position, 0.5) + Vector3.UP)
	var air := (_place.get_node(^"Air/World") as WorldEnvironment).environment
	var sun := _place.get_node(^"Air/Sun") as DirectionalLight3D
	var parts: Dictionary[String, Callable] = {
		"nothing (how far to trust these)": func(_on: bool) -> void: pass,
		"the sun's shadows": func(on: bool) -> void: sun.shadow_enabled = on,
		"contact shading": _switch_of(air, &"ssao_enabled"),
		"bloom": _switch_of(air, &"glow_enabled"),
		"the ground, the road and the scenery": func(on: bool) -> void: _place.desert.visible = on,
		"the stops": func(on: bool) -> void: _show(_place.stops, on),
		"the keepers": func(on: bool) -> void: _still([_place.get_node(^"Keepers")], on),
		"three friends": func(on: bool) -> void: _still(_friends, on),
		"the tiger": func(on: bool) -> void: _still([_place.tiger], on),
		"twenty loose things": func(on: bool) -> void: _show(_loose, on),
		"the truck, the trailer and the cage": func(on: bool) -> void: _show([_place.truck, _place.trailer, _place.cargo], on),
		"the interface": func(on: bool) -> void: _still([_place.hud], on),
	}
	if _pictures != "":
		await _wait(0.5)
		get_viewport().get_texture().get_image().save_jpg(_pictures + "/Parts.jpg")
		_turns = true
		return
	print("\nWhat each part costs at the stop, all else as it is (ms; draw calls)")
	print("%-40s %8s %8s %8s %8s %8s" % ["", "card", "scripts", "drawing", "a step", "draws"])
	for part: String in parts:
		var with_it: Array[PackedFloat64Array] = []
		var without: Array[PackedFloat64Array] = []
		for i in TRIES:
			with_it.append(await _look())
			parts[part].call(false)
			without.append(await _look())
			parts[part].call(true)
		var costs: Array[float] = []
		for k in 5:
			costs.append(_middle(with_it, k) - _middle(without, k))
		print("%-40s %8.2f %8.2f %8.2f %8.2f %8.0f" % [part, costs[0], costs[1], costs[2], costs[3], costs[4]])
	_turns = true


func _switch_of(air: Environment, what: StringName) -> Callable:
	var was: bool = air.get(what)
	return func(on: bool) -> void: air.set(what, on and was)


func _show(nodes: Array, on: bool) -> void:
	for node: Node3D in nodes:
		if is_instance_valid(node):
			node.visible = on


func _still(nodes: Array, on: bool) -> void:
	for node: Node in nodes:
		node.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		for part: Node in [node] + node.get_children():
			if part is Node3D or part is CanvasLayer:
				part.set(&"visible", on)


## The card, the scripts, the drawing, a step and the draw calls, for a moment.
func _look() -> PackedFloat64Array:
	for i in 6:
		await get_tree().process_frame                  # (the card's time comes some pictures late)
	_samples.clear()
	_steps.clear()
	_measures = true
	for i in TRY_FRAMES:
		await get_tree().process_frame
	_measures = false
	return PackedFloat64Array([_half(_samples["card"]), _half(_samples["scripts"]), _half(_samples["drawing"]), _half(_steps), _half(_samples["draws"])])


func _middle(tries: Array[PackedFloat64Array], which: int) -> float:
	var values := PackedFloat64Array()
	for each: PackedFloat64Array in tries:
		values.append(each[which])
	return _half(values)


func _half(values: PackedFloat64Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0
