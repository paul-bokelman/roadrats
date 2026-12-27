extends Node3D
## What things cost: tools/godot.sh --headless --path godot res://things/measure.tscn
## With  -- --frame  and not headless, whole frames too.
## Microseconds of script for each of them, a step and a picture, and what sending its state takes: the best of many rounds,
## so that it doesn't matter what else this computer does. What is asleep in the world gets no step and no picture at all.

const ROUNDS := 200

@onready var lab: ThingsLab = $Lab


func _enter_tree() -> void:
	($Lab as ThingsLab).lays_out = false


func _ready() -> void:
	await _wait(1.0)
	var yard := _heap(60, 0.05)
	await _wait(6.0)
	_say("60 asleep in the yard", yard)
	var truck := lab.track.truck
	var aboard: Array[Thing] = []
	for i in 20:
		aboard.append(lab.things.put_out([&"crate", &"hay_bale", &"rock"][i % 3] as StringName, Transform3D(Basis.IDENTITY, Vector3(-0.7 + (i % 3) * 0.7, truck.deck_height + 0.05 + floorf(i / 12.0) * 0.5, -2.8 + floorf(i % 12 / 3.0) * 0.7)), Vector3.ZERO, truck))
	await _wait(6.0)
	_say("20 at rest on the truck", aboard)
	for thing: Thing in yard + aboard:
		lab.things.take_away(thing)
	await _wait(0.5)
	var loose := _heap(20, 0.05)
	for thing: Thing in loose:
		thing.fly(Vector3(randf_range(-2, 2), 3.5, randf_range(-2, 2)), Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), null)
	await _wait(0.2)
	_say("20 tumbling", loose)
	for thing: Thing in loose:
		lab.things.take_away(thing)
	await _tumbling(40)
	if "--frame" in OS.get_cmdline_user_args():
		await _whole_frames()
	get_tree().quit()


## Whole steps with a heap that tumbles, and with one part of it off at a time, in turns: a busy computer is so for all alike.
func _tumbling(many: int) -> void:
	var heap := _heap(many, 0.05)
	await _wait(3.0)
	var ways: Array[String] = ["asleep", "tumbling", "no scripts of theirs", "no contacts told"]
	var took: Dictionary[String, PackedFloat32Array] = {}
	var knocks := [0]
	var told := heap[0].solid.max_contacts_reported
	for thing: Thing in heap:
		thing.impact.connect(func(_much: float, _stuff: ThingDef.Stuff) -> void: knocks[0] += 1)
	Engine.max_fps = 30              # (so that several steps follow each other with no picture between them)
	for turn in 6:
		for way: String in ways:
			for i in heap.size():
				var thing := heap[i]
				thing.solid.max_contacts_reported = 0 if way == "no contacts told" else told
				thing.put_at(Transform3D(Basis.IDENTITY, Vector3(6 + (i % 10) * 1.4, 0.05, 30 - floorf(i / 10.0) * 1.4)))
				if way == "asleep":
					thing.solid.sleeping = true
				else:
					thing.fly(Vector3(randf_range(-1, 1), 2.5, randf_range(-1, 1)), Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), null)
			await _wait(0.2)
			if way == "no scripts of theirs":
				for thing: Thing in heap:
					thing.set_physics_process(false)
			var list: PackedFloat32Array = took.get(way, PackedFloat32Array())
			list.append_array(await _steps_take(120))
			took[way] = list
	for way: String in ways:
		var list := took[way]
		list.sort()
		print("[measured] %d things, %s: a step %.2f ms in the middle, %.2f of 95 in 100, %.2f the worst (%d steps)" % [many, way, list[list.size() / 2], list[int(list.size() * 0.95)], list[-1], list.size()])
	print("[measured] %d knocks heard in 22 s of tumbling" % knocks[0])
	Engine.max_fps = 0
	for thing: Thing in heap:
		lab.things.take_away(thing)


## Milliseconds from one step to the next, where no picture lies between. (Performance.TIME_PHYSICS_PROCESS is the worst of
## the last second: one hiccup of a busy computer is in all of them.)
func _steps_take(many: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var last := 0
	var picture := -1
	for i in many:
		await get_tree().physics_frame
		var now := Time.get_ticks_usec()
		if Engine.get_process_frames() == picture:
			out.append((now - last) / 1000.0)
		last = now
		picture = Engine.get_process_frames()
	return out


## The whole of it, drawn (not headless): with 40 aboard at speed, and with those 40 in a heap that tumbles.
func _whole_frames() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var track := lab.track
	var eye := Camera3D.new()
	add_child(eye)
	eye.make_current()
	track.place(60.0, 22.0)
	track.drive(60.0)
	await _wait(2.0)
	await _frame("nothing aboard, driving", eye)
	var all: Array[Thing] = []
	var kinds: Array[StringName] = [&"crate", &"hay_bale", &"beer", &"cooler", &"rock", &"egg_crate", &"beer", &"gas_can"]
	for i in 40:
		var at := Vector3(-0.75 + (i % 4) * 0.5, track.truck.deck_height + 0.1 + floorf(i / 20.0) * 0.55, -0.6 - floorf(i % 20 / 4.0) * 0.65)
		all.append(lab.things.put_out(kinds[i % 8], Transform3D(Basis.IDENTITY, at), Vector3.ZERO, track.truck))
	await _wait(3.0)
	await _frame("40 aboard, driving (%d still there)" % all.filter(func(thing: Thing) -> bool: return thing.ride == track.truck).size(), eye)
	for thing: Thing in all:
		thing.fly(Vector3(randf_range(-1, 1), 3.0, randf_range(-1, 1)), Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), null)
	await _frame("40 tumbling", eye)


## The least of many, so that it matters less what else this computer does.
func _frame(what: String, eye: Camera3D) -> void:
	var rid := get_viewport().get_viewport_rid()
	var step := PackedFloat32Array()
	var picture := PackedFloat32Array()
	var card := PackedFloat32Array()
	for i in 150:
		var place := lab.track.truck.shown_transform()
		eye.look_at_from_position(place * Vector3(3.6, 3.4, -6.5), place * Vector3(0, 1.4, -1.6))
		await get_tree().process_frame
		step.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		picture.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	for list: PackedFloat32Array in [step, picture, card]:
		list.sort()
	print("[measured] %s: the longest step of a second %.2f ms (middle %.2f), the longest picture %.2f (%.2f), graphics card %.2f (%.2f), %d draw calls, %d thousand triangles" % [what, step[15], step[75],
			picture[15], picture[75], card[15], card[75], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])


func _heap(many: int, high: float) -> Array[Thing]:
	var out: Array[Thing] = []
	for i in many:
		out.append(lab.things.put_out([&"crate", &"hay_bale", &"rock", &"cooler"][i % 4] as StringName, Transform3D(Basis.IDENTITY, Vector3(6 + (i % 10) * 1.4, high, 30 - floorf(i / 10.0) * 1.4))))
	return out


func _wait(time: float) -> void:
	for i in roundi(time * 120.0):
		await get_tree().physics_frame


func _say(what: String, all: Array[Thing]) -> void:
	var awake := all.filter(func(thing: Thing) -> bool: return thing.is_physics_processing())
	var moving := all.filter(func(thing: Thing) -> bool: return not thing.solid.sleeping)
	var step := _best(func() -> void:
		for thing: Thing in awake:
			thing._physics_process(0.0))
	var picture := _best(func() -> void:
		for thing: Thing in awake:
			thing._process(0.0))
	var send := _best(func() -> void:
		for thing: Thing in all:
			StateCodec.encode(thing.net_state()))
	print("[measured] %s: %d get a step, %d bodies move; all together %d us a step, %d us a picture, %d us each time states are sent" % [what, awake.size(), moving.size(), step, picture, send])


func _best(what: Callable) -> int:
	var least := 1 << 30
	for i in ROUNDS:
		var from := Time.get_ticks_usec()
		what.call()
		least = mini(least, Time.get_ticks_usec() - from)
	return least
