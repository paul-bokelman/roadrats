extends Node
## The rig drives through all three events of a road by itself, at a brisk pace, and says how each went:
##   tools/godot.sh --headless --path godot --fixed-fps 120 res://events/drive.tscn -- --seeds=1,3,7 [--top=22] [--events=stampede,dust_devil,ravine]

const BEFORE := 260.0
const AFTER := 130.0
const MOST := 90.0                  ## seconds for one


func _ready() -> void:
	var seeds := "1,3,7"
	var top := 22.0
	var events := "stampede,dust_devil,ravine"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = arg.get_slice("=", 1)
		elif arg.begins_with("--top="):
			top = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--events="):
			events = arg.get_slice("=", 1)
	for one: String in seeds.split(","):
		for event: String in events.split(","):
			await _drive(one.to_int(), StringName(event), top)
	get_tree().quit()


func _drive(with_seed: int, event: StringName, top: float) -> void:
	var stage := EventsStage.make(event, BEFORE, false, with_seed)
	add_child(stage)
	await get_tree().physics_frame
	stage.go(top)
	stage.truck.set_off(stage.truck.global_basis.z * top * 0.8)
	stage.trailer.set_off(stage.truck.velocity)
	var blows: Array[float] = []
	var battered: Array[float] = []
	stage.truck.crashed.connect(func(speed: float) -> void: blows.append(snappedf(speed, 0.1)))
	stage.events.cargo_battered.connect(func(speed: float) -> void: battered.append(snappedf(speed, 0.1)))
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
		if along > AFTER or stage.driver.tipped:
			break
	print("[drive] seed %d %s: %s after %.0f s, slowest %.1f m/s, %.1f at most in its middle; the truck lost %s, the trailer %s; %d planks" % [with_seed, event,
			"through" if along > AFTER else ("tipped at %.0f m" % along if stage.driver.tipped else "stuck at %.0f m" % along), time, slowest, fastest, blows, battered,
			stage.events.bridge.broken.size()])
	stage.queue_free()
	await get_tree().physics_frame
