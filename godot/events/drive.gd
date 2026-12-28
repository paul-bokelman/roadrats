extends Node
## The rig drives through all three events of a road by itself, at a brisk pace, and says how each went:
##   tools/godot.sh --headless --path godot --fixed-fps 120 res://events/drive.tscn -- --seeds=1,3,7 [--top=22] [--events=stampede,dust_devil,ravine]
##     [--careful=crawl: at 3 m/s while the event is on | wait: it stands still until the event is over]

const BEFORE := 260.0
const AFTER := 130.0
const MOST := 150.0                 ## seconds for one
const CRAWLS := 3.0                 ## metres a second


func _ready() -> void:
	var seeds := "1,3,7"
	var top := 22.0
	var events := "stampede,dust_devil,ravine"
	var careful := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = arg.get_slice("=", 1)
		elif arg.begins_with("--top="):
			top = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--events="):
			events = arg.get_slice("=", 1)
		elif arg.begins_with("--careful="):
			careful = arg.get_slice("=", 1)
	for one: String in seeds.split(","):
		for event: String in events.split(","):
			await _drive(one.to_int(), StringName(event), top, careful)
	get_tree().quit()


func _drive(with_seed: int, event: StringName, top: float, careful: String) -> void:
	var stage := EventsStage.make(event, BEFORE, false, with_seed)
	add_child(stage)
	await get_tree().physics_frame
	stage.go(top)
	stage.truck.set_off(stage.truck.global_basis.z * top * 0.8)
	stage.trailer.set_off(stage.truck.velocity)
	var blows: Array[float] = []
	var knocks: Array[String] = []
	var hardest := [0.0]
	stage.truck.crashed.connect(func(speed: float) -> void: blows.append(snappedf(speed, 0.1)))
	var running: RoadEvent = stage.events.stampede if event == &"stampede" else (stage.events.devil if event == &"dust_devil" else null)
	for one: RoadEvent in [stage.events.stampede, stage.events.devil]:
		one.knocked.connect(func(ride: Ride, speed: float, at: Vector3) -> void:
			var on_it := ride.global_transform.affine_inverse() * at
			hardest[0] = maxf(hardest[0], speed)
			knocks.append("%s %.1f %s%s" % ["truck" if ride is Truck else "trailer", speed,
					"front" if on_it.z > ride.deck.outline.end.z - 1.0 else ("back" if on_it.z < ride.deck.outline.position.z + 1.0 else "side"),
					"" if absf(on_it.x) < 0.5 else (" left" if on_it.x > 0.0 else " right")]))
	var middle := stage.desert.road.slot(event).metres
	var slowest := top
	var fastest := 0.0
	var time := 0.0
	var along := 0.0
	while time < MOST:
		await get_tree().physics_frame
		time += get_physics_process_delta_time()
		along = stage.desert.road.nearest(stage.truck.global_position) - middle
		if along > -16.0 and along < 16.0:
			fastest = maxf(fastest, stage.truck.forward_speed())
		slowest = minf(slowest, stage.truck.forward_speed())
		if running != null and careful != "":
			var is_on := running.is_running() and along > -150.0
			stage.driver.top = top if not is_on else (CRAWLS if careful == "crawl" else 0.0)
		if along > AFTER or stage.driver.tipped:
			break
	print("[drive] seed %d %s%s: %s after %.0f s, slowest %.1f m/s, %.1f at most in its middle; crashes %s; %d knocks, the hardest %.1f: %s; parts off: %s; the load: %s; %d planks" % [with_seed, event,
			" (%s)" % careful if careful != "" else "",
			"through" if along > AFTER else ("tipped at %.0f m" % along if stage.driver.tipped else "stuck at %.0f m" % along), time, slowest, fastest, blows, knocks.size(), hardest[0], knocks, stage.parts_off(), stage.load_state(),
			stage.events.bridge.broken.size()])
	stage.queue_free()
	await get_tree().physics_frame
